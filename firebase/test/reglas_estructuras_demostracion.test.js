// El catalogo del mes de demostracion (feature 013, US1) — garantias R1 y R2.
//
// **Esta coleccion es rara a proposito, en los dos sentidos.**
//
// La lee cualquiera que haya entrado, porque la nadadora a la que sirve no
// pertenece a ninguna comunidad: es justo su estado, asi que ningun predicado
// de pertenencia la puede admitir. Es el escaparate, y el diseno del entrenador
// se regala a proposito con su nombre encima (FR-009).
//
// Y no la escribe **ningun** cliente, tampoco el del entrenador. Una estructura
// confirmada afirma «el entrenador firmo esto, en este momento, en esta
// version», y si su telefono escribiera la confirmacion, la confirmacion seria
// la palabra de su telefono.
//
// **La mitad que importa de este archivo son las `assertSucceeds`.** Contra una
// coleccion sin ninguna regla, el deny-por-defecto hace que toda negacion pase:
// la feature 012 lo midio —5 de 10 pruebas pasaban sin regla, y todos los
// fallos eran `assertSucceeds`—. Asi que las lecturas que tienen que funcionar
// estan aqui, y el control negativo del final apunta a una coleccion sin regla.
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

// El control negativo cambia esto por un nombre sin regla.
const ESTRUCTURAS = 'estructurasDeDemostracion';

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
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();

const otroEntrenador = () =>
  entorno.authenticatedContext('e-dos', { rol: 'entrenador' }).firestore();

const ana = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();

const sinComunidad = () =>
  entorno.authenticatedContext('u-valentina', { rol: 'nadador' }).firestore();

const deFuera = () => entorno.unauthenticatedContext().firestore();

const estructura = (extra = {}) => ({
  categoria: 'precompetitivo',
  componenteAcentuado: 'Base aerobia',
  faseAtr: 'acumulacion',
  titulo: 'Un mes de fondo',
  paraQueSirve: 'Para aguantar mas.',
  estiloObjetivo: 'libre',
  pruebaObjetivo: '200 Libre',
  diasPorSemana: 3,
  duracionSesionMinutos: 90,
  confirmadaPor: 'Sebastian Gallon',
  confirmadaEn: '2026-12-06T09:00:00.000',
  version: 1,
  vigente: true,
  versionAnterior: null,
  versionMetodologia: '3.6.0',
  ...extra,
});

/// Siembra como lo hace el servidor: **sin pasar por las reglas**, que es la
/// unica forma en que esta coleccion se escribe de verdad.
async function sembrar() {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db
      .collection('usuarios')
      .doc('u-valentina')
      .set({ nadadorId: 'n-sin-comunidad' });

    await db
      .collection(ESTRUCTURAS)
      .doc('demo-pre-tecnica')
      .set(estructura({ componenteAcentuado: 'Tecnica' }));
    await db.collection(ESTRUCTURAS).doc('demo-pre-base').set(estructura());
    await db
      .collection(ESTRUCTURAS)
      .doc('demo-pre-ritmo')
      .set(estructura({ componenteAcentuado: 'Ritmo', faseAtr: 'transformacion' }));
  });
}

// --- R1: quien lo lee ----------------------------------------------------
//
// **Estas son las pruebas que dicen si las reglas estan cargadas.** Sin ellas,
// todo este archivo pasaria contra una coleccion sin ninguna regla.

test('la nadadora que no es de nadie lee el catalogo de su categoria', async () => {
  // **La prueba que sostiene el archivo, y la feature.** Es la consulta que
  // hace la app: filtrada por categoria y por vigente, no un `get` por
  // identificador. Una suite que solo hiciera `get` daria verde sobre una
  // regla que la app no puede usar.
  await sembrar();

  const consulta = sinComunidad()
    .collection(ESTRUCTURAS)
    .where('categoria', '==', 'precompetitivo')
    .where('vigente', '==', true);

  const leido = await assertSucceeds(consulta.get());
  assert.equal(leido.size, 3, 'tiene que leer las tres');
});

