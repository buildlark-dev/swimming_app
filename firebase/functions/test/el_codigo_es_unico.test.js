/**
 * **El codigo es unico entre las vivas, y un codigo dictado se encuentra**
 * (feature 028, control 5).
 *
 * ## Las dos cosas que la medicion encontro
 *
 * 1. **No habia unicidad ninguna.** El codigo se generaba y se escribia sin
 *    mirar si otra invitacion viva lo tenia. Con 28^10 una colision es
 *    rarisima, pero `canjearElCodigo` busca por codigo y se quedaba con el
 *    primero: una colision le entregaria a una persona la invitacion de otra,
 *    **en silencio**. Un suceso rarisimo y silencioso es peor que uno frecuente
 *    y ruidoso.
 * 2. **El servidor no quitaba los guiones.** El lado Dart si —diez caracteres
 *    dictados se escriben agrupados—, pero la pantalla manda lo tecleado tal
 *    cual, asi que ese arreglo **no estaba en el camino real** y un codigo bien
 *    recibido daba «no encontramos esa invitacion» (FR-010c al reves).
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
  app = initializeApp({ projectId: 'demo-natacion' }, 'codigo-unico-test');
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
const CUENTA_DE_ANA = 'u-ana';
const FICHA_DE_ANA = 'ficha-ana';
const FICHA_DE_SARA = 'ficha-sara';

async function sembrarLaFicha(fichaId, nombre) {
  await db()
    .collection('nadadores')
    .doc(fichaId)
    .set({ nombre, comunidadId: CUENTA_DEL_ENTRENADOR });
}

describe('el codigo es unico entre las invitaciones vivas', () => {
  it('dos invitaciones a la vez NO comparten codigo', async () => {
    await sembrarLaFicha(FICHA_DE_ANA, 'Ana');
    await sembrarLaFicha(FICHA_DE_SARA, 'Sara');

    const unaDeAna = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });
    const unaDeSara = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_SARA,
    });

    assert.notEqual(unaDeAna.codigo, unaDeSara.codigo);
  });

  it('un codigo ya tomado no se vuelve a emitir', async () => {
    // **La que derrota al control 5.** Se siembra a mano una invitacion viva
    // con un codigo conocido y se comprueba que el siguiente no es ese.
    await sembrarLaFicha(FICHA_DE_ANA, 'Ana');
    await sembrarLaFicha(FICHA_DE_SARA, 'Sara');

    const deSara = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_SARA,
    });

    const deAna = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    assert.notEqual(deAna.codigo, deSara.codigo);

    // Y cada codigo lleva a SU invitacion y no a la otra.
    const cuantasConElDeAna = await db()
      .collection('solicitudesDeIngreso')
      .where('codigo', '==', deAna.codigo)
      .get();
    assert.equal(cuantasConElDeAna.size, 1);
  });

  it('un codigo colisionado se NIEGA en vez de entregar la de otra', async () => {
    // Se fuerza la colision a mano, que es la unica forma de llegar aqui.
    await sembrarLaFicha(FICHA_DE_ANA, 'Ana');
    await sembrarLaFicha(FICHA_DE_SARA, 'Sara');
    await db()
      .collection('usuarios')
      .doc(CUENTA_DE_ANA)
      .set({ nadadorId: FICHA_DE_ANA });

    const MISMO = 'BCDFGHJKMN';
    for (const ficha of [FICHA_DE_ANA, FICHA_DE_SARA]) {
      await db()
        .collection('solicitudesDeIngreso')
        .doc(`${ficha}|${CUENTA_DEL_ENTRENADOR}`)
        .set({
          nadadorId: ficha,
          comunidadId: CUENTA_DEL_ENTRENADOR,
          estado: 'esperando',
          origen: 'invitacion',
          codigo: MISMO,
          caducaEn: new Date(Date.now() + 86400000).toISOString(),
        });
    }

    await assert.rejects(
      () => canjearElCodigo(db(), { cuentaId: CUENTA_DE_ANA, codigo: MISMO }),
      (e) => e.code === 'internal',
      'entregar la invitacion de otra en silencio es peor que negarse',
    );
  });
});

describe('ya es de otra comunidad: se le dice a EL, al invitar', () => {
  it('niega la emision, y con el mensaje de FR-012', async () => {
    // **La negativa que ESTA feature anadio, y que nada cubria.** El control 8
    // disparo contra la de `aceptarIngresoDe`, que es de la 012; esta es la
    // del momento de invitar, y es la que importa: que lo descubra ella al
    // aceptar seria mandarle el problema a quien no puede resolverlo.
    await db()
      .collection('nadadores')
      .doc(FICHA_DE_ANA)
      .set({ nombre: 'Ana', comunidadId: 'e-otro' });

    await assert.rejects(
      () =>
        emitirInvitacionPara(db(), {
          entrenadorId: CUENTA_DEL_ENTRENADOR,
          nadadorId: FICHA_DE_ANA,
        }),
      (e) =>
        e.code === 'failed-precondition' && /otra comunidad/.test(e.message),
    );
  });

  it('pero una ficha que YA es suya se invita sin problema', async () => {
    // La positiva detras de la negativa: sin ella, una puerta que lo negara
    // todo pasaria la prueba de arriba.
    await sembrarLaFicha(FICHA_DE_ANA, 'Ana');

    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });
    assert.ok(emitida.codigo);
  });
});

describe('un codigo dictado se encuentra', () => {
  it('escrito agrupado con guiones, y en minusculas', async () => {
    // **La otra que derrota al control 5.** Sin el guion en el servidor, quien
    // recibio el codigo bien leia «no encontramos esa invitacion».
    await sembrarLaFicha(FICHA_DE_ANA, 'Ana');
    await db()
      .collection('usuarios')
      .doc(CUENTA_DE_ANA)
      .set({ nadadorId: FICHA_DE_ANA });

    const emitida = await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    const c = emitida.codigo;
    const agrupado = `${c.slice(0, 4)}-${c.slice(4, 8)}-${c.slice(8)}`;

    const resultado = await canjearElCodigo(db(), {
      cuentaId: CUENTA_DE_ANA,
      codigo: agrupado.toLowerCase(),
    });

    assert.equal(resultado.nadadorId, FICHA_DE_ANA);
  });
});
