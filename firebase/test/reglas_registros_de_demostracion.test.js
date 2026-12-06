// R8 y R9 — el dia de la sesion, tambien en un mes de demostracion.
//
// **Esto cierra un defecto, no anade una capacidad.** El respaldo del servidor
// —`elDiaDeLaSesionYaLlego`— solo sabia mirar en `planes/{planId}/sesiones`, y
// un mes de demostracion no tiene documento ahi: su plan vive dentro de
// `mesesDeDemostracion/{nadadorId}`. Asi que la funcion no encontraba la sesion,
// y su indulgencia —«sin fecha legible, esta regla no opina»— dejaba pasar
// **cualquier** registro de un mes de demostracion, con la fecha que fuera.
//
// El cerrojo del dominio seguia puesto, asi que por la app no se podia. Lo que
// no se podia impedir era una peticion escrita a mano.
//
// ## Las dos mitades, y por que no son simetricas
//
// - En `planes` la indulgencia **se queda**, y con su comentario: hoy los
//   planes generados llegan a Firestore sin sus sesiones, asi que exigirlas
//   dejaria a los nadadores de la feature 003 sin poder registrar nada. Ese
//   hueco es de la feature 009 y esta feature no lo cierra.
// - En `mesesDeDemostracion` la regla es **estricta**: una sesion que no esta
//   es una negativa. Y se puede ser estricto porque aqui el mes y sus sesiones
//   se escriben en un solo lote: un mes guardado sin sesiones no existe.
//
// **La prueba que sostiene el archivo es la primera, y es un `assertSucceeds`.**
// Un `assertFails` para la sesion de manana no demuestra nada por su cuenta:
// contra una coleccion sin reglas cargadas, toda negativa pasa.

const { test, before, after, beforeEach } = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const fs = require('node:fs');
const path = require('node:path');

const MESES = 'mesesDeDemostracion';

let entorno;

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
  if (entorno) await entorno.cleanup();
});

beforeEach(async () => {
  await entorno.clearFirestore();
});

const ana = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();

const elDia = (cuantosDias) => {
  const d = new Date();
  d.setDate(d.getDate() + cuantosDias);
  return d.toISOString().split('T')[0];
};

/// Su mes de demostracion, con una sesion fechada.
///
/// `sesion: null` siembra el mes **sin ninguna sesion**, que es el estado que
/// la regla estricta tiene que rechazar.
async function sembrarSuMes({ fecha, sesionId = 's-001' } = {}) {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();

    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db
      .collection('nadadores')
      .doc('n-ana')
      .set({ nombre: 'Ana Maria Restrepo', categoria: 'precompetitivo' });
    await db.collection('consentimientos').doc('n-ana').set({ vigente: true });

    // **El identificador del documento es el de ella**, y por eso el `planId`
    // de sus registros es su propio identificador.
    await db.collection(MESES).doc('n-ana').set({
      nadadorId: 'n-ana',
      estructuraId: 'demo-pre-base',
      estructuraVersion: 1,
      confirmadaPor: 'Sebastian Gallon',
      empieza: elDia(-7),
    });

    if (fecha !== undefined) {
      await db
        .collection(MESES)
        .doc('n-ana')
        .collection('sesiones')
        .doc(sesionId)
        .set({ fecha, microcicloId: 'mc-1' });
    }
  });
}

/// Un registro de una sesion de su mes. `planId` es su propio identificador.
const suRegistro = (extra = {}) => ({
  nadadorId: 'n-ana',
  planId: 'n-ana',
  sesionId: 's-001',
  versionDePlan: '3.6.0',
  realizada: true,
  registradoEn: new Date().toISOString(),
  observaciones: '',
  ...extra,
});

// --- El control, primero ---------------------------------------------------

test('EL CONTROL: registra la sesion de hoy de su mes de demostracion', async () => {
  // Sin este exito, todo lo que sigue pasaria contra una regla que niegue
  // cualquier registro, y el archivo no diria nada.
  await sembrarSuMes({ fecha: elDia(0) });

  await assertSucceeds(
    ana().collection('registros').doc('r-1').set(suRegistro()),
  );
});

test('y una que ya paso', async () => {
  await sembrarSuMes({ fecha: elDia(-3) });

  await assertSucceeds(
    ana().collection('registros').doc('r-1').set(suRegistro()),
  );
});

// --- R8: el dia manda ------------------------------------------------------

test('pero NO la de manana', async () => {
  // Esto es lo que antes pasaba: la funcion no encontraba la sesion y no
  // opinaba.
  await sembrarSuMes({ fecha: elDia(1) });

  await assertFails(ana().collection('registros').doc('r-1').set(suRegistro()));
});

