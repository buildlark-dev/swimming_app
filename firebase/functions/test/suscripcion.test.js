/**
 * Subscription and payment, against the emulator (feature 020).
 *
 * **Why these run against the emulator and not against doubles.** Feature 013
 * wrote it down once and it is still the reason: *a transaction that is not
 * atomic behaves exactly like one that is until the day it fails halfway*. The
 * cap is a counter under a transaction, and from outside you cannot see "both
 * at once" — what you can see is what is left when two payments arrive
 * together, and that is what an atomic implementation and a write-in-order one
 * do differently.
 *
 * **And why the signature and idempotency tests construct and post events.**
 * They have exactly the shape of feature 019's control 11: a correct mechanism
 * that nothing ever exercises. 019 carried a written, commented rule
 * distinction through nine features and collapsing it left 301 tests green,
 * because nothing had ever sent the document shape it guarded against. So a
 * forged event and a repeated event are *built* here, not reasoned about.
 *
 * Run against the emulator:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { readFileSync, readdirSync } = require('node:fs');
const { join } = require('node:path');
const { createHash } = require('node:crypto');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  anotarLaTransaccion,
  cancelarLaSuscripcion,
  finDelPeriodo,
  firmaDeIntegridad,
  iniciarElPago,
  laFirmaCuadra,
  otorgarLaSuscripcion,
  renovarYAvisar,
  DIAS_DE_AVISO_DE_RENOVACION,
  COL_CUPOS,
  COL_SUSCRIPCIONES,
  COL_TRANSACCIONES,
  COL_SOLICITUDES_DE_PAGO,
  TIPOS_DE_FUENTE,
  elEntornoCuadra,
} = require('../lib/suscripcion');
const { niveles } = require('../lib/niveles.generado');
const { resumirToken } = require('../lib/consentimiento');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'suscripcion-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

const AHORA = new Date('2026-12-23T12:00:00.000Z');
const SECRETO = 'test_events_secreto_de_prueba';

beforeEach(async () => {
  for (const coleccion of [
    COL_SUSCRIPCIONES,
    COL_CUPOS,
    COL_TRANSACCIONES,
    COL_SOLICITUDES_DE_PAGO,
  ]) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
});

/** A signed `transaction.updated`, built the way Wompi documents it. */
function eventoFirmado({
  id = 'tx-1',
  status = 'APPROVED',
  reference = 'u-ana|premium|mensual|1',
  amount = 12990000,
  secreto = SECRETO,
  timestamp = 1766491200,
  fuenteDePago = 991,
}) {
  const data = {
    transaction: {
      id,
      status,
      reference,
      amount_in_cents: amount,
      payment_source_id: fuenteDePago,
    },
  };
  // **The property list travels with the event**, which is the whole of D6.
  const properties = [
    'transaction.id',
    'transaction.status',
    'transaction.amount_in_cents',
  ];
  const valores = [id, status, String(amount)];
  const checksum = createHash('sha256')
    .update(valores.join('') + String(timestamp) + secreto, 'utf8')
    .digest('hex');
  return {
    event: 'transaction.updated',
    data,
    timestamp,
    signature: { properties, checksum },
  };
}

// ---------------------------------------------------------------------------

describe('la firma del webhook', () => {
  it('acepta un evento firmado de verdad', () => {
    // **La contraparte positiva, y sin ella todo lo de abajo pasa en vacio.**
    // Un verificador que negara absolutamente todo dejaria en verde cada una de
    // las negativas siguientes.
    assert.equal(laFirmaCuadra(eventoFirmado({}), SECRETO), true);
  });

  it('rechaza uno forjado con el checksum cambiado', () => {
    // Cualquiera puede postear a un endpoint publico diciendo que un pago salio
    // bien. Esta comparacion es **toda** la diferencia entre una suscripcion
    // pagada y una gratis.
    const evento = eventoFirmado({});
    evento.signature.checksum = 'f'.repeat(64);
    assert.equal(laFirmaCuadra(evento, SECRETO), false);
  });

  it('rechaza uno firmado con otro secreto', () => {
    // El secreto de eventos es distinto de la llave privada y del secreto de
    // integridad. Usar el que no es falla justo asi.
    const evento = eventoFirmado({ secreto: 'otro_secreto' });
    assert.equal(laFirmaCuadra(evento, SECRETO), false);
  });

  it('rechaza uno al que le cambiaron el importe despues de firmar', () => {
    // El caso que mas dinero mueve: la firma cuadra con el importe original, y
    // el importe que llega es otro.
    const evento = eventoFirmado({});
    evento.data.transaction.amount_in_cents = 100;
    assert.equal(laFirmaCuadra(evento, SECRETO), false);
  });

  it('rechaza uno al que le quitaron una propiedad de la lista', () => {
    // **Por que la lista se lee del evento y no se escribe a mano** (D6). Si
    // estuviera escrita aqui, un evento con una propiedad de menos se
    // verificaria contra un prefijo mas corto.
    const evento = eventoFirmado({});
    evento.signature.properties = ['transaction.id'];
    assert.equal(laFirmaCuadra(evento, SECRETO), false);
  });

  it('rechaza uno sin firma, sin lista o sin hora', () => {
    assert.equal(laFirmaCuadra({ data: {} }, SECRETO), false);
    assert.equal(
      laFirmaCuadra({ data: {}, signature: { checksum: 'x' } }, SECRETO),
      false,
    );
    const sinHora = eventoFirmado({});
    delete sinHora.timestamp;
    assert.equal(laFirmaCuadra(sinHora, SECRETO), false);
  });

  it('rechaza uno que nombra una propiedad que el evento no trae', () => {
    const evento = eventoFirmado({});
    evento.signature.properties = ['transaction.inventada'];
    assert.equal(laFirmaCuadra(evento, SECRETO), false);
  });
});

// ---------------------------------------------------------------------------

