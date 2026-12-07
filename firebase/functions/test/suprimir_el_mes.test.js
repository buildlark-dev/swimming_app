// S8 y FR-034a — borrar la cuenta borra el mes, **sin residuo que cuente**.
//
// FR-034 pide contar el mes de demostracion **por cuenta**, y prohibe guardar
// ningun identificador que sobreviva a la supresion para poder contarlo. Las
// dos cosas salen de la misma decision: el identificador del documento es el de
// la nadadora, asi que el mes **es** la cuenta. No hay contador, no hay lista de
// correos ya usados, no hay huella del dispositivo.
//
// FR-034a dice en voz alta lo que eso implica: quien borra su cuenta y crea
// otra recibe otro mes de prueba, **y se acepta**. La alternativa es guardar
// algo que sobreviva a la supresion, y eso convertiria el derecho al borrado del
// principio V en un borrado con asterisco.
//
// Lo que esta prueba vigila es que la subcoleccion tambien se vaya. Un mes
// borrado con sus veintiocho dias de sesiones debajo deja justo lo que FR-034a
// prohibe: rastro de ella, en el servidor, despues de haberse ido.

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const { suprimirDatosDe } = require('../lib/datos_personales');

const PROYECTO = 'demo-natacion';
const MESES = 'mesesDeDemostracion';

let app;
let db;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Estas pruebas necesitan el emulador de Firestore. Corre `npm test`.'
  );
  app = initializeApp({ projectId: PROYECTO }, 'suprimir-el-mes');
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

async function limpiar() {
  for (const coleccion of ['usuarios', 'nadadores', MESES, 'registros']) {
    const docs = await db.collection(coleccion).get();
    for (const d of docs.docs) {
      const sesiones = await d.ref.collection('sesiones').get();
      await Promise.all(sesiones.docs.map((s) => s.ref.delete()));
      await d.ref.delete();
    }
  }
}

beforeEach(limpiar);

/** Su cuenta, con su mes de prueba y las sesiones de las cuatro semanas. */
async function sembrarConSuMes({
  uid = 'u-ana',
  nadadorId = 'n-ana',
  sesiones = 12,
} = {}) {
  await db.collection('usuarios').doc(uid).set({
    nombre: 'Ana Maria Restrepo',
    nadadorId,
  });
  await db.collection('nadadores').doc(nadadorId).set({
    nombre: 'Ana Maria Restrepo',
    categoria: 'precompetitivo',
  });

  await db.collection(MESES).doc(nadadorId).set({
    nadadorId,
    estructuraId: 'demo-pre-base',
    estructuraVersion: 1,
    confirmadaPor: 'Sebastian Gallon',
    empieza: '2026-12-07',
    longitudPiscina: 25,
  });

  for (let i = 1; i <= sesiones; i++) {
    await db
      .collection(MESES)
      .doc(nadadorId)
      .collection('sesiones')
      .doc(`s-${String(i).padStart(3, '0')}`)
      .set({ fecha: '2026-12-07', microcicloId: 'mc-1' });
  }
}

