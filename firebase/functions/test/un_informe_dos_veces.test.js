// **Un informe duplicado, UNA sola cita y UN solo cobro** (029, T025, FR-007).
//
// ## Lo que de verdad lo provee, y por que NO se altera
//
// La idempotencia ya existe: `anotarLaTransaccion` lleva clave por id de
// transaccion MAS estado, y descarta el par ya visto con `vistos.includes(...)`.
// **Esta suite afirma que es eso lo que lo provee**, y la 029 no lo toca.
//
// Wompi reintenta a los 30 minutos, a las 3 horas y a las 24, asi que un
// segundo credito se repartiria mucho despues de que nadie estuviera mirando.
//
// ## Y lo que esta suite NO puede afirmar
//
// Que el dinero de verdad se movio una sola vez por el importe correcto. Eso va
// con la revision aparte del primer cobro real en
// `docs/recorridos/2026-12-24-el-primer-cobro-real.md`.

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  anotarLaTransaccion,
  COL_HORAS_ABIERTAS,
  COL_CITAS_PRESENCIALES,
  COL_TRANSACCIONES,
  SUELO_PRESENCIAL,
} = require('../lib/suscripcion');

let app;
const AHORA = new Date('2026-12-26T12:00:00.000Z');
const COTIZADO = SUELO_PRESENCIAL + 15000;
const FICHA = 'ficha-ana';
const REFERENCIA = `${FICHA}|cita|h-uno|1766750400000`;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'un-informe-dos-veces');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const col of [COL_HORAS_ABIERTAS, COL_CITAS_PRESENCIALES, COL_TRANSACCIONES]) {
    const foto = await db().collection(col).get();
    await Promise.all(foto.docs.map((d) => d.ref.delete()));
  }
  await db().collection(COL_HORAS_ABIERTAS).doc('h-uno').set({
    empiezaEn: new Date('2026-12-30T15:00:00.000Z'),
    lugar: 'Piscina publica donde entrena el equipo',
    centavosCotizados: COTIZADO,
  });
});

/** El mismo evento aprobado, tal cual lo manda Wompi. */
const elEvento = () => ({
  event: 'transaction.updated',
  data: {
    transaction: {
      id: 't-uno',
      status: 'APPROVED',
      reference: REFERENCIA,
    },
  },
});

describe('el mismo informe dos veces', () => {
  it('produce UNA cita, y el segundo se descarta como repetida', async () => {
    const primera = await anotarLaTransaccion(db(), elEvento(), AHORA);
    assert.equal(primera, 'otorgada');

    const cita = await db()
      .collection(COL_CITAS_PRESENCIALES)
      .doc(`${FICHA}-h-uno`)
      .get();
    assert.ok(cita.exists, 'la cita pagada no se creo');

    // **El segundo informe.** Lo descarta la guarda que ya existia, y esta
    // afirmacion es lo que dice que es ESA la que lo provee.
    const segunda = await anotarLaTransaccion(db(), elEvento(), AHORA);
    assert.equal(segunda, 'repetida');

    // Y sigue habiendo exactamente una.
    const todas = await db().collection(COL_CITAS_PRESENCIALES).get();
    assert.equal(todas.size, 1, 'se creo mas de una cita con un solo pago');
  });

  it('la hora queda reservada una vez y no se vuelve a escribir', async () => {
    await anotarLaTransaccion(db(), elEvento(), AHORA);
    const antes = await db().collection(COL_HORAS_ABIERTAS).doc('h-uno').get();
    assert.equal(antes.data().reservadaPor, FICHA);

    const despues = new Date(AHORA.getTime() + 3 * 60 * 60 * 1000);
    assert.equal(await anotarLaTransaccion(db(), elEvento(), despues), 'repetida');

    const ahora = await db().collection(COL_HORAS_ABIERTAS).doc('h-uno').get();
    // La marca es la de la primera vez, no la del reintento de tres horas
    // despues: el reintento no volvio a actuar.
    assert.deepEqual(
      ahora.data().reservadaEn.toDate().getTime(),
      AHORA.getTime(),
    );
  });
});