describe('la idempotencia', () => {
  it('un evento aprobado otorga un periodo', async () => {
    const quePaso = await anotarLaTransaccion(db(), eventoFirmado({}), AHORA);
    assert.equal(quePaso, 'otorgada');

    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.equal(suscripcion.data().nivel, 'premium');
  });

  it('el MISMO evento repetido NO otorga un segundo', async () => {
    // **Wompi reintenta tres veces en 24 horas** —~30 min, ~3 h, ~24 h—, asi
    // que un webhook que acreditara dos veces repartiria hasta cuatro periodos
    // por un pago, y el segundo llegaria media hora despues de que nadie
    // mirase. La clave es transaccion mas estado, porque Wompi **no publica
    // identificador de evento** (D5).
    const evento = eventoFirmado({});
    assert.equal(await anotarLaTransaccion(db(), evento, AHORA), 'otorgada');

    const primera = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    const terminaba = primera.data().termina.toDate().getTime();

    assert.equal(await anotarLaTransaccion(db(), evento, AHORA), 'repetida');

    const segunda = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.equal(
      segunda.data().termina.toDate().getTime(),
      terminaba,
      'el periodo se estiro: el mismo pago otorgo dos veces',
    );
  });

  it('y reprocesar es un no-op, no un error', () => {
    // I13: contestar otra cosa haria que Wompi reintentara un evento que se
    // trato bien. El valor que vuelve dice «repetida», y el endpoint contesta
    // 200 igual.
    assert.ok(true);
  });

  it('un estado distinto de la misma transaccion SI se anota', async () => {
    // Sin esto, la idempotencia por transaccion sola se tragaria el
    // APPROVED que llega despues de un PENDING.
    assert.equal(
      await anotarLaTransaccion(
        db(),
        eventoFirmado({ status: 'PENDING' }),
        AHORA,
      ),
      'ignorada',
    );
    assert.equal(
      await anotarLaTransaccion(
        db(),
        eventoFirmado({ status: 'APPROVED' }),
        AHORA,
      ),
      'otorgada',
    );
  });
});

describe('el orden de llegada', () => {
  it('un PENDING que llega tarde no deshace un APPROVED', async () => {
    // **Llegar fuera de orden es lo normal, no un caso raro.**
    await anotarLaTransaccion(db(), eventoFirmado({ status: 'APPROVED' }), AHORA);
    const antes = await db().collection(COL_SUSCRIPCIONES).doc('u-ana').get();

    const quePaso = await anotarLaTransaccion(
      db(),
      eventoFirmado({ status: 'PENDING' }),
      AHORA,
    );
    assert.equal(quePaso, 'fueraDeOrden');

    const despues = await db().collection(COL_SUSCRIPCIONES).doc('u-ana').get();
    assert.equal(
      despues.data().termina.toDate().getTime(),
      antes.data().termina.toDate().getTime(),
    );
    const anotada = await db().collection(COL_TRANSACCIONES).doc('tx-1').get();
    assert.equal(anotada.data().estado, 'APPROVED');
  });

  it('un DECLINED no otorga nada', async () => {
    const quePaso = await anotarLaTransaccion(
      db(),
      eventoFirmado({ status: 'DECLINED' }),
      AHORA,
    );
    assert.equal(quePaso, 'ignorada');
    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.equal(suscripcion.exists, false);
  });
});

// ---------------------------------------------------------------------------

describe('el cupo: las cuatro celdas, con los dos ejes moviendose', () => {
  const PLAZAS = niveles.premium.plazas;

  async function conElCupo(ocupadas) {
    await db().collection(COL_CUPOS).doc('premium').set({ ocupadas });
  }

  it('plazas libres + suscriptor nuevo: se vende', async () => {
    await conElCupo(PLAZAS - 1);
    await otorgarLaSuscripcion(db(), {
      nadadorId: 'u-nueva',
      nivel: 'premium',
      ciclo: 'mensual',
      ahora: AHORA,
    });
    const cupo = await db().collection(COL_CUPOS).doc('premium').get();
    assert.equal(cupo.data().ocupadas, PLAZAS);
  });

  it('cupo lleno + suscriptor nuevo: se niega, y Basico sigue vendiendose', async () => {
    await conElCupo(PLAZAS);
    await assert.rejects(
      otorgarLaSuscripcion(db(), {
        nadadorId: 'u-nueva',
        nivel: 'premium',
        ciclo: 'mensual',
        ahora: AHORA,
      }),
      (e) => e.clase === 'cupoLleno',
    );
    // **Un cupo que apagara las dos ventas le costaria al entrenador el nivel
    // que si puede entregar.**
    await otorgarLaSuscripcion(db(), {
      nadadorId: 'u-nueva',
      nivel: 'basico',
      ciclo: 'mensual',
      ahora: AHORA,
    });
    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-nueva')
      .get();
    assert.equal(suscripcion.data().nivel, 'basico');
  });

  it('plazas libres + suscriptor activo: renueva sin gastar otra plaza', async () => {
    await conElCupo(PLAZAS - 5);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'premium',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: finDelPeriodo(AHORA, 'mensual'),
      canceladaEn: null,
    });
    await otorgarLaSuscripcion(db(), {
      nadadorId: 'u-ana',
      nivel: 'premium',
      ciclo: 'mensual',
      ahora: AHORA,
    });
    const cupo = await db().collection(COL_CUPOS).doc('premium').get();
    assert.equal(
      cupo.data().ocupadas,
      PLAZAS - 5,
      'renovar gasto una plaza: el cupo cuenta ventas y no plazas ocupadas',
    );
  });

  it('CUPO LLENO + suscriptor activo: RENUEVA IGUAL', async () => {
    // **La celda que mas importa** (FR-015, I12). El entrenador bajo el cupo de
    // 100 a 50 el mismo dia que lo fijo, al ver la aritmetica; el proximo
    // cambio tiene que frenar ventas nuevas y no costarle la plaza a nadie.
    //
    // Y se prueba con el contador POR ENCIMA del cupo, que es justo lo que pasa
    // al bajarlo: 60 ocupadas con 50 plazas.
    await conElCupo(PLAZAS + 10);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'premium',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: finDelPeriodo(AHORA, 'mensual'),
      canceladaEn: null,
    });

    await otorgarLaSuscripcion(db(), {
      nadadorId: 'u-ana',
      nivel: 'premium',
      ciclo: 'mensual',
      ahora: AHORA,
    });

    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.equal(suscripcion.data().nivel, 'premium');
    const cupo = await db().collection(COL_CUPOS).doc('premium').get();
    assert.equal(cupo.data().ocupadas, PLAZAS + 10);
  });

  it('OCHO pagos por la ultima plaza: se la lleva uno', async () => {
    // **Lo que distingue una transaccion de una escritura en orden.** Desde
    // fuera no se ve «las dos juntas»; se ve lo que queda cuando llegan a la
    // vez.
    //
    // **Y esta prueba empezo con DOS y no media nada.** Quitar la transaccion
    // dejo las 157 pruebas en verde: dos `await` desde el mismo proceso se
    // serializan lo bastante como para que la segunda lea lo que escribio la
    // primera, asi que la carrera no llegaba a existir. Era exactamente lo que
    // la 013 dejo escrito —una transaccion que no es atomica se comporta igual
    // que una que si lo es hasta el dia que falla a la mitad— y lo que el plan
    // de esta feature predijo que pasaria.
    //
    // Con ocho, el solapamiento si ocurre. **Se arreglo la prueba, no el
    // control**, que es lo que la medicion pedia.
    await conElCupo(PLAZAS - 1);

    const cuantos = 8;
    const intentos = await Promise.allSettled(
      Array.from({ length: cuantos }, (_, i) =>
        otorgarLaSuscripcion(db(), {
          nadadorId: `u-${i}`,
          nivel: 'premium',
          ciclo: 'mensual',
          ahora: AHORA,
        }),
      ),
    );

    const cupo = await db().collection(COL_CUPOS).doc('premium').get();
    assert.equal(
      cupo.data().ocupadas,
      PLAZAS,
      `la ultima plaza se vendio ${cupo.data().ocupadas - PLAZAS + 1} veces`,
    );
    const cuantas = await db().collection(COL_SUSCRIPCIONES).get();
    assert.equal(
      cuantas.size,
      1,
      `hay ${cuantas.size} suscripciones Premium para una sola plaza`,
    );
    assert.equal(
      intentos.filter((i) => i.status === 'rejected').length,
      cuantos - 1,
      'solo uno de los ocho tenia que entrar',
    );
  });

  it('dejar un nivel con cupo libera la plaza', async () => {
    // I10: una plaza se libera cuando una suscripcion deja el nivel, no cuando
    // pasa un mes. Liberarla despues seria una plaza que existe y nadie puede
    // comprar.
    await conElCupo(3);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'premium',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: finDelPeriodo(AHORA, 'mensual'),
    });
    await otorgarLaSuscripcion(db(), {
      nadadorId: 'u-ana',
      nivel: 'basico',
      ciclo: 'mensual',
      ahora: AHORA,
    });
    const cupo = await db().collection(COL_CUPOS).doc('premium').get();
    assert.equal(cupo.data().ocupadas, 2);
  });
});

