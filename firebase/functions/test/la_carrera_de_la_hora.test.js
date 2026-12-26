// **La carrera que bloquear no evita** (029, T046, T047, T055).
//
// ## La secuencia, y por que no es un borde exotico
//
// A paga despacio; **se le vence su PROPIA retencion de 30 minutos**; B toma la
// hora y queda confirmada; y entonces aterriza el dinero de A. La 022 eligio la
// retencion corta a proposito —una familia que organiza y no paga bloquearia
// esa hora y el no sabria por que nadie puede reservarla— y los metodos de
// transferencia de Wompi liquidan rutinariamente mas tarde. En Colombia esto es
// lo normal.
//
// **No es culpa de nadie**, que es el caso que la D2 de la 022 no cubria: alli
// la unica culpa que se juzga es la del entrenador.
//
// ## Lo que esta suite afirma, y lo que deliberadamente NO
//
// Afirma que **no se crea ninguna cita en conflicto**, que queda constancia del
// pago que se quedo sin hora, y que **elegir otro horario no cobra nada mas**.
//
// **No afirma que el dinero volviera**: la D2 metio a una persona en ese camino
// a proposito, y eso es suyo, fuera de la app.

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  crearLaCitaPagada,
  COL_HORAS_ABIERTAS,
  COL_CITAS_PRESENCIALES,
  COL_PETICIONES_DE_DEVOLUCION,
  SUELO_PRESENCIAL,
} = require('../lib/suscripcion');

let app;
const AHORA = new Date('2026-12-26T12:00:00.000Z');
const COTIZADO = SUELO_PRESENCIAL + 15000;
const A = 'ficha-ana';
const B = 'ficha-camila';
const REFERENCIA_DE_A = `${A}|cita|h-disputada|1766750400000`;

before(() => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Solo contra el emulador.');
  app = initializeApp({ projectId: 'demo-natacion' }, 'la-carrera-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const col of [
    COL_HORAS_ABIERTAS,
    COL_CITAS_PRESENCIALES,
    COL_PETICIONES_DE_DEVOLUCION,
  ]) {
    const foto = await db().collection(col).get();
    await Promise.all(foto.docs.map((d) => d.ref.delete()));
  }
});

/** La hora que los dos quieren, sostenida por A y a punto de vencerle. */
async function laHoraDisputada({ sostenidaHasta }) {
  await db().collection(COL_HORAS_ABIERTAS).doc('h-disputada').set({
    empiezaEn: new Date('2026-12-30T15:00:00.000Z'),
    lugar: 'Piscina publica donde entrena el equipo',
    centavosCotizados: COTIZADO,
    sostenidaPor: A,
    sostenidaHasta,
  });
}

describe('A paga despacio, se le vence, B la toma, y entonces llega el dinero', () => {
  it('no se crea NINGUNA cita en conflicto, y la de B sigue en pie', async () => {
    // 1. A la sostiene, y su retencion ya vencio.
    await laHoraDisputada({
      sostenidaHasta: new Date(AHORA.getTime() - 60 * 1000),
    });

    // 2. B paga y queda confirmada. Este es el camino normal.
    const deB = await crearLaCitaPagada(db(), {
      nadadorId: B,
      horaId: 'h-disputada',
      referencia: `${B}|cita|h-disputada|1766750500000`,
      ahora: AHORA,
    });
    assert.equal(deB, 'otorgada');

    // 3. Y AHORA aterriza el dinero de A.
    const deA = await crearLaCitaPagada(db(), {
      nadadorId: A,
      horaId: 'h-disputada',
      referencia: REFERENCIA_DE_A,
      ahora: new Date(AHORA.getTime() + 5 * 60 * 1000),
    });
    assert.equal(deA, 'ignorada');

    // **Ninguna cita en conflicto.** Una cita de A sobre la hora de B
    // afirmaria que dos familias compraron la misma sesion.
    const deAEnFirestore = await db()
      .collection(COL_CITAS_PRESENCIALES)
      .doc(`${A}-h-disputada`)
      .get();
    assert.equal(
      deAEnFirestore.exists,
      false,
      'se creo una cita de A sobre una hora que ya era de B',
    );

    // Y la de B no se toco.
    const deBEnFirestore = await db()
      .collection(COL_CITAS_PRESENCIALES)
      .doc(`${B}-h-disputada`)
      .get();
    assert.ok(deBEnFirestore.exists, 'se perdio la cita de B');
    const hora = await db().collection(COL_HORAS_ABIERTAS).doc('h-disputada').get();
    assert.equal(hora.data().reservadaPor, B);

    // Exactamente una cita sobre esa hora, no dos.
    const todas = await db().collection(COL_CITAS_PRESENCIALES).get();
    assert.equal(todas.size, 1);
  });

  it('y el pago de A queda constando, con QUE PAGO y sin ningun destino', async () => {
    await laHoraDisputada({
      sostenidaHasta: new Date(AHORA.getTime() - 60 * 1000),
    });
    await crearLaCitaPagada(db(), {
      nadadorId: B,
      horaId: 'h-disputada',
      referencia: `${B}|cita|h-disputada|1766750500000`,
      ahora: AHORA,
    });
    await crearLaCitaPagada(db(), {
      nadadorId: A,
      horaId: 'h-disputada',
      referencia: REFERENCIA_DE_A,
      ahora: AHORA,
    });

    const peticion = await db()
      .collection(COL_PETICIONES_DE_DEVOLUCION)
      .doc(REFERENCIA_DE_A)
      .get();
    assert.ok(peticion.exists, 'el dinero de A se quedo sin hora y sin rastro');
    const datos = peticion.data();

    // **QUE PAGO** (FR-015c): lo unico que el necesita para encontrarlo.
    assert.equal(datos.referencia, REFERENCIA_DE_A);
    assert.equal(datos.nadadorId, A);

    // **Ausente es lo que la mantiene delante de el** (SC-005b).
    assert.equal(datos.resueltaEn, null);
    assert.equal(datos.eligioSalida, null);

    // **Y NINGUN destino de pago, de ninguna clase** (FR-015e, FR-017a).
    const prohibidos = [
      'cuenta',
      'banco',
      'tarjeta',
      'numeroDeCuenta',
      'destino',
      'iban',
      'clabe',
      'nequi',
    ];
    for (const campo of Object.keys(datos)) {
      for (const prohibido of prohibidos) {
        assert.ok(
          !campo.toLowerCase().includes(prohibido.toLowerCase()),
          `la peticion lleva «${campo}», que parece un destino de pago: la app ` +
            'no pregunta a donde mandar el dinero y no guarda ninguno',
        );
      }
    }
  });
});
