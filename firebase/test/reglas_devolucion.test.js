// **Las peticiones de devolucion** (029, T050).
//
// ## Los dos ejes y las dos direcciones
//
// Quien pregunta x de quien es la peticion. Las cuatro celdas, porque **una
// prueba que solo mueva un eje no mide nada**: esa trampa dejo hueca la T038 de
// la 025, la compuerta de la 026 y el control 10 de la 027.
//
// ## Y por que NO hay una celda de «ella la crea»
//
// La tarea T050 pedia que ella creara la suya. Al construirlo se midio que no
// puede ser: la FR-015c exige que la peticion identifique **QUE PAGO** se
// devuelve, y un cliente que pudiera escribir aqui nombraria cualquier
// referencia, la de otra familia incluida. El unico que sabe que un pago se
// quedo sin hora es el webhook. Asi que la crea el servidor y estas pruebas
// afirman que **ningun cliente la crea**, que es la version fuerte de lo que la
// tarea queria.

const { test, before, after, beforeEach } = require('node:test');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const { serverTimestamp } = require('firebase/firestore');
const fs = require('node:fs');
const path = require('node:path');

let entorno;

const COMUNIDAD = 'e-uno';
const CUENTA_DE_ANA = 'u-ana';
const CUENTA_DE_CAMILA = 'u-camila';
const REFERENCIA = 'u-ana|cita|h-uno|1766750400000';

before(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-natacion',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

after(async () => {
  await entorno.cleanup();
});

beforeEach(async () => {
  await entorno.clearFirestore();
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc(`usuarios/${CUENTA_DE_ANA}`).set({
      rol: 'nadador',
      comunidadId: COMUNIDAD,
      nadadorId: CUENTA_DE_ANA,
    });
    await db.doc(`usuarios/${CUENTA_DE_CAMILA}`).set({
      rol: 'nadador',
      comunidadId: COMUNIDAD,
      nadadorId: CUENTA_DE_CAMILA,
    });
    await db.doc('usuarios/e-uno').set({ rol: 'entrenador', comunidadId: COMUNIDAD });
    await db.doc(`nadadores/${CUENTA_DE_ANA}`).set({ nombre: 'A', comunidadId: COMUNIDAD });
    await db.doc(`nadadores/${CUENTA_DE_CAMILA}`).set({ nombre: 'C', comunidadId: COMUNIDAD });

    // La crea el SERVIDOR, que es la via que no pasa por reglas.
    await db.doc(`peticionesDeDevolucion/${REFERENCIA}`).set({
      nadadorId: CUENTA_DE_ANA,
      referencia: REFERENCIA,
      horaQueNoAlcanzo: 'h-uno',
      pedidaEn: new Date('2026-12-26T12:00:00.000Z'),
      resueltaEn: null,
      eligioSalida: null,
    });
  });
});

const comoAna = () =>
  entorno.authenticatedContext(CUENTA_DE_ANA, { rol: 'nadador' }).firestore();
const comoCamila = () =>
  entorno.authenticatedContext(CUENTA_DE_CAMILA, { rol: 'nadador' }).firestore();
const comoElEntrenador = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();

// --- Quien la lee: los dos ejes -------------------------------------------

test('ella lee la suya', async () => {
  // **La positiva hace falta**: contra una coleccion sin regla toda negativa
  // pasa por la razon equivocada.
  await assertSucceeds(comoAna().doc(`peticionesDeDevolucion/${REFERENCIA}`).get());
});

test('otra familia NO lee la suya', async () => {
  await assertFails(comoCamila().doc(`peticionesDeDevolucion/${REFERENCIA}`).get());
});

test('su entrenador la lee, porque es el quien devuelve', async () => {
  await assertSucceeds(
    comoElEntrenador().doc(`peticionesDeDevolucion/${REFERENCIA}`).get(),
  );
});

// --- Quien la escribe: nadie, desde el cliente -----------------------------

test('ella NO crea una peticion, ni la suya', async () => {
  // Es la version fuerte de la T050: una peticion que un cliente escribe puede
  // nombrar cualquier pago, y la FR-015c exige que nombre EL pago.
  await assertFails(
    comoAna().doc('peticionesDeDevolucion/inventada').set({
      nadadorId: CUENTA_DE_ANA,
      referencia: REFERENCIA,
      horaQueNoAlcanzo: 'h-uno',
      pedidaEn: serverTimestamp(),
      resueltaEn: null,
      eligioSalida: null,
    }),
  );
});

test('y mucho menos la de otra familia', async () => {
  await assertFails(
    comoCamila().doc('peticionesDeDevolucion/robada').set({
      nadadorId: CUENTA_DE_ANA,
      referencia: REFERENCIA,
      horaQueNoAlcanzo: 'h-uno',
      pedidaEn: serverTimestamp(),
      resueltaEn: null,
      eligioSalida: null,
    }),
  );
});

test('ella NO se marca su propia devolucion como resuelta', async () => {
  // Si pudiera, una devolucion dejaria de deberse sin haberse hecho.
  await assertFails(
    comoAna().doc(`peticionesDeDevolucion/${REFERENCIA}`).update({
      resueltaEn: serverTimestamp(),
    }),
  );
});

test('ni el entrenador la cierra desde el cliente: la cierra el servidor', async () => {
  await assertFails(
    comoElEntrenador().doc(`peticionesDeDevolucion/${REFERENCIA}`).update({
      resueltaEn: serverTimestamp(),
    }),
  );
});

test('y nadie la borra: borrarla es la forma mas rapida de no deberla', async () => {
  await assertFails(comoAna().doc(`peticionesDeDevolucion/${REFERENCIA}`).delete());
  await assertFails(
    comoElEntrenador().doc(`peticionesDeDevolucion/${REFERENCIA}`).delete(),
  );
});