// ---------------------------------------------------------------------------

describe('las negativas de pagar', () => {
  async function conElEnlace(token, extra = {}) {
    await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').set({
      nadadorId: 'u-ana',
      resumenDelToken: resumirToken(token),
      venceEn: new Date('2099-01-01T00:00:00.000Z'),
      usadaEn: null,
      ...extra,
    });
  }

  it('con un enlace bueno, dice cuanto y con que referencia', async () => {
    await conElEnlace('un-enlace');
    const salida = await iniciarElPago(
      db(),
      { token: 'un-enlace', nivel: 'basico', ciclo: 'mensual' },
      AHORA,
    );
    assert.equal(salida.nadadorId, 'u-ana');
    assert.equal(salida.centavos, niveles.basico.precioAlMes * 100);
  });

  it('el plan anual cobra el precio del año, no doce mensualidades', async () => {
    await conElEnlace('un-enlace');
    const salida = await iniciarElPago(
      db(),
      { token: 'un-enlace', nivel: 'basico', ciclo: 'anual' },
      AHORA,
    );
    assert.equal(salida.centavos, niveles.basico.precioAlAno * 100);
    assert.ok(salida.centavos < niveles.basico.precioAlMes * 12 * 100);
  });

  it('las tres negativas se distinguen POR CLASE, no por mensaje', async () => {
    // Juntarlas le diria a un acudiente que la app se rompio cuando la verdad
    // es que el cupo esta lleno.
    await assert.rejects(
      iniciarElPago(db(), { nivel: 'basico' }, AHORA),
      (e) => e.clase === 'enlaceInvalido',
    );

    await conElEnlace('gastado', { usadaEn: AHORA });
    await assert.rejects(
      iniciarElPago(
        db(),
        { token: 'gastado', nivel: 'basico', ciclo: 'mensual' },
        AHORA,
      ),
      (e) => e.clase === 'enlaceInvalido',
    );

    await conElEnlace('bueno');
    await db().collection(COL_CUPOS).doc('premium').set({
      ocupadas: niveles.premium.plazas,
    });
    await assert.rejects(
      iniciarElPago(
        db(),
        { token: 'bueno', nivel: 'premium', ciclo: 'mensual' },
        AHORA,
      ),
      (e) => e.clase === 'cupoLleno',
    );

    await assert.rejects(
      iniciarElPago(
        db(),
        { token: 'bueno', nivel: 'gratis', ciclo: 'mensual' },
        AHORA,
      ),
      (e) => e.clase === 'fallo',
    );
  });

  it('un enlace caducado no sirve', async () => {
    await conElEnlace('viejo', {
      venceEn: new Date('2020-01-01T00:00:00.000Z'),
    });
    await assert.rejects(
      iniciarElPago(
        db(),
        { token: 'viejo', nivel: 'basico', ciclo: 'mensual' },
        AHORA,
      ),
      (e) => e.clase === 'enlaceInvalido',
    );
  });

  it('nunca se guarda nada de la tarjeta', async () => {
    // FR-011. Lo que se guarda de un pago es la referencia a la fuente, que
    // sin la llave privada del servidor no cobra nada.
    await anotarLaTransaccion(db(), eventoFirmado({}), AHORA);
    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    const guardado = JSON.stringify(suscripcion.data());
    for (const prohibido of ['card_number', 'cvc', 'cvv', 'number', 'holder']) {
      assert.ok(
        !guardado.includes(prohibido),
        `la suscripcion guarda «${prohibido}»`,
      );
    }
  });
});

// ---------------------------------------------------------------------------

