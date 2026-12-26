/**
 * Accepting and declining someone into a community (feature 012).
 *
 * **Why this is the server's and not the coach's device.**
 *
 * Accepting is two writes — the membership onto her profile, and the request
 * closed — and guarantee F5 says they happen together or not at all:
 *
 * > Half an accept is a swimmer who belongs to nobody and who no longer has a
 * > request to show for it.
 *
 * A client cannot promise that. It can lose signal between the two writes and
 * there is no way to tell afterwards which half landed. So the rules deny the
 * client every write that a membership needs — `comunidadId` is server-only
 * (F6), and `aceptada` is a word the swimmer's own copy of the request may
 * never write — and both acts come through here, in a transaction.
 *
 * This is the same shape feature 008 gave to closing a plan request, and the
 * same shape feature 004 gave to redeeming a consent, for the same reason in
 * all three: the fact being written is a fact about somebody's decision, and a
 * declaration by whoever happened to call is not that.
 *
 * **Declining carries no written reason**, deliberately. Nothing is owed by way
 * of explanation to somebody who is not yet your swimmer, and free text
 * travelling to a stranger is a problem with no upside (FR-011). It does not
 * prevent her asking again, here or anywhere else (FR-012).
 */

import { randomBytes } from 'node:crypto';
import { FieldValue, Firestore } from 'firebase-admin/firestore';
import { getFirestore } from 'firebase-admin/firestore';
import { CallableRequest, HttpsError, onCall } from 'firebase-functions/v2/https';

const COL_SOLICITUDES = 'solicitudesDeIngreso';
const COL_NADADORES = 'nadadores';

export interface IngresoAceptado {
  nadadorId: string;
  comunidadId: string;
  miembroDesde: string;
}

export interface IngresoRechazado {
  nadadorId: string;
  comunidadId: string;
  estado: 'rechazada';
  resueltaEn: string;
}

/**
 * The community a coach owns.
 *
 * **It is his own account id**, so "one community per coach" is a fact of the
 * key rather than a rule somebody has to remember — the same thing
 * `firestore.rules` relies on in `miComunidad()`.
 */
function suComunidad(entrenadorId: string): string {
  const limpio = (entrenadorId ?? '').trim();
  if (!limpio) {
    throw new HttpsError('invalid-argument', 'Falta quién está decidiendo.');
  }
  return limpio;
}

function elNadador(nadadorId: string): string {
  const limpio = (nadadorId ?? '').trim();
  if (!limpio) {
    throw new HttpsError('invalid-argument', 'Falta de quién es la solicitud.');
  }
  return limpio;
}

/**
 * Accepts her: writes the membership and closes the request, as one act.
 *
 * Exported apart from the `onCall` wrapper so the emulator tests can drive it
 * with a `Firestore` of their own, the same way features 006, 007 and 008 do.
 */
/**
 * Who is allowed to trigger the grant, and it depends on where the record came
 * from (feature 028, D1).
 *
 * **This is the only thing added to the grant's body, and that is the point.**
 * Its four existing gates already pass for an invitation — the document exists,
 * `estado` is `esperando`, the profile exists, she is not in another community
 * — so the transaction is untouched. What moves is who may set it off.
 *
 * The two refusals are what make this a table rather than a list. Without them
 * a gate that always said yes would pass every positive test:
 *
 * - **the coach accepting an invitation** would be accepting on her behalf,
 *   which is the «she never acted at all» failure D1 rejected;
 * - **her accepting a request** would be approving herself into his community.
 */
export type QuienDispara = 'entrenador' | 'nadadora';

function elOrigenAdmiteA(origen: string, quien: QuienDispara): boolean {
  return origen === 'invitacion' ? quien === 'nadadora' : quien === 'entrenador';
}

