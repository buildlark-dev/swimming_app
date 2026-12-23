// FR-018 y FR-017b — ningun video sobrevive, por ninguno de los dos caminos.
//
// ## Lo que esta prueba existe para impedir
//
// El defecto recurrente de este proyecto en su forma mas cara: **dos
// borradores que no se conocen**. Una familia pide que se borre todo y los
// videos se quedan.
//
// Asi que aqui se comprueban los DOS caminos que destruyen videos, y que los
// dos pasan por la MISMA funcion:
//
//   1. `suprimirDatosDe` — el «borrame todo» de la feature 004.
//   2. `destruirSusVideos` — la revocacion del alcance (FR-017b).
//
// Si alguien construyera un tercer camino que no llamara a esta funcion, esta
// suite no lo cazaria; lo que si caza es que uno de estos dos deje de hacerlo.
//
// ## FR-017b es una LECTURA de la spec, no una respuesta del entrenador
//
// El 2026-12-22 el contesto sobre BORRAR: que destruye en vez de apartar. No
// se le pregunto por REVOCAR. La spec dedujo que revocar destruye tambien lo
// ya guardado. Si el lo tumba, lo que cambia es la llamada en `revocar`, y
// esta prueba con ella.
//
// ## Los bytes no se comprueban aqui, y se dice
//
// El emulador de Storage de estas pruebas no tiene bucket con contenido
// sembrado por esta suite. Lo que se afirma es que **el documento se va**, que
// es lo que hace que el video deje de existir: sin documento, la regla de
// Storage niega la lectura a todo el mundo y el ciclo de vida del bucket se
// lleva los bytes por edad. La destruccion de los bytes se comprueba en
// `test/reglas_video_storage.test.js` («ella borra su propio video») y, de
// extremo a extremo, en el recorrido comun de las features 019 a 022.

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  suprimirDatosDe,
  destruirSusVideos,
} = require('../lib/datos_personales');

const PROYECTO = 'demo-natacion';
const VIDEOS = 'videos';

let app;
let db;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Estas pruebas necesitan el emulador de Firestore. Corre `npm test`.'
  );
  app = initializeApp({ projectId: PROYECTO }, 'suprimir-los-videos');
  db = getFirestore(app);
});

after(async () => {
  if (app) await deleteApp(app);
});

const UID = 'u-ana';
const OTRA = 'u-camila';

async function sembrar() {
  await db.collection('usuarios').doc(UID).set({ nadadorId: UID });
  await db.collection('nadadores').doc(UID).set({ comunidadId: 'e-uno' });

  await db.collection(VIDEOS).doc('v-uno').set({
    nadadorId: UID,
    peticionId: `${UID}|plan-1|s1`,
    subidoEn: new Date('2026-12-20T10:00:00.000Z'),
    terminaEn: new Date('2027-03-20T10:00:00.000Z'),
  });
  await db.collection(VIDEOS).doc('v-dos').set({
    nadadorId: UID,
    peticionId: `${UID}|plan-1|s2`,
    subidoEn: new Date('2026-12-21T10:00:00.000Z'),
    terminaEn: new Date('2027-03-21T10:00:00.000Z'),
  });

  // **El de otra nadadora.** Lo que impide que estas pruebas pasen borrandolo
  // todo: si el barrido se llevara los videos de todas, esta suite lo dice.
  await db.collection(VIDEOS).doc('v-de-camila').set({
    nadadorId: OTRA,
    peticionId: `${OTRA}|plan-9|s1`,
    subidoEn: new Date('2026-12-20T10:00:00.000Z'),
    terminaEn: new Date('2027-03-20T10:00:00.000Z'),
  });
}

async function cuantosLeQuedan(nadadorId) {
  const suyos = await db
    .collection(VIDEOS)
    .where('nadadorId', '==', nadadorId)
    .get();
  return suyos.size;
}

beforeEach(async () => {
  for (const col of ['usuarios', 'nadadores', VIDEOS]) {
    const todos = await db.collection(col).get();
    await Promise.all(todos.docs.map((d) => d.ref.delete()));
  }
  await sembrar();
});

describe('el «borrame todo» se lleva los videos', () => {
  it('siembra lo que va a mirar', async () => {
    // La lección de la 017, en el servidor: antes de afirmar que algo se fue,
    // comprobar que estaba. Sin esto, un barrido que no corriera pasaria.
    assert.equal(await cuantosLeQuedan(UID), 2);
    assert.equal(await cuantosLeQuedan(OTRA), 1);
  });

  it('despues de suprimir, no le queda ninguno', async () => {
    const resultado = await suprimirDatosDe(db, UID);

    assert.equal(await cuantosLeQuedan(UID), 0);
    // Y lo cuenta, porque quien ejerce el borrado tiene derecho a que le digan
    // que se fue, y un video de su hija no es un detalle.
    assert.equal(resultado.videosDestruidos, 2);
  });

  it('y NO se lleva los de otra nadadora', async () => {
    // Esta es la que impide que la de arriba pase borrandolo todo.
    await suprimirDatosDe(db, UID);

    assert.equal(await cuantosLeQuedan(OTRA), 1);
  });
});

describe('revocar el alcance destruye lo ya guardado (FR-017b)', () => {
  it('por la MISMA funcion que el «borrame todo»', async () => {
    const cuantos = await destruirSusVideos(db, UID);

    assert.equal(cuantos, 2);
    assert.equal(await cuantosLeQuedan(UID), 0);
  });

  it('y tampoco toca los de otra', async () => {
    await destruirSusVideos(db, UID);

    assert.equal(await cuantosLeQuedan(OTRA), 1);
  });

  it('revocar dos veces no falla', async () => {
    // Un acudiente que pulsa dos veces no tiene por que ver un error.
    await destruirSusVideos(db, UID);
    assert.equal(await destruirSusVideos(db, UID), 0);
  });
});
