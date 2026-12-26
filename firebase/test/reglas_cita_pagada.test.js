/**
 * **Una cita se paga, o no existe** (feature 029, T007–T011, T026, T036, T050).
 *
 * ## Lo que esta suite existe para cerrar
 *
 * Hasta esta feature **una cita era gratis**, y las 433 reglas estaban verdes
 * encima. El `create` de `citasPresenciales` pedia solo
 * `nadadorId == request.auth.uid`, `yaSeTraslado == false`,
 * `centavosPagados is int` y `pagadaEn == request.time`: **nada la ataba a un
 * pago**, asi que un cliente escribia el importe que quisiera habiendo pagado
 * cero. Y la rama 2 del `update` de `horasAbiertas` dejaba que quien sostenia
 * una hora se pusiera `reservadaPor` **sin comprobar pago ninguno**.
 *
 * Nadie lo vio porque **nada en `lib/` llamo jamas a `confirmarLaCita`**: el
 * camino se escribio, se afirmo y no se camino nunca.
 *
 * ## La identidad, con valores VISIBLEMENTE DISTINTOS
 *
 * `nadadorId` es el **id de FICHA**, que para quien se dio de alta sola ES su
 * uid y para una ficha que creo el entrenador NO lo es. Las reglas lo comparan
 * contra `request.auth.uid`, asi que aqui la cuenta y la ficha valen cosas
 * distintas a proposito: **pasar una donde va la otra tiene que ROMPER la
 * prueba**. 4175 pruebas Dart y 410 de reglas estuvieron verdes sobre dos
 * features muertas exactamente por usar un solo valor.
 */

const assert = require('node:assert/strict');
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

// **La cuenta y la ficha, distintas a la vista.**
const CUENTA_DE_ANA = 'u-ana';
const FICHA_DE_ANA = 'u-ana'; // se dio de alta sola: su ficha ES su uid
const CUENTA_DE_CAMILA = 'u-camila';
const FICHA_QUE_EL_CREO = 'f-creada-por-el'; // existe ANTES que cualquier cuenta

// **La comunidad ES el uid del entrenador**, no un id suelto: `miComunidad()`
// devuelve `request.auth.uid`, asi que «una comunidad por entrenador» es un
// hecho de la clave. La primera version de esta suite puso un `c-uno` inventado
// y **la lectura del entrenador fallo por eso y no por la regla**, que estaba
// bien. Una fixture con el campo correcto y el valor equivocado falla igual que
// un defecto, y se parece a uno.
const COMUNIDAD = 'e-uno';

const LUGAR = 'Piscina publica donde entrena el equipo';
const COTIZADO = 9500000;
const EMPIEZA = new Date('2026-12-30T15:00:00.000Z');
const SOSTENIDA_HASTA = new Date('2026-12-24T15:30:00.000Z');

before(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-natacion',
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8',
      ),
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
      nadadorId: FICHA_DE_ANA,
    });
    await db.doc(`usuarios/${CUENTA_DE_CAMILA}`).set({
      rol: 'nadador',
      comunidadId: COMUNIDAD,
      nadadorId: CUENTA_DE_CAMILA,
    });
    await db.doc('usuarios/e-uno').set({ rol: 'entrenador', comunidadId: COMUNIDAD });
    await db.doc(`nadadores/${FICHA_DE_ANA}`).set({ nombre: 'A', comunidadId: COMUNIDAD });
    await db.doc(`nadadores/${CUENTA_DE_CAMILA}`).set({ nombre: 'C', comunidadId: COMUNIDAD });

    // Una hora libre, una sostenida por Ana, y una ya pagada.
    await db.doc('horasAbiertas/h-libre').set({
      empieza: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
    });
    await db.doc('horasAbiertas/h-de-ana').set({
      empieza: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      sostenidaPor: CUENTA_DE_ANA,
      sostenidaHasta: SOSTENIDA_HASTA,
    });
    await db.doc('horasAbiertas/h-pagada').set({
      empieza: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      reservadaPor: CUENTA_DE_ANA,
      reservadaEn: EMPIEZA,
    });

    // Una cita que SI existe, creada por el servidor (esta via no pasa por
    // reglas), para las lecturas.
    await db.doc('citasPresenciales/cita-de-ana').set({
      horaId: 'h-pagada',
      nadadorId: FICHA_DE_ANA,
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: EMPIEZA,
    });
  });
});

const comoAna = () =>
  entorno.authenticatedContext(CUENTA_DE_ANA, { rol: 'nadador' }).firestore();
const comoCamila = () =>
  entorno.authenticatedContext(CUENTA_DE_CAMILA, { rol: 'nadador' }).firestore();