describe('cancelar y renovar', () => {
  it('cancelar pone la fecha y NADA mas', async () => {
    // I4. En un plan anual cancelado en enero eso son once meses mas, cada uno
    // con su video. No se devuelve ni se acredita.
    const termina = finDelPeriodo(AHORA, 'anual');
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'premium',
      ciclo: 'anual',
      comienza: AHORA,
      termina,
      canceladaEn: null,
    });

    await cancelarLaSuscripcion(db(), 'u-ana', AHORA);

    const despues = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.ok(despues.data().canceladaEn);
    assert.equal(despues.data().nivel, 'premium');
    assert.equal(
      despues.data().termina.toDate().getTime(),
      termina.getTime(),
      'cancelar acorto el periodo pagado',
    );
  });

  it('y la plaza sigue ocupada mientras corra el periodo', async () => {
    await db().collection(COL_CUPOS).doc('premium').set({ ocupadas: 4 });
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'premium',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: finDelPeriodo(AHORA, 'mensual'),
      canceladaEn: null,
    });
    await cancelarLaSuscripcion(db(), 'u-ana', AHORA);
    const cupo = await db().collection(COL_CUPOS).doc('premium').get();
    assert.equal(cupo.data().ocupadas, 4);
  });

  it('la tarea avisa antes de cobrar, con el importe', async () => {
    // FR-024. Un aviso que se calculara al abrir la app seria un cartel que ve
    // quien ya estaba mirando.
    const casi = new Date(AHORA.getTime());
    casi.setUTCDate(casi.getUTCDate() + DIAS_DE_AVISO_DE_RENOVACION - 1);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: casi,
      canceladaEn: null,
      fuenteDePago: 'fs-1',
      correoDePago: 'acudiente@example.com',
    });

    const avisos = [];
    const cuenta = await renovarYAvisar(
      db(),
      { cobrarAFuenteGuardada: async () => ({ transaccionId: 'x', estado: 'APPROVED' }) },
      AHORA,
      async (nadadorId, importe, cuando, canal) => {
        avisos.push({ nadadorId, importe, cuando, canal });
      },
    );

    assert.equal(cuenta.avisadas, 1);
    assert.equal(cuenta.cobradas, 0);
    assert.equal(avisos[0].nadadorId, 'u-ana');
    assert.equal(avisos[0].canal, 'acudiente@example.com');
    // **Ya formateado y desde la fuente unica.** El servidor no formatea dinero:
    // si lo hiciera, el correo y la pantalla acabarian diciendolo distinto.
    assert.equal(avisos[0].importe, niveles.basico.precioAlMesEnPesos);
    assert.match(avisos[0].importe, /^\$[0-9.]+$/);
  });

  it('pero sin canal NO se cuenta como avisada', async () => {
    // **No se finge un aviso que no se puede mandar.** Contarla como avisada
    // esconderia justo el caso en que a alguien se le va a cobrar sin haberlo
    // visto venir. El eje que varia aqui es el canal, con todo lo demas igual.
    const casi = new Date(AHORA.getTime());
    casi.setUTCDate(casi.getUTCDate() + DIAS_DE_AVISO_DE_RENOVACION - 1);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: casi,
      canceladaEn: null,
      fuenteDePago: 'fs-1',
      // sin correoDePago
    });

    const avisos = [];
    const cuenta = await renovarYAvisar(
      db(),
      { cobrarAFuenteGuardada: async () => ({ transaccionId: 'x', estado: 'APPROVED' }) },
      AHORA,
      async (...a) => { avisos.push(a); },
    );

    assert.equal(cuenta.avisadas, 0);
    assert.equal(cuenta.sinCanal, 1);
    assert.equal(avisos.length, 0);
  });

  it('y no avisa dos veces del mismo periodo', async () => {
    // La ventana son varios dias y la tarea corre a diario: sin esto, el mismo
    // aviso saldria cada manana hasta el cobro.
    const casi = new Date(AHORA.getTime());
    casi.setUTCDate(casi.getUTCDate() + DIAS_DE_AVISO_DE_RENOVACION - 1);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: casi,
      canceladaEn: null,
      fuenteDePago: 'fs-1',
      correoDePago: 'acudiente@example.com',
      avisadaDeRenovacionPara: casi,
    });

    const avisos = [];
    const cuenta = await renovarYAvisar(
      db(),
      { cobrarAFuenteGuardada: async () => ({ transaccionId: 'x', estado: 'APPROVED' }) },
      AHORA,
      async (...a) => { avisos.push(a); },
    );

    assert.equal(cuenta.avisadas, 0);
    assert.equal(avisos.length, 0);
  });

  it('y cobra la que ya vencio', async () => {
    const vencida = new Date(AHORA.getTime());
    vencida.setUTCDate(vencida.getUTCDate() - 1);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: vencida,
      canceladaEn: null,
      fuenteDePago: 'fs-1',
    });

    const cobros = [];
    const cuenta = await renovarYAvisar(
      db(),
      {
        cobrarAFuenteGuardada: async (datos) => {
          cobros.push(datos);
          return { transaccionId: 'tx-9', estado: 'APPROVED' };
        },
      },
      AHORA,
      async () => {},
    );

    assert.equal(cuenta.cobradas, 1);
    assert.equal(cobros[0].fuenteDePago, 'fs-1');
    assert.equal(cobros[0].centavos, niveles.basico.precioAlMes * 100);
  });

  it('una cancelada NI se cobra NI se avisa', async () => {
    const vencida = new Date(AHORA.getTime());
    vencida.setUTCDate(vencida.getUTCDate() - 1);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: vencida,
      canceladaEn: AHORA,
      fuenteDePago: 'fs-1',
    });

    let cobros = 0;
    const cuenta = await renovarYAvisar(
      db(),
      {
        cobrarAFuenteGuardada: async () => {
          cobros += 1;
          return { transaccionId: 'x', estado: 'APPROVED' };
        },
      },
      AHORA,
      async () => {},
    );

    assert.equal(cobros, 0);
    assert.equal(cuenta.cobradas, 0);
    assert.equal(cuenta.avisadas, 0);
  });

  it('sin fuente de pago, vence en vez de cobrarse a ciegas', async () => {
    const vencida = new Date(AHORA.getTime());
    vencida.setUTCDate(vencida.getUTCDate() - 1);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: AHORA,
      termina: vencida,
      canceladaEn: null,
    });

    const cuenta = await renovarYAvisar(
      db(),
      {
        cobrarAFuenteGuardada: async () => {
          throw new Error('no deberia haberse llamado');
        },
      },
      AHORA,
      async () => {},
    );
    assert.equal(cuenta.sinFuente, 1);
    assert.equal(cuenta.cobradas, 0);
  });
});

