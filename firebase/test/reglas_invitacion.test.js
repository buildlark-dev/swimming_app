// **La invitacion: el mismo documento con su origen** (feature 028, US2).
//
// ## Lo que estas reglas cierran, y es un agujero que el camino nuevo abria
//
// Una invitacion se escribe en `solicitudesDeIngreso` con `origen:
// 'invitacion'`, y **emitirla es un acto del servidor**: el codigo lo genera
// el, nunca el cliente. Asi que no hace falta ninguna regla para crear una.
//
// Lo que si hacia falta es impedir que **ella se forje una**. Sin eso podia
// crear su propia solicitud marcandola como invitacion y con quien la invito;
// despues `aceptarInvitacion` —que la autoriza a ella— se la concederia, y se
// habria metido en la comunidad de el por su cuenta. La frontera de la 012
// existe para impedir exactamente eso, y el camino que la 028 anade lo habria
// abierto por el costado.
//
// ## Las que tienen que estar aqui son las que PASAN
//
// Contra una coleccion sin regla el deny-por-defecto hace que **toda negacion
// pase**. Cada negativa de aqui lleva su contraparte positiva, y la positiva
// es la que dice si las reglas estan cargadas siquiera.
//
// ## Los dos identificadores, con valores distintos (FR-020)
//
// Su cuenta es `u-ana`; su ficha es `ficha-ana`. Distintos a la vista, para
// que pasar uno donde va el otro salte en el mensaje de fallo.
//
// Se ejecutan contra el emulador:  npm --prefix firebase test

const assert = require('node:assert/strict');
const { test, before, after, beforeEach } = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const fs = require('node:fs');
const path = require('node:path');

const SOLICITUDES = 'solicitudesDeIngreso';
const COMUNIDADES = 'comunidades';

const CUENTA_DEL_ENTRENADOR = 'e-uno';
const FICHA_DE_ANA = 'ficha-ana';
const CUENTA_DE_ANA = 'u-ana';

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

const elEntrenador = () =>
  entorno
    .authenticatedContext(CUENTA_DEL_ENTRENADOR, { rol: 'entrenador' })
    .firestore();

const ana = () =>
  entorno.authenticatedContext(CUENTA_DE_ANA, { rol: 'nadador' }).firestore();

const juan = () =>
  entorno.authenticatedContext('u-juan', { rol: 'nadador' }).firestore();

const clave = `${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`;

const solicitud = (extra = {}) => ({
  nadadorId: FICHA_DE_ANA,
  comunidadId: CUENTA_DEL_ENTRENADOR,
  estado: 'esperando',
  pedidaEn: '2026-12-25T08:00:00.000',
  ...extra,
});

async function sembrar() {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    // El enlace entre su CUENTA y su FICHA, que es lo que `soyEseNadador`
    // consulta. Los dos valores son distintos a proposito.
    await db
      .collection('usuarios')
      .doc(CUENTA_DE_ANA)
      .set({ nadadorId: FICHA_DE_ANA });
    await db
      .collection('usuarios')
      .doc('u-juan')
      .set({ nadadorId: 'ficha-juan' });
    await db
      .collection(COMUNIDADES)
      .doc(CUENTA_DEL_ENTRENADOR)
      .set({ entrenadorId: CUENTA_DEL_ENTRENADOR, nombre: 'Club Acuatico' });
  });
}

/// Una invitacion emitida por el servidor: con su origen, su codigo y su
/// ventana. Se siembra por la via de administrador porque **eso es lo que hace
/// el servidor**, y es el unico camino por el que una invitacion nace.
async function sembrarLaInvitacion(extra = {}) {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    await sinReglas
      .firestore()
      .collection(SOLICITUDES)
      .doc(clave)
      .set(
        solicitud({
          origen: 'invitacion',
          invitadaPor: CUENTA_DEL_ENTRENADOR,
          codigo: 'BCDFGHJKMN',
          emitidaEn: '2026-12-25T08:00:00.000',
          caducaEn: '2027-01-24T08:00:00.000',
          ...extra,
        }),
      );
  });
}

// --- Lo que si se puede: el camino de ella, intacto ----------------------

test('ella sigue pidiendo entrar como siempre', async () => {
  // **La positiva que sostiene a todas las negativas de abajo.** Sin esta, una
  // regla rota a cero dejaria pasar la suite entera.
  await sembrar();

  await assertSucceeds(
    ana().collection(SOLICITUDES).doc(clave).set(solicitud()),
  );
});