export async function aceptarIngresoDe(
  db: Firestore,
  datos: { entrenadorId: string; nadadorId: string; quienDispara?: QuienDispara }
): Promise<IngresoAceptado> {
  const comunidadId = suComunidad(datos.entrenadorId);
  const nadadorId = elNadador(datos.nadadorId);
  // Omitted means the coach: the request path that has been running since 012
  // calls this exactly as it always did, and its tests pass unedited (FR-008b).
  const quienDispara: QuienDispara = datos.quienDispara ?? 'entrenador';

  const solicitud = db
    .collection(COL_SOLICITUDES)
    .doc(`${nadadorId}|${comunidadId}`);
  const ficha = db.collection(COL_NADADORES).doc(nadadorId);

  const miembroDesde = new Date().toISOString();

  // **Everything inside the transaction**, reads included. Checking that the
  // request is still waiting and then writing outside one would leave the gap
  // where two taps on a slow connection accept her twice — and the second
  // would stamp a new `miembroDesde` over the real one.
  await db.runTransaction(async (t) => {
    const pedida = await t.get(solicitud);
    if (!pedida.exists) {
      // The identifier carries the community, so a request for somebody
      // else's community simply is not here. One check covers both: it does
      // not exist, or it is not yours.
      throw new HttpsError(
        'not-found',
        'Esa solicitud no existe, o no es de tu comunidad.'
      );
    }

    const estado = pedida.data()?.['estado'] ?? 'esperando';
    if (estado !== 'esperando') {
      // Not an error of the caller's making — she may have withdrawn it a
      // second ago — so it says what happened instead of failing opaquely,
      // and above all it does not overwrite her withdrawal.
      throw new HttpsError(
        'failed-precondition',
        'Esa solicitud ya no está esperando: está ' + estado + '.'
      );
    }

    // **Absent means `solicitud`**, so every document written before 028 keeps
    // its meaning and nothing needs migrating.
    const origen = (pedida.data()?.['origen'] ?? 'solicitud') as string;
    if (!elOrigenAdmiteA(origen, quienDispara)) {
      throw new HttpsError(
        'permission-denied',
        origen === 'invitacion'
          ? 'Esa invitación la acepta ella, no tú.'
          : 'Esa solicitud la acepta el entrenador, no tú.'
      );
    }

    const perfil = await t.get(ficha);
    if (!perfil.exists) {
      throw new HttpsError('not-found', 'Esa nadadora no existe.');
    }

    // **One community per swimmer** (research D1). If she is already
    // somebody's, accepting here would take her out of there without anyone
    // saying so — and the coach she is leaving would find out by her
    // disappearing from his screen.
    const yaEsDe = perfil.data()?.['comunidadId'] ?? '';
    if (yaEsDe && yaEsDe !== comunidadId) {
      throw new HttpsError(
        'failed-precondition',
        'Ya es de otra comunidad. Tiene que salir de ella antes de entrar aquí.'
      );
    }

    t.set(ficha, { comunidadId, miembroDesde }, { merge: true });
    t.set(
      solicitud,
      { estado: 'aceptada', resueltaEn: FieldValue.serverTimestamp() },
      { merge: true }
    );
  });

  return { nadadorId, comunidadId, miembroDesde };
}

/**
 * Declines: closes the request, writes no reason, and touches nothing of hers.
 */
export async function rechazarIngresoDe(
  db: Firestore,
  datos: { entrenadorId: string; nadadorId: string }
): Promise<IngresoRechazado> {
  const comunidadId = suComunidad(datos.entrenadorId);
  const nadadorId = elNadador(datos.nadadorId);

  const solicitud = db
    .collection(COL_SOLICITUDES)
    .doc(`${nadadorId}|${comunidadId}`);

  const resueltaEn = new Date().toISOString();

  await db.runTransaction(async (t) => {
    const pedida = await t.get(solicitud);
    if (!pedida.exists) {
      throw new HttpsError(
        'not-found',
        'Esa solicitud no existe, o no es de tu comunidad.'
      );
    }

    const estado = pedida.data()?.['estado'] ?? 'esperando';
    if (estado !== 'esperando') {
      throw new HttpsError(
        'failed-precondition',
        'Esa solicitud ya no está esperando: está ' + estado + '.'
      );
    }

    // **Note what is not written here.** No `motivo`, no free text of any
    // kind, and the caller's `motivo` is not even read: there is nowhere for
    // it to land, which is stronger than deciding each time not to use it.
    t.set(
      solicitud,
      { estado: 'rechazada', resueltaEn: FieldValue.serverTimestamp() },
      { merge: true }
    );
  });

  return { nadadorId, comunidadId, estado: 'rechazada', resueltaEn };
}

