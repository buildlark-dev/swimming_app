// Las reglas de las plazas de encuentro y de los encuentros gastados (021).
//
// **Aqui vive la invariante I17, y toda la feature descansa en ella**: una plaza
// la sostiene exactamente una nadadora. No la hace cumplir el cliente ni una
// funcion de servidor —que llegaria con credenciales de administrador, las
// cuales NO pasan por las reglas—, sino esta regla: `reservadaPor` pasa de
// AUSENTE a un valor, una vez.
//
// ## La distincion que la 019b pago cara, aplicada desde el primer dia
//
// Se pregunta con `in` y NUNCA con `== null`. Un documento que lleva la clave
// puesta a nulo LA LLEVA, asi que `== null` seria cierto sobre el y una segunda
// reserva pasaria por encima de la primera.
//
// La 019b midio con grep que, en nueve features, **ninguna prueba habia mandado
// nunca un documento con la clave a nulo**: colapsar el `in` a `== null` dejaba
// catorce pruebas en verde. Por eso la prueba de esa forma esta aqui desde el
// principio y no nueve features despues.
//
// Se ejecutan contra el emulador:  npm --prefix firebase test

const { test, before, after, beforeEach } = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const { serverTimestamp, deleteField } = require('firebase/firestore');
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

const EMPIEZA = new Date('2026-12-30T15:00:00.000Z');
const MES = new Date('2026-12-01T00:00:00.000Z');
const OTRO_MES = new Date('2026-11-01T00:00:00.000Z');
const ENLACE = 'https://meet.google.com/abc-defg-hij';

beforeEach(async () => {
  await entorno.clearFirestore();
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('nadadores/u-ana').set({ comunidadId: 'e-uno' });
    await db.doc('nadadores/u-camila').set({ comunidadId: 'e-dos' });
    await db.doc('usuarios/u-ana').set({ nadadorId: 'u-ana' });
    await db.doc('usuarios/u-camila').set({ nadadorId: 'u-camila' });

    // Una plaza libre: **sin la clave de reserva**, que es lo que significa
    // libre.
    await db.doc('plazasDeEncuentro/p-libre').set({
      empiezaEn: EMPIEZA,
      enlace: ENLACE,
    });

    // **La plaza con la clave PUESTA A NULO.** Es la forma que nadie manda por
    // defecto y la que distingue `in` de `== null`.
    await db.doc('plazasDeEncuentro/p-con-nulo').set({
      empiezaEn: EMPIEZA,
      enlace: ENLACE,
      reservadaPor: null,
    });

    // Una ya sostenida por Ana.
    await db.doc('plazasDeEncuentro/p-de-ana').set({
      empiezaEn: EMPIEZA,
      enlace: ENLACE,
      reservadaPor: 'u-ana',
      reservadaEn: EMPIEZA,
    });

    await db.doc('encuentrosGastados/u-ana-p-de-ana').set({
      nadadorId: 'u-ana',
      plazaId: 'p-de-ana',
      mesDelEncuentro: MES,
      gastadoEn: EMPIEZA,
    });
  });
});

const ana = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();
const camila = () =>
  entorno.authenticatedContext('u-camila', { rol: 'nadador' }).firestore();
const entrenadorUno = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();
const sinEntrar = () => entorno.unauthenticatedContext().firestore();

// --- Quien ve las plazas ---------------------------------------------------

test('sin entrar no se ven las plazas', async () => {
  await assertFails(sinEntrar().doc('plazasDeEncuentro/p-libre').get());
});

test('quien ha entrado ve las plazas, porque tiene que elegir una', async () => {
  await assertSucceeds(ana().doc('plazasDeEncuentro/p-libre').get());
});

// --- Quien ofrece ----------------------------------------------------------

test('una nadadora no puede ofrecer una plaza', async () => {
  await assertFails(
    ana().doc('plazasDeEncuentro/p-nueva').set({
      empiezaEn: EMPIEZA,
      enlace: ENLACE,
    }),
  );
});

test('el entrenador ofrece una plaza con enlace', async () => {
  await assertSucceeds(
    entrenadorUno().doc('plazasDeEncuentro/p-nueva').set({
      empiezaEn: EMPIEZA,
      enlace: ENLACE,
    }),
  );
});

test('una plaza sin enlace no se ofrece (FR-019)', async () => {
  await assertFails(
    entrenadorUno().doc('plazasDeEncuentro/p-nueva').set({
      empiezaEn: EMPIEZA,
      enlace: '',
    }),
  );
});

test('una plaza no puede nacer con la clave de reserva puesta', async () => {
  await assertFails(
    entrenadorUno().doc('plazasDeEncuentro/p-nueva').set({
      empiezaEn: EMPIEZA,
      enlace: ENLACE,
      reservadaPor: null,
    }),
  );
});

// --- La invariante I17 -----------------------------------------------------

test('reservar una plaza libre funciona', async () => {
  await assertSucceeds(
    ana().doc('plazasDeEncuentro/p-libre').update({
      reservadaPor: 'u-ana',
      reservadaEn: serverTimestamp(),
    }),
  );
});

test('no se puede reservar en nombre de otra', async () => {
  await assertFails(
    ana().doc('plazasDeEncuentro/p-libre').update({
      reservadaPor: 'u-camila',
      reservadaEn: serverTimestamp(),
    }),
  );
});

test('una plaza ya sostenida no se puede volver a reservar (I17)', async () => {
  await assertFails(
    camila().doc('plazasDeEncuentro/p-de-ana').update({
      reservadaPor: 'u-camila',
      reservadaEn: serverTimestamp(),
    }),
  );
});