test('ni la de dentro de tres semanas', async () => {
  // El caso real: un mes de demostracion son veintiocho dias, asi que el dia
  // que lo recibe ya tiene en la mano las sesiones de las cuatro semanas.
  await sembrarSuMes({ fecha: elDia(21) });

  await assertFails(ana().collection('registros').doc('r-1').set(suRegistro()));
});

test('tampoco editando uno que ya existia', async () => {
  await sembrarSuMes({ fecha: elDia(-3) });
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('registros').doc('r-1').set(suRegistro());
    await db
      .collection(MESES)
      .doc('n-ana')
      .collection('sesiones')
      .doc('s-002')
      .set({ fecha: elDia(5) });
  });

  await assertFails(
    ana().collection('registros').doc('r-1').update({ sesionId: 's-002' }),
  );
});

// --- R8, la mitad estricta -------------------------------------------------

test('una sesion que no existe en su mes es una negativa', async () => {
  // **La prueba que habria pasado antes de esta feature, en las dos
  // colecciones.** Un `sesionId` inventado no encontraba documento, la
  // indulgencia se aplicaba, y el registro entraba apuntando a una sesion que
  // no existe.
  await sembrarSuMes({ fecha: elDia(0) });

  await assertFails(
    ana()
      .collection('registros')
      .doc('r-1')
      .set(suRegistro({ sesionId: 's-999' })),
  );
});

test('y un mes sin ninguna sesion tampoco deja registrar nada', async () => {
  // Aqui se puede ser estricto porque el mes y sus sesiones se escriben en un
  // solo lote: un mes guardado sin sesiones no puede existir, y si se ve uno,
  // lo que hay es un dato roto y no una nadadora entrenando.
  await sembrarSuMes();

  await assertFails(ana().collection('registros').doc('r-1').set(suRegistro()));
});

test('ni una sesion con la fecha ilegible', async () => {
  await sembrarSuMes({ fecha: 'el martes' });

  await assertFails(ana().collection('registros').doc('r-1').set(suRegistro()));
});

test('ni una sesion sin campo `fecha`', async () => {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db.collection('consentimientos').doc('n-ana').set({ vigente: true });
    await db.collection(MESES).doc('n-ana').set({ nadadorId: 'n-ana' });
    await db
      .collection(MESES)
      .doc('n-ana')
      .collection('sesiones')
      .doc('s-001')
      .set({ microcicloId: 'mc-1' });
  });

  await assertFails(ana().collection('registros').doc('r-1').set(suRegistro()));
});

// --- La otra mitad: `planes` sigue indulgente ------------------------------

test('la indulgencia de `planes` sigue en pie, y es a proposito', async () => {
  // **El hueco de la feature 009 no lo cierra esta feature**, y afirmar lo
  // contrario seria peor que dejarlo escrito. Hoy los planes generados llegan
  // a Firestore sin sus sesiones, asi que exigirlas dejaria a los nadadores de
  // la feature 003 sin poder registrar nada.
  //
  // Esta prueba existe para que el dia que ese hueco se cierre, se ponga roja
  // y alguien venga aqui a borrarla a mano.
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db.collection('consentimientos').doc('n-ana').set({ vigente: true });
    await db.collection('planes').doc('p1').set({ estado: 'publicado' });
    // Y ni una sesion debajo.
  });

  await assertSucceeds(
    ana()
      .collection('registros')
      .doc('r-1')
      .set(suRegistro({ planId: 'p1', sesionId: 's1' })),
  );
});

test('pero en `planes` la fecha sigue mandando cuando esta', async () => {
  // La indulgencia es solo para lo que la regla no puede ver. Lo que puede
  // ver, lo mira.
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db.collection('consentimientos').doc('n-ana').set({ vigente: true });
    await db.collection('planes').doc('p1').set({ estado: 'publicado' });
    await db
      .collection('planes')
      .doc('p1')
      .collection('sesiones')
      .doc('s1')
      .set({ fecha: elDia(1) });
  });

  await assertFails(
    ana()
      .collection('registros')
      .doc('r-1')
      .set(suRegistro({ planId: 'p1', sesionId: 's1' })),
  );
});

// --- La puerta del consentimiento no se abre por el camino nuevo -----------

test('una menor sin autorizacion no registra nada de su mes', async () => {
  // La demostracion no es una exencion (FR-026). Su mes existe en su
  // dispositivo y aqui no se escribe.
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db.collection(MESES).doc('n-ana').set({ nadadorId: 'n-ana' });
    await db
      .collection(MESES)
      .doc('n-ana')
      .collection('sesiones')
      .doc('s-001')
      .set({ fecha: elDia(0) });
    // Y ningun consentimiento.
  });

  await assertFails(ana().collection('registros').doc('r-1').set(suRegistro()));
});

test('CONTROL: con el consentimiento vigente, si', async () => {
  await sembrarSuMes({ fecha: elDia(0) });

  await assertSucceeds(
    ana().collection('registros').doc('r-1').set(suRegistro()),
  );
});
