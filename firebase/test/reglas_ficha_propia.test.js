// **La ficha que el entrenador crea es suya desde que nace** (feature 028, US1).
//
// ## Por que este archivo existe, y es mas importante que el predicado
//
// La FR-013 de la feature 012 esta FUSIONADA y dice que una ficha que el
// entrenador crea tiene que pertenecerle desde que se crea, sin solicitud. Las
// reglas lo hacian imposible: el `create` de `nadadores` exigia
// `!('comunidadId' in request.resource.data)`, la pertenencia ES `comunidadId`,
// y su lista la consulta `mis_nadadores.dart` con `.where('comunidadId')`. Una
// ficha que el creaba estaba **garantizada por regla a ser invisible para el**.
//
// Y la razon de que nadie lo viera es lo que este archivo arregla de verdad.
// La unica prueba que lo cubria, «el entrenador gestiona nadadores» en
// `reglas.test.js`, escribe `{ nombre: 'Ana' }` **sin comunidadId** y afirma
// que pasa: verde por no intentar jamas lo que la FR-013 pide. Y todas las
// pruebas que necesitan una nadadora suya siembran `comunidadId` por
// `sembrarLaPertenencia`, que escribe por la via de **administrador**, y **la
// de administrador NO PASA POR REGLAS**. Asi que en toda la suite **ningun
// cliente habia adjuntado jamas una pertenencia**. Esta es la primera.
//
// ## Los dos identificadores, con valores que no se parecen (FR-020)
//
// El id de **cuenta** es lo que `request.auth.uid` compara. El id de **ficha**
// es el documento en `nadadores`. Una ficha que el crea existe **antes** que
// cualquier cuenta, asi que su id **no puede** ser un uid, y aqui se escribe
// `ficha-ana` mientras su cuenta seria `u-ana`: distintos a la vista, para que
// pasar uno donde va el otro salte en el mensaje de fallo. El 2026-12-24 se
// midio que 4175 pruebas Dart y 410 de reglas estaban verdes sobre dos features
// muertas exactamente por usar un solo valor para los dos.
//
// ## Las que tienen que estar aqui son las que PASAN
//
// Contra una coleccion sin regla el deny-por-defecto hace que **toda negacion
// pase**, asi que cada negativa lleva su contraparte positiva.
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

const NADADORES = 'nadadores';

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

// Su comunidad ES su uid de cuenta: `miComunidad()` devuelve
// `request.auth.uid` cuando es entrenador.
const CUENTA_DEL_ENTRENADOR = 'e-uno';
const CUENTA_DEL_OTRO = 'e-dos';

// Ids de FICHA. Nunca un uid: esta ficha existe antes que cualquier cuenta.
const FICHA_DE_ANA = 'ficha-ana';
const FICHA_DE_JUAN = 'ficha-juan';

const elEntrenador = () =>
  entorno
    .authenticatedContext(CUENTA_DEL_ENTRENADOR, { rol: 'entrenador' })
    .firestore();

const otroEntrenador = () =>
  entorno
    .authenticatedContext(CUENTA_DEL_OTRO, { rol: 'entrenador' })
    .firestore();

const ana = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();

const ficha = (extra = {}) => ({
  nombre: 'Ana',
  ...extra,
});

// --- Lo que la FR-013 pide, por el camino de un CLIENTE ------------------

test('el entrenador crea una ficha que ya lleva su comunidad', async () => {
  // **Esta es la prueba que no existia.** Sin ella, el predicado se podria
  // romper manana y nada lo notaria.
  await assertSucceeds(
    elEntrenador()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .set(ficha({ comunidadId: CUENTA_DEL_ENTRENADOR })),
  );
});

test('y entonces la ve en su lista, que es la consulta que hace la app', async () => {
  // No un `get` por id: la consulta filtrada que hace `mis_nadadores.dart`.
  // Una suite que solo lee por identificador da verde sobre una regla que la
  // app no puede usar, y eso ya se pago dos veces en la feature 009.
  await elEntrenador()
    .collection(NADADORES)
    .doc(FICHA_DE_ANA)
    .set(ficha({ comunidadId: CUENTA_DEL_ENTRENADOR }));

  const vista = await assertSucceeds(
    elEntrenador()
      .collection(NADADORES)
      .where('comunidadId', '==', CUENTA_DEL_ENTRENADOR)
      .get(),
  );
  assert.equal(vista.docs.length, 1);
  assert.equal(vista.docs[0].id, FICHA_DE_ANA);
});

test('la sigue creando sin comunidad, que es el camino de la solicitud', async () => {
  // El camino que lleva funcionando desde la 012 no se rompe: una ficha puede
  // nacer sin comunidad y ganarla cuando el otorgamiento la acepte.
  await assertSucceeds(
    elEntrenador().collection(NADADORES).doc(FICHA_DE_JUAN).set(ficha()),
  );
});

// --- Y lo que el predicado nuevo NO abre ---------------------------------

test('pero no con la comunidad de otro entrenador', async () => {
  await assertFails(
    elEntrenador()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .set(ficha({ comunidadId: CUENTA_DEL_OTRO })),
  );
});

test('ni con una comunidad inventada', async () => {
  await assertFails(
    elEntrenador()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .set(ficha({ comunidadId: 'club-que-no-existe' })),
  );
});

test('y una nadadora no se crea una ficha con comunidad', async () => {
  // Meterse en una comunidad por su cuenta sigue negado, que es la frontera
  // que la 012 construyo.
  await assertFails(
    ana()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .set(ficha({ comunidadId: CUENTA_DEL_ENTRENADOR })),
  );
});

test('ni se crea una sin comunidad', async () => {
  await assertFails(
    ana().collection(NADADORES).doc(FICHA_DE_ANA).set(ficha()),
  );
});

// --- El `update` NO se toco, y esto es lo que eso conserva ---------------

test('a una ficha sin comunidad nadie le pega una despues', async () => {
  // **Por esto el `update` se queda quieto.** Con el campo ausente,
  // `resource.data.get('comunidadId','')` da la cadena vacia, que nunca es
  // igual a `miComunidad()`, asi que niega. El unico camino para adjuntar una
  // pertenencia a una ficha que no la tiene sigue siendo el otorgamiento del
  // servidor, que escribe la solicitud en la misma transaccion.
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    await sinReglas
      .firestore()
      .collection(NADADORES)
      .doc(FICHA_DE_JUAN)
      .set(ficha());
  });

  await assertFails(
    elEntrenador()
      .collection(NADADORES)
      .doc(FICHA_DE_JUAN)
      .update({ comunidadId: CUENTA_DEL_ENTRENADOR }),
  );
});

test('y a una que ya la tiene nadie se la cambia', async () => {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    await sinReglas
      .firestore()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .set(ficha({ comunidadId: CUENTA_DEL_ENTRENADOR }));
  });

  await assertFails(
    elEntrenador()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .update({ comunidadId: CUENTA_DEL_OTRO }),
  );
});

test('aunque si le cambia lo demas, que es lo que el update si permite', async () => {
  // La contraparte positiva: sin ella, las dos negativas de arriba pasarian
  // aunque el bloque entero hubiera desaparecido.
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    await sinReglas
      .firestore()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .set(ficha({ comunidadId: CUENTA_DEL_ENTRENADOR }));
  });

  await assertSucceeds(
    elEntrenador()
      .collection(NADADORES)
      .doc(FICHA_DE_ANA)
      .update({ nombre: 'Ana Maria' }),
  );
});
