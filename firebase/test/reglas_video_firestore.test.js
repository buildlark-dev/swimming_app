// Las reglas de Firestore para el documento del video (feature 019, puestas
// por la 020).
//
// **Esta suite existe porque la regla no existia.**
//
// La 019 escribe `videos/{id}` desde el cliente, en
// `lib/datos/video/video_en_storage.dart`. En `firestore.rules` no habia un
// solo `match /videos`, asi que esa escritura caia en el `allow read, write:
// if false` del final. Y como la regla de Storage lee ese documento para
// decidir si se pueden leer los bytes, el efecto era completo: ni documento, ni
// video. La feature entera estaba muerta en produccion con sus 304 pruebas en
// verde.
//
// **Por que no se vio.** La suite de Storage de la 019 siembra los documentos
// con `withSecurityRulesDisabled`, que es lo correcto para probar quien los
// lee, y la suite de Firestore nunca intento escribir uno como cliente. Es la
// misma forma que la propia 019 encontro tres veces en sus doce controles: un
// mecanismo que nada ejercita. Aqui, uno que faltaba y que nada echo en falta.
//
// Lo encontro la 020 al preguntarse con que permiso se escribe el documento
// junto al que tiene que ir el mes gastado (I7).
//
// ## Y la invariante I4 vive aqui
//
// `vistoEn` va de ausente a una hora **una sola vez**, y la razon escrita en
// `lib/dominio/video/video.dart` es literalmente esta feature: si pudiera
// escribirse dos veces, la 020 contaria el mismo video dos veces contra la
// cuota del mes. Hasta hoy esa invariante vivia solo en el dominio.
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

const DENTRO_DEL_PLAZO = new Date('2099-01-01T00:00:00.000Z');
const UNA_HORA = new Date('2026-12-20T10:00:00.000Z');
const OTRA_HORA = new Date('2026-12-21T10:00:00.000Z');

beforeEach(async () => {
  await entorno.clearFirestore();

  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('nadadores/u-ana').set({ comunidadId: 'e-uno' });
    await db.doc('nadadores/u-camila').set({ comunidadId: 'e-dos' });
    await db.doc('usuarios/u-ana').set({ nadadorId: 'u-ana' });
    await db.doc('usuarios/u-camila').set({ nadadorId: 'u-camila' });

    // Con el alcance de video consentido: es la puerta de la 019 y aqui se
    // prueba por los dos lados.
    await db.doc('consentimientos/u-ana').set({
      vigente: true,
      alcances: ['datosDeEntrenamiento', 'video'],
    });
    // Camila tiene consentimiento, pero **sin** el alcance de video.
    await db.doc('consentimientos/u-camila').set({
      vigente: true,
      alcances: ['datosDeEntrenamiento'],
    });

    await db.doc('videos/v-de-ana').set({
      nadadorId: 'u-ana',
      peticionId: 'p-1',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
    });
    await db.doc('videos/v-ya-visto').set({
      nadadorId: 'u-ana',
      peticionId: 'p-2',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
      vistoEn: UNA_HORA,
    });
    // **El documento que ninguna prueba habia mandado nunca** (feature 019b).
    //
    // LLEVA la clave `vistoEn` con valor nulo. Es la unica forma que distingue
    // `!('vistoEn' in resource.data)` de `resource.data.vistoEn == null`, y sin
    // ella las catorce pruebas de este archivo siguen en verde si alguien
    // colapsa el `in`. Medido con grep antes de escribirla: ninguna la mandaba.
    await db.doc('videos/v-con-nulo').set({
      nadadorId: 'u-ana',
      peticionId: 'p-3',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
      vistoEn: null,
    });
  });
});

const ana = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();
const camila = () =>
  entorno.authenticatedContext('u-camila', { rol: 'nadador' }).firestore();
const suEntrenador = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();
const otroEntrenador = () =>
  entorno.authenticatedContext('e-dos', { rol: 'entrenador' }).firestore();

// --- Lo que la 019 necesitaba y no podia ----------------------------------

test('1. ella anota que su video existe', async () => {
  // **La prueba que faltaba.** Es exactamente lo que hace
  // `anotarQueExiste` en `video_en_storage.dart`, y hasta hoy daba
  // permission-denied en produccion.
  await assertSucceeds(
    ana().doc('videos/v-nuevo').set({
      nadadorId: 'u-ana',
      peticionId: 'p-3',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
    }),
  );
});

test('2. y lo lee', async () => {
  await assertSucceeds(ana().doc('videos/v-de-ana').get());
});

test('3. y su entrenador lo lee, que es para quien lo subio', async () => {
  await assertSucceeds(suEntrenador().doc('videos/v-de-ana').get());
});

// --- La puerta del alcance -------------------------------------------------

