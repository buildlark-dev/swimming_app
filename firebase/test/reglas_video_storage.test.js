// Las reglas de Cloud Storage para los videos (feature 019).
//
// **Esta suite no existia.** El proyecto no tenia Storage de ninguna clase
// hasta esta feature. Pero el principio III ya la exigia por su nombre, y
// nombrando los videos:
//
// > «Las reglas de seguridad de Firestore **y Storage** DEBEN probarse
// > automaticamente contra el emulador, incluyendo casos negativos: un nadador
// > no puede leer los datos **ni los videos** de otro.»
//
// Esa frase llevaba sin poder cumplirse desde que se escribio.
//
// ## Las dos reglas de esta suite, heredadas de reglas_frontera.test.js
//
// 1. **Las pruebas que importan son las que PASAN.** Contra un fichero que
//    niega todo, cualquier negacion pasa. Cada negacion de aqui tiene su
//    contraparte positiva: si la entrenadora de Ana deja de poder ver su
//    video, esta suite se cae, y eso impide confundir «cerrado» con «no
//    funciona nada».
//
// 2. **Los dos ejes varian.** El consentimiento decide si el archivo puede
//    existir; la pertenencia decide quien lo mira. Una prueba que solo mueva
//    uno pasa en vacio —la trampa que dejo hueca la T038 de la 025, la
//    compuerta de la 026 en su primer intento y el control 10 de la 027—.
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

let entorno;

// Un video de verdad es grande; para las reglas basta con unos bytes que
// digan ser video. Lo que se prueba aqui es quien puede, no que se reproduzca.
const UNOS_BYTES = Buffer.from([0, 1, 2, 3]);
const COMO_VIDEO = { contentType: 'video/mp4' };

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
    storage: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'storage.rules'),
        'utf8',
      ),
      host: '127.0.0.1',
      port: 9199,
    },
  });
});

after(async () => {
  if (entorno) await entorno.cleanup();
});

const DENTRO_DEL_PLAZO = new Date('2099-01-01T00:00:00.000Z');
const YA_VENCIDO = new Date('2020-01-01T00:00:00.000Z');

beforeEach(async () => {
  await entorno.clearFirestore();

  // Las fichas y los documentos de video, escritos sin reglas: lo que se
  // prueba aqui es quien los lee, no como llegaron.
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('nadadores/u-ana').set({ comunidadId: 'e-uno' });
    await db.doc('nadadores/u-camila').set({ comunidadId: 'e-dos' });

    await db.doc('videos/v-de-ana').set({
      nadadorId: 'u-ana',
      terminaEn: DENTRO_DEL_PLAZO,
    });
    await db.doc('videos/v-vencido').set({
      nadadorId: 'u-ana',
      terminaEn: YA_VENCIDO,
    });
    await db.doc('videos/v-de-camila').set({
      nadadorId: 'u-camila',
      terminaEn: DENTRO_DEL_PLAZO,
    });

    // **Y los bytes.** Sin objeto en el bucket, leer da un 404 y no una
    // negativa de reglas, y las dos cosas se parecen demasiado desde una
    // prueba: la primera version de esta suite daba rojo en las tres pruebas
    // positivas por esto, no porque las reglas negaran nada.
    //
    // Tambien hace falta para la prueba 8: sin objeto, sobrescribir es crear,
    // y crear si esta permitido.
    const bucket = ctx.storage();
    await bucket.ref('videos/u-ana/v-de-ana').put(UNOS_BYTES, COMO_VIDEO);
    await bucket.ref('videos/u-ana/v-vencido').put(UNOS_BYTES, COMO_VIDEO);
    await bucket.ref('videos/u-camila/v-de-camila').put(UNOS_BYTES, COMO_VIDEO);
    // Un objeto SIN documento: la subida que no termino (prueba 5).
    await bucket
      .ref('videos/u-ana/v-sin-documento')
      .put(UNOS_BYTES, COMO_VIDEO);
  });
});

// Ella. Su identificador de cuenta es el de su ficha, y de ahi sale la ruta.
const ana = () => entorno.authenticatedContext('u-ana', { rol: 'nadador' }).storage();

// Otra nadadora, de otra comunidad.
const camila = () =>
  entorno.authenticatedContext('u-camila', { rol: 'nadador' }).storage();

// El entrenador de Ana.
const suyo = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).storage();

// El de Camila. **Este es el punto de la frontera de la feature 012.**
const ajeno = () =>
  entorno.authenticatedContext('e-dos', { rol: 'entrenador' }).storage();

const deAna = (quien, cual = 'v-de-ana') =>
  quien.ref(`videos/u-ana/${cual}`);

// --------------------------------------------------------------------------
// Lo que SI se puede: las pruebas que sostienen a todas las demas
// --------------------------------------------------------------------------

test('ella ve su propio video', async () => {
  await assertSucceeds(deAna(ana()).getDownloadURL());
});