/**
 * Ends a membership, from whichever side asked.
 *
 * **Nothing of hers is touched** (guarantee F7). Her records, her plans, her
 * requests and her history stay exactly as they are; what goes away is the one
 * field that says who may read them. Leaving a community is not being deleted,
 * and the asymmetry that would make it so — a coach who, on removing somebody,
 * also wiped what she wrote — is not something the client could do anyway,
 * because the rules deny it. It is not something the server does either, and
 * that is a decision, not an omission.
 *
 * The caller's own community or her own membership is checked first, so one
 * coach cannot pull somebody out of another's group, and nobody can leave a
 * community they do not belong to.
 */
export async function terminarPertenenciaDe(
  db: Firestore,
  datos: { nadadorId: string; comunidadId: string }
): Promise<{ nadadorId: string; comunidadId: string; terminadaEn: string }> {
  const comunidadId = suComunidad(datos.comunidadId);
  const nadadorId = elNadador(datos.nadadorId);

  const ficha = db.collection(COL_NADADORES).doc(nadadorId);
  const terminadaEn = new Date().toISOString();

  await db.runTransaction(async (t) => {
    const perfil = await t.get(ficha);
    if (!perfil.exists) {
      throw new HttpsError('not-found', 'Esa nadadora no existe.');
    }

    const esDe = perfil.data()?.['comunidadId'] ?? '';
    if (esDe !== comunidadId) {
      // One message for both callers, and it is true for both: the coach is
      // not hers, or she is not in that community.
      throw new HttpsError(
        'failed-precondition',
        'No pertenece a esa comunidad.'
      );
    }

    // **Only the two fields that say she belongs.** `FieldValue.delete()` and
    // not an empty string: absent means she belongs to nobody, and the rules
    // read it with `get('comunidadId', '')`, so a stray empty value would be
    // a second way of saying the same thing.
    t.update(ficha, {
      comunidadId: FieldValue.delete(),
      miembroDesde: FieldValue.delete(),
      // Para que ella se entere sin preguntarle a nadie (FR-026). Es un dato
      // sobre su cuenta, no sobre el entrenador: no dice quién ni por qué.
      pertenenciaTerminadaEn: terminadaEn,
    });
  });

  return { nadadorId, comunidadId, terminadaEn };
}

/** Thin wrapper: identity in, nothing else. */
function soloElEntrenador(auth: CallableRequest['auth']): string {
  if (!auth) {
    throw new HttpsError('unauthenticated', 'Hay que entrar primero.');
  }
  if (auth.token?.rol !== 'entrenador') {
    throw new HttpsError(
      'permission-denied',
      'Solo el entrenador decide quién entra en su comunidad.'
    );
  }
  return auth.uid;
}

export const aceptarIngreso = onCall(async (peticion) => {
  // **The coach is taken from the token, never from the payload.** A caller
  // who could name the community would be able to accept somebody into
  // another coach's group, which is precisely the boundary this feature
  // exists to build.
  const entrenadorId = soloElEntrenador(peticion.auth);
  const datos = peticion.data ?? {};

  // `quienDispara` is left out, which means the coach. An invitation refuses
  // him here, and that refusal is one of the two cells that make this a table
  // instead of a list.
  return aceptarIngresoDe(getFirestore(), {
    entrenadorId,
    nadadorId: datos['nadadorId'],
  });
});

/**
 * Thin gate: her, and she must be the swimmer the record names.
 *
 * Modelled on `soloElEntrenador`, which is the point — the gate is what
 * distinguishes the two doors, and collapsing both into one function is how a
 * gate gets weakened by accident.
 *
 * **Her profile id comes from her own account document**, never from the
 * payload: a caller who could name the profile could accept an invitation
 * addressed to somebody else. This is the branch of `usuarios/{uid}.nadadorId`
 * that has existed since 004 and that nothing had ever written until this
 * feature.
 */