test('y una nadadora que si es de alguien tambien', async () => {
  // No se restringe a «las que no son de nadie»: cualquiera puede salirse de
  // una comunidad, asi que ese predicado no protegeria nada.
  await sembrar();

  await assertSucceeds(
    ana()
      .collection(ESTRUCTURAS)
      .where('categoria', '==', 'precompetitivo')
      .where('vigente', '==', true)
      .get(),
  );
});

test('el entrenador lee el suyo', async () => {
  await sembrar();

  await assertSucceeds(elEntrenador().collection(ESTRUCTURAS).get());
});

test('y otro entrenador tambien: no hay frontera que guardar aqui', async () => {
  // Deliberado. Lo que se regala, se regala. La frontera de la feature 012
  // protege los datos de las nadadoras, no el escaparate.
  await sembrar();

  await assertSucceeds(otroEntrenador().collection(ESTRUCTURAS).get());
});

test('quien no ha entrado NO lo lee', async () => {
  // `autenticado()`, no «todo el mundo». El escaparate esta dentro de la
  // puerta: hace falta una cuenta, y crearla es gratis.
  await sembrar();

  await assertFails(deFuera().collection(ESTRUCTURAS).get());
});

// --- R2: nadie lo escribe, y el «nadie» incluye al entrenador ------------

test('el entrenador NO crea una estructura desde su telefono', async () => {
  // **El corazon de R2.** Una suite que solo probara a la nadadora demostraria
  // la mitad. Si su telefono pudiera escribir la confirmacion, la confirmacion
  // seria la palabra de su telefono y no su firma.
  await assertFails(
    elEntrenador().collection(ESTRUCTURAS).doc('demo-nueva').set(estructura()),
  );
});

test('ni la edita', async () => {
  await sembrar();

  await assertFails(
    elEntrenador()
      .collection(ESTRUCTURAS)
      .doc('demo-pre-base')
      .update({ titulo: 'Otro titulo' }),
  );
});

test('ni la retira', async () => {
  // Retirar es poner `vigente: false`, y pasa por el servidor porque tiene que
  // ocurrir junto con la creacion de la version nueva: media edicion no debe
  // poder existir (garantia S6).
  await sembrar();

  await assertFails(
    elEntrenador()
      .collection(ESTRUCTURAS)
      .doc('demo-pre-base')
      .update({ vigente: false }),
  );
});

test('ni la borra', async () => {
  // Borrarla dejaria sin referente al mes que una nadadora ya tiene, que
  // apunta a esta version por identificador (FR-006).
  await sembrar();

  await assertFails(
    elEntrenador().collection(ESTRUCTURAS).doc('demo-pre-base').delete(),
  );
});

test('la nadadora tampoco escribe nada', async () => {
  await sembrar();

  await assertFails(
    ana().collection(ESTRUCTURAS).doc('demo-mia').set(estructura()),
  );
  await assertFails(
    ana().collection(ESTRUCTURAS).doc('demo-pre-base').update({ titulo: 'Ja' }),
  );
  await assertFails(
    ana().collection(ESTRUCTURAS).doc('demo-pre-base').delete(),
  );
});

test('y quien no ha entrado, menos', async () => {
  await assertFails(
    deFuera().collection(ESTRUCTURAS).doc('demo-nueva').set(estructura()),
  );
});

// --- El control negativo -------------------------------------------------

test('CONTROL: contra una coleccion sin regla, las lecturas fallan', async () => {
  // Lo que este control comprueba es que las `assertSucceeds` de arriba estan
  // midiendo algo. Si una lectura sobre una coleccion sin regla pasara, las
  // cinco primeras pruebas no dirian nada.
  await sembrar();

  await assertFails(
    sinComunidad().collection('estructurasQueNoExisten').get(),
  );
  await assertFails(elEntrenador().collection('estructurasQueNoExisten').get());
});
