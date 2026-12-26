/**
 * Subscription and payment, server side (feature 020).
 *
 * Everything that can charge lives here and nowhere the client is served
 * (FR-010). The private key, the events secret and the integrity secret are
 * server secrets; the client never speaks to Wompi at all.
 *
 * **Wompi has no native recurring billing**, which is the finding that shapes
 * this file (research.md Finding 1). Its documented flow is three steps:
 * tokenise the card with the public key, create a payment source from the
 * server with the private key, then create each transaction yourself against
 * `payment_source_id`. There is no subscription object, no billing cycle and no
 * scheduler. So renewal repeats the third step, on a schedule this project
 * runs, and that is the project's first scheduled job (D4).
 *
 * Nothing here knows any methodology, and nothing here generates a plan.
 */

import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import { FieldValue, Firestore, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { defineSecret } from 'firebase-functions/params';
import { logger } from 'firebase-functions';
import { niveles } from './niveles.generado';
import {
  DIAS_DE_VIGENCIA,
  elEnviador,
  esEntrenador,
  resumirToken,
} from './consentimiento';
// El barrido de invitaciones caducadas vive en comunidad.ts, donde vive todo
// lo de la comunidad. Importarlo aqui es lo que lo mete en el trabajo diario
// SIN crear un segundo trabajo programado (feature 028).
import { caducarLasInvitaciones } from './comunidad';
import { BASE_DE_LA_APP, CLAVE_DE_RESEND } from './correo';
import { defineString } from 'firebase-functions/params';

export const COL_SUSCRIPCIONES = 'suscripciones';
export const COL_CUPOS = 'cupos';
export const COL_TRANSACCIONES = 'transaccionesDePago';
export const COL_SOLICITUDES_DE_PAGO = 'solicitudesDePago';

/** Open hours for an in-person session (022). */
export const COL_HORAS_ABIERTAS = 'horasAbiertas';

/** Appointments, created **by the payment** and by nothing else (029). */
export const COL_CITAS_PRESENCIALES = 'citasPresenciales';

/**
 * Refund requests (029, FR-015c).
 *
 * **Its own record, never a field on an appointment**: in the race that creates
 * one, no appointment was ever created, and writing a phantom one would assert
 * that a session nobody bought had been bought.
 */
export const COL_PETICIONES_DE_DEVOLUCION = 'peticionesDeDevolucion';

/**
 * Purchases the server could not recognise (029, FR-019).
 *
 * **Recorded and surfaced, never thrown.** `APPROVED` is stamped *before* the
 * reference is decoded, so after that point a throw escapes the unguarded
 * `await` in the webhook and **every retry is dismissed as `repetida`** — the
 * money has moved and nothing can ever act on it again. A row here is
 * recoverable; a throw is not.
 */
export const COL_COMPRAS_SIN_RECONOCER = 'comprasSinReconocer';

/** The word that marks an appointment payment in the reference's second slot. */
export const COMPRA_DE_CITA = 'cita';

/**
 * The floor for an in-person session, **in pesos, matching the single source of
 * truth on the client** (`precioAlMes` is 39900 there, not 3990000).
 *
 * It is repeated here rather than imported because functions do not import Dart,
 * and a floor the server does not know is a floor the server cannot enforce.
 * Its lock lives in the rules suite: a quote below this never reaches a payment
 * form, whatever wrote the document.
 */
export const SUELO_PRESENCIAL = 80000;

/**
 * Wompi's three secrets, and they are three different things.
 *
 * The private key creates payment sources and transactions. The events secret
 * signs webhooks. The integrity secret signs checkout links. Using one where
 * another belongs fails in a way that looks like a bad signature, which is why
 * they are named apart here rather than passed around as "the Wompi key".
 *
 * **None of them is in this repository**, and none is ever served to a client.
 */
export const LLAVE_PUBLICA_WOMPI = defineSecret('WOMPI_PUBLIC_KEY');
export const LLAVE_PRIVADA_WOMPI = defineSecret('WOMPI_PRIVATE_KEY');
export const SECRETO_DE_EVENTOS_WOMPI = defineSecret('WOMPI_EVENTS_SECRET');
/**
 * The fourth. Named in a comment since this feature began and only now
 * declared, because until the checkout handoff existed nothing signed a link.
 */
export const SECRETO_DE_INTEGRIDAD_WOMPI = defineSecret(
  'WOMPI_INTEGRITY_SECRET',
);

/**
 * **A qué Wompi se le habla, y esto no estaba y tenía que estar.**
 *
 * La dirección estaba clavada en producción en dos sitios, así que con llaves
 * de sandbox no funcionaba nada: la guía decía «empieza en sandbox» y el código
 * no dejaba. No es un secreto —es una dirección pública—, así que vive en
 * `.env` como `BASE_DE_LA_APP`, versionada y visible en un diff.
 *
 * Para probar: `WOMPI_BASE=https://sandbox.wompi.co/v1`.
 */
export const BASE_DE_WOMPI = defineString('WOMPI_BASE', {
  default: 'https://production.wompi.co/v1',
});

/**
 * **Que las llaves y el entorno estén de acuerdo**, porque mezclarlos falla de
 * la peor manera: una llave `test_` contra producción no da un error claro,
 * da un rechazo que parece otra cosa.
 *
 * Se comprueba al construir la pasarela y no al desplegar, porque un secreto se
 * puede cambiar sin volver a desplegar.
 */
export function elEntornoCuadra(base: string, llave: string): boolean {
  if (!llave) return true; // Sin llave no hay nada que contrastar todavía.
  const esDePrueba = llave.includes('_test_') || llave.startsWith('test_');
  const baseDePrueba = base.includes('sandbox.');
  return esDePrueba === baseDePrueba;
}

/** Monthly or yearly: what bills, not what meters. */
export type CicloDeCobro = 'mensual' | 'anual';

/**
 * Why a payment was refused.
 *
 * **Three kinds, not three messages** (contract). An exhausted cap, an invalid
 * or spent link, and a failure are different answers, and collapsing them would
 * tell a guardian the app broke when the truth is that the cap is full.
 */
export type ClaseDeNegativa = 'cupoLleno' | 'enlaceInvalido' | 'fallo';

export class NegativaDePago extends Error {
  constructor(
    readonly clase: ClaseDeNegativa,
    mensaje: string,
  ) {
    super(mensaje);
  }
}

// ---------------------------------------------------------------------------
// The period
// ---------------------------------------------------------------------------

/** Where a paid period ends, given when it started and what bills. */
export function finDelPeriodo(comienzo: Date, ciclo: CicloDeCobro): Date {
  const fin = new Date(comienzo.getTime());
  if (ciclo === 'anual') fin.setUTCFullYear(fin.getUTCFullYear() + 1);
  else fin.setUTCMonth(fin.getUTCMonth() + 1);
  return fin;
}

// ---------------------------------------------------------------------------
// The cap, and the subscription, in one transaction
// ---------------------------------------------------------------------------

/**
 * Grants or renews a subscription, moving the cap counter with it.
 *
 * **One transaction, and that is the whole point** (I11). Two guardians paying
 * for the last Premium place within seconds cannot both get it, and a cap read
 * outside the write that depends on it is a cap that two people can read as
 * open. It is the shape feature 013 used in `demostracion.ts`.
 *
 * The cap counts **places taken, not sales made** (I10): a place frees when a
 * subscription leaves the tier, not when a month turns.
 *
 * **An active subscriber renews even when the cap is full** (I12). The coach
 * lowered the cap from 100 to 50 within a day of setting it; the next change
 * must stop new sales and never cost anyone their place.
 */
export async function otorgarLaSuscripcion(
  db: Firestore,
  datos: {
    nadadorId: string;
    nivel: string;
    ciclo: CicloDeCobro;
    fuenteDePago?: string | null;
    /**
     * **A qué correo se le cobra la renovación.**
     *
     * Lo leía la tarea de renovación y **no lo escribía nadie**, así que cada
     * cobro habría salido con el correo vacío, Wompi lo habría rechazado y la
     * suscripción habría vencido en silencio. Lo encontró el recorrido de
     * sandbox del 2026-12-24, mirando el documento que el pago acababa de
     * crear. Es la forma de siempre: un dato con lector y sin escritor.
     */
    correoDePago?: string | null;
    /** `CARD` o `NEQUI`: la renovación cobra distinto a cada uno. */
    tipoDeFuente?: TipoDeFuente | null;
    ahora: Date;
  },
): Promise<void> {
  const nivel = niveles[datos.nivel];
  if (!nivel) {
    throw new NegativaDePago('fallo', `No existe el nivel ${datos.nivel}.`);
  }

  const suscripcion = db.collection(COL_SUSCRIPCIONES).doc(datos.nadadorId);
  const cupoNuevo = db.collection(COL_CUPOS).doc(datos.nivel);

  await db.runTransaction(async (t) => {
    const actual = await t.get(suscripcion);
    const nivelAnterior = actual.exists
      ? (actual.data()?.nivel as string | undefined)
      : undefined;

    // Reads before writes, all of them, which Firestore requires and which is
    // also what makes the cap check and the grant one decision.
    const cupoActual = nivel.plazas !== null ? await t.get(cupoNuevo) : null;
    const cupoAnterior =
      nivelAnterior && nivelAnterior !== datos.nivel &&
      niveles[nivelAnterior]?.plazas !== null &&
      niveles[nivelAnterior] !== undefined
        ? await t.get(db.collection(COL_CUPOS).doc(nivelAnterior))
        : null;

    const renueva = nivelAnterior === datos.nivel;

    if (nivel.plazas !== null && !renueva) {
      const ocupadas = (cupoActual?.data()?.ocupadas as number | undefined) ?? 0;
      if (ocupadas >= nivel.plazas) {
        // **The cap gates new sales only.** This branch is unreachable for a
        // renewal by the `renueva` guard above, and that is I12.
        throw new NegativaDePago(
          'cupoLleno',
          `No quedan plazas en ${nivel.nombre}.`,
        );
      }
      t.set(
        cupoNuevo,
        { ocupadas: ocupadas + 1 },
        { merge: true },
      );
    }

    // Leaving a capped tier frees its place in the same act. Freeing it later
    // would mean a place that exists but nobody can buy.
    if (cupoAnterior) {
      const ocupadas = (cupoAnterior.data()?.ocupadas as number | undefined) ?? 0;
      t.set(
        cupoAnterior.ref,
        { ocupadas: Math.max(0, ocupadas - 1) },
        { merge: true },
      );
    }

    const comienza = renueva && actual.data()?.termina
      ? (actual.data()!.termina.toDate() as Date)
      : datos.ahora;

    t.set(
      suscripcion,
      {
        nivel: datos.nivel,
        ciclo: datos.ciclo,
        comienza,
        termina: finDelPeriodo(comienza, datos.ciclo),
        // **Renewing clears the cancellation nothing cancelled.** A renewal
        // only happens when it was not cancelled, so this is `null` either way;
        // writing it keeps the document's shape one shape.
        canceladaEn: null,
        fuenteDePago: datos.fuenteDePago ?? actual.data()?.fuenteDePago ?? null,
        // Se conserva al renovar: la renovación no trae solicitud, así que si
        // no se arrastrase, el segundo cobro volvería a salir sin correo.
        correoDePago:
          datos.correoDePago ?? actual.data()?.correoDePago ?? null,
        tipoDeFuente:
          datos.tipoDeFuente ?? actual.data()?.tipoDeFuente ?? null,
        // **El periodo nuevo aún no se ha avisado.** Renovar lo limpia por la
        // misma razón que limpia la cancelación: el documento tiene una sola
        // forma, y un sello viejo aquí haría dudar de si el aviso salió.
        avisadaDeRenovacionPara: null,
        // **`comunidadId` is not here, and it never will be** (I2). Membership
        // has one home, in `nadadores/{id}`, and feature 012 owns it.
        actualizadaEn: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
  });
}

/**
 * Marks a subscription cancelled.
 *
 * **It sets the date and nothing else** (I4). The period runs to its end: on a
 * yearly plan cancelled in January that is eleven more months, every one of
 * them with its video. Nothing is refunded and nothing is credited, which is
 * the coach's decision of 2026-12-23 and is stated before any charge.
 *
 * The place is not freed here either, for the same reason: it is still taken.
 */
export async function cancelarLaSuscripcion(
  db: Firestore,
  nadadorId: string,
  ahora: Date,
): Promise<void> {
  const ref = db.collection(COL_SUSCRIPCIONES).doc(nadadorId);
  const actual = await ref.get();
  if (!actual.exists) {
    throw new HttpsError('not-found', 'No hay una suscripción que cancelar.');
  }
  await ref.update({ canceladaEn: ahora });
}

// ---------------------------------------------------------------------------
// The gateway
// ---------------------------------------------------------------------------

/**
 * What this project needs from a payment gateway.
 *
 * A port, so the tests can drive the three steps without a network and without
 * Wompi's sandbox — which, crucially, **publishes no card-on-file test flow**,
 * so charging a stored source again cannot be proved against it at all
 * (research Finding 1). A port does not fix that; it makes the gap visible in
 * one place instead of hidden in a mock.
 */
/**
 * Los dos tipos de fuente que su widget sabe tokenizar.
 *
 * **Se valida y no se pasa tal cual.** Crear una fuente `CARD` con un token de
 * Nequi —o al revés— falla el día del cobro y no al guardarla, que es el peor
 * momento para enterarse.
 */
export const TIPOS_DE_FUENTE = ['CARD', 'NEQUI'] as const;
export type TipoDeFuente = (typeof TIPOS_DE_FUENTE)[number];

/** La forma de un error de Wompi, de la que solo se lee lo que no identifica. */
interface ErrorDeWompi {
  error?: {
    type?: string;
    reason?: string;
    messages?: Record<string, string | string[]>;
  };
}

/** The two contracts Wompi requires a payer to accept, with their tokens. */
export interface ContratosDeWompi {
  /** `presigned_acceptance`: the end-user policy. */
  aceptacion: string;
  urlDeAceptacion: string;
  /** `presigned_personal_data_auth`: the personal-data authorisation. */
  autorizacionDeDatos: string;
  urlDeAutorizacion: string;
}

export interface PasarelaDePago {
  /**
   * Step 0: the acceptance tokens, which a payment source cannot be created
   * without.
   *
   * `GET /merchants/info` with the **public key** in `x-merchant-public-key`.
   * Read from their current documentation: the older
   * `GET /merchants/:llave_publica` is marked as going away, and that date has
   * already passed.
   */
  contratosParaGuardarTarjeta(): Promise<ContratosDeWompi>;

  /**
   * Step 2: turn a card token into a reusable payment source.
   *
   * **This is the step that makes renewal possible at all.** Without a payment
   * source there is nothing to charge a second time, and the renewal job lapses
   * the subscription instead — which is what it does today.
   *
   * `POST /v1/payment_sources` with the **private key**, from the server and
   * never from a device, which their documentation states outright.
   */
  crearFuenteDePago(datos: {
    tokenDeTarjeta: string;
    /** `CARD` o `NEQUI`: su widget tokeniza los dos. */
    tipo: TipoDeFuente;
    correo: string;
    aceptacion: string;
    autorizacionDeDatos: string;
  }): Promise<{ fuenteDePago: string; estado: string }>;

  /** Step 3: create a transaction against an already-stored payment source. */
  cobrarAFuenteGuardada(datos: {
    fuenteDePago: string;
    /** Una tarjeta exige cuotas; Nequi no las tiene. */
    tipo: TipoDeFuente;
    centavos: number;
    referencia: string;
    correo: string;
  }): Promise<{ transaccionId: string; estado: string }>;
}

/** Wompi, over HTTPS, with the private key that never leaves the server. */
export class Wompi implements PasarelaDePago {
  constructor(
    private readonly base: string,
    private readonly llavePrivada: string,
    /**
     * Publishable by design, and needed for step 0: the acceptance tokens come
     * from an endpoint authorised with the **public** key.
     */
    private readonly llavePublica: string = '',
    /**
     * **También hace falta para cobrar, no solo para el checkout.**
     *
     * Su documentación presenta la firma de integridad como cosa del Web
     * Checkout. Pero el primer cobro de verdad contra una fuente guardada
     * contestó «422 INPUT_VALIDATION_ERROR — signature: Firma de integridad
     * requerida no enviada», así que la API de transacciones la exige igual.
     * Recorrido de sandbox del 2026-12-24.
     */
    private readonly secretoDeIntegridad: string = '',
  ) {}

  /**
   * The public key goes in a header here, not in `Authorization`, and that is
   * their documented shape for this endpoint rather than an oversight.
   */
  async contratosParaGuardarTarjeta(): Promise<ContratosDeWompi> {
    const respuesta = await fetch(`${this.base}/merchants/info`, {
      headers: { 'x-merchant-public-key': this.llavePublica },
    });
    if (!respuesta.ok) {
      throw new NegativaDePago('fallo', `Wompi: ${respuesta.status}`);
    }
    const cuerpo = (await respuesta.json()) as {
      data?: {
        presigned_acceptance?: { acceptance_token?: string; permalink?: string };
        presigned_personal_data_auth?: {
          acceptance_token?: string;
          permalink?: string;
        };
      };
    };
    const uno = cuerpo.data?.presigned_acceptance;
    const dos = cuerpo.data?.presigned_personal_data_auth;
    if (!uno?.acceptance_token || !dos?.acceptance_token) {
      // **No se inventa uno de los dos.** Guardar una tarjeta sin las dos
      // aceptaciones sería guardar un medio de pago sin el permiso que la ley
      // y su contrato piden.
      throw new NegativaDePago('fallo', 'Wompi no dio los dos contratos.');
    }
    return {
      aceptacion: uno.acceptance_token,
      urlDeAceptacion: uno.permalink ?? '',
      autorizacionDeDatos: dos.acceptance_token,
      urlDeAutorizacion: dos.permalink ?? '',
    };
  }

  async crearFuenteDePago(datos: {
    tokenDeTarjeta: string;
    tipo: TipoDeFuente;
    correo: string;
    aceptacion: string;
    autorizacionDeDatos: string;
  }): Promise<{ fuenteDePago: string; estado: string }> {
    const respuesta = await fetch(`${this.base}/payment_sources`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${this.llavePrivada}`,
      },
      body: JSON.stringify({
        type: datos.tipo,
        token: datos.tokenDeTarjeta,
        customer_email: datos.correo,
        acceptance_token: datos.aceptacion,
        accept_personal_auth: datos.autorizacionDeDatos,
      }),
    });
    if (!respuesta.ok) {
      throw new NegativaDePago('fallo', `Wompi: ${respuesta.status}`);
    }
    const cuerpo = (await respuesta.json()) as {
      data?: { id?: number | string; status?: string };
    };
    const id = cuerpo.data?.id;
    const estado = cuerpo.data?.status;
    if (id === undefined || !estado) {
      throw new NegativaDePago('fallo', 'Wompi respondió sin fuente de pago.');
    }
    // **Solo `AVAILABLE` sirve.** Guardar una que no lo esté dejaría una
    // suscripción que parece renovable y falla el día del cobro.
    if (estado !== 'AVAILABLE') {
      throw new NegativaDePago('fallo', `La tarjeta quedó en ${estado}.`);
    }
    return { fuenteDePago: id.toString(), estado };
  }

  async cobrarAFuenteGuardada(datos: {
    fuenteDePago: string;
    tipo: TipoDeFuente;
    centavos: number;
    referencia: string;
    correo: string;
  }): Promise<{ transaccionId: string; estado: string }> {
    // Step three of three. Steps one and two — tokenising the card and
    // creating the payment source — happen once, when the guardian pays the
    // first time, through Wompi's own hosted form. Renewal repeats only this.
    const respuesta = await fetch(`${this.base}/transactions`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${this.llavePrivada}`,
      },
      body: JSON.stringify({
        amount_in_cents: datos.centavos,
        currency: 'COP',
        customer_email: datos.correo,
        payment_source_id: datos.fuenteDePago,
        reference: datos.referencia,
        signature: firmaDeIntegridad({
          referencia: datos.referencia,
          centavos: datos.centavos,
          moneda: 'COP',
          // Sin vencimiento: un cobro del servidor no tiene ventana que
          // expirar, y la función ya contempla ese caso.
          secreto: this.secretoDeIntegridad,
        }),
        // **Una tarjeta exige el número de cuotas y su documentación no lo
        // dice en la página de fuentes de pago.** Lo dijo el propio Wompi al
        // primer cobro del recorrido de sandbox del 2026-12-24: «422
        // INPUT_VALIDATION_ERROR — payment_method: No se especificó el número
        // de cuotas». Es 1 porque una suscripción se cobra entera cada
        // periodo: diferirla a cuotas sería financiar una mensualidad.
        //
        // Nequi no tiene cuotas, así que no se le manda: mandárselas sería
        // inventar un campo que ese medio no reconoce.
        ...(datos.tipo === 'CARD'
          ? { payment_method: { installments: 1 } }
          : {}),
      }),
    });
    if (!respuesta.ok) {
      // **El código de estado solo no sirve para nada.** El recorrido de
      // sandbox del 2026-12-24 vio «una renovación no se pudo cobrar» y no
      // había forma de saber por qué: el motivo lo manda Wompi en el cuerpo y
      // aquí se tiraba. En lo único que mueve dinero, un fallo mudo cuesta una
      // tarde.
      //
      // Va el tipo y los mensajes de error, que hablan de la PETICIÓN. No el
      // cuerpo entero: lleva el correo de quien paga, y el principio de no
      // poner identificadores en registros no tiene excepción por depurar.
      const detalle = await respuesta
        .text()
        .then((texto) => {
          const e = (JSON.parse(texto) as ErrorDeWompi).error ?? {};
          const mensajes = e.messages
            ? Object.entries(e.messages)
                .map(([campo, dichos]) => `${campo}: ${[dichos].flat().join(', ')}`)
                .join('; ')
            : '';
          return [e.type, e.reason, mensajes].filter(Boolean).join(' — ');
        })
        .catch(() => '');
      throw new NegativaDePago(
        'fallo',
        `Wompi ${respuesta.status}${detalle ? ': ' + detalle : ''}`,
      );
    }
    const cuerpo = (await respuesta.json()) as {
      data?: { id?: string; status?: string };
    };
    const id = cuerpo.data?.id;
    const estado = cuerpo.data?.status;
    if (!id || !estado) {
      throw new NegativaDePago('fallo', 'Wompi respondió sin transacción.');
    }
    return { transaccionId: id, estado };
  }
}

// ---------------------------------------------------------------------------
// Paying, in `canjear`'s shape
// ---------------------------------------------------------------------------

/**
 * Starts a payment for a swimmer, reached with a single-use link.
 *
 * **The person paying has no account.** Most swimmers are minors and the payer
 * is usually a guardian, which feature 004 already settled once by making
 * `canjear` public: whoever consents is not a user. This reuses that shape
 * rather than inventing a second way for someone without an account to act for
 * a swimmer. The token is the credential, so only its digest is ever stored.
 *
 * It takes the token, the tier and the billing cycle, and **never card data of
 * any kind** (FR-011). What it returns is where to complete the payment, which
 * is Wompi's own hosted form: that is what keeps every key that can charge on
 * this side (FR-010).
 */
export async function iniciarElPago(
  db: Firestore,
  datos: { token?: string; nivel?: string; ciclo?: CicloDeCobro },
  ahora: Date,
): Promise<{
  nadadorId: string;
  centavos: number;
  referencia: string;
  vence: string;
  correo: string;
}> {
  if (!datos.token) {
    throw new NegativaDePago('enlaceInvalido', 'Falta el enlace.');
  }
  const encontradas = await db
    .collection(COL_SOLICITUDES_DE_PAGO)
    .where('resumenDelToken', '==', resumirToken(datos.token))
    .limit(1)
    .get();
  if (encontradas.empty) {
    throw new NegativaDePago('enlaceInvalido', 'Ese enlace no vale.');
  }
  const solicitud = encontradas.docs[0]!;
  const datosSolicitud = solicitud.data();
  if (datosSolicitud.usadaEn) {
    // Spent, not invalid. Same kind on purpose: from the guardian's side there
    // is nothing to tell apart, and what to do is ask for a new link.
    throw new NegativaDePago('enlaceInvalido', 'Ese enlace ya se usó.');
  }
  if (datosSolicitud.venceEn && datosSolicitud.venceEn.toDate() < ahora) {
    throw new NegativaDePago('enlaceInvalido', 'Ese enlace caducó.');
  }

  const nadadorId = datosSolicitud.nadadorId as string;
  // --- One more source of truth for the amount (022) ----------------------
  //
  // **The amount is read from the hour's own document, found BY TOKEN, and
  // never from the input.** FR-008 is not defended with a signature: there is
  // no `centavos` parameter to defend, because accepting one at all would be
  // the hole. A family holding a link can change anything it sends; it cannot
  // change what this function reads on this side.
  //
  // Which hour is likewise not the caller's to name — it is recorded on the
  // payment request when the hold was placed, so the token decides the hour and
  // the hour decides the amount.
  const horaId = datosSolicitud.horaId as string | undefined;
  if (horaId) {
    const hora = await db.collection(COL_HORAS_ABIERTAS).doc(horaId).get();
    if (!hora.exists) {
      throw new NegativaDePago('enlaceInvalido', 'Esa cita ya no está.');
    }
    const datosHora = hora.data()!;
    // **A floor is a floor on this side too.** A quote written below it never
    // reaches a payment form, whatever put it in the document.
    const cotizados = datosHora.centavosCotizados as number | undefined;
    if (typeof cotizados !== 'number' || cotizados < SUELO_PRESENCIAL) {
      throw new NegativaDePago('fallo', 'Esa cita no tiene cotización.');
    }

    const referenciaDeLaCita =
      `${nadadorId}|cita|${horaId}|${ahora.getTime()}`;

    await solicitud.ref.update({
      horaPedida: horaId,
      referencia: referenciaDeLaCita,
      pedidoEn: FieldValue.serverTimestamp(),
    });

    return {
      nadadorId,
      centavos: cotizados * 100,
      referencia: referenciaDeLaCita,
      vence: (datosSolicitud.venceEn.toDate() as Date).toISOString(),
      correo: (datosSolicitud.canal as string | undefined) ?? '',
    };
  }

  const nivel = datos.nivel ? niveles[datos.nivel] : undefined;
  if (!nivel || nivel.precioAlMes === 0) {
    throw new NegativaDePago('fallo', 'Ese nivel no se cobra.');
  }
  const ciclo: CicloDeCobro = datos.ciclo === 'anual' ? 'anual' : 'mensual';


  // **The cap is checked before sending anyone to pay** (FR-007). Taking money
  // and then refusing the tier would be the worst possible order.
  if (nivel.plazas !== null) {
    const suscripcion = await db
      .collection(COL_SUSCRIPCIONES)
      .doc(nadadorId)
      .get();
    const renueva = suscripcion.data()?.nivel === datos.nivel;
    const cupo = await db.collection(COL_CUPOS).doc(datos.nivel!).get();
    const ocupadas = (cupo.data()?.ocupadas as number | undefined) ?? 0;
    if (!renueva && ocupadas >= nivel.plazas) {
      throw new NegativaDePago(
        'cupoLleno',
        `No quedan plazas en ${nivel.nombre}.`,
      );
    }
  }

  const centavos =
    (ciclo === 'anual' ? nivel.precioAlAno : nivel.precioAlMes) * 100;

  // The reference carries the swimmer, the tier and the cycle, because the
  // webhook arrives with nothing else of ours to go by.
  const referencia =
    `${nadadorId}|${datos.nivel!}|${ciclo}|${ahora.getTime()}`;

  await solicitud.ref.update({
    nivelPedido: datos.nivel,
    cicloPedido: ciclo,
    referencia,
    pedidoEn: FieldValue.serverTimestamp(),
  });

  // **ISO 8601 UTC with milliseconds**, which is the format their
  // documentation gives for `expiration-time`, and it has to be the same
  // string that goes into the signature or the signature will not match.
  const vence: string = (datosSolicitud.venceEn.toDate() as Date).toISOString();

  return {
    nadadorId,
    centavos,
    referencia,
    vence,
    correo: (datosSolicitud.canal as string | undefined) ?? '',
  };
}

/** The public callable. Anyone holding a valid, unspent token may call it. */
export const pagarSuscripcion = onCall(
  { secrets: [LLAVE_PUBLICA_WOMPI, SECRETO_DE_INTEGRIDAD_WOMPI] },
  async (peticion) => {
    const db = getFirestore();
    try {
      const { centavos, referencia, vence, correo } = await iniciarElPago(
        db,
        (peticion.data ?? {}) as {
          token?: string;
          nivel?: string;
          ciclo?: CicloDeCobro;
        },
        new Date(),
      );
      const moneda = 'COP';

      // **Everything the hosted form needs, and nothing that can charge.**
      //
      // The parameter names are Wompi's own, hyphens included, taken from
      // their Web Checkout documentation rather than guessed. The signature is
      // built here because their documentation insists it never be built in a
      // page, and because a page that could build it would be a page holding
      // the integrity secret.
      return {
        // Publishable by design: the public key cannot charge. It is what
        // their form needs to tokenise a card on their side.
        llavePublica: LLAVE_PUBLICA_WOMPI.value(),
        centavos,
        referencia,
        moneda,
        vence,
        correo,
        urlDeCheckout: CHECKOUT_DE_WOMPI,
        firma: firmaDeIntegridad({
          referencia,
          centavos,
          moneda,
          vence,
          secreto: SECRETO_DE_INTEGRIDAD_WOMPI.value(),
        }),
      };
    } catch (e) {
      if (e instanceof NegativaDePago) {
        // The kind travels in the code, so the app can say the cap is full
        // instead of saying something broke.
        throw new HttpsError(
          e.clase === 'cupoLleno' ? 'resource-exhausted'
          : e.clase === 'enlaceInvalido' ? 'permission-denied'
          : 'internal',
          e.message,
        );
      }
      throw e;
    }
  },
);

// ---------------------------------------------------------------------------
// The webhook
// ---------------------------------------------------------------------------

export interface EventoDeWompi {
  event?: string;
  data?: Record<string, unknown>;
  timestamp?: number;
  signature?: { properties?: string[]; checksum?: string };
}

/** Reads a dotted path out of the event's `data`, as Wompi names them. */
function porElCamino(data: Record<string, unknown>, camino: string): unknown {
  return camino
    .split('.')
    .reduce<unknown>(
      (dentro, parte) =>
        dentro && typeof dentro === 'object'
          ? (dentro as Record<string, unknown>)[parte]
          : undefined,
      data,
    );
}

/**
 * Whether the event really came from Wompi.
 *
 * **It is an untrusted request until this returns true.** Anyone can post to a
 * public endpoint claiming a payment succeeded, and this comparison is the
 * whole difference between a paid subscription and a free one.
 *
 * The property list is **read from each event**, never hardcoded, because
 * Wompi's own documentation warns that it changes (D6). A hardcoded list would
 * keep verifying correctly right up to the day they add a property, and then
 * reject every real event while accepting nothing — or worse, verify a shorter
 * prefix.
 *
 * The comparison is constant-time. A byte-by-byte compare that returns early
 * leaks how much of a forged checksum was right.
 */
export function laFirmaCuadra(
  evento: EventoDeWompi,
  secretoDeEventos: string,
): boolean {
  const propiedades = evento.signature?.properties;
  const checksum = evento.signature?.checksum;
  const datos = evento.data;
  if (!propiedades?.length || !checksum || !datos) return false;
  if (typeof evento.timestamp !== 'number') return false;

  const valores = propiedades.map((p) => porElCamino(datos, p));
  if (valores.some((v) => v === undefined || v === null)) return false;

  const cadena =
    valores.map(String).join('') + String(evento.timestamp) + secretoDeEventos;
  const esperado = createHash('sha256').update(cadena, 'utf8').digest('hex');

  const a = Buffer.from(esperado, 'utf8');
  const b = Buffer.from(checksum.toLowerCase(), 'utf8');
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

/** The statuses from which nothing moves. */
const TERMINALES = new Set(['APPROVED', 'DECLINED', 'VOIDED', 'ERROR']);

/**
 * Records what a transaction's status means for a subscription.
 *
 * **Idempotency keys on transaction id plus status** (D5), because Wompi
 * publishes no event id. Re-processing an already-recorded pair is a no-op that
 * **still answers 200** (I13): answering anything else makes Wompi retry an
 * event that was handled correctly, and it retries at roughly 30 minutes, 3
 * hours and 24 hours — so a double credit would hand out a second period long
 * after anyone was watching.
 *
 * **Out-of-order arrival is normal, not an edge case.** Once a terminal status
 * is recorded, a non-terminal one arriving late changes nothing.
 */
export async function anotarLaTransaccion(
  db: Firestore,
  evento: EventoDeWompi,
  ahora: Date,
): Promise<'otorgada' | 'repetida' | 'fueraDeOrden' | 'ignorada'> {
  const transaccion = evento.data?.transaction as
    | Record<string, unknown>
    | undefined;
  const id = transaccion?.id as string | undefined;
  const estado = transaccion?.status as string | undefined;
  const referencia = transaccion?.reference as string | undefined;
  if (!id || !estado) return 'ignorada';

  const ref = db.collection(COL_TRANSACCIONES).doc(id);

  const queHacer = await db.runTransaction(async (t) => {
    const actual = await t.get(ref);
    const vistos = (actual.data()?.estadosVistos as string[] | undefined) ?? [];

    if (vistos.includes(estado)) return 'repetida' as const;

    const yaTerminal = vistos.some((v) => TERMINALES.has(v));
    if (yaTerminal && !TERMINALES.has(estado)) {
      // A PENDING that took the scenic route. Recorded so it is not processed
      // again, but it does not undo what already settled.
      t.set(
        ref,
        {
          estadosVistos: FieldValue.arrayUnion(estado),
          ultimoVistoEn: ahora,
        },
        { merge: true },
      );
      return 'fueraDeOrden' as const;
    }

    t.set(
      ref,
      {
        referencia: referencia ?? actual.data()?.referencia ?? null,
        estado,
        estadosVistos: FieldValue.arrayUnion(estado),
        ultimoVistoEn: ahora,
      },
      { merge: true },
    );
    return estado === 'APPROVED' ? ('otorgada' as const) : ('ignorada' as const);
  });

  if (queHacer !== 'otorgada') return queHacer;

  // The reference is the only thing of ours the event carries.
  const partes = (referencia ?? '').split('|');
  if (partes.length < 3) {
    logger.error('transacción aprobada con una referencia ilegible', { id });
    return 'ignorada';
  }
  // **029: qué se compró se decide AQUÍ, antes de que nada actúe.**
  const compra = queSeCompro(partes);

  if (compra.tipo === 'sinReconocer') {
    await anotarCompraSinReconocer(db, {
      id: referencia ?? id,
      razon: compra.razon,
      ahora,
    });
    return 'ignorada';
  }

  if (compra.tipo === 'cita') {
    return await crearLaCitaPagada(db, {
      nadadorId: compra.nadadorId,
      horaId: compra.horaId,
      referencia: referencia ?? '',
      ahora,
    });
  }

  const nadadorId = compra.nadadorId;
  const nivel = compra.nivel;
  const ciclo = compra.ciclo;
  // **De dónde sale la fuente de pago, en dos sitios y en este orden.**
  //
  // Wompi NO documenta que una transacción del Web Checkout traiga
  // `payment_source_id`, así que fiarse solo de eso dejaría la renovación sin
  // nada que cobrar. Si la trae, se usa; si no, se busca la que el acudiente
  // guardó a propósito antes de pagar, anotada en su solicitud.
  const solicitudes = await db
    .collection(COL_SOLICITUDES_DE_PAGO)
    .where('referencia', '==', referencia)
    .limit(1)
    .get();
  const solicitud = solicitudes.empty ? null : solicitudes.docs[0]!;

  await otorgarLaSuscripcion(db, {
    nadadorId,
    nivel,
    ciclo: ciclo === 'anual' ? 'anual' : 'mensual',
    fuenteDePago:
      (transaccion?.payment_source_id as number | string | undefined)?.toString() ??
      (solicitud?.data()?.['fuenteDePago'] as string | undefined) ??
      null,
    // El canal es a quien el entrenador le mandó el enlace, que es quien paga.
    correoDePago: (solicitud?.data()?.['canal'] as string | undefined) ?? null,
    tipoDeFuente:
      (solicitud?.data()?.['tipoDeFuente'] as TipoDeFuente | undefined) ?? null,
    ahora,
  });

  // **Y aquí se gasta el enlace, que es lo que el correo promete.**
  //
  // `usadaEn` se comprobaba y no se escribía nunca, así que el «sirve una sola
  // vez» del correo no era cierto: el mismo enlace valía para pagar otra vez.
  // Se marca cuando el pago se completó de verdad, no al abrirlo, porque un
  // acudiente que abre el enlace y se lo piensa no ha gastado nada.
  if (solicitud) {
    await solicitud.ref.update({ usadaEn: FieldValue.serverTimestamp() });
  }

  return 'otorgada';
}

/**
 * What a reference says was bought (029, T022).
 *
 * **This is the defect this feature exists to repair, and it is decided here,
 * before anything acts.** The reference of an appointment payment is
 * `${nadadorId}|cita|${horaId}|${timestamp}`. The handler split it by `|` and
 * read **`partes[1]` as the tier and `partes[2]` as the cycle**, so it called
 * the grant with tier `cita`, and that **throws** `No existe el nivel cita.`
 *
 * Nobody caught it, and the transaction is stamped `APPROVED` *before* the
 * decode, so **every retry was dismissed as `repetida`**. The money moved and
 * the appointment was never created, by any path.
 *
 * Deciding first is what keeps the subscription branch intact: an hour's state
 * has nothing to do with a subscription, and a branch that read the reference
 * loosely would get that wrong.
 */
export function queSeCompro(
  partes: readonly string[],
):
  | { readonly tipo: 'cita'; readonly nadadorId: string; readonly horaId: string }
  | {
      readonly tipo: 'suscripcion';
      readonly nadadorId: string;
      readonly nivel: string;
      readonly ciclo: 'mensual' | 'anual';
    }
  | { readonly tipo: 'sinReconocer'; readonly razon: string } {
  const nadadorId = partes[0] ?? '';
  const segundo = partes[1] ?? '';
  const tercero = partes[2] ?? '';

  if (nadadorId === '') {
    return { tipo: 'sinReconocer', razon: 'referencia sin nadador' };
  }

  if (segundo === COMPRA_DE_CITA) {
    if (tercero === '') {
      return { tipo: 'sinReconocer', razon: 'cita sin hora en la referencia' };
    }
    return { tipo: 'cita', nadadorId, horaId: tercero };
  }

  // **A tier that does not exist is NOT a throw.** The grant throws on one, and
  // past `APPROVED` a throw is unrecoverable forever.
  if (!niveles[segundo]) {
    return { tipo: 'sinReconocer', razon: 'nivel que no existe' };
  }

  return {
    tipo: 'suscripcion',
    nadadorId,
    nivel: segundo,
    ciclo: tercero === 'anual' ? 'anual' : 'mensual',
  };
}

/**
 * Records a purchase nobody could place, and surfaces it (029, T024).
 *
 * **Never throws.** Nothing about the swimmer, the tier, the amount or any
 * place goes in the log (FR-032): the row carries what is needed to find the
 * transaction, and the log carries only that there is one.
 */
export async function anotarCompraSinReconocer(
  db: FirebaseFirestore.Firestore,
  datos: { id: string; razon: string; ahora: Date },
): Promise<void> {
  await db.collection(COL_COMPRAS_SIN_RECONOCER).doc(datos.id).set({
    razon: datos.razon,
    vistaEn: datos.ahora,
    resueltaEn: null,
  });
  logger.error('compra aprobada que no se pudo reconocer', {
    razon: datos.razon,
  });
}

/**
 * Creates the appointment an approved payment bought, and marks the hour
 * reserved (029, T023).
 *
 * **Both writes go through the admin SDK, which does not pass through rules**,
 * and that is why the client-side `create` could be closed without taking
 * anything from the path that pays.
 *
 * `centavosPagados` comes from **the hour's own quote** and never from any
 * input — the same value the removed client path used, so the unit does not
 * move.
 *
 * When the hour is already reserved, **no appointment is written at all**: that
 * is the race, and a family that paid for an hour she did not get must not be
 * shown a session she never bought (FR-012). What is written instead is the
 * payment left without an hour, which is what gives her the two exits.
 */
export async function crearLaCitaPagada(
  db: FirebaseFirestore.Firestore,
  datos: {
    nadadorId: string;
    horaId: string;
    referencia: string;
    ahora: Date;
  },
): Promise<'otorgada' | 'ignorada'> {
  const hora = db.collection(COL_HORAS_ABIERTAS).doc(datos.horaId);
  const cita = db
    .collection(COL_CITAS_PRESENCIALES)
    .doc(`${datos.nadadorId}-${datos.horaId}`);

  return await db.runTransaction(async (t) => {
    const leida = await t.get(hora);
    if (!leida.exists) {
      await anotarCompraSinReconocer(db, {
        id: datos.referencia,
        razon: 'la hora pagada ya no existe',
        ahora: datos.ahora,
      });
      return 'ignorada' as const;
    }

    const datosHora = leida.data()!;

    // **La carrera.** Su propia retención venció, otra familia tomó la hora, y
    // entonces aterrizó este dinero. No es culpa de nadie, y la D2 metió a una
    // persona en este camino a propósito: la app avisa a los dos y le ofrece a
    // ella dos salidas, y él devuelve a mano por la pasarela.
    if ('reservadaPor' in datosHora) {
      t.set(db.collection(COL_PETICIONES_DE_DEVOLUCION).doc(datos.referencia), {
        nadadorId: datos.nadadorId,
        // **QUÉ PAGO** se devuelve, que es lo único que él necesita para
        // encontrarlo (FR-015c). **Ningún destino de ninguna clase** (FR-015e,
        // FR-017a): la devolución va al mismo método que pagó, por la pasarela.
        referencia: datos.referencia,
        horaQueNoAlcanzo: datos.horaId,
        pedidaEn: datos.ahora,
        // Ausente es lo que la mantiene delante de él (SC-005b).
        resueltaEn: null,
        // Todavía no ha elegido salida.
        eligioSalida: null,
      });
      return 'ignorada' as const;
    }

    // `reservadaPor` presente ya significaba «pagada, no se toca» para el
    // borrado, para la edición del entrenador y para soltarla. Esto es **ese
    // concepto alcanzado en el momento del pago en vez de nunca**.
    t.update(hora, {
      reservadaPor: datos.nadadorId,
      reservadaEn: datos.ahora,
    });

    t.set(cita, {
      horaId: datos.horaId,
      nadadorId: datos.nadadorId,
      centavosPagados: datosHora['centavosCotizados'] as number,
      lugar: datosHora['lugar'] as string,
      yaSeTraslado: false,
      pagadaEn: datos.ahora,
      referencia: datos.referencia,
    });

    return 'otorgada' as const;
  });
}

/**
 * Wompi's endpoint.
 *
 * Answers 200 to anything it has handled, including an event it has already
 * handled, and **200 to a forged one too**: telling a forger which checksums
 * were wrong is information, and Wompi is the only caller whose retries matter.
 * What a forged event does not get is a subscription.
 */
export const webhookDeWompi = onRequest(
  { secrets: [SECRETO_DE_EVENTOS_WOMPI] },
  async (peticion, respuesta) => {
    const evento = (peticion.body ?? {}) as EventoDeWompi;

    if (!laFirmaCuadra(evento, SECRETO_DE_EVENTOS_WOMPI.value())) {
      // Ignored, with nothing about the swimmer, the tier or the amount in the
      // log (FR-032).
      logger.warn('evento con firma que no cuadra: ignorado');
      respuesta.status(200).send('ok');
      return;
    }

    if (evento.event !== 'transaction.updated') {
      respuesta.status(200).send('ok');
      return;
    }

    await anotarLaTransaccion(getFirestore(), evento, new Date());
    respuesta.status(200).send('ok');
  },
);

// ---------------------------------------------------------------------------
// The scheduled job. One, and the project's first.
// ---------------------------------------------------------------------------

/** How many days before a renewal she is warned (FR-024). */
export const DIAS_DE_AVISO_DE_RENOVACION = 3;

/**
 * Charges what is due and warns about what is about to be.
 *
 * **The project's first scheduled job, and the only one** (D4). Feature 013
 * avoided depending on one and 019 avoided one again, both by comparing dates
 * when something is asked. That reason still holds for the quota, which is
 * derived at the moment of asking and resets nothing. It was never about
 * initiating an outbound action, and no amount of comparing dates moves money:
 * Wompi does not charge on a schedule, so somebody has to, and the only
 * somebody is this.
 *
 * The warning rides along because it needs the same property the charge does:
 * **nobody is present**. A warning computed when she opens the app is a sign
 * seen by whoever was already looking.
 *
 * **If this never runs, nobody is charged and nobody is warned** — a failure to
 * collect, not one that takes money. That direction is deliberate.
 */
export async function renovarYAvisar(
  db: Firestore,
  pasarela: PasarelaDePago,
  ahora: Date,
  avisar: (
    nadadorId: string,
    /** Ya formateado en la fuente única: aquí no se formatea dinero. */
    importe: string,
    cuando: Date,
    canal: string,
  ) => Promise<void>,
): Promise<{
  cobradas: number;
  avisadas: number;
  sinFuente: number;
  sinCanal: number;
}> {
  const cuenta = { cobradas: 0, avisadas: 0, sinFuente: 0, sinCanal: 0 };

  const pronto = new Date(ahora.getTime());
  pronto.setUTCDate(pronto.getUTCDate() + DIAS_DE_AVISO_DE_RENOVACION);

  const porVencer = await db
    .collection(COL_SUSCRIPCIONES)
    .where('termina', '<=', pronto)
    .get();

  for (const doc of porVencer.docs) {
    const datos = doc.data();
    const termina = datos.termina?.toDate() as Date | undefined;
    if (!termina) continue;

    const nivel = niveles[datos.nivel as string];
    if (!nivel) continue;

    const centavos =
      (datos.ciclo === 'anual' ? nivel.precioAlAno : nivel.precioAlMes) * 100;

    // **Cancelled means it runs to its end and stops.** Not charged, not
    // warned about a charge that is not coming.
    if (datos.canceladaEn) continue;

    if (termina > ahora) {
      // **Una vez por periodo, no una vez al día.**
      //
      // La ventana de aviso son varios días y la tarea corre a diario, así que
      // sin esto el acudiente recibiría el mismo aviso cada mañana hasta el
      // cobro. Se compara contra el `termina` de ESTE periodo: cuando se
      // renueve, `termina` se mueve y el aviso del periodo siguiente vuelve a
      // salir una sola vez.
      //
      // Y esto es lo que hace que `avisadaDeRenovacionPara` se LEA. Se escribía
      // y no lo leía nadie —el defecto de siempre, esta vez del revés— y por eso
      // no había cómo saber si un aviso ya había salido.
      const avisadaPara = (
        datos.avisadaDeRenovacionPara as { toDate?: () => Date } | undefined
      )?.toDate?.();
      if (avisadaPara && avisadaPara.getTime() === termina.getTime()) continue;

      const canal = (datos.correoDePago as string | undefined) ?? '';
      if (!canal) {
        // **No se finge un aviso que no se puede mandar.** Sin canal no hay a
        // quién avisar, y contarlo como avisada escondería justo el caso en que
        // alguien va a recibir un cobro sin haberlo visto venir.
        cuenta.sinCanal += 1;
        continue;
      }

      await avisar(
        doc.id,
        datos.ciclo === 'anual' ? nivel.precioAlAnoEnPesos : nivel.precioAlMesEnPesos,
        termina,
        canal,
      );
      cuenta.avisadas += 1;
      continue;
    }

    const fuenteDePago = datos.fuenteDePago as string | undefined;
    if (!fuenteDePago) {
      // Nothing to charge against. It lapses, which stops new plans and takes
      // nothing away (I5). Better than a charge nobody authorised.
      cuenta.sinFuente += 1;
      continue;
    }

    try {
      await pasarela.cobrarAFuenteGuardada({
        fuenteDePago,
        // Las suscripciones escritas antes de que esto existiera son de
        // tarjeta: es lo único que el Web Checkout y el widget producían.
        tipo: (datos.tipoDeFuente as TipoDeFuente | undefined) ?? 'CARD',
        centavos,
        referencia: `${doc.id}|${datos.nivel}|${datos.ciclo}|${ahora.getTime()}`,
        correo: (datos.correoDePago as string | undefined) ?? '',
      });
      cuenta.cobradas += 1;
    } catch (fallo) {
      // A declined renewal lapses. Wompi documents no automatic retry of a
      // declined charge, and inventing one here would charge a card somebody
      // may have cancelled on purpose.
      //
      // **Con su motivo.** Sin nadadorId y sin correo: el motivo habla de la
      // petición, no de quien paga.
      logger.warn('una renovación no se pudo cobrar', {
        motivo: fallo instanceof Error ? fallo.message : String(fallo),
      });
    }
  }

  return cuenta;
}

/**
 * Daily, at a quiet hour.
 *
 * **The only scheduled trigger in the project.** A lock reads
 * `firebase/functions/src` and fails on a second one.
 */
export const renovacionDiaria = onSchedule(
  {
    schedule: '0 7 * * *',
    timeZone: 'America/Bogota',
    // La firma de integridad hace falta para cobrar, no solo para el checkout.
    // La clave de Resend, porque el aviso previo al cobro sale por correo.
    secrets: [LLAVE_PRIVADA_WOMPI, SECRETO_DE_INTEGRIDAD_WOMPI, CLAVE_DE_RESEND],
  },
  async () => {
    const db = getFirestore();
    const base = BASE_DE_WOMPI.value();
    const privada = LLAVE_PRIVADA_WOMPI.value();
    if (!elEntornoCuadra(base, privada)) {
      // Aquí no lanza: la tarea corre sin nadie delante, y caerse dejaría a
      // todo el mundo sin cobrar ni avisar. Se registra y no se cobra nada.
      logger.error('las llaves de Wompi y el entorno no coinciden');
      return;
    }
    const pasarela = new Wompi(
      base,
      privada,
      '',
      SECRETO_DE_INTEGRIDAD_WOMPI.value(),
    );
    const cuenta = await renovarYAvisar(
      db,
      pasarela,
      new Date(),
      async (nadadorId, importe, cuando, canal) => {
        // **El aviso sale de la app, y esa es la razón de que exista.**
        //
        // Nadie está delante cuando el dinero se mueve. Un aviso que solo se
        // calcula al abrir la app no es un aviso: es un cartel que ve quien ya
        // estaba mirando, y el plan de esta feature lo dijo con esas palabras.
        // Durante un tiempo fue exactamente lo que había.
        //
        // El correo va PRIMERO y la constancia después: si el envío falla, el
        // campo no se escribe y mañana se reintenta. Al revés, un fallo de
        // correo dejaría la suscripción marcada como avisada para siempre.
        await elEnviador().enviar(
          canal,
          'Su suscripción se renueva pronto',
          `El ${cuando.toLocaleDateString('es-CO', {
            timeZone: 'America/Bogota',
          })} se renovará la suscripción y se cobrarán ${importe}.

` +
            `Si no quiere que se renueve, puede cancelarla desde la app, en ` +
            `Ajustes → Mi suscripción. Lo que ya pagó corre hasta el final del ` +
            `periodo: cancelar no quita nada antes de tiempo.`,
        );

        // La pantalla sigue mostrando el aviso con la clave
        // `aviso-de-renovacion`. Nada del importe ni del nivel va al registro
        // junto a su identificador (FR-032).
        await db
          .collection(COL_SUSCRIPCIONES)
          .doc(nadadorId)
          .set({ avisadaDeRenovacionPara: cuando }, { merge: true });
      },
    );
    // **El barrido de invitaciones caducadas va AQUÍ** (feature 028), en el
    // trabajo que ya existe. Darle trabajo existente no es un segundo trabajo,
    // y el cerrojo que afirma `hasLength(1)` sobre los `onSchedule(` del
    // servidor sigue verde sin tocarlo.
    //
    // Va DESPUÉS de cobrar y avisar, y en su propio `try`: una invitación sin
    // caducar es una dirección que sobra un día más; un fallo aquí que tumbara
    // el cobro dejaría a todo el mundo sin cobrar. El orden dice cuál de las dos
    // cosas duele más.
    let invitacionesCaducadas = 0;
    try {
      invitacionesCaducadas = await caducarLasInvitaciones(db, new Date());
    } catch (fallo) {
      // Sin identificadores ni direcciones en el registro (principio V).
      logger.error('el barrido de invitaciones falló', { fallo: String(fallo) });
    }

    // Solo cuentas: ni un identificador, ni una dirección (FR-032).
    logger.info('renovación diaria', { ...cuenta, invitacionesCaducadas });
  },
);

// ---------------------------------------------------------------------------
// Emitting the link, and the handoff to Wompi's own form (feature 020, wiring)
// ---------------------------------------------------------------------------

/**
 * **Nothing created a payment request, so nobody could ever pay.**
 *
 * `iniciarElPago` reads `solicitudesDePago`; until now only the tests ever
 * wrote one. Feature 004 built both halves for consent — `emitirSolicitud`
 * sends and `canjear` redeems — and this feature built only the redeeming half.
 * That is the project's recurring defect in its other shape: not a fact with
 * two homes, but something built that reaches only one of its two ends.
 *
 * The same shape as `emitirSolicitud`, deliberately: the guardian has no
 * account, the token in the link is the credential, and only its digest is
 * stored, so whoever can read the collection still cannot forge a link.
 */
/**
 * Opens the payment of **an hour the caller already holds** (029, T017).
 *
 * ## Why this is its own call and not a second mode of `emitirSolicitudDePago`
 *
 * That one is **closed to the coach**, with its reason written: a swimmer
 * sending her family a bill is not a path that needs to exist. **That reason
 * does not reach an appointment.** Here she asks nobody for money — she is
 * paying for an hour she already has set aside, and **the hold IS the
 * authorisation**.
 *
 * The two gates ask different questions — «are you the coach?» against «do you
 * hold this hour, and is the hold still alive?» — and **one function whose
 * permission check depends on its payload is how 028's origin-versus-caller
 * defect was born**. So `soloElEntrenador` is the **mould** of a caller gate
 * here, never the gate itself.
 *
 * ## What it refuses, and why before rather than after
 *
 * An hour already reserved is refused **before any payment form opens**, which
 * is what keeps FR-014b's promise that the second payer **is not charged** by
 * construction instead of by apology.
 *
 * **It accepts no amount in any form** (FR-003): the quote is the hour's own,
 * read by `iniciarElPago` from the request and never from input. And the hour
 * cannot come from the client either — `solicitudesDePago` is
 * `allow create: if false`, because whoever could write there would issue
 * themselves a payment link.
 */
/**
 * Uses an **already approved** payment on another hour (029, T056, FR-015b).
 *
 * **Charges nothing further, and that is the whole point.** The approved
 * transaction is what pays for the new hour; demanding a second payment while
 * her money is still in the air would be charging her twice for one session.
 *
 * The server checks the refund request **is hers and unsettled** — the app does
 * not trust a reference that came from a client, because one that did could
 * name another family's payment.
 */
/**
 * The body of `usarElPagoEnOtraHora`, **outside the `onCall` so a test can
 * call it** (029, control 11).
 *
 * Control 11 did not fire the first time because the FR-015b test
 * **reimplemented this transaction** instead of calling it: it asserted
 * against its own copy and would have stayed green with the production code
 * broken. That is 020's lesson — a control built and not wired — and 028's
 * gate inside an `onCall` that no test reached, both at once.
 */
export async function usarElPagoAprobadoEnOtraHora(
  db: FirebaseFirestore.Firestore,
  datos: { nadadorId: string; referencia: string; horaId: string },
): Promise<{ seUso: boolean }> {
  const { nadadorId, referencia, horaId } = datos;
  const peticionRef = db
    .collection(COL_PETICIONES_DE_DEVOLUCION)
    .doc(referencia);

  return await db.runTransaction(async (t) => {
    const laPeticion = await t.get(peticionRef);
    if (!laPeticion.exists) {
      throw new HttpsError('not-found', 'Ese pago no está esperando hora.');
    }
    const datos = laPeticion.data()!;

    // **Suya y sin resolver**, las dos cosas.
    if (datos['nadadorId'] !== nadadorId) {
      throw new HttpsError('permission-denied', 'Ese pago no es tuyo.');
    }
    if (datos['resueltaEn'] !== null || datos['eligioSalida'] !== null) {
      throw new HttpsError('failed-precondition', 'Ese pago ya se resolvió.');
    }

    const hora = await t.get(db.collection(COL_HORAS_ABIERTAS).doc(horaId));
    if (!hora.exists) {
      throw new HttpsError('not-found', 'Esa hora ya no está.');
    }
    const datosHora = hora.data()!;
    if ('reservadaPor' in datosHora) {
      throw new HttpsError(
        'failed-precondition',
        'Este espacio ya fue tomado por otra persona, escoge otro horario',
      );
    }

    // **La cita nueva CITA la transacción que ya se aprobó**, en vez de pedir
    // un segundo pago. Es lo que hace cierta la promesa de la FR-015b.
    t.set(
      db.collection(COL_CITAS_PRESENCIALES).doc(`${nadadorId}-${horaId}`),
      {
        horaId,
        nadadorId,
        centavosPagados: datosHora['centavosCotizados'] as number,
        lugar: datosHora['lugar'] as string,
        yaSeTraslado: false,
        pagadaEn: FieldValue.serverTimestamp(),
        referencia,
      },
    );
    t.update(hora.ref, {
      reservadaPor: nadadorId,
      reservadaEn: FieldValue.serverTimestamp(),
    });
    // La salida queda anotada, y con ella la petición deja de deberse: no hay
    // nada que devolver si el dinero acabó comprando una sesión.
    t.update(peticionRef, {
      eligioSalida: 'otroHorario',
      resueltaEn: FieldValue.serverTimestamp(),
    });

    return { seUso: true };
  });
}

export const usarElPagoEnOtraHora = onCall(async (peticion) => {
  const quien = peticion.auth?.uid;
  if (!quien) throw new HttpsError('unauthenticated', 'Hay que entrar.');

  const { nadadorId, referencia, horaId } = (peticion.data ?? {}) as {
    nadadorId?: string;
    referencia?: string;
    horaId?: string;
  };
  if (!nadadorId || !referencia || !horaId) {
    throw new HttpsError('invalid-argument', 'Faltan datos.');
  }

  return await usarElPagoAprobadoEnOtraHora(getFirestore(), {
    nadadorId,
    referencia,
    horaId,
  });
});

/**
 * Records that she asked for her money back (029, FR-015c).
 *
 * **It moves no money and it asks for no destination.** The refund goes through
 * the gateway to the same method that paid, which the transaction already
 * names, and **he makes it by hand in the console** (D2, D5). The app never
 * asks a family where to send money and never holds a destination (FR-015e,
 * FR-017a).
 */
export const pedirLaDevolucion = onCall(async (peticion) => {
  const quien = peticion.auth?.uid;
  if (!quien) throw new HttpsError('unauthenticated', 'Hay que entrar.');

  const { nadadorId, referencia } = (peticion.data ?? {}) as {
    nadadorId?: string;
    referencia?: string;
  };
  if (!nadadorId || !referencia) {
    throw new HttpsError('invalid-argument', 'Faltan datos.');
  }

  const db = getFirestore();
  const ref = db.collection(COL_PETICIONES_DE_DEVOLUCION).doc(referencia);
  const laPeticion = await ref.get();
  if (!laPeticion.exists) {
    throw new HttpsError('not-found', 'Ese pago no está esperando hora.');
  }
  if (laPeticion.data()!['nadadorId'] !== nadadorId) {
    throw new HttpsError('permission-denied', 'Ese pago no es tuyo.');
  }

  // **`resueltaEn` NO se toca.** Ausente es lo que la mantiene delante de él
  // hasta que la cierre; ponerla aquí sería dar por devuelto un dinero que
  // nadie ha devuelto todavía.
  await ref.update({ eligioSalida: 'devolucion' });
});

/**
 * Closes a refund he has already made by hand (029, FR-015c).
 *
 * **Only the coach**, and this is accounting rather than a payment operation:
 * the money moved in the gateway's console, outside the app. Until he calls
 * this, the request **stays in front of him** (SC-005b).
 */
export const marcarDevolucionResuelta = onCall(async (peticion) => {
  if (!esEntrenador(peticion)) {
    throw new HttpsError(
      'permission-denied',
      'Solo el entrenador cierra una devolución.',
    );
  }

  const { peticionId } = (peticion.data ?? {}) as { peticionId?: string };
  if (!peticionId) {
    throw new HttpsError('invalid-argument', 'Falta la petición.');
  }

  await getFirestore()
    .collection(COL_PETICIONES_DE_DEVOLUCION)
    .doc(peticionId)
    .update({ resueltaEn: FieldValue.serverTimestamp() });
});

/**
 * Whether this caller may open a payment for this hour (029, T016-T019).
 *
 * **Deliberately NOT inside the `onCall`.** 028 measured a gate that lived
 * inside one and that **no test could reach**, so it passed green while doing
 * nothing. A gate worth having is a gate a test can ask directly.
 *
 * It is **Table 2 of `data-model.md`**: does the caller hold this hour x is the
 * hold still alive. Only the top-left cell opens a form, and the two
 * «doesn't-hold-it» cells are what stop a family paying for an hour she never
 * held.
 */
export function puedePagarEstaHora(
  datosHora: Record<string, unknown>,
  quien: string,
  ahora: Date,
):
  | { readonly puede: true }
  | { readonly puede: false; readonly codigo: string; readonly porque: string } {
  // **Refused before the form, not after the charge** (FR-014b).
  if ('reservadaPor' in datosHora) {
    return {
      puede: false,
      codigo: 'failed-precondition',
      porque: 'Este espacio ya fue tomado por otra persona, escoge otro horario',
    };
  }

  // **The hold is the authorisation, so it is the gate.**
  if (datosHora['sostenidaPor'] !== quien) {
    return {
      puede: false,
      codigo: 'permission-denied',
      porque: 'Esa hora no la tienes apartada.',
    };
  }

  // **Nothing trusts `sostenidaHasta` to be present** (I21). The hold is not
  // swept: it expires on being read, so an absent field is a hold that is over,
  // not one that lasts forever.
  const hasta = datosHora['sostenidaHasta'] as
    | { toDate?: () => Date }
    | undefined;
  const vence = hasta?.toDate ? hasta.toDate() : null;
  if (vence === null || vence.getTime() <= ahora.getTime()) {
    return {
      puede: false,
      codigo: 'deadline-exceeded',
      porque: 'Se te venció el tiempo para pagar esa hora.',
    };
  }

  return { puede: true };
}


export const emitirSolicitudDePagoDeUnaCita = onCall(async (peticion) => {
  const quien = peticion.auth?.uid;
  if (!quien) {
    throw new HttpsError('unauthenticated', 'Hay que entrar.');
  }

  const { nadadorId, horaId } = (peticion.data ?? {}) as {
    nadadorId?: string;
    horaId?: string;
  };
  if (!nadadorId || !horaId) {
    throw new HttpsError('invalid-argument', 'Faltan el nadador o la hora.');
  }

  const db = getFirestore();
  const hora = await db.collection(COL_HORAS_ABIERTAS).doc(horaId).get();
  if (!hora.exists) {
    throw new HttpsError('not-found', 'Esa hora ya no está.');
  }
  const datosHora = hora.data()!;

  const puerta = puedePagarEstaHora(datosHora, quien, new Date());
  if (!puerta.puede) {
    throw new HttpsError(
      puerta.codigo as 'failed-precondition' | 'permission-denied' | 'deadline-exceeded',
      puerta.porque,
    );
  }

  const token = randomBytes(32).toString('base64url');
  const venceLaSolicitud = new Date();
  venceLaSolicitud.setDate(venceLaSolicitud.getDate() + DIAS_DE_VIGENCIA);

  await db.collection(COL_SOLICITUDES_DE_PAGO).add({
    nadadorId,
    // **Quien la pide es quien la paga**, y aquí no hay enlace a nadie: ella
    // está dentro de la app. El canal se queda vacío a propósito.
    canal: '',
    // La hora va escrita por el SERVIDOR, que es el punto entero de esta
    // llamada: `iniciarElPago` la lee de aquí y nunca de la entrada.
    horaPedida: horaId,
    // Never the plaintext token (guarantee C4, feature 004).
    resumenDelToken: resumirToken(token),
    emitidaEn: FieldValue.serverTimestamp(),
    venceEn: venceLaSolicitud,
    usadaEn: null,
  });

  return { token };
});

export const emitirSolicitudDePago = onCall(
  { secrets: [CLAVE_DE_RESEND] },
  async (peticion) => {
    // **Asking a family for money is narrower than asking for consent.**
    //
    // `emitirSolicitud` lets a swimmer send her own guardian a consent request,
    // because this is not a closed roster and requiring a coach would mean no
    // consent exists at all. Money is different: a swimmer sending her family a
    // bill is not a path that needs to exist, and leaving it open would let
    // anyone with an account send a stranger's family a request to pay.
    if (!esEntrenador(peticion)) {
      throw new HttpsError(
        'permission-denied',
        'Solo el entrenador pide un pago.',
      );
    }

    const { nadadorId, canal } = (peticion.data ?? {}) as {
      nadadorId?: string;
      canal?: string;
    };
    if (!nadadorId || !canal) {
      throw new HttpsError(
        'invalid-argument',
        'Faltan el nadador o el canal.',
      );
    }

    const token = randomBytes(32).toString('base64url');
    const vence = new Date();
    vence.setDate(vence.getDate() + DIAS_DE_VIGENCIA);

    const documento = await getFirestore()
      .collection(COL_SOLICITUDES_DE_PAGO)
      .add({
        nadadorId,
        canal,
        // Never the plaintext token (guarantee C4, feature 004).
        resumenDelToken: resumirToken(token),
        emitidaEn: FieldValue.serverTimestamp(),
        venceEn: vence,
        usadaEn: null,
      });

    // **The tier is not chosen here.** The link leads to the tiers screen and
    // the guardian picks there, with every price shown whole before any payment
    // detail is asked (FR-003). A link that arrived with a tier already fixed
    // would be the coach choosing what a family buys.
    await elEnviador().enviar(
      canal,
      'Suscripción para el entrenamiento de su hijo o hija',
      `Para continuar con la planificación de su hijo o hija hace falta una ` +
        `suscripción.\n\n` +
        `Abra este enlace para ver los niveles, con su precio completo, y ` +
        `elegir si quiere alguno:\n\n` +
        `${BASE_DE_LA_APP.value()}/suscripcion?t=${token}\n\n` +
        `El enlace sirve una sola vez y vence en ${DIAS_DE_VIGENCIA} días. ` +
        `No hace falta que cree ninguna cuenta.\n\n` +
        `Si decide que no, no haga nada: no se cobra nada y lo que su hijo o ` +
        `hija ya anotó sigue siendo suyo.`,
    );

    return { solicitudId: documento.id };
  },
);

/**
 * Wompi's integrity signature, read from their current documentation.
 *
 * SHA-256, **hex**, over `<reference><amount><currency><secret>` with no
 * separators, and the expiry concatenated between the currency and the secret
 * when one is used. The order matters and the documentation says so.
 *
 * Built on the server and never in a page, which their documentation also
 * insists on: a page that could build this signature would be a page that holds
 * the integrity secret.
 */
export function firmaDeIntegridad(datos: {
  referencia: string;
  centavos: number;
  moneda: string;
  vence?: string;
  secreto: string;
}): string {
  const cadena =
    `${datos.referencia}${datos.centavos}${datos.moneda}` +
    `${datos.vence ?? ''}${datos.secreto}`;
  return createHash('sha256').update(cadena).digest('hex');
}

/** Their hosted form. The card is entered there and never reaches this app. */
export const CHECKOUT_DE_WOMPI = 'https://checkout.wompi.co/p/';

/**
 * Cancelling, reachable from the app (feature 020, wiring).
 *
 * **FR-023 was unreachable until this existed.** `cancelarLaSuscripcion` was
 * written and tested and no callable wrapped it, so "cancelling in no more taps
 * than subscribing" could not be done at all — the screen's button had nobody
 * on the other side. The same shape of defect as the payment link: built, and
 * reaching only one of its two ends.
 *
 * **Only her own, and the id comes from the token.** Taking a `nadadorId` from
 * the request would let anyone cancel anyone's subscription, which is a
 * one-line way to turn a paid tier off for someone else. The coach cannot
 * cancel on her behalf either: cancelling is the paying side's act, and a coach
 * who could do it could end a subscription a family is still paying for.
 */
export const cancelarSuscripcion = onCall(async (peticion) => {
  const quien = peticion.auth?.uid;
  if (!quien) {
    throw new HttpsError('unauthenticated', 'Hay que haber entrado.');
  }

  // The account-to-profile link, the same one `soyEseNadador` uses in the
  // rules. Without it there is no way to go from a session to a swimmer.
  const db = getFirestore();
  const cuenta = await db.collection('usuarios').doc(quien).get();
  const nadadorId = cuenta.data()?.['nadadorId'] as string | undefined;
  if (!nadadorId) {
    throw new HttpsError('failed-precondition', 'Esa cuenta no es de una nadadora.');
  }

  await cancelarLaSuscripcion(db, nadadorId, new Date());
  return { cancelada: true };
});

// ---------------------------------------------------------------------------
// Saving the card, which is what makes renewal possible (feature 020)
// ---------------------------------------------------------------------------

/**
 * The two contracts the payer has to accept before a card can be stored.
 *
 * **Public, because the payer has no account**, and gated by the same
 * single-use token as the payment itself. It returns the two tokens and the two
 * links so the page can show what is being accepted rather than asking someone
 * to tick a box about a document they cannot read.
 */
export const contratosDeTarjeta = onCall(
  { secrets: [LLAVE_PUBLICA_WOMPI] },
  async (peticion) => {
    const db = getFirestore();
    const { token } = (peticion.data ?? {}) as { token?: string };
    if (!token) {
      throw new HttpsError('permission-denied', 'Falta el enlace.');
    }
    const encontradas = await db
      .collection(COL_SOLICITUDES_DE_PAGO)
      .where('resumenDelToken', '==', resumirToken(token))
      .limit(1)
      .get();
    if (encontradas.empty) {
      throw new HttpsError('permission-denied', 'Ese enlace no vale.');
    }

    const contratos = await laPasarela().contratosParaGuardarTarjeta();
    return {
      ...contratos,
      // **La pública viaja y las otras tres no.** Su widget la necesita para
      // tokenizar la tarjeta de su lado, y es publicable justamente porque no
      // puede cobrar. Un cerrojo afirma que ninguna de las otras sale de aquí.
      llavePublica: LLAVE_PUBLICA_WOMPI.value(),
    };
  },
);

/**
 * Turns a card token into a stored payment source, and writes it where the
 * grant will find it.
 *
 * **This is the piece renewal was missing.** Wompi has no native recurring
 * billing and documents no card-on-file option on the Web Checkout, so without
 * this the renewal job finds no payment source and lapses the subscription.
 *
 * **It never sees a card.** What arrives is a token Wompi's own widget produced
 * from the card; the number, the CVC and the expiry never reach this project
 * (FR-011). The private key that turns that token into a payment source stays
 * here (FR-010).
 *
 * It is written on the **payment request** and not on the subscription, because
 * the card is saved before paying: there is no subscription yet. The grant
 * copies it across, and a renewal keeps it.
 */
export const guardarLaTarjeta = onCall(
  { secrets: [LLAVE_PRIVADA_WOMPI, LLAVE_PUBLICA_WOMPI] },
  async (peticion) => {
    const db = getFirestore();
    const { token, tokenDeTarjeta, tipo, aceptacion, autorizacionDeDatos } =
      (peticion.data ?? {}) as {
        token?: string;
        tokenDeTarjeta?: string;
        tipo?: string;
        aceptacion?: string;
        autorizacionDeDatos?: string;
      };

    if (!token || !tokenDeTarjeta) {
      throw new HttpsError('invalid-argument', 'Falta el enlace o la tarjeta.');
    }

    // **Las dos, y ninguna por omisión.** Wompi pide las dos y su página pide
    // marcarlas; aceptar una sola guardaría un medio de pago sin el permiso de
    // datos, que es justo el que la Ley 1581 protege aquí.
    if (!aceptacion || !autorizacionDeDatos) {
      throw new HttpsError(
        'failed-precondition',
        'Hay que aceptar los dos documentos para guardar la tarjeta.',
      );
    }

    const encontradas = await db
      .collection(COL_SOLICITUDES_DE_PAGO)
      .where('resumenDelToken', '==', resumirToken(token))
      .limit(1)
      .get();
    if (encontradas.empty) {
      throw new HttpsError('permission-denied', 'Ese enlace no vale.');
    }
    const solicitud = encontradas.docs[0]!;
    if (solicitud.data()['usadaEn']) {
      throw new HttpsError('permission-denied', 'Ese enlace ya se usó.');
    }

    // **No se resuelve al más parecido** (regla de la feature 004 con los
    // alcances): un tipo que esta versión no conoce se rechaza en vez de
    // tratarse como tarjeta.
    const tipoPedido = (tipo ?? 'CARD') as TipoDeFuente;
    if (!TIPOS_DE_FUENTE.includes(tipoPedido)) {
      throw new HttpsError('invalid-argument', `«${tipo}» no es un tipo.`);
    }

    const correo = (solicitud.data()['canal'] as string | undefined) ?? '';

    let guardada: { fuenteDePago: string; estado: string };
    try {
      guardada = await laPasarela().crearFuenteDePago({
        tokenDeTarjeta,
        tipo: tipoPedido,
        correo,
        aceptacion,
        autorizacionDeDatos,
      });
    } catch (e) {
      if (e instanceof NegativaDePago) {
        throw new HttpsError('internal', e.message);
      }
      throw e;
    }

    await solicitud.ref.update({
      fuenteDePago: guardada.fuenteDePago,
      // **El tipo viaja con la fuente.** La renovación cobra distinto a una
      // tarjeta que a Nequi, y sin esto tendría que adivinarlo.
      tipoDeFuente: tipoPedido,
      // Qué se aceptó y cuándo, por el mismo motivo que la feature 004 guarda
      // la constancia del consentimiento: alguien va a preguntar cómo llegó
      // este permiso, y la respuesta tiene que estar escrita.
      aceptoLosContratosEn: FieldValue.serverTimestamp(),
    });

    // **El identificador de la fuente NO vuelve al cliente.** No puede cobrar
    // por sí solo, pero tampoco hace falta ahí, y lo que no viaja no se filtra.
    return { guardada: true };
  },
);

/** La pasarela, con las dos llaves que cada paso necesita. */
function laPasarela(): PasarelaDePago {
  const base = BASE_DE_WOMPI.value();
  const privada = LLAVE_PRIVADA_WOMPI.value();
  if (!elEntornoCuadra(base, privada)) {
    // **Se para en vez de intentarlo.** Cobrar contra el entorno equivocado es
    // el único error de esta feature que puede mover dinero de verdad por
    // accidente.
    throw new HttpsError(
      'failed-precondition',
      'Las llaves de Wompi y el entorno no coinciden. Revisa WOMPI_BASE.',
    );
  }
  return new Wompi(
    base,
    privada,
    LLAVE_PUBLICA_WOMPI.value(),
    SECRETO_DE_INTEGRIDAD_WOMPI.value(),
  );
}