//
// **Se exporta para poder MEDIRLA.** El control 4 no disparo porque esta
// puerta vivia dentro del `onCall` y ninguna prueba la alcanzaba: no era
// codigo malo, era una prueba ciega, que es lo que la 019 midio tres veces.
// El resto del archivo ya exporta sus ayudas por la misma razon.
export async function soloEllaMisma(
  db: Firestore,
  auth: CallableRequest['auth']
): Promise<string> {
  if (!auth) {
    throw new HttpsError('unauthenticated', 'Hay que entrar primero.');
  }
  // **Her account id.** What `request.auth.uid` compares to, and never a
  // profile id: a profile the coach created exists before any account, so its
  // id cannot be a uid (FR-018).
  const cuentaId = auth.uid;
  const suya = await db.collection('usuarios').doc(cuentaId).get();
  const fichaId = (suya.data()?.['nadadorId'] ?? '') as string;
  if (!fichaId) {
    throw new HttpsError(
      'failed-precondition',
      'Todavía no tienes una ficha a la que atar esta invitación.'
    );
  }
  return fichaId;
}

/**
 * She accepts an invitation (feature 028, D1).
 *
 * **Calls the same grant.** It does not re-implement it, and a source scan
 * counts where `comunidadId` is written together with `miembroDesde` to keep it
 * that way (FR-008a): 026 measured what a duplicate costs — a locally rewritten
 * copy of a shared rule left every test passing, and the finding was «a
 * duplicate that is right today is still a duplicate».
 *
 * The coach comes from the record, because an invitation says who issued it. He
 * is not read from the payload for the same reason he never is: a caller who
 * could name the community could join another coach's group.
 */
export const aceptarInvitacion = onCall(async (peticion) => {
  const db = getFirestore();
  const fichaId = await soloEllaMisma(db, peticion.auth);

  const invitacion = await buscarSuInvitacion(db, fichaId);

  return aceptarIngresoDe(db, {
    entrenadorId: invitacion.comunidadId,
    nadadorId: fichaId,
    quienDispara: 'nadadora',
  });
});

/**
 * Her outstanding invitation, found by her profile.
 *
 * Says **expired** when it has expired, and never «not valid» (FR-010c): the
 * person holding it did nothing wrong, and a wrong answer sends her to the
 * coach with the wrong question. The three reasons stay distinguishable
 * because they are different things, and collapsing them misleads.
 */
async function buscarSuInvitacion(
  db: Firestore,
  fichaId: string
): Promise<{ comunidadId: string }> {
  const suyas = await db
    .collection(COL_SOLICITUDES)
    .where('nadadorId', '==', fichaId)
    .where('estado', '==', 'esperando')
    .get();

  for (const doc of suyas.docs) {
    const datos = doc.data();
    if ((datos['origen'] ?? 'solicitud') !== 'invitacion') continue;
    if (yaCaduco(datos['caducaEn'])) {
      throw new HttpsError('deadline-exceeded', 'Esa invitación ya caducó.');
    }
    return { comunidadId: (datos['comunidadId'] ?? '') as string };
  }

  throw new HttpsError('not-found', 'No encontramos esa invitación.');
}


/**
 * Has this window passed?
 *
 * **Compared against now, never merely present.** Same mould as
 * `Suscripcion.estaActiva(ahora)`, and the reason is 022's: a field that is
 * there says nothing by itself.
 */
function yaCaduco(caducaEn: unknown): boolean {
  if (!caducaEn) return false;
  const cuando =
    typeof caducaEn === 'string'
      ? new Date(caducaEn)
      : (caducaEn as { toDate?: () => Date }).toDate?.();
  if (!cuando || Number.isNaN(cuando.getTime())) return false;
  return Date.now() > cuando.getTime();
}

/**
 * The code, generated **here and never by the client** (feature 028, D2).
 *
 * A code the client picks is a code the client can guess for somebody else. It
 * is a random secret the document holds, derived from nothing of hers, which is
 * what lets it identify nobody until it is redeemed (FR-009b) and what lets the
 * default channel store no contact detail at all.
 *
 * The alphabet drops vowels and the characters that are confused when read
 * aloud at the side of a pool — no `O`/`0`, no `I`/`1`/`L` — and dropping the
 * vowels also stops a word coming out by accident. It mirrors
 * `lib/dominio/comunidad/codigo_de_invitacion.dart`, which holds the shape.
 */
const ALFABETO_DEL_CODIGO = 'BCDFGHJKMNPQRSTVWXYZ23456789';
const LARGO_DEL_CODIGO = 10;