describe('la supresion se lleva el mes de demostracion', () => {
  it('EL CONTROL: antes de suprimir, el mes y sus sesiones estan', async () => {
    // Sin esto, todo lo que sigue pasaria contra una siembra que no sembro
    // nada, que es el defecto que la feature 012 midio.
    await sembrarConSuMes();

    assert.equal((await db.collection(MESES).doc('n-ana').get()).exists, true);
    assert.equal(
      (await db.collection(MESES).doc('n-ana').collection('sesiones').get())
        .size,
      12
    );
  });

  it('el documento del mes desaparece', async () => {
    await sembrarConSuMes();

    await suprimirDatosDe(db, 'u-ana', { borrarCuenta: false });

    assert.equal((await db.collection(MESES).doc('n-ana').get()).exists, false);
  });

  it('y sus sesiones tambien, que es lo que se olvida', async () => {
    // **Borrar un documento de Firestore NO borra sus subcolecciones.** El
    // documento desaparece de las consultas y las sesiones siguen ahi, con sus
    // fechas y sus identificadores: exactamente el residuo que FR-034a prohibe.
    await sembrarConSuMes();

    await suprimirDatosDe(db, 'u-ana', { borrarCuenta: false });

    const sesiones = await db
      .collection(MESES)
      .doc('n-ana')
      .collection('sesiones')
      .get();
    assert.equal(sesiones.size, 0);
  });

  it('lo dice en lo que devuelve', async () => {
    // Quien ejerce el derecho tiene derecho a saber que se borro.
    await sembrarConSuMes();

    const resultado = await suprimirDatosDe(db, 'u-ana', {
      borrarCuenta: false,
    });

    assert.equal(resultado.mesDeDemostracionEliminado, true);
    assert.equal(resultado.sesionesDelMesEliminadas, 12);
  });

  it('y con un mes de cuatro semanas enteras, igual', async () => {
    // Cuarenta sesiones es el mes de Alto Rendimiento, que es el mas grande que
    // existe. Si el borrado se hiciera de a lotes mal medidos, aqui se veria.
    await sembrarConSuMes({ sesiones: 40 });

    const resultado = await suprimirDatosDe(db, 'u-ana', {
      borrarCuenta: false,
    });

    assert.equal(resultado.sesionesDelMesEliminadas, 40);
    assert.equal(
      (await db.collection(MESES).doc('n-ana').collection('sesiones').get())
        .size,
      0
    );
  });

  it('el de otra nadadora no se toca', async () => {
    await sembrarConSuMes();
    await sembrarConSuMes({ uid: 'u-sofia', nadadorId: 'n-sofia', sesiones: 8 });

    await suprimirDatosDe(db, 'u-ana', { borrarCuenta: false });

    assert.equal(
      (await db.collection(MESES).doc('n-sofia').get()).exists,
      true,
      'el mes de Sofia tambien es de alguien'
    );
    assert.equal(
      (await db.collection(MESES).doc('n-sofia').collection('sesiones').get())
        .size,
      8
    );
  });

  it('sin mes de prueba, la supresion no falla ni lo inventa', async () => {
    // La mayoria de las cuentas no tienen mes de demostracion: una nadadora con
    // entrenador nunca recibio uno.
    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });

    const resultado = await suprimirDatosDe(db, 'u-ana', {
      borrarCuenta: false,
    });

    assert.equal(resultado.mesDeDemostracionEliminado, false);
    assert.equal(resultado.sesionesDelMesEliminadas, 0);
  });
});

describe('y nada queda contando meses contra ella', () => {
  it('no hay ninguna coleccion de contadores', async () => {
    // FR-034. **La forma de garantizarlo es que no exista el sitio**: si
    // apareciera una coleccion de contadores, esta prueba se pone roja antes de
    // que nadie escriba en ella.
    await sembrarConSuMes();
    await suprimirDatosDe(db, 'u-ana', { borrarCuenta: false });

    for (const sospechosa of [
      'mesesConsumidos',
      'demostracionesUsadas',
      'contadorDeMeses',
      'cuentasQueYaUsaronSuMes',
      'correosQueYaUsaronSuMes',
    ]) {
      const docs = await db.collection(sospechosa).get();
      assert.equal(
        docs.size,
        0,
        `«${sospechosa}» tiene ${docs.size} documentos: eso sobrevive a la supresion`
      );
    }
  });

  it('y su ficha y su cuenta se fueron con todo lo demas', async () => {
    // El contexto: el mes no es un caso aparte, es una pieza mas de lo que se
    // va. Si esto fallara, lo de arriba estaria midiendo media supresion.
    await sembrarConSuMes();

    await suprimirDatosDe(db, 'u-ana', { borrarCuenta: false });

    assert.equal((await db.collection('usuarios').doc('u-ana').get()).exists, false);
    assert.equal(
      (await db.collection('nadadores').doc('n-ana').get()).exists,
      false
    );
  });
});