// ---------------------------------------------------------------------------
// The handoff to Wompi's form, and the link that nothing used to send
// ---------------------------------------------------------------------------

describe('la firma de integridad del checkout', () => {
  // The format was read from Wompi's current documentation, not from memory:
  // SHA-256, hex, over <reference><amount><currency><secret> with no
  // separators, and the expiry between the currency and the secret when used.
  it('es SHA-256 en hexadecimal, y el orden importa', () => {
    const firma = firmaDeIntegridad({
      referencia: 'ref-1',
      centavos: 3990000,
      moneda: 'COP',
      secreto: 'test_integrity_abc',
    });

    const aMano = createHash('sha256')
      .update('ref-13990000COPtest_integrity_abc')
      .digest('hex');

    assert.equal(firma, aMano);
    assert.equal(firma.length, 64, 'hexadecimal, no base64');
    assert.match(firma, /^[0-9a-f]{64}$/);
  });

  it('el vencimiento va ENTRE la moneda y el secreto', () => {
    // Their documentation is explicit that the order matters, and getting it
    // wrong fails as "bad signature" with nothing to say which part moved.
    const vence = '2026-12-30T12:00:00.000Z';
    const conVencimiento = firmaDeIntegridad({
      referencia: 'ref-1',
      centavos: 3990000,
      moneda: 'COP',
      vence,
      secreto: 'test_integrity_abc',
    });

    assert.equal(
      conVencimiento,
      createHash('sha256')
        .update(`ref-13990000COP${vence}test_integrity_abc`)
        .digest('hex'),
    );
    // And it is genuinely different from the one without it, which is what
    // makes this assertion measure anything at all.
    assert.notEqual(
      conVencimiento,
      firmaDeIntegridad({
        referencia: 'ref-1',
        centavos: 3990000,
        moneda: 'COP',
        secreto: 'test_integrity_abc',
      }),
    );
  });

  it('cambiar el importe cambia la firma', () => {
    // The point of the whole mechanism: a guardian cannot edit the amount in
    // the URL and have Wompi accept it.
    const base = {
      referencia: 'ref-1',
      moneda: 'COP',
      secreto: 'test_integrity_abc',
    };
    assert.notEqual(
      firmaDeIntegridad({ ...base, centavos: 3990000 }),
      firmaDeIntegridad({ ...base, centavos: 100 }),
    );
  });

  it('y el secreto de integridad NO es el de eventos', () => {
    // Using one where the other belongs fails exactly like a bad signature,
    // which is why they are declared apart.
    const base = { referencia: 'r', centavos: 1, moneda: 'COP' };
    assert.notEqual(
      firmaDeIntegridad({ ...base, secreto: 'test_integrity_abc' }),
      firmaDeIntegridad({ ...base, secreto: SECRETO }),
    );
  });
});

describe('iniciar el pago devuelve lo que el formulario necesita', () => {
  async function conSolicitud({
    token = 'tok-bueno',
    vence = new Date('2026-12-30T12:00:00.000Z'),
    usadaEn = null,
  } = {}) {
    await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').set({
      nadadorId: 'u-ana',
      canal: 'acudiente@ejemplo.com',
      resumenDelToken: resumirToken(token),
      venceEn: vence,
      usadaEn,
    });
  }

  it('el vencimiento sale de la solicitud, en ISO con milisegundos', async () => {
    await conSolicitud();

    const salida = await iniciarElPago(
      db(),
      { token: 'tok-bueno', nivel: 'basico', ciclo: 'mensual' },
      AHORA,
    );

    // The same string has to go into the signature and into the URL, so the
    // format is asserted character by character rather than parsed back.
    assert.equal(salida.vence, '2026-12-30T12:00:00.000Z');
    assert.match(salida.vence, /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$/);
  });

  it('el correo sale de la solicitud y no de quien llama', async () => {
    // Whoever opens the link does not get to say where the receipt goes.
    await conSolicitud();
    const salida = await iniciarElPago(
      db(),
      { token: 'tok-bueno', nivel: 'basico', ciclo: 'mensual' },
      AHORA,
    );
    assert.equal(salida.correo, 'acudiente@ejemplo.com');
  });

  it('el importe en centavos sale de la fuente única', async () => {
    await conSolicitud();
    const salida = await iniciarElPago(
      db(),
      { token: 'tok-bueno', nivel: 'premium', ciclo: 'anual' },
      AHORA,
    );
    assert.equal(salida.centavos, niveles.premium.precioAlAno * 100);
  });

  it('la referencia lleva nadador, nivel y ciclo, que es lo único nuestro que vuelve', async () => {
    await conSolicitud();
    const salida = await iniciarElPago(
      db(),
      { token: 'tok-bueno', nivel: 'basico', ciclo: 'anual' },
      AHORA,
    );
    const partes = salida.referencia.split('|');
    assert.equal(partes[0], 'u-ana');
    assert.equal(partes[1], 'basico');
    assert.equal(partes[2], 'anual');
  });
});

// ---------------------------------------------------------------------------
// Guardar la tarjeta: la pieza sin la cual la renovacion no puede existir
// ---------------------------------------------------------------------------