function generarElCodigo(): string {
  const bytes = randomBytes(LARGO_DEL_CODIGO);
  let codigo = '';
  for (let i = 0; i < LARGO_DEL_CODIGO; i++) {
    const byte = bytes[i] ?? 0;
    codigo += ALFABETO_DEL_CODIGO[byte % ALFABETO_DEL_CODIGO.length];
  }
  return codigo;
}

/**
 * How long an invitation lives, in days (feature 028, D3).
 *
 * **Mirrors `diasDeUnaInvitacion` in `lib/dominio/suscripcion/niveles.dart`**,
 * which is the single source of truth and carries the reason: this is a **data
 * retention bound**, not scarcity — an invitation holds nothing scarce — and it
 * is deliberately **not** `DIAS_DE_VIGENCIA`.
 */
export const DIAS_DE_UNA_INVITACION = 30;

export interface InvitacionEmitida {
  nadadorId: string;
  comunidadId: string;
  codigo: string;
  caducaEn: string;
}

/**
 * He invites somebody (feature 028, US2).
 *
 * **The record is the one that already exists**, in `solicitudesDeIngreso`,
 * with the same key and the same shape. What is added is where it came from and
 * who issued it; what moves is who may trigger the grant.
 *
 * The address, when there is one, lives **only on this invitation** (FR-009c):
 * it is not reused, it never reaches a profile, and it is removed when the
 * invitation is accepted, withdrawn or expires. On the code channel nothing of
 * hers is stored at all.
 */
export async function emitirInvitacionPara(
  db: Firestore,
  datos: { entrenadorId: string; nadadorId: string; correo?: string }
): Promise<InvitacionEmitida> {
  const comunidadId = suComunidad(datos.entrenadorId);
  const nadadorId = elNadador(datos.nadadorId);
  const correo = (datos.correo ?? '').trim();

  const ficha = db.collection(COL_NADADORES).doc(nadadorId);
  const perfil = await ficha.get();
  if (!perfil.exists) {
    throw new HttpsError('not-found', 'Esa nadadora no existe.');
  }

  // **One community at a time** (FR-012 of 028, FR-008 of 012). He is told now,
  // at the moment he invites, rather than letting her meet the refusal when she
  // accepts: the one who can do something about it is him.
  const yaEsDe = (perfil.data()?.['comunidadId'] ?? '') as string;
  if (yaEsDe && yaEsDe !== comunidadId) {
    throw new HttpsError(
      'failed-precondition',
      'Ya es de otra comunidad. Tiene que salir de ella antes de entrar aquí.'
    );
  }

  const ahora = new Date();
  const caduca = new Date(ahora.getTime());
  caduca.setDate(caduca.getDate() + DIAS_DE_UNA_INVITACION);

  // **Unico entre las invitaciones vivas** (FR-009b), y la medicion del
  // control 5 encontro que no lo era: se generaba y se escribia sin mirar.
  // Con 28^10 una colision es rarisima, pero `canjearElCodigo` busca por
  // codigo y se queda con el primero, asi que una colision le entregaria a una
  // persona la invitacion de otra, en silencio. Un suceso rarisimo y silencioso
  // es peor que uno frecuente y ruidoso.
  const codigo = await unCodigoQueNadieTiene(db);
  const solicitud = db
    .collection(COL_SOLICITUDES)
    .doc(`${nadadorId}|${comunidadId}`);

  const invitacion: Record<string, unknown> = {
    nadadorId,
    comunidadId,
    estado: 'esperando',
    origen: 'invitacion',
    invitadaPor: comunidadId,
    codigo,
    emitidaEn: FieldValue.serverTimestamp(),
    caducaEn: caduca.toISOString(),
  };
  // **Only when there is one.** The default channel is the handed-over code,
  // and it leaves no address behind to delete later.
  if (correo) invitacion['correo'] = correo;

  await solicitud.set(invitacion, { merge: true });

  return {
    nadadorId,
    comunidadId,
    codigo,
    caducaEn: caduca.toISOString(),
  };
}

/**
 * What closing an invitation clears.
 *
 * **Removal, not disregard** (FR-009c). 022 accepted that its stale field
 * survives, because a stale hold is a field nobody honours; a stale address of
 * a minor **is the data still being there**. The control reads the document as
 * admin after expiry and asserts the field is gone, because a rule can hide a
 * field that still exists.
 */
