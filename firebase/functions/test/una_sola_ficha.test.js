/**
 * **Una persona acaba con UNA ficha, no con dos** (feature 028, FR-019, T028).
 *
 * ## El riesgo presupuestado de esta feature
 *
 * El recorrido del 2026-12-24 encontro un defecto que abarcaba dos features
 * enteras: la app escribia el id de la FICHA donde la regla compara
 * `request.auth.uid`, y 4175 pruebas Dart y 410 de reglas estaban verdes
 * encima, porque **todas pasaban un solo valor para los dos identificadores**.
 *
 * Aqui los dos de verdad difieren:
 *
 * - quien se da de alta sola: el id de ficha **es** su uid;
 * - una ficha que el crea: existe **antes** que cualquier cuenta, asi que su id
 *   **no puede** serlo;
 * - el enlace: `usuarios/{uid}.nadadorId`, cuya rama para una ficha anterior a
 *   la cuenta **nunca la habia escrito nada**. Esta feature es su primer
 *   escritor.
 *
 * Por eso las fixtures usan **valores visiblemente distintos**: su cuenta es
 * `u-ana`, su ficha es `ficha-ana`. Pasar uno donde va el otro rompe la prueba.
 *
 * Se ejecutan con:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  canjearElCodigo,
  emitirInvitacionPara,
} = require('../lib/comunidad');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'una-sola-ficha-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const coleccion of [
    'solicitudesDeIngreso',
    'nadadores',
    'comunidades',
    'usuarios',
  ]) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
});

const CUENTA_DEL_ENTRENADOR = 'e-uno';
// **Distintos a la vista, y esa es la linea mas importante de la feature.**
const CUENTA_DE_ANA = 'u-ana';
const FICHA_DE_ANA = 'ficha-ana';

async function sembrarLaFicha() {
  await db().collection('comunidades').doc(CUENTA_DEL_ENTRENADOR).set({
    entrenadorId: CUENTA_DEL_ENTRENADOR,
    nombre: 'Club Acuatico',
  });
  // La ficha que el creo: existe antes que su cuenta.
  await db().collection('nadadores').doc(FICHA_DE_ANA).set({
    nombre: 'Ana Maria Restrepo',
    categoria: 'precompetitivo',
    comunidadId: CUENTA_DEL_ENTRENADOR,
  });
}

describe('canjear ata la ficha que ya existe', () => {
  it('su cuenta queda apuntando a la ficha que el creo, no a una nueva', async () => {
    await sembrarLaFicha();
    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    await canjearElCodigo(db(), {
      cuentaId: CUENTA_DE_ANA,
      codigo: emitida.codigo,
    });

    const suya = await db().collection('usuarios').doc(CUENTA_DE_ANA).get();
    assert.equal(
      suya.data()?.nadadorId,
      FICHA_DE_ANA,
      'su cuenta tiene que apuntar a la ficha que el creo',
    );

    // **Y no hay una segunda.** Si canjear creara una ficha nueva, su cuenta
    // apuntaria a esa y la del entrenador se quedaria huerfana: dos fichas
    // para una persona, que es lo que la FR-019 prohibe.
    const fichas = await db().collection('nadadores').get();
    assert.equal(fichas.docs.length, 1, 'tiene que haber UNA ficha');
    assert.equal(fichas.docs[0].id, FICHA_DE_ANA);
  });

  it('y la pertenencia queda escrita en esa misma ficha', async () => {
    await sembrarLaFicha();
    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    await canjearElCodigo(db(), {
      cuentaId: CUENTA_DE_ANA,
      codigo: emitida.codigo,
    });

    const ficha = await db().collection('nadadores').doc(FICHA_DE_ANA).get();
    assert.equal(ficha.data()?.comunidadId, CUENTA_DEL_ENTRENADOR);
    assert.ok(ficha.data()?.miembroDesde, 'le falta desde cuando es miembro');
  });

  it('si su cuenta ya esta atada a OTRA ficha, el canje se niega', async () => {
    // Atarla aqui la dejaria con dos. El producto prefiere decir que no antes
    // que duplicarla en silencio.
    await sembrarLaFicha();
    await db()
      .collection('usuarios')
      .doc(CUENTA_DE_ANA)
      .set({ nadadorId: 'ficha-otra' });

    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    await assert.rejects(
      () =>
        canjearElCodigo(db(), {
          cuentaId: CUENTA_DE_ANA,
          codigo: emitida.codigo,
        }),
      (error) => {
        assert.equal(error.code, 'failed-precondition');
        assert.match(error.message, /ya esta atada a otra ficha|ya está atada a otra ficha/);
        return true;
      },
    );
  });

  it('canjear dos veces el mismo codigo no concede dos veces', async () => {
    await sembrarLaFicha();
    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    await canjearElCodigo(db(), {
      cuentaId: CUENTA_DE_ANA,
      codigo: emitida.codigo,
    });

    // La segunda vez el estado ya no es `esperando`, que es la puerta que el
    // otorgamiento tenia desde la 012 y que no se ha tocado.
    await assert.rejects(
      () =>
        canjearElCodigo(db(), {
          cuentaId: CUENTA_DE_ANA,
          codigo: emitida.codigo,
        }),
      (error) => {
        assert.ok(
          error.code === 'failed-precondition' || error.code === 'not-found',
          `codigo inesperado: ${error.code}`,
        );
        return true;
      },
    );
  });

  it('el id de ficha NO es el uid de ella, y eso se afirma', async () => {
    // Si alguien "simplificara" esto haciendo que la ficha use su uid, una
    // ficha creada antes de su cuenta seria imposible y la feature entera se
    // caeria. La afirmacion esta aqui para que se caiga la prueba primero.
    await sembrarLaFicha();
    assert.notEqual(
      FICHA_DE_ANA,
      CUENTA_DE_ANA,
      'los dos identificadores tienen que tener valores distintos (FR-020)',
    );

    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });
    const doc = await db()
      .collection('solicitudesDeIngreso')
      .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
      .get();

    assert.equal(doc.data()?.nadadorId, FICHA_DE_ANA);
    assert.notEqual(doc.data()?.nadadorId, CUENTA_DE_ANA);
    assert.equal(doc.data()?.codigo, emitida.codigo);
  });
});