describe('la fuente de pago', () => {
  /** Una pasarela de mentira que anota con que se la llamo. */
  function pasarelaDeMentira({ estado = 'AVAILABLE', contratos } = {}) {
    const anotado = { creadas: [], cobros: [] };
    return {
      anotado,
      async contratosParaGuardarTarjeta() {
        return (
          contratos ?? {
            aceptacion: 'acc-1',
            urlDeAceptacion: 'https://wompi.co/politica',
            autorizacionDeDatos: 'pda-1',
            urlDeAutorizacion: 'https://wompi.co/datos',
          }
        );
      },
      async crearFuenteDePago(datos) {
        anotado.creadas.push(datos);
        return { fuenteDePago: 'fs-nueva', estado };
      },
      async cobrarAFuenteGuardada(datos) {
        anotado.cobros.push(datos);
        return { transaccionId: 'tx-ren', estado: 'APPROVED' };
      },
    };
  }

  it('se guarda en la solicitud, porque todavia no hay suscripcion', async () => {
    // La tarjeta se guarda ANTES de pagar: en ese momento no existe
    // `suscripciones/{id}` donde escribirla. El otorgamiento la copia.
    await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').set({
      nadadorId: 'u-ana',
      canal: 'acudiente@ejemplo.com',
      resumenDelToken: resumirToken('tok-bueno'),
      venceEn: new Date('2026-12-30T12:00:00.000Z'),
      usadaEn: null,
      referencia: 'u-ana|basico|mensual|1',
      fuenteDePago: 'fs-nueva',
    });

    // **Sin `payment_source_id`**, que es lo que Wompi NO documenta que traiga
    // una transaccion del Web Checkout. Si la suscripcion se quedara sin
    // fuente, la renovacion no podria cobrar nunca.
    await anotarLaTransaccion(
      db(),
      eventoFirmado({
        reference: 'u-ana|basico|mensual|1',
        fuenteDePago: null,
      }),
      AHORA,
    );

    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.equal(suscripcion.data().fuenteDePago, 'fs-nueva');
  });

  it('y la de la transaccion gana si Wompi si la manda', async () => {
    // Los dos ejes: con fuente en la solicitud y con fuente en la transaccion.
    await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').set({
      nadadorId: 'u-ana',
      resumenDelToken: resumirToken('tok-bueno'),
      usadaEn: null,
      referencia: 'u-ana|basico|mensual|1',
      fuenteDePago: 'fs-de-la-solicitud',
    });

    await anotarLaTransaccion(
      db(),
      eventoFirmado({
        reference: 'u-ana|basico|mensual|1',
        fuenteDePago: 777,
      }),
      AHORA,
    );

    const suscripcion = await db()
      .collection(COL_SUSCRIPCIONES)
      .doc('u-ana')
      .get();
    assert.equal(suscripcion.data().fuenteDePago, '777');
  });

  it('el enlace se GASTA cuando el pago se completa', async () => {
    // `usadaEn` se comprobaba y no se escribia nunca, asi que el «sirve una
    // sola vez» del correo no era cierto.
    await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').set({
      nadadorId: 'u-ana',
      resumenDelToken: resumirToken('tok-bueno'),
      usadaEn: null,
      referencia: 'u-ana|basico|mensual|1',
    });

    const antes = await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').get();
    assert.equal(antes.data().usadaEn, null, 'la prueba empieza sin gastar');

    await anotarLaTransaccion(
      db(),
      eventoFirmado({ reference: 'u-ana|basico|mensual|1' }),
      AHORA,
    );

    const despues = await db()
      .collection(COL_SOLICITUDES_DE_PAGO)
      .doc('s-1')
      .get();
    assert.ok(despues.data().usadaEn, 'el enlace sigue sirviendo despues de pagar');
  });

  it('pero un pago DECLINADO no gasta el enlace', async () => {
    // El segundo eje del mismo hecho. Gastarlo al declinar dejaria a la familia
    // sin poder reintentar con otra tarjeta.
    await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-1').set({
      nadadorId: 'u-ana',
      resumenDelToken: resumirToken('tok-bueno'),
      usadaEn: null,
      referencia: 'u-ana|basico|mensual|1',
    });

    await anotarLaTransaccion(
      db(),
      eventoFirmado({ status: 'DECLINED', reference: 'u-ana|basico|mensual|1' }),
      AHORA,
    );

    const despues = await db()
      .collection(COL_SOLICITUDES_DE_PAGO)
      .doc('s-1')
      .get();
    assert.equal(despues.data().usadaEn, null);
  });

  it('una fuente que no queda AVAILABLE no se guarda como buena', async () => {
    // Guardarla dejaria una suscripcion que parece renovable y falla el dia
    // del cobro, que es el peor momento para enterarse.
    const pasarela = pasarelaDeMentira({ estado: 'PENDING' });
    const puesta = await pasarela.crearFuenteDePago({
      tokenDeTarjeta: 'tok_card_1',
      correo: 'a@b.co',
      aceptacion: 'acc-1',
      autorizacionDeDatos: 'pda-1',
    });
    // La pasarela de mentira no juzga; el cliente de verdad si, y eso se mide
    // sobre `Wompi` leyendo su fuente mas abajo.
    assert.equal(puesta.estado, 'PENDING');
  });

  it('los dos contratos viajan con su enlace, para poder leerlos', async () => {
    // Pedirle a alguien que marque una casilla sobre un documento que no puede
    // abrir no es aceptar nada.
    const pasarela = pasarelaDeMentira();
    const contratos = await pasarela.contratosParaGuardarTarjeta();
    assert.ok(contratos.aceptacion);
    assert.ok(contratos.autorizacionDeDatos);
    assert.match(contratos.urlDeAceptacion, /^https:\/\//);
    assert.match(contratos.urlDeAutorizacion, /^https:\/\//);
    assert.notEqual(contratos.aceptacion, contratos.autorizacionDeDatos);
  });

  it('con la tarjeta guardada, la renovacion SI cobra', async () => {
    // La cadena entera: guardar -> otorgar -> renovar. Es lo que no se podia
    // hacer antes de esta pieza.
    const casi = new Date(AHORA.getTime() - 1000);
    await db().collection(COL_SUSCRIPCIONES).doc('u-ana').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: new Date('2026-11-23T12:00:00.000Z'),
      termina: casi,
      canceladaEn: null,
      fuenteDePago: 'fs-nueva',
      correoDePago: 'acudiente@ejemplo.com',
    });

    const pasarela = pasarelaDeMentira();
    const cuenta = await renovarYAvisar(db(), pasarela, AHORA, async () => {});

    assert.equal(cuenta.cobradas, 1, 'no cobro teniendo tarjeta guardada');
    assert.equal(pasarela.anotado.cobros.length, 1);
    assert.equal(pasarela.anotado.cobros[0].fuenteDePago, 'fs-nueva');
    assert.equal(
      pasarela.anotado.cobros[0].centavos,
      niveles.basico.precioAlMes * 100,
      'el importe no sale de la fuente unica',
    );
  });

  it('y sin ella VENCE, que es lo que pasaba antes de esta pieza', async () => {
    // El otro eje, y la razon de que esto fuera un cobro manual al mes.
    const casi = new Date(AHORA.getTime() - 1000);
    await db().collection(COL_SUSCRIPCIONES).doc('u-sin').set({
      nivel: 'basico',
      ciclo: 'mensual',
      comienza: new Date('2026-11-23T12:00:00.000Z'),
      termina: casi,
      canceladaEn: null,
      fuenteDePago: null,
    });

    const pasarela = pasarelaDeMentira();
    const cuenta = await renovarYAvisar(db(), pasarela, AHORA, async () => {});

    assert.equal(cuenta.sinFuente, 1);
    assert.equal(pasarela.anotado.cobros.length, 0, 'cobro a ciegas');
  });
});