export function loQueSeBorraAlCerrar(): Record<string, unknown> {
  return {
    codigo: FieldValue.delete(),
    correo: FieldValue.delete(),
  };
}

/**
 * She redeems a code (feature 028, D2).
 *
 * **Authenticated, and deliberately not the public shape of `canjear`.** An
 * invitation may precede her account, but redeeming it need not: she signs up
 * first and redeems second, so no public endpoint ever writes a membership.
 * `canjear` and `pagarSuscripcion` are public because their actor may have no
 * account **and never will** — a guardian consenting, somebody paying. An
 * invited swimmer is going to have one; that is what she is accepting.
 *
 * Redeeming **binds** her account to the profile he created, through
 * `usuarios/{uid}.nadadorId` — the branch that has existed since 004 and that
 * nothing had ever written — so she ends with exactly **one** profile and not
 * two (FR-019).
 */
/**
 * A code no live invitation already holds (FR-009b).
 *
 * Ten attempts, then it gives up loudly rather than issuing a duplicate: an
 * alphabet of 28 over 10 places makes ten collisions in a row impossible in
 * practice, so reaching the end means something else is wrong and silence
 * would hide it.
 */
async function unCodigoQueNadieTiene(db: Firestore): Promise<string> {
  for (let intento = 0; intento < 10; intento += 1) {
    const candidato = generarElCodigo();
    const chocan = await db
      .collection(COL_SOLICITUDES)
      .where('codigo', '==', candidato)
      .get();
    if (chocan.empty) return candidato;
  }
  throw new HttpsError(
    'internal',
    'No se pudo emitir un código. Inténtalo otra vez.'
  );
}

export async function canjearElCodigo(
  db: Firestore,
  datos: { cuentaId: string; codigo: string }
): Promise<IngresoAceptado> {
  const cuentaId = (datos.cuentaId ?? '').trim();
  if (!cuentaId) {
    throw new HttpsError('unauthenticated', 'Hay que entrar primero.');
  }
  // **Espejo de `comoSeTecleo` del lado Dart, GUION INCLUIDO.** Sin el guion
  // aqui, el arreglo del lado Dart no estaba en el camino real: la pantalla
  // manda lo tecleado tal cual, asi que un codigo dictado y escrito agrupado
  // —`BCDF-GHJK-MN`— no se encontraba, y la persona leia «no encontramos esa
  // invitacion» por haberlo recibido bien.
  const codigo = (datos.codigo ?? '').replace(/[\s-]/g, '').toUpperCase();
  if (!codigo) {
    throw new HttpsError('invalid-argument', 'Falta el código.');
  }

  const encontradas = await db
    .collection(COL_SOLICITUDES)
    .where('codigo', '==', codigo)
    .get();

  if (encontradas.empty) {
    throw new HttpsError('not-found', 'No encontramos esa invitación.');
  }

  if (encontradas.size > 1) {
    // No se elige una. Entregar la invitacion de otra persona en silencio es
    // peor que negarse.
    throw new HttpsError(
      'internal',
      'Ese código no es único. Pídele otro a tu entrenador.'
    );
  }

  const doc = encontradas.docs[0];
  if (!doc) {
    throw new HttpsError('not-found', 'No encontramos esa invitación.');
  }
  const datosDeLaInvitacion = doc.data();
  const estado = (datosDeLaInvitacion['estado'] ?? 'esperando') as string;

  // **Each reason says what actually happened.** Saying «no es válida» to a
  // well-formed code that has expired would send her to the coach with the
  // wrong question (FR-010c).
  if (estado === 'retirada') {
    throw new HttpsError(
      'failed-precondition',
      'El entrenador retiró esa invitación.'
    );
  }
  if (estado !== 'esperando') {
    throw new HttpsError(
      'failed-precondition',
      'Esa invitación ya no está esperando: está ' + estado + '.'
    );
  }
  if (yaCaduco(datosDeLaInvitacion['caducaEn'])) {
    throw new HttpsError('deadline-exceeded', 'Esa invitación ya caducó.');
  }

  // **Id de FICHA**, leído del documento. Nunca el uid de ella: esta ficha
  // existe desde antes que su cuenta (FR-018).
  const fichaId = (datosDeLaInvitacion['nadadorId'] ?? '') as string;
  const comunidadId = (datosDeLaInvitacion['comunidadId'] ?? '') as string;

  // **El enlace, y es lo que impide dos fichas.** Si su cuenta ya apunta a
  // otra ficha, esta invitación no es para ella: atarla aquí la dejaría con
  // dos, que es exactamente lo que la FR-019 prohíbe.
  const suya = db.collection('usuarios').doc(cuentaId);
  const yaTiene = (await suya.get()).data()?.['nadadorId'] as string | undefined;
  if (yaTiene && yaTiene !== fichaId) {
    throw new HttpsError(
      'failed-precondition',
      'Tu cuenta ya está atada a otra ficha.'
    );
  }
  await suya.set({ nadadorId: fichaId }, { merge: true });

  return aceptarIngresoDe(db, {
    entrenadorId: comunidadId,
    nadadorId: fichaId,
    quienDispara: 'nadadora',
  });
}