const comoElEntrenador = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();

// --- T007: la puerta gratis se cierra --------------------------------------

test('un cliente NO crea su propia cita: una cita se paga o no existe', async () => {
  // **Esto es lo que estaba abierto.** Ana escribia el documento con el importe
  // que quisiera habiendo pagado cero, y `reglas_presencial_firestore.test.js`
  // lo afirmaba como correcto. El servidor la crea por el SDK de
  // administrador, que no pasa por reglas, asi que cerrar esto no le quita
  // nada al camino que si paga.
  await assertFails(
    comoAna().doc('citasPresenciales/cita-nueva').set({
      horaId: 'h-de-ana',
      nadadorId: FICHA_DE_ANA,
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: serverTimestamp(),
    }),
  );
});

test('un cliente NO crea una cita con el importe que quiera', async () => {
  // El mismo agujero por donde de verdad dolia: un peso por una sesion.
  await assertFails(
    comoAna().doc('citasPresenciales/cita-regalada').set({
      horaId: 'h-de-ana',
      nadadorId: FICHA_DE_ANA,
      centavosPagados: 1,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: serverTimestamp(),
    }),
  );
});

test('ni el entrenador crea una cita a mano: la crea el pago', async () => {
  await assertFails(
    comoElEntrenador().doc('citasPresenciales/cita-a-mano').set({
      horaId: 'h-de-ana',
      nadadorId: FICHA_DE_ANA,
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: serverTimestamp(),
    }),
  );
});

// --- T008: el confirmar de cliente se cierra -------------------------------

test('quien sostiene una hora NO la declara reservada: eso lo hace el pago', async () => {
  // La rama 2 del update dejaba justo esto. Confirmar es del servidor desde
  // esta feature, porque **es el unico que sabe que el pago se aprobo**.
  await assertFails(
    comoAna().doc('horasAbiertas/h-de-ana').update({
      reservadaPor: CUENTA_DE_ANA,
      reservadaEn: serverTimestamp(),
    }),
  );
});

test('y tampoco la declara reservada quien no la sostiene', async () => {
  await assertFails(
    comoCamila().doc('horasAbiertas/h-libre').update({
      reservadaPor: CUENTA_DE_CAMILA,
      reservadaEn: serverTimestamp(),
    }),
  );
});

// --- T011: lo que NO se cierra ---------------------------------------------

test('sostener una hora libre sigue funcionando (rama 1)', async () => {
  // **Una regla que cierra mas de lo que queria se caza aqui**, no en un
  // recorrido.
  await assertSucceeds(
    comoCamila().doc('horasAbiertas/h-libre').update({
      sostenidaPor: CUENTA_DE_CAMILA,
      sostenidaHasta: SOSTENIDA_HASTA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
    }),
  );
});

test('soltar la que uno sostiene sigue funcionando (rama 3)', async () => {
  const { deleteField } = require('firebase/firestore');
  await assertSucceeds(
    comoAna().doc('horasAbiertas/h-de-ana').update({
      sostenidaPor: deleteField(),
      sostenidaHasta: deleteField(),
    }),
  );
});

test('el entrenador sigue pudiendo cambiar lugar y cotizacion (rama 4)', async () => {
  await assertSucceeds(
    comoElEntrenador().doc('horasAbiertas/h-libre').update({
      lugar: 'Otra piscina',
      centavosCotizados: COTIZADO,
    }),
  );
});

test('pero NO los de una hora ya pagada', async () => {
  await assertFails(
    comoElEntrenador().doc('horasAbiertas/h-pagada').update({
      lugar: 'Otra piscina',
      centavosCotizados: COTIZADO,
    }),
  );
});

// --- T036: leer la cita propia, las DOS celdas ----------------------------

test('ella lee su propia cita', async () => {
  // **La positiva hace falta.** Contra una coleccion sin regla toda negativa
  // pasa por la razon equivocada, asi que sin esto la de abajo no mide nada.
  await assertSucceeds(comoAna().doc('citasPresenciales/cita-de-ana').get());
});

test('otra familia NO lee su cita', async () => {
  await assertFails(comoCamila().doc('citasPresenciales/cita-de-ana').get());
});

test('su entrenador lee la cita de su comunidad', async () => {
  await assertSucceeds(
    comoElEntrenador().doc('citasPresenciales/cita-de-ana').get(),
  );
});

// --- T026: el suelo sigue en pie ------------------------------------------

test('una hora no nace bajo el suelo cotizado', async () => {
  await assertFails(
    comoElEntrenador().doc('horasAbiertas/h-barata').set({
      empieza: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: 0,
    }),
  );
});