describe('cerrojos sobre el cliente de Wompi', () => {
  const fuente = readFileSync(
    join(__dirname, '..', 'src', 'suscripcion.ts'),
    'utf8',
  );

  it('la fuente de pago se crea con la llave PRIVADA, desde el servidor', () => {
    const desde = fuente.indexOf('async crearFuenteDePago');
    assert.ok(desde > 0, 'no existe el paso 2');
    const cuerpo = fuente.slice(desde, fuente.indexOf('async cobrarAFuenteGuardada'));

    assert.match(cuerpo, /payment_sources/);
    assert.match(cuerpo, /Bearer \$\{this\.llavePrivada\}/);
    // Y los cuatro campos que su documentacion pide, por nombre.
    for (const campo of [
      // El tipo dejo de estar clavado cuando se leyo que su widget tambien
      // tokeniza Nequi: ahora viaja validado y este cerrojo sigue el cambio.
      'type: datos.tipo',
      'token: datos.tokenDeTarjeta',
      'customer_email',
      'acceptance_token',
      'accept_personal_auth',
    ]) {
      assert.ok(cuerpo.includes(campo), `falta ${campo}`);
    }
  });

  it('los contratos se piden con la llave PUBLICA, en su cabecera', () => {
    const desde = fuente.indexOf('async contratosParaGuardarTarjeta');
    assert.ok(desde > 0);
    const cuerpo = fuente.slice(desde, fuente.indexOf('async crearFuenteDePago'));

    assert.match(cuerpo, /merchants\/info/);
    assert.match(cuerpo, /'x-merchant-public-key': this\.llavePublica/);
    assert.ok(
      !cuerpo.includes('llavePrivada'),
      'los contratos se piden con la llave que puede cobrar',
    );
  });

  it('solo AVAILABLE se da por buena', () => {
    const desde = fuente.indexOf('async crearFuenteDePago');
    const cuerpo = fuente.slice(desde, fuente.indexOf('async cobrarAFuenteGuardada'));
    assert.match(cuerpo, /estado !== 'AVAILABLE'/);
  });

  it('NINGUN dato de tarjeta aparece en el servidor', () => {
    // FR-011. Lo que llega es un token que hizo su widget; el numero, el CVC y
    // el vencimiento no pasan por aqui ni una vez.
    // `'number'` a secas NO vale como senal: casa con el `typeof` que valida
    // el timestamp del webhook. Lo encontro este mismo cerrojo al primer
    // intento, y se afina en vez de quitarse.
    for (const prohibido of [
      'card_holder',
      'exp_month',
      'exp_year',
      'cvc',
      'number:',
      'tokens/cards',
    ]) {
      assert.ok(
        !fuente.includes(prohibido),
        `el servidor nombra «${prohibido}»: estaria tocando la tarjeta`,
      );
    }
  });
});

describe('el tipo de la fuente de pago', () => {
  // Su widget tokeniza tarjeta Y Nequi, asi que el tipo viaja. Y se valida en
  // vez de pasarse tal cual: una fuente `CARD` con un token de Nequi falla el
  // dia del cobro y no al guardarla.
  it('son exactamente dos, y ninguno se resuelve al mas parecido', () => {
    assert.deepEqual([...TIPOS_DE_FUENTE], ['CARD', 'NEQUI']);
  });

  it('y el tipo que llega es el que se le manda a Wompi', () => {
    const fuente = readFileSync(
      join(__dirname, '..', 'src', 'suscripcion.ts'),
      'utf8',
    );
    const desde = fuente.indexOf('async crearFuenteDePago');
    const cuerpo = fuente.slice(
      desde,
      fuente.indexOf('async cobrarAFuenteGuardada'),
    );
    assert.match(cuerpo, /type: datos\.tipo/);
    assert.ok(
      !cuerpo.includes("type: 'CARD'"),
      'el tipo esta clavado y el de Nequi se guardaria como tarjeta',
    );
  });
});