test('y la retira, que es lo unico que puede hacerle', async () => {
  await sembrar();
  await ana().collection(SOLICITUDES).doc(clave).set(solicitud());

  await assertSucceeds(
    ana()
      .collection(SOLICITUDES)
      .doc(clave)
      .update({ ...solicitud(), estado: 'retirada' }),
  );
});

// --- Lo que NO: forjarse una invitacion ----------------------------------

test('ella NO se crea una solicitud marcada como invitacion', async () => {
  await sembrar();

  await assertFails(
    ana()
      .collection(SOLICITUDES)
      .doc(clave)
      .set(solicitud({ origen: 'invitacion' })),
  );
});

test('ni se pone quien la invito', async () => {
  await sembrar();

  await assertFails(
    ana()
      .collection(SOLICITUDES)
      .doc(clave)
      .set(solicitud({ invitadaPor: CUENTA_DEL_ENTRENADOR })),
  );
});

test('ni se escribe un codigo', async () => {
  // Un codigo lo genera el servidor. Uno que el cliente pueda poner es uno que
  // el cliente puede adivinar para otra persona.
  await sembrar();

  await assertFails(
    ana().collection(SOLICITUDES).doc(clave).set(solicitud({ codigo: 'AAAA' })),
  );
});

test('ni una direccion de correo', async () => {
  await sembrar();

  await assertFails(
    ana()
      .collection(SOLICITUDES)
      .doc(clave)
      .set(solicitud({ correo: 'alguien@ejemplo.com' })),
  );
});

test('ni se da su propia ventana', async () => {
  await sembrar();

  await assertFails(
    ana()
      .collection(SOLICITUDES)
      .doc(clave)
      .set(solicitud({ caducaEn: '2099-01-01T00:00:00.000' })),
  );
});

test('y tampoco se la convierte en invitacion al retirarla', async () => {
  // En dos pasos tampoco: si pudiera cambiar el origen al retirarla, tendria
  // el mismo camino partido por la mitad.
  await sembrar();
  await ana().collection(SOLICITUDES).doc(clave).set(solicitud());

  await assertFails(
    ana()
      .collection(SOLICITUDES)
      .doc(clave)
      .update({ ...solicitud(), estado: 'retirada', origen: 'invitacion' }),
  );
});

// --- Quien lee una invitacion, y quien no --------------------------------

test('el entrenador lee las invitaciones de su comunidad', async () => {
  await sembrar();
  await sembrarLaInvitacion();

  // Su consulta va filtrada por `comunidadId`: las reglas no filtran, asi que
  // o se demuestra entera por sus filtros o se rechaza entera.
  const vista = await assertSucceeds(
    elEntrenador()
      .collection(SOLICITUDES)
      .where('comunidadId', '==', CUENTA_DEL_ENTRENADOR)
      .where('estado', '==', 'esperando')
      .get(),
  );
  assert.equal(vista.docs.length, 1);
  assert.equal(vista.docs[0].data().origen, 'invitacion');
});

test('ella lee la invitacion que es suya', async () => {
  await sembrar();
  await sembrarLaInvitacion();

  await assertSucceeds(ana().collection(SOLICITUDES).doc(clave).get());
});

test('pero otra nadadora NO lee la invitacion de ella', async () => {
  await sembrar();
  await sembrarLaInvitacion();

  await assertFails(juan().collection(SOLICITUDES).doc(clave).get());
});

test('y nadie la borra, ni siquiera aceptada', async () => {
  await sembrar();
  await sembrarLaInvitacion();

  await assertFails(elEntrenador().collection(SOLICITUDES).doc(clave).delete());
  await assertFails(ana().collection(SOLICITUDES).doc(clave).delete());
});

test('ni ella se la acepta a si misma escribiendo el estado', async () => {
  // «aceptada» es una palabra que la copia de ella no puede escribir, y
  // aceptar escribe ademas la pertenencia: las dos cosas pasan juntas o
  // ninguna, y eso es un acto del servidor.
  await sembrar();
  await sembrarLaInvitacion();

  await assertFails(
    ana().collection(SOLICITUDES).doc(clave).update({ estado: 'aceptada' }),
  );
});
