/**
 * **Quien acepta una invitacion es ELLA, y la puerta se puede medir**
 * (feature 028, control 4).
 *
 * ## Por que existe este archivo
 *
 * El control 4 —quitar la puerta de ella en `aceptarInvitacion`— **NO
 * disparo**. La causa no era codigo malo: la puerta vivia dentro del `onCall` y
 * ninguna prueba la alcanzaba. Es exactamente lo que la 019 midio tres veces:
 * **un control que no dispara suele ser una prueba ciega**. Se exporto
 * `soloEllaMisma` y se escribio esto, y entonces si disparo.
 *
 * ## Lo que la puerta tiene que impedir
 *
 * Que alguien resuelva una ficha que no es suya. El enlace es
 * `usuarios/{uid}.nadadorId` y **nada mas**: tratar el uid como si fuera el id
 * de ficha es el defecto que el recorrido del 2026-12-24 encontro, con 4175
 * pruebas Dart y 410 de reglas verdes encima.
 *
 * Se ejecutan con:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const { soloEllaMisma } = require('../lib/comunidad');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'puerta-de-ella-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  const existentes = await db().collection('usuarios').get();
  await Promise.all(existentes.docs.map((d) => d.ref.delete()));
});

// **Distintos a la vista**, siempre (FR-020).
const CUENTA_DE_ANA = 'u-ana';
const FICHA_DE_ANA = 'ficha-ana';

describe('la puerta de ella', () => {
  it('devuelve SU ficha, leida del enlace de su cuenta', async () => {
    // La positiva primero: sin ella, las negativas pasarian contra una puerta
    // que lo niega todo.
    await db()
      .collection('usuarios')
      .doc(CUENTA_DE_ANA)
      .set({ nadadorId: FICHA_DE_ANA });

    const ficha = await soloEllaMisma(db(), { uid: CUENTA_DE_ANA });
    assert.equal(ficha, FICHA_DE_ANA);
    assert.notEqual(ficha, CUENTA_DE_ANA, 'la ficha NO es la cuenta');
  });

  it('sin entrar, no pasa', async () => {
    await assert.rejects(
      () => soloEllaMisma(db(), null),
      (e) => e.code === 'unauthenticated',
    );
  });

  it('una cuenta SIN ficha no resuelve a su propio uid', async () => {
    // **La que derrota al control 4.** Si la puerta cayera al uid, cualquiera
    // con cuenta resolveria una ficha —la suya inventada— y podria aceptar una
    // invitacion que no es suya. Es el defecto del 2026-12-24 exacto.
    await db().collection('usuarios').doc(CUENTA_DE_ANA).set({ nombre: 'Ana' });

    await assert.rejects(
      () => soloEllaMisma(db(), { uid: CUENTA_DE_ANA }),
      (e) => e.code === 'failed-precondition',
      'una cuenta sin ficha NO puede aceptar nada',
    );
  });

  it('una cuenta que no existe tampoco', async () => {
    await assert.rejects(
      () => soloEllaMisma(db(), { uid: 'u-desconocida' }),
      (e) => e.code === 'failed-precondition',
    );
  });

  it('cada cuenta resuelve la SUYA y no la de otra', async () => {
    // Los dos ejes varian: dos cuentas distintas, dos fichas distintas.
    await db()
      .collection('usuarios')
      .doc(CUENTA_DE_ANA)
      .set({ nadadorId: FICHA_DE_ANA });
    await db()
      .collection('usuarios')
      .doc('u-sara')
      .set({ nadadorId: 'ficha-sara' });

    assert.equal(await soloEllaMisma(db(), { uid: CUENTA_DE_ANA }), FICHA_DE_ANA);
    assert.equal(await soloEllaMisma(db(), { uid: 'u-sara' }), 'ficha-sara');
  });
});
