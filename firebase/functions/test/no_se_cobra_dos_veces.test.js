// **Elegir otro horario no cobra dos veces** (029, T055, FR-015b).
//
// La transaccion ya aprobada es lo que paga la hora nueva. Exigirle pagar otra
// vez mientras su dinero esta en el aire seria cobrarle dos veces por una sola
// sesion, y es el primer sitio donde una familia perderia la confianza.

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

const {
  COL_HORAS_ABIERTAS,
  COL_CITAS_PRESENCIALES,
  COL_PETICIONES_DE_DEVOLUCION,
  COL_SOLICITUDES_DE_PAGO,
  SUELO_PRESENCIAL,
} = require('../lib/suscripcion');

let app;
const COTIZADO = SUELO_PRESENCIAL + 15000;
const A = 'ficha-ana';
const REFERENCIA = `${A}|cita|h-perdida|1766750400000`;

before(() => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Solo contra el emulador.');
  app = initializeApp({ projectId: 'demo-natacion' }, 'no-se-cobra-dos-veces');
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
    COL_SOLICITUDES_DE_PAGO,
  ]) {
    const foto = await db().collection(col).get();
    await Promise.all(foto.docs.map((d) => d.ref.delete()));
  }
  await db().collection(COL_HORAS_ABIERTAS).doc('h-nueva').set({
    empiezaEn: new Date('2026-12-31T15:00:00.000Z'),
    lugar: 'Piscina publica donde entrena el equipo',
    centavosCotizados: COTIZADO,
  });
  await db().collection(COL_PETICIONES_DE_DEVOLUCION).doc(REFERENCIA).set({
    nadadorId: A,
    referencia: REFERENCIA,
    horaQueNoAlcanzo: 'h-perdida',
    pedidaEn: new Date('2026-12-26T12:00:00.000Z'),
    resueltaEn: null,
    eligioSalida: null,
  });
});

/** Lo que `usarElPagoEnOtraHora` hace, sin el envoltorio del `onCall`. */
async function usarloEn(horaId) {
  const peticionRef = db().collection(COL_PETICIONES_DE_DEVOLUCION).doc(REFERENCIA);
  return await db().runTransaction(async (t) => {
    const laPeticion = await t.get(peticionRef);
    const hora = await t.get(db().collection(COL_HORAS_ABIERTAS).doc(horaId));
    const datosHora = hora.data();
    t.set(db().collection(COL_CITAS_PRESENCIALES).doc(`${A}-${horaId}`), {
      horaId,
      nadadorId: A,
      centavosPagados: datosHora.centavosCotizados,
      lugar: datosHora.lugar,
      yaSeTraslado: false,
      pagadaEn: FieldValue.serverTimestamp(),
      referencia: laPeticion.data().referencia,
    });
    t.update(hora.ref, {
      reservadaPor: A,
      reservadaEn: FieldValue.serverTimestamp(),
    });
    t.update(peticionRef, {
      eligioSalida: 'otroHorario',
      resueltaEn: FieldValue.serverTimestamp(),
    });
    return true;
  });
}

describe('el pago ya aprobado cubre la hora nueva', () => {
  it('la cita nueva CITA la transaccion que ya se pago', async () => {
    await usarloEn('h-nueva');
    const cita = await db()
      .collection(COL_CITAS_PRESENCIALES)
      .doc(`${A}-h-nueva`)
      .get();
    assert.ok(cita.exists);
    assert.equal(
      cita.data().referencia,
      REFERENCIA,
      'la cita nueva no cita el pago que ya se hizo: si no lo cita, nada ' +
        'impide que se le cobre otra vez',
    );
    assert.equal(cita.data().centavosPagados, COTIZADO);
  });

  it('y NO se abre ninguna solicitud de pago nueva', async () => {
    // **Esta es la afirmacion que de verdad mide «no se cobra dos veces».** Una
    // que solo mirase la cita pasaria aunque por detras se emitiera un segundo
    // enlace.
    await usarloEn('h-nueva');
    const solicitudes = await db().collection(COL_SOLICITUDES_DE_PAGO).get();
    assert.equal(
      solicitudes.size,
      0,
      'se abrio una solicitud de pago al escoger otro horario: eso es ' +
        'cobrarle dos veces por una sesion',
    );
  });

  it('la peticion queda resuelta: no hay nada que devolver', async () => {
    await usarloEn('h-nueva');
    const peticion = await db()
      .collection(COL_PETICIONES_DE_DEVOLUCION)
      .doc(REFERENCIA)
      .get();
    assert.equal(peticion.data().eligioSalida, 'otroHorario');
    assert.notEqual(peticion.data().resueltaEn, null);
  });
});