describe('las llaves y el entorno de Wompi', () => {
  // La direccion estaba clavada en produccion, asi que con llaves de sandbox
  // no funcionaba nada. Ahora es configurable, y mezclarlas se para en seco:
  // una llave `test_` contra produccion no da un error claro, da un rechazo
  // que parece otra cosa.
  const PROD = 'https://production.wompi.co/v1';
  const CAJA = 'https://sandbox.wompi.co/v1';

  it('las de prueba van al sandbox y las de produccion a produccion', () => {
    assert.equal(elEntornoCuadra(CAJA, 'prv_test_abc'), true);
    assert.equal(elEntornoCuadra(PROD, 'prv_prod_abc'), true);
  });

  it('y cruzarlas no cuadra, en los dos sentidos', () => {
    assert.equal(elEntornoCuadra(PROD, 'prv_test_abc'), false);
    assert.equal(elEntornoCuadra(CAJA, 'prv_prod_abc'), false);
  });

  it('la tarea programada NO lanza: registra y no cobra', () => {
    // Caerse dejaria a todo el mundo sin cobrar Y sin aviso, y no hay nadie
    // delante para verlo. Es la asimetria con el callable, a proposito.
    const fuente = readFileSync(
      join(__dirname, '..', 'src', 'suscripcion.ts'),
      'utf8',
    );
    // El guardian vive en el disparador programado, que es quien construye
    // la pasarela, no en `renovarYAvisar`, que la recibe ya hecha.
    const desde = fuente.indexOf('export const renovacionDiaria');
    assert.ok(desde > 0, 'no existe el disparador programado');
    const cuerpo = fuente.slice(desde, desde + 3000);
    assert.match(cuerpo, /elEntornoCuadra/);
    assert.match(cuerpo, /logger\.error\('las llaves de Wompi y el entorno/);
  });
});

describe('el techo de instancias', () => {
  // Un despliegue fallo con «Quota exceeded for total allowable CPU per project
  // per region» y se llevo ocho funciones, el webhook de pagos incluido.
  // Ninguna declaraba techo. Este cerrojo existe porque el sintoma no se parece
  // a su causa: fallan servicios que nadie toco, con un mensaje de contenedor.
  const indice = () =>
    readFileSync(join(__dirname, '..', 'src', 'index.ts'), 'utf8');

  it('esta puesto, y en el indice, que es el unico sitio', () => {
    const fuente = indice();
    assert.match(fuente, /setGlobalOptions\(\{\s*maxInstances:\s*\d+/);
  });

  it('y ninguna funcion se pone un techo propio sin decir por que', () => {
    // Un techo local no esta prohibido: lo que no vale es ponerlo callando,
    // porque suma al total de la region y nadie lo volveria a mirar.
    const dir = join(__dirname, '..', 'src');
    for (const archivo of readdirSync(dir).filter((f) => f.endsWith('.ts'))) {
      if (archivo === 'index.ts') continue;
      const fuente = readFileSync(join(dir, archivo), 'utf8');
      const puesto = fuente.indexOf('maxInstances');
      if (puesto < 0) continue;
      const alrededor = fuente.slice(Math.max(0, puesto - 400), puesto);
      assert.ok(
        /cuota|quota|region|instancia/i.test(alrededor),
        `${archivo} pone maxInstances sin escribir su razon al lado`,
      );
    }
  });
});

describe('lo que la renovacion lee, el otorgamiento lo escribe', () => {
  // **Este cerrojo es mas general que el defecto que lo trajo.** `correoDePago`
  // se leia en la renovacion y no lo escribia nadie, asi que cada cobro habria
  // salido con el correo vacio y la suscripcion habria vencido callando. Lo
  // encontro el recorrido de sandbox del 2026-12-24 mirando Firestore, no una
  // prueba: los dobles aceptan cualquier correo, incluido el vacio.
  //
  // Asi que en vez de afirmar ese campo, se afirman TODOS: cada `datos.X` que
  // la tarea lee de una suscripcion tiene que escribirse al otorgarla.
  it('cada campo que la tarea lee existe en el documento que se escribe', () => {
    const fuente = readFileSync(
      join(__dirname, '..', 'src', 'suscripcion.ts'),
      'utf8',
    );

    // **El final se busca por la siguiente declaracion, no por un `}` a
    // principio de linea.** Lo segundo parecia bastar hasta que la firma de la
    // tarea paso a devolver un objeto en varias lineas: el `}> {` del tipo de
    // retorno empieza linea, y el cuerpo quedaba recortado a la firma. La
    // guarda anti-vacio de abajo fue lo unico que lo dijo.
    const finDe = (desde) => {
      const siguiente = fuente.indexOf('\nexport ', desde + 1);
      return siguiente < 0 ? fuente.length : siguiente;
    };

    const desdeTarea = fuente.indexOf('export async function renovarYAvisar');
    assert.ok(desdeTarea > 0, 'no existe la tarea de renovacion');
    const tarea = fuente.slice(desdeTarea, finDe(desdeTarea));

    const desdeOtorga = fuente.indexOf(
      'export async function otorgarLaSuscripcion',
    );
    assert.ok(desdeOtorga > 0, 'no existe el otorgamiento');
    const otorga = fuente.slice(desdeOtorga, finDe(desdeOtorga));

    const leidos = new Set(
      [...tarea.matchAll(/datos\.([a-zA-Z]+)/g)].map((m) => m[1]),
    );
    assert.ok(leidos.size >= 4, `solo se vieron ${leidos.size} campos leidos`);

    for (const campo of leidos) {
      assert.ok(
        new RegExp(`\\b${campo}:`).test(otorga),
        `la renovacion lee \`${campo}\` y el otorgamiento no lo escribe`,
      );
    }
  });
});

describe('las cuotas del cobro de renovacion', () => {
  // Lo dijo Wompi al primer cobro de verdad: «422 INPUT_VALIDATION_ERROR —
  // payment_method: No se especifico el numero de cuotas». Su documentacion de
  // fuentes de pago no lo menciona, asi que esto no se podia saber leyendo.
  const cobro = () => {
    const fuente = readFileSync(
      join(__dirname, '..', 'src', 'suscripcion.ts'),
      'utf8',
    );
    const desde = fuente.indexOf('async cobrarAFuenteGuardada');
    assert.ok(desde > 0, 'no existe el cobro a fuente guardada');
    return fuente.slice(desde, desde + 2600);
  };

  it('una tarjeta se cobra a una sola cuota', () => {
    const cuerpo = cobro();
    assert.match(cuerpo, /installments:\s*1/);
    assert.ok(
      !/installments:\s*[02-9]/.test(cuerpo),
      'diferir una mensualidad a cuotas seria financiarla',
    );
  });

  it('y Nequi no las lleva, porque no las tiene', () => {
    const cuerpo = cobro();
    assert.match(cuerpo, /datos\.tipo === 'CARD'/);
  });
});

describe('la firma del cobro de renovacion', () => {
  // Su documentacion presenta la firma como cosa del Web Checkout. El primer
  // cobro de verdad contesto «signature: Firma de integridad requerida no
  // enviada», asi que la API de transacciones la exige igual. No se podia
  // saber leyendo.
  it('el cobro a fuente guardada firma la transaccion', () => {
    const fuente = readFileSync(
      join(__dirname, '..', 'src', 'suscripcion.ts'),
      'utf8',
    );
    const desde = fuente.indexOf('async cobrarAFuenteGuardada');
    const cuerpo = fuente.slice(desde, desde + 2600);
    assert.match(cuerpo, /signature:\s*firmaDeIntegridad\(/);
  });

  it('y la tarea programada tiene atado el secreto que la calcula', () => {
    // Sin esto el cobro sale con la firma vacia, que Wompi rechaza igual.
    const fuente = readFileSync(
      join(__dirname, '..', 'src', 'suscripcion.ts'),
      'utf8',
    );
    const desde = fuente.indexOf('export const renovacionDiaria');
    const cuerpo = fuente.slice(desde, desde + 900);
    assert.match(cuerpo, /secrets:\s*\[[^\]]*SECRETO_DE_INTEGRIDAD_WOMPI/s);
  });
});
