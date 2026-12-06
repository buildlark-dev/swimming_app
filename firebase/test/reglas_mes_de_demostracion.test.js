// El mes de demostracion (feature 013, US2) — garantias R3 a R7.
//
// **El identificador del documento es el de la nadadora**, y de ahi sale casi
// todo lo que este archivo comprueba:
//
//   - uno y solo uno por cuenta, porque un `create` sobre un documento que
//     existe falla en Firestore por definicion (FR-033, FR-034);
//   - «solo lectura al acabar el mes» es `allow update: if false` desde el
//     primer segundo, no una bandera que alguien ponga el dia 29 (FR-029);
//   - y borrar la cuenta no deja residuo que contar (FR-034a).
//
// **La prueba que sostiene el archivo es la primera, y es un `assertSucceeds`.**
// La feature 012 lo midio: contra una coleccion sin ninguna regla, el
// deny-por-defecto hace que 5 de 10 pruebas pasen, y todas las que fallan son
// las que esperan exito. Un archivo de puras negativas no distingue una regla
// que funciona de una regla que no esta.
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

const otra = () =>
  entorno.authenticatedContext('u-sofia', { rol: 'nadador' }).firestore();

const suEntrenador = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();

const otroEntrenador = () =>
  entorno.authenticatedContext('e-dos', { rol: 'entrenador' }).firestore();

const deFuera = () => entorno.unauthenticatedContext().firestore();

const unMes = (extra = {}) => ({
  nadadorId: 'n-ana',
  estructuraId: 'demo-pre-base',
  estructuraVersion: 1,
  confirmadaPor: 'Sebastian Gallon',
  componenteAcentuado: 'Base aerobia',
  empieza: '2026-12-07',
  longitudPiscina: 25,
  versionMetodologia: '3.6.0',
  auditoria: { cumpleTodo: true },
  ...extra,
});

/// Siembra las fichas, los vinculos de cuenta y el consentimiento.
///
/// `conConsentimiento: false` es el caso de la decision D7: una menor sin
/// autorizacion de su acudiente. Su mes existe —en su dispositivo— y aqui no
/// se escribe nada.
async function sembrar({
  conConsentimiento = true,
  comunidadId = null,
  mesYaGuardado = false,
} = {}) {
  await entorno.withSecurityRulesDisabled(async (sinReglas) => {
    const db = sinReglas.firestore();

    await db.collection('usuarios').doc('u-ana').set({ nadadorId: 'n-ana' });
    await db
      .collection('usuarios')
      .doc('u-sofia')
      .set({ nadadorId: 'n-sofia' });

    await db
      .collection('nadadores')
      .doc('n-ana')
      .set({
        nombre: 'Ana Maria Restrepo',
        categoria: 'precompetitivo',
        ...(comunidadId ? { comunidadId } : {}),
      });
    await db
      .collection('nadadores')
      .doc('n-sofia')
      .set({ nombre: 'Sofia Ramirez', categoria: 'competitivo' });

    if (conConsentimiento) {
      await db
        .collection('consentimientos')
        .doc('n-ana')
        .set({ vigente: true, alcances: ['datosDeEntrenamiento'] });
      await db
        .collection('consentimientos')
        .doc('n-sofia')
        .set({ vigente: true, alcances: ['datosDeEntrenamiento'] });
    }

    if (mesYaGuardado) {
      await db.collection(MESES).doc('n-ana').set(unMes());
    }
  });
}

// --- R4: lo crea ella, una vez ----------------------------------------------

test('ella crea su mes', async () => {
  // **La prueba que mide si las reglas estan cargadas.** Sin este exito, todo
  // lo demas de este archivo pasaria contra una coleccion sin ninguna regla.
  await sembrar();

  await assertSucceeds(ana().collection(MESES).doc('n-ana').set(unMes()));
});

test('y sus sesiones, con su fecha', async () => {
  // Garantia R7. La `fecha` es el campo que lee la regla que vigila que no se
  // registre una sesion que todavia no ha llegado.
  await sembrar();

  await assertSucceeds(ana().collection(MESES).doc('n-ana').set(unMes()));
  await assertSucceeds(
    ana()
      .collection(MESES)
      .doc('n-ana')
      .collection('sesiones')
      .doc('s-1')
      .set({
        microcicloId: 'mc-1',
        fecha: '2026-12-07',
        objetivoTecnico: 'Tecnica de eficiencia en Libre',
      }),
  );
});

test('un segundo mes NO: el documento ya existe', async () => {
  // FR-033. «Uno y solo uno» no es un contador: es el identificador del
  // documento.
  //
  // **El SDK del cliente no tiene una operacion «crear y solo crear»**, asi
  // que un segundo mes llega como `set` sobre un documento que ya existe, que
  // para las reglas es un update —y los updates estan cerrados (R5)—. Por eso
  // esta prueba y la del update son la misma garantia vista desde dos sitios,
  // y por eso «uno solo» no se puede esquivar guardando encima.
  await sembrar({ mesYaGuardado: true });

  await assertFails(
    ana().collection(MESES).doc('n-ana').set(unMes({ estructuraId: 'otra' })),
  );
});