test('4. sin el alcance de video consentido, no lo anota', async () => {
  // El otro eje: mismo tipo de quien escribe, distinto consentimiento. Camila
  // tiene consentimiento vigente pero no para video.
  await assertFails(
    camila().doc('videos/v-de-camila').set({
      nadadorId: 'u-camila',
      peticionId: 'p-9',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
    }),
  );
});

test('5. ni anota uno a nombre de otra', async () => {
  await assertFails(
    ana().doc('videos/v-ajeno').set({
      nadadorId: 'u-camila',
      peticionId: 'p-9',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
    }),
  );
});

test('6. ni nace ya visto', async () => {
  // Nacer visto saltaria la unica transicion que la I4 vigila, y con ella la
  // cuota del mes se gastaria sin que nadie hubiera mirado nada.
  await assertFails(
    ana().doc('videos/v-trampa').set({
      nadadorId: 'u-ana',
      peticionId: 'p-4',
      subidoEn: UNA_HORA,
      terminaEn: DENTRO_DEL_PLAZO,
      vistoEn: UNA_HORA,
    }),
  );
});

test('7. y una nadadora NO lee el video de otra', async () => {
  await assertFails(camila().doc('videos/v-de-ana').get());
});

test('8. ni un entrenador que no es el suyo', async () => {
  await assertFails(otroEntrenador().doc('videos/v-de-ana').get());
});

// --- La invariante I4, que es de esta feature ------------------------------

test('9. su entrenador marca que lo vio, una vez', async () => {
  await assertSucceeds(
    suEntrenador().doc('videos/v-de-ana').update({ vistoEn: UNA_HORA }),
  );
});

test('10. y NO lo vuelve a marcar', async () => {
  // **El corazon de la I4 de la 019, cuya razon escrita es esta feature**: si
  // se pudiera escribir dos veces, la 020 contaria el mismo video dos veces
  // contra la cuota del mes.
  await assertFails(
    suEntrenador().doc('videos/v-ya-visto').update({ vistoEn: OTRA_HORA }),
  );
});

test('11. ni aprovecha el marcado para cambiar otra cosa', async () => {
  // Estirar `terminaEn` de paso guardaria el video mas de lo que la retencion
  // promete, y la promesa es la misma para todas.
  await assertFails(
    suEntrenador().doc('videos/v-de-ana').update({
      vistoEn: UNA_HORA,
      terminaEn: new Date('2199-01-01T00:00:00.000Z'),
    }),
  );
});

test('12. ella NO marca su propio video como visto', async () => {
  // Marcarlo ella gastaria su propia cuota sin que el hubiera mirado nada, y
  // ademas ver es de el: es su trabajo lo que el campo registra.
  await assertFails(
    ana().doc('videos/v-de-ana').update({ vistoEn: UNA_HORA }),
  );
});

test('13. ni un entrenador ajeno lo marca', async () => {
  await assertFails(
    otroEntrenador().doc('videos/v-de-ana').update({ vistoEn: UNA_HORA }),
  );
});

test('14. y nadie lo borra desde el cliente', async () => {
  // Destruir es del servidor, que puede dejar constancia de que se ejercio el
  // derecho. La misma regla que `registros`.
  await assertFails(ana().doc('videos/v-de-ana').delete());
  await assertFails(suEntrenador().doc('videos/v-de-ana').delete());
});

test('15. un documento con `vistoEn: null` NO se puede marcar visto', async () => {
  // **La prueba que esta feature existe en parte para escribir.**
  //
  // La regla pregunta con `in` y no con `== null`, y el comentario que lo
  // explica lleva desde la 010 en el archivo, arrastrado a traves de levantar
  // una negativa entera. Nunca se ejercito: la 019 lo midio al final y
  // descubrio que colapsarlo dejaba 301 pruebas en verde.
  //
  // Un documento con la clave puesta a nulo LA LLEVA. `!("vistoEn" in
  // resource.data)` es falso, asi que la escritura se niega; `vistoEn == null`
  // seria verdadero y la dejaria pasar. Esa es toda la diferencia, y es la
  // unica razon por la que las reglas de Firestore suben en esta feature.
  await assertFails(
    suEntrenador().doc('videos/v-con-nulo').update({ vistoEn: OTRA_HORA }),
  );
});

test('16. y el de verdad sin la clave si se marca, una sola vez', async () => {
  // La otra mitad del par: si la 15 pasara porque la regla niega SIEMPRE, esto
  // lo caza. Los dos ejes de la distincion, y no uno.
  await assertSucceeds(
    suEntrenador().doc('videos/v-de-ana').update({ vistoEn: UNA_HORA }),
  );
  await assertFails(
    suEntrenador().doc('videos/v-de-ana').update({ vistoEn: OTRA_HORA }),
  );
});
