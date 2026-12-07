// La edad abre la puerta que el consentimiento no puede abrir.
//
// **Lo encontro el recorrido del quickstart de la 013 (T073), en un Pixel 7.**
// Una adulta se dio de alta sola, eligio su mes de prueba, entreno una sesion
// y anoto RPE, observaciones y una molestia — y `mesesDeDemostracion` y
// `registros` seguian vacios en el servidor. Dandole un documento de
// consentimiento, el mes subio al instante.
//
// `tieneConsentimientoVigente` preguntaba una sola cosa: ¿hay consentimiento?
// Nunca la edad. Y su propio comentario decia desde la feature 004 «un nadador
// **menor** sin consentimiento vigente no tiene datos aqui» — la intencion
// estaba escrita y la implementacion no la cumplia. Una adulta que se da de
// alta sola no tiene ese documento **y no lo va a tener nunca**, porque no hay
// acudiente que lo otorgue.
//
// La Ley 1581 pide consentimiento verificable del acudiente de un menor; de un
// adulto no hay a quien pedirselo.
//
// **Las dos mitades estan aqui a proposito.** Un archivo que solo comprobara
// que la adulta pasa no distinguiria esta regla de no tener regla ninguna, y
// uno que solo comprobara que la menor no pasa habria estado en verde todo el
// tiempo que el defecto existio.
//
// **El control negativo, medido** (2026-12-07). Sustituyendo
// `|| esMayorDeEdad(nadadorId)` por `|| false` en las dos funciones, de las
// siete pruebas de este archivo caen **2**: justo las dos que esperan exito.
// Las cinco restantes siguen en verde, y eso no es un defecto del archivo —
// es lo que miden: que la puerta no se abriera para todos. Son el contrapeso
// de las dos primeras, no su sustituto.
//
// Se ejecutan contra el emulador:  npm --prefix firebase test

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

const ella = () =>
  entorno.authenticatedContext('u-sola', { rol: 'nadador' }).firestore();

/// Una fecha de nacimiento que da exactamente `anios` hoy, desplazada `dias`.
///
/// Se calcula contra el reloj de verdad porque la regla compara contra
/// `request.time`: una fecha fija caducaria, y una prueba que caduca es peor
/// que no tenerla.
function naceHaceAnios(anios, dias = 0) {
  const hoy = new Date();
  const d = new Date(
    Date.UTC(hoy.getUTCFullYear() - anios, hoy.getUTCMonth(), hoy.getUTCDate()),
  );
  d.setUTCDate(d.getUTCDate() + dias);
  return d.toISOString().split('T')[0];
}

const suMes = () => ({
  nadadorId: 'n-sola',
  estructuraId: 'demo-pre-tecnica',
  estructuraVersion: 1,
  confirmadaPor: 'Sebastian Gallon',
  componenteAcentuado: 'Tecnica',
  empieza: new Date().toISOString().split('T')[0],
  longitudPiscina: 25,
  versionMetodologia: '3.6.0',
  auditoria: { cumpleTodo: true },
});

/// Su ficha, **sin consentimiento ninguno**: es el caso entero.
async function sembrar({ fechaNacimiento } = {}) {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();
    await db.collection('usuarios').doc('u-sola').set({ nadadorId: 'n-sola' });
    await db
      .collection('nadadores')
      .doc('n-sola')
      .set({
        nombre: 'Sofia Recorrido',
        categoria: 'precompetitivo',
        ...(fechaNacimiento === undefined ? {} : { fechaNacimiento }),
      });
  });
}

const crearSuMes = () =>
  ella().collection(MESES).doc('n-sola').set(suMes());

// --- La mitad que estaba rota ----------------------------------------------

test('una adulta sin consentimiento guarda su mes', async () => {
  // **La prueba por la que existe este archivo.** Antes fallaba, y con ella
  // fallaba el producto entero para cualquiera que se diera de alta solo.
  await sembrar({ fechaNacimiento: naceHaceAnios(27) });

  await assertSucceeds(crearSuMes());
});

test('y el dia que cumple dieciocho, tambien', async () => {
  // El borde exacto. Que esto pase un dia antes seria entregar los datos de
  // una menor por un error de redondeo.
  await sembrar({ fechaNacimiento: naceHaceAnios(18) });

  await assertSucceeds(crearSuMes());
});

// --- La mitad que ya funcionaba, y que no se puede perder -------------------

test('CONTROL: una menor sin consentimiento, no', async () => {
  // Es SC-007, y es la garantia mas cara de la feature. Sin esta prueba, lo de
  // arriba se podria haber conseguido abriendo la puerta para todos.
  await sembrar({ fechaNacimiento: naceHaceAnios(12) });

  await assertFails(crearSuMes());
});

test('CONTROL: ni la vispera de cumplir dieciocho', async () => {
  await sembrar({ fechaNacimiento: naceHaceAnios(18, 1) });

  await assertFails(crearSuMes());
});

test('CONTROL: sin fecha de nacimiento, tampoco', async () => {
  // «Menor ante la nada», igual que `necesitaAcudiente` en el cliente: el
  // error de pedir un consentimiento que no hacia falta se arregla; el de no
  // pedirlo, no.
  await sembrar();

  await assertFails(crearSuMes());
});

test('CONTROL: ni con una fecha que no se puede leer', async () => {
  // Una fecha con otra forma no es una fecha, y no convierte a nadie en mayor
  // de edad. Ya paso una vez en este proyecto con la constancia de
  // consentimiento, que el sembrador escribia como texto.
  await sembrar({ fechaNacimiento: '5 de agosto de 1999' });

  await assertFails(crearSuMes());
});

test('CONTROL: ni la fecha de OTRA abre su puerta', async () => {
  // La regla lee la ficha del `nadadorId` del documento, no la de quien
  // escribe. Si leyera la de quien escribe, una adulta podria crear el mes de
  // una menor.
  await sembrar({ fechaNacimiento: naceHaceAnios(27) });

  await assertFails(
    ella()
      .collection(MESES)
      .doc('n-ajena')
      .set({ ...suMes(), nadadorId: 'n-ajena' }),
  );
});