test('ni cambiandole un solo campo', async () => {
  await sembrar({ mesYaGuardado: true });

  await assertFails(
    ana().collection(MESES).doc('n-ana').set({ estructuraId: 'otra' }, { merge: true }),
  );
});

test('no crea el mes de otra nadadora', async () => {
  await sembrar();

  await assertFails(
    otra().collection(MESES).doc('n-ana').set(unMes()),
  );
});

test('ni uno con el identificador de otra dentro', async () => {
  // El identificador del documento manda: `soyEseNadador` se comprueba contra
  // la ruta, no contra lo que diga el cuerpo.
  await sembrar();

  await assertFails(
    ana().collection(MESES).doc('n-sofia').set(unMes({ nadadorId: 'n-sofia' })),
  );
});

test('quien no ha entrado no crea nada', async () => {
  await sembrar();

  await assertFails(deFuera().collection(MESES).doc('n-ana').set(unMes()));
});

// --- La puerta del consentimiento (decision D7) -----------------------------

test('una menor sin autorizacion de su acudiente no escribe nada aqui', async () => {
  // **Y su mes existe igual**, en su dispositivo. Eso es SC-007: entrena sin
  // que ni un campo suyo salga del telefono. Lo que esta prueba fija es el
  // lado del servidor de ese trato.
  await sembrar({ conConsentimiento: false });

  await assertFails(ana().collection(MESES).doc('n-ana').set(unMes()));
});

test('CONTROL: con el consentimiento vigente, si', async () => {
  // Sin este control, la prueba de arriba pasaria contra una regla que niegue
  // toda creacion.
  await sembrar({ conConsentimiento: true });

  await assertSucceeds(ana().collection(MESES).doc('n-ana').set(unMes()));
});

// --- R5 y R6: nadie lo cambia y nadie lo borra ------------------------------

test('ella no actualiza su mes', async () => {
  // **Asi se cumple FR-029.** Al vencer no se escribe nada: «solo lectura» es
  // la ausencia de este camino desde el principio.
  await sembrar({ mesYaGuardado: true });

  await assertFails(
    ana().collection(MESES).doc('n-ana').update({ empieza: '2026-12-01' }),
  );
});

test('ni su entrenador', async () => {
  await sembrar({ comunidadId: 'e-uno', mesYaGuardado: true });

  await assertFails(
    suEntrenador().collection(MESES).doc('n-ana').update({ empieza: '2027-01-01' }),
  );
});

test('ella no borra su mes', async () => {
  await sembrar({ mesYaGuardado: true });

  await assertFails(ana().collection(MESES).doc('n-ana').delete());
});

test('ni se tocan sus sesiones una vez escritas', async () => {
  await sembrar();
  await assertSucceeds(ana().collection(MESES).doc('n-ana').set(unMes()));

  const sesion = ana()
    .collection(MESES)
    .doc('n-ana')
    .collection('sesiones')
    .doc('s-1');
  await assertSucceeds(sesion.set({ fecha: '2026-12-07' }));

  await assertFails(sesion.update({ fecha: '2026-12-01' }));
  await assertFails(sesion.delete());
});

// --- R3: quien lo lee -------------------------------------------------------

test('ella lee el suyo', async () => {
  await sembrar({ mesYaGuardado: true });

  const leido = await assertSucceeds(ana().collection(MESES).doc('n-ana').get());
  assert.equal(leido.data().estructuraId, 'demo-pre-base');
});

test('su entrenador lo lee, si es suya', async () => {
  // Para cuando deje de no tener entrenador: si entra en una comunidad, el ve
  // lo que ella esta haciendo.
  await sembrar({ comunidadId: 'e-uno', mesYaGuardado: true });

  await assertSucceeds(suEntrenador().collection(MESES).doc('n-ana').get());
});

test('un entrenador que NO es el suyo no lo lee', async () => {
  // La frontera de la feature 012 no se reabre aqui.
  await sembrar({ comunidadId: 'e-uno', mesYaGuardado: true });

  await assertFails(otroEntrenador().collection(MESES).doc('n-ana').get());
});

test('y sin comunidad, ningun entrenador lo lee', async () => {
  // El caso normal de esta feature: ella no es de nadie.
  await sembrar({ mesYaGuardado: true });

  await assertFails(suEntrenador().collection(MESES).doc('n-ana').get());
  await assertFails(otroEntrenador().collection(MESES).doc('n-ana').get());
});

test('otra nadadora no lee el de ella', async () => {
  await sembrar({ mesYaGuardado: true });

  await assertFails(otra().collection(MESES).doc('n-ana').get());
});

test('quien no ha entrado tampoco', async () => {
  await sembrar({ mesYaGuardado: true });

  await assertFails(deFuera().collection(MESES).doc('n-ana').get());
});

// --- El control negativo ----------------------------------------------------

test('CONTROL: contra una coleccion sin regla, hasta ella falla', async () => {
  // Lo que este control comprueba es que los `assertSucceeds` de arriba miden
  // algo. Si crear sobre una coleccion sin regla funcionara, la mitad de este
  // archivo no diria nada.
  await sembrar();

  await assertFails(
    ana().collection('mesesQueNoExisten').doc('n-ana').set(unMes()),
  );
  await assertFails(ana().collection('mesesQueNoExisten').doc('n-ana').get());
});