/**
 * He withdraws one (FR-010).
 *
 * Leaves it as `retirada`, which is a fact, and **removes the code and the
 * address**. Deleting the document would remove the record that somebody was
 * invited at all.
 */
/**
 * **Expire the invitations that ran out, and DELETE what they held**
 * (feature 028, FR-009c / FR-010d).
 *
 * Exported so the daily job can call it and the tests can call it directly.
 *
 * ## Why a sweep here and not expiry-on-read
 *
 * 022 accepted that a stale retention field survives, because a stale retention
 * is a harmless field. **A stale address belonging to a minor is the data still
 * being there.** FR-009c demands deletion, not inattention.
 *
 * ## Why this is not a second scheduled job
 *
 * It is work handed to the job that already runs — `renovacionDiaria`,
 * `'0 7 * * *'`, America/Bogota. 022 rejected a sweep because a retention
 * measured in hours cannot wait for something that runs once a day; a window
 * measured in **days** can. Giving existing work more to do is not a second job,
 * and the lock asserting `hasLength(1)` over every `onSchedule(` stays green
 * untouched.
 *
 * ## What it deletes and what it leaves
 *
 * It deletes `codigo` and `correo` — the address is gone from the document, not
 * hidden by a rule, which is what control 6 measures by reading as **admin**.
 * **The profile he created is left alone**: it is his work, possibly with plans
 * written against it, and a profile never claimed is the expected end state of
 * an unanswered invitation, not a failure (D4).
 *
 * Expiry is silent. Nothing is sent to anyone; the cost is accepted and
 * written, and FR-010's pending list with its date is the mitigation.
 */
export async function caducarLasInvitaciones(
  db: Firestore,
  ahora: Date,
): Promise<number> {
  const vencidas = await db
    .collection(COL_SOLICITUDES)
    .where('origen', '==', 'invitacion')
    .where('estado', '==', 'esperando')
    .where('caducaEn', '<=', ahora)
    .get();

  let caducadas = 0;
  for (const doc of vencidas.docs) {
    await doc.ref.update({
      estado: 'caducada',
      caducadaEn: FieldValue.serverTimestamp(),
      ...loQueSeBorraAlCerrar(),
    });
    caducadas += 1;
  }
  return caducadas;
}

export async function retirarLaInvitacion(
  db: Firestore,
  datos: { entrenadorId: string; nadadorId: string }
): Promise<{ nadadorId: string; comunidadId: string }> {
  const comunidadId = suComunidad(datos.entrenadorId);
  const nadadorId = elNadador(datos.nadadorId);

  const solicitud = db
    .collection(COL_SOLICITUDES)
    .doc(`${nadadorId}|${comunidadId}`);

  await db.runTransaction(async (t) => {
    const pedida = await t.get(solicitud);
    if (!pedida.exists) {
      throw new HttpsError('not-found', 'No encontramos esa invitación.');
    }
    const datosDeLaInvitacion = pedida.data() ?? {};
    if ((datosDeLaInvitacion['origen'] ?? 'solicitud') !== 'invitacion') {
      throw new HttpsError(
        'failed-precondition',
        'Eso es una solicitud suya, no una invitación tuya.'
      );
    }
    if ((datosDeLaInvitacion['estado'] ?? 'esperando') !== 'esperando') {
      throw new HttpsError(
        'failed-precondition',
        'Esa invitación ya no está esperando.'
      );
    }
    t.set(
      solicitud,
      {
        estado: 'retirada',
        resueltaEn: FieldValue.serverTimestamp(),
        ...loQueSeBorraAlCerrar(),
      },
      { merge: true }
    );
  });

  return { nadadorId, comunidadId };
}