test('su entrenador ve su video', async () => {
  // **Si esta se cae, la feature no funciona** y todas las negaciones de
  // abajo pasarian igual. Es la que impide confundir «cerrado» con «roto».
  await assertSucceeds(deAna(suyo()).getDownloadURL());
});

test('ella sube un video a su propia ruta', async () => {
  await assertSucceeds(
    ana().ref('videos/u-ana/v-nuevo').put(UNOS_BYTES, COMO_VIDEO),
  );
});

// --------------------------------------------------------------------------
// Los ocho casos negativos que pide contracts/almacenamiento.md
// --------------------------------------------------------------------------

test('1. un entrenador de otra comunidad no lee el archivo por su ruta', async () => {
  await assertFails(deAna(ajeno()).getDownloadURL());
});

test('2. un entrenador de otra comunidad no lista sus videos', async () => {
  await assertFails(ajeno().ref('videos/u-ana').listAll());
});

test('3. una nadadora no lee el video de otra', async () => {
  await assertFails(deAna(camila()).getDownloadURL());
});

test('4. pasado el plazo no lo lee nadie, ni ella', async () => {
  // Los tres, porque «cerrado» significa cerrado para todos. Una version que
  // solo comprobara al entrenador pasaria sobre un vencimiento que a ella no
  // la afecta, y entonces el plazo declarado seria mentira.
  await assertFails(deAna(ana(), 'v-vencido').getDownloadURL());
  await assertFails(deAna(suyo(), 'v-vencido').getDownloadURL());
  await assertFails(deAna(ajeno(), 'v-vencido').getDownloadURL());
});

test('5. un objeto sin documento no es un video y no se lee', async () => {
  // Una subida que no termino. No esta en ningun listado, no se reporta como
  // lograda, y aqui se comprueba que tampoco se puede leer.
  await assertFails(deAna(ana(), 'v-sin-documento').getDownloadURL());
  await assertFails(deAna(suyo(), 'v-sin-documento').getDownloadURL());
});

test('6. no se sube algo que no es un video', async () => {
  await assertFails(
    ana()
      .ref('videos/u-ana/v-otro')
      .put(UNOS_BYTES, { contentType: 'application/pdf' }),
  );
});

test('7. no se escribe en la ruta de otra nadadora', async () => {
  await assertFails(
    camila().ref('videos/u-ana/v-colado').put(UNOS_BYTES, COMO_VIDEO),
  );
});

test('8. nadie sobrescribe un video que ya esta', async () => {
  // Un video que se puede sobrescribir es un video cuya fecha de subida
  // miente, y con ella su plazo.
  await assertFails(deAna(ana()).put(UNOS_BYTES, COMO_VIDEO));
});

// --------------------------------------------------------------------------
// La frontera, con los dos ejes moviendose
// --------------------------------------------------------------------------

test('perder la pertenencia corta el acceso en la siguiente lectura', async () => {
  // Antes: su entrenador la ve. Eso ya lo afirma la prueba de arriba, pero se
  // repite aqui para que este caso no dependa del orden en que corran.
  await assertSucceeds(deAna(suyo()).getDownloadURL());

  await entorno.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc('nadadores/u-ana').set({ comunidadId: '' });
  });

  // Despues: no. **Y no ha corrido ningun barrido**: la pertenencia tiene una
  // sola casa, asi que cambiarla ahi cambia la respuesta en todas partes.
  await assertFails(deAna(suyo()).getDownloadURL());

  // Y ella sigue viendo lo suyo: perder entrenador no le quita su video.
  await assertSucceeds(deAna(ana()).getDownloadURL());
});

test('una nadadora que no es de nadie no es de ningun entrenador', async () => {
  // La cadena vacia no vale como respuesta, y es la copia exacta de la
  // decision que firestore.rules tomo en su dia.
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('nadadores/u-sola').set({ comunidadId: '' });
    await db.doc('videos/v-de-sola').set({
      nadadorId: 'u-sola',
      terminaEn: DENTRO_DEL_PLAZO,
    });
  });

  const vacio = entorno
    .authenticatedContext('e-vacio', { rol: 'entrenador' })
    .storage();

  await assertFails(vacio.ref('videos/u-sola/v-de-sola').getDownloadURL());
});

test('sin entrar no se lee nada', async () => {
  await assertFails(
    entorno.unauthenticatedContext().storage()
      .ref('videos/u-ana/v-de-ana')
      .getDownloadURL(),
  );
});

// --------------------------------------------------------------------------
// Borrar destruye, y lo puede pedir ella (FR-017a, FR-018)
// --------------------------------------------------------------------------

test('ella borra su propio video', async () => {
  await assertSucceeds(deAna(ana()).delete());
});

test('su entrenador NO borra su video', async () => {
  // El video es de ella (principio V). El entrenador lo mira; no decide
  // cuanto dura ni cuando se va.
  await assertFails(deAna(suyo()).delete());
});

test('una nadadora no borra el video de otra', async () => {
  await assertFails(deAna(camila()).delete());
});