// **LA PRUEBA QUE HACE MEDIBLE LA DISTINCION.**
//
// La plaza lleva `reservadaPor: null`, asi que LA CLAVE ESTA. Con `in` la regla
// niega; con `== null` la dejaria pasar. Si se colapsa el predicado, esta es la
// unica prueba de toda la suite que se cae.
test('una plaza con la clave a nulo tampoco se puede reservar', async () => {
  await assertFails(
    ana().doc('plazasDeEncuentro/p-con-nulo').update({
      reservadaPor: 'u-ana',
      reservadaEn: serverTimestamp(),
    }),
  );
});

test('reservar no puede cambiar el enlace de paso', async () => {
  await assertFails(
    ana().doc('plazasDeEncuentro/p-libre').update({
      reservadaPor: 'u-ana',
      reservadaEn: serverTimestamp(),
      enlace: 'https://otra.cosa/entera',
    }),
  );
});

// --- Soltar ----------------------------------------------------------------

test('quien la sostiene puede soltarla', async () => {
  await assertSucceeds(
    ana().doc('plazasDeEncuentro/p-de-ana').update({
      reservadaPor: deleteField(),
      reservadaEn: deleteField(),
      soltadaEn: serverTimestamp(),
    }),
  );
});

test('otra no puede soltar la plaza de Ana', async () => {
  await assertFails(
    camila().doc('plazasDeEncuentro/p-de-ana').update({
      reservadaPor: deleteField(),
      soltadaEn: serverTimestamp(),
    }),
  );
});

// --- Retirar ---------------------------------------------------------------

test('una nadadora no puede retirar una plaza', async () => {
  await assertFails(ana().doc('plazasDeEncuentro/p-libre').delete());
});

test('el entrenador retira una plaza', async () => {
  await assertSucceeds(entrenadorUno().doc('plazasDeEncuentro/p-libre').delete());
});

// --- Los encuentros gastados -----------------------------------------------

test('ella lee su propio apunte', async () => {
  await assertSucceeds(ana().doc('encuentrosGastados/u-ana-p-de-ana').get());
});

test('otra nadadora no lee el apunte de Ana', async () => {
  await assertFails(camila().doc('encuentrosGastados/u-ana-p-de-ana').get());
});

test('su entrenador lee el apunte', async () => {
  await assertSucceeds(
    entrenadorUno().doc('encuentrosGastados/u-ana-p-de-ana').get(),
  );
});

test('solo puede apuntarse a si misma', async () => {
  await assertFails(
    ana().doc('encuentrosGastados/u-camila-p-libre').set({
      nadadorId: 'u-camila',
      plazaId: 'p-libre',
      mesDelEncuentro: MES,
      gastadoEn: serverTimestamp(),
    }),
  );
});

// **El mes del apunte tiene que ser el de la PLAZA** (I20): sin esta regla
// podria apuntar el gasto en un mes cualquiera y reservar dos del mismo.
test('el mes del apunte no lo elige ella', async () => {
  await assertFails(
    ana().doc('encuentrosGastados/u-ana-p-libre').set({
      nadadorId: 'u-ana',
      plazaId: 'p-libre',
      mesDelEncuentro: OTRO_MES,
      gastadoEn: serverTimestamp(),
    }),
  );
});

test('un apunte no se puede editar nunca (I18)', async () => {
  await assertFails(
    ana()
      .doc('encuentrosGastados/u-ana-p-de-ana')
      .update({ mesDelEncuentro: OTRO_MES }),
  );
});

test('ella borra su apunte al soltar a tiempo', async () => {
  await assertSucceeds(
    ana().doc('encuentrosGastados/u-ana-p-de-ana').delete(),
  );
});

test('otra no borra el apunte de Ana', async () => {
  await assertFails(
    camila().doc('encuentrosGastados/u-ana-p-de-ana').delete(),
  );
});

// --- La carrera por la plaza (T041, control 5) -----------------------------
//
// **Predicho a NO disparar desde intentos secuenciales**, y por eso aqui se
// SIEMBRA el solapamiento. Dos `await` del mismo proceso se serializan: el
// control 5 de la 020 siguio en verde hasta que se sembraron ocho pagos
// concurrentes de verdad, y su propio comentario dice que «se arreglo la
// prueba, no el control».
//
// Ocho intentos simultaneos sobre UNA plaza libre. Firestore serializa las
// escrituras sobre un documento y vuelve a evaluar la regla contra lo ya
// comprometido, asi que exactamente uno tiene que pasar.

test('ocho reservas simultaneas de una plaza resuelven a EXACTAMENTE una', async () => {
  const cuantas = 8;

  const intentos = await Promise.allSettled(
    Array.from({ length: cuantas }, (_, i) =>
      entorno
        .authenticatedContext(`u-${i}`, { rol: 'nadador' })
        .firestore()
        .doc('plazasDeEncuentro/p-libre')
        .update({
          reservadaPor: `u-${i}`,
          reservadaEn: serverTimestamp(),
        }),
    ),
  );

  const quePasaron = intentos.filter((r) => r.status === 'fulfilled').length;

  if (quePasaron !== 1) {
    throw new Error(
      `${quePasaron} de ${cuantas} reservas simultaneas pasaron, y solo puede ` +
        'pasar UNA. Dos nadadoras sostendrian la misma media hora, y la ' +
        'segunda llegaria a una sala donde ya hay otra.',
    );
  }

  // Y la plaza quedo sostenida por una sola, no por la ultima que escribio.
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const doc = await ctx
      .firestore()
      .doc('plazasDeEncuentro/p-libre')
      .get();
    const quien = doc.data().reservadaPor;
    if (typeof quien !== 'string' || !quien.startsWith('u-')) {
      throw new Error(`la plaza quedo con reservadaPor = ${quien}`);
    }
  });
});