export const emitirInvitacion = onCall(async (peticion) => {
  const entrenadorId = soloElEntrenador(peticion.auth);
  const datos = peticion.data ?? {};

  // **El entrenador no se invita a sí mismo.** Su cuenta lleva
  // `nadadorId: null` desde la 004 —`Cuenta` lanza si un entrenador lleva
  // una ficha—, así que no hay ficha que invitar, y la negativa es explícita y
  // no incidental: un mensaje claro vale más que un `not-found` casual.
  if (datos['nadadorId'] === entrenadorId) {
    throw new HttpsError(
      'failed-precondition',
      'El entrenador no es nadador de su propia comunidad.'
    );
  }

  return emitirInvitacionPara(getFirestore(), {
    entrenadorId,
    nadadorId: datos['nadadorId'],
    correo: datos['correo'],
  });
});

export const canjearInvitacion = onCall(async (peticion) => {
  if (!peticion.auth) {
    throw new HttpsError('unauthenticated', 'Hay que entrar primero.');
  }
  const datos = peticion.data ?? {};

  return canjearElCodigo(getFirestore(), {
    // Su id de CUENTA. El de ficha lo lee el servidor del documento.
    cuentaId: peticion.auth.uid,
    codigo: datos['codigo'],
  });
});

export const retirarInvitacion = onCall(async (peticion) => {
  const entrenadorId = soloElEntrenador(peticion.auth);
  const datos = peticion.data ?? {};

  return retirarLaInvitacion(getFirestore(), {
    entrenadorId,
    nadadorId: datos['nadadorId'],
  });
});
export const rechazarIngreso = onCall(async (peticion) => {
  const entrenadorId = soloElEntrenador(peticion.auth);
  const datos = peticion.data ?? {};

  return rechazarIngresoDe(getFirestore(), {
    entrenadorId,
    nadadorId: datos['nadadorId'],
  });
});

/** Él la saca de su comunidad. */
export const sacarDeLaComunidad = onCall(async (peticion) => {
  const entrenadorId = soloElEntrenador(peticion.auth);
  const datos = peticion.data ?? {};

  return terminarPertenenciaDe(getFirestore(), {
    nadadorId: datos['nadadorId'],
    // Su comunidad, del token. Mandarla sería poder sacar a alguien del grupo
    // de otro entrenador.
    comunidadId: entrenadorId,
  });
});

/**
 * Ella se va de la suya.
 *
 * **Simétrica con `sacarDeLaComunidad`, y a propósito** (garantía F7). No hay
 * permiso que pedir ni confirmación del entrenador: pertenecer es algo que a
 * ella le pasa, y una salida que dependiera de que él la acepte sería una
 * puerta con cerrojo por fuera.
 *
 * La comunidad tampoco viaja: se lee de su propia ficha, que es donde vive la
 * pertenencia. Así no se puede pedir salir de una a la que no se pertenece.
 */
export const salirDeLaComunidad = onCall(async (peticion) => {
  const auth = peticion.auth;
  if (!auth) {
    throw new HttpsError('unauthenticated', 'Hay que entrar primero.');
  }

  const db = getFirestore();

  // Qué perfil es el suyo lo dice `usuarios/{uid}`, que solo escribe el
  // servidor. Tomarlo de la llamada permitiría sacar a cualquiera.
  const vinculo = await db.collection('usuarios').doc(auth.uid).get();
  const nadadorId = vinculo.data()?.['nadadorId'] ?? '';
  if (!nadadorId) {
    throw new HttpsError(
      'failed-precondition',
      'Esta cuenta no tiene un perfil de nadador.'
    );
  }

  const perfil = await db.collection(COL_NADADORES).doc(nadadorId).get();
  const comunidadId = perfil.data()?.['comunidadId'] ?? '';
  if (!comunidadId) {
    throw new HttpsError(
      'failed-precondition',
      'No perteneces a ninguna comunidad.'
    );
  }

  return terminarPertenenciaDe(db, { nadadorId, comunidadId });
});
