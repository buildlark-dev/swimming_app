// Las reglas de las horas abiertas y las citas presenciales (022).
//
// **Aqui viven cuatro de las cinco invariantes nuevas**, y las cuatro las hace
// cumplir la regla y no el cliente:
//
//   - **I22**: una hora la sostiene o la reserva exactamente una familia.
//     `reservadaPor` pasa de AUSENTE a un valor, una vez. Se pregunta con `in` y
//     NUNCA con `== null`, porque un documento que lleva la clave puesta a nulo
//     LA LLEVA. **Y el documento de esa forma se siembra aqui desde el primer
//     dia**: la 019b midio que en nueve features ninguna prueba lo habia mandado
//     nunca, asi que colapsar el `in` dejaba catorce en verde; la 021 lo mando y
//     el colapso tiro dos pruebas. Aqui no se espera a medirlo.
//   - **I23**: una cita se traslada como mucho una vez. `yaSeTraslado` va de
//     falso a verdadero y nunca de vuelta. **Un «una vez» que no se guarda en
//     ningun sitio es una promesa sin mecanismo.**
//   - **I24**: un importe cobrado no cambia nunca.
//   - Y la mitad de la **I25**: ningun lugar de mas se escribe desde el cliente.
//
// No hay funcion de servidor para nada de esto: llegaria con credenciales de
// administrador, que **no pasan por las reglas**, asi que tiraria la proteccion
// en vez de sumarla.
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
const SOSTENIDA_HASTA = new Date('2026-12-24T15:30:00.000Z');
const LUGAR = 'Piscina publica donde entrena el equipo';
const COTIZADO = 9500000;

beforeEach(async () => {
  await entorno.clearFirestore();
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('nadadores/u-ana').set({ comunidadId: 'e-uno' });
    await db.doc('nadadores/u-camila').set({ comunidadId: 'e-dos' });
    await db.doc('usuarios/u-ana').set({ nadadorId: 'u-ana' });
    await db.doc('usuarios/u-camila').set({ nadadorId: 'u-camila' });

    // Una hora libre: **sin la clave de reserva ni la de retencion**, que es lo
    // que significa libre.
    await db.doc('horasAbiertas/h-libre').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
    });

    // **La hora con la clave PUESTA A NULO.** Es la forma que nadie manda por
    // defecto y la unica que distingue `in` de `== null`.
    await db.doc('horasAbiertas/h-con-nulo').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      reservadaPor: null,
      sostenidaPor: null,
    });

    // Una que Ana esta sosteniendo mientras paga.
    await db.doc('horasAbiertas/h-sostenida').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      sostenidaPor: 'u-ana',
      sostenidaHasta: SOSTENIDA_HASTA,
    });

    // Una que Ana ya pago.
    await db.doc('horasAbiertas/h-de-ana').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      reservadaPor: 'u-ana',
      reservadaEn: EMPIEZA,
    });

    await db.doc('citasPresenciales/u-ana-h-de-ana').set({
      horaId: 'h-de-ana',
      nadadorId: 'u-ana',
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: EMPIEZA,
    });

    // Una ya trasladada: su unico traslado esta gastado.
    await db.doc('citasPresenciales/u-ana-trasladada').set({
      horaId: 'h-libre',
      nadadorId: 'u-ana',
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: true,
      pagadaEn: EMPIEZA,
    });
  });
});

const comoAna = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();
const comoCamila = () =>
  entorno.authenticatedContext('u-camila', { rol: 'nadador' }).firestore();
const comoElEntrenador = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();
const sinEntrar = () => entorno.unauthenticatedContext().firestore();

// --- Quien ve las horas ----------------------------------------------------

test('nadie que no haya entrado ve las horas', async () => {
  await assertFails(sinEntrar().doc('horasAbiertas/h-libre').get());
});

test('cualquiera que haya entrado ve las horas: tiene que poder elegir', async () => {
  await assertSucceeds(comoAna().doc('horasAbiertas/h-libre').get());
  await assertSucceeds(comoCamila().doc('horasAbiertas/h-libre').get());
});

// --- Quien abre y retira ---------------------------------------------------

test('una nadadora no abre horas', async () => {
  await assertFails(
    comoAna().doc('horasAbiertas/h-nueva').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
    }),
  );
});

test('el entrenador abre una hora', async () => {
  await assertSucceeds(
    comoElEntrenador().doc('horasAbiertas/h-nueva').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
    }),
  );
});

test('ni el entrenador abre una hora sin lugar (FR-016)', async () => {
  await assertFails(
    comoElEntrenador().doc('horasAbiertas/h-nueva').set({
      empiezaEn: EMPIEZA,
      lugar: '',
      centavosCotizados: COTIZADO,
    }),
  );
});

test('ni una hora sin cotizacion', async () => {
  await assertFails(
    comoElEntrenador().doc('horasAbiertas/h-nueva').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: 0,
    }),
  );
});

test('ni una hora que nazca ya reservada', async () => {
  await assertFails(
    comoElEntrenador().doc('horasAbiertas/h-nueva').set({
      empiezaEn: EMPIEZA,
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      reservadaPor: 'u-ana',
    }),
  );
});

test('el entrenador retira una hora que nadie pago', async () => {
  await assertSucceeds(comoElEntrenador().doc('horasAbiertas/h-libre').delete());
});

test('pero NO una que ya esta pagada: no es suya para borrarla (FR-006)', async () => {
  await assertFails(comoElEntrenador().doc('horasAbiertas/h-de-ana').delete());
});

test('una nadadora no retira ninguna hora', async () => {
  await assertFails(comoAna().doc('horasAbiertas/h-libre').delete());
});

// --- La retencion, I22 -----------------------------------------------------

test('sostener una hora libre funciona', async () => {
  await assertSucceeds(
    comoAna().doc('horasAbiertas/h-libre').update({
      sostenidaPor: 'u-ana',
      sostenidaHasta: SOSTENIDA_HASTA,
    }),
  );
});

test('no se sostiene en nombre de otra', async () => {
  await assertFails(
    comoAna().doc('horasAbiertas/h-libre').update({
      sostenidaPor: 'u-camila',
      sostenidaHasta: SOSTENIDA_HASTA,
    }),
  );
});

test('una hora que otra ya sostiene no se vuelve a sostener', async () => {
  await assertFails(
    comoCamila().doc('horasAbiertas/h-sostenida').update({
      sostenidaPor: 'u-camila',
      sostenidaHasta: SOSTENIDA_HASTA,
    }),
  );
});

test('una hora ya pagada no se sostiene (I22)', async () => {
  await assertFails(
    comoCamila().doc('horasAbiertas/h-de-ana').update({
      sostenidaPor: 'u-camila',
      sostenidaHasta: SOSTENIDA_HASTA,
    }),
  );
});

test('una hora con las claves a NULO tampoco se sostiene', async () => {
  // **Esta es la prueba que hace medible el colapso de `in` a `== null`.** Con
  // `in` el documento lleva la clave y la regla niega; con `== null` la dejaria
  // pasar. La 019b tardo nueve features en mandar un documento asi.
  await assertFails(
    comoCamila().doc('horasAbiertas/h-con-nulo').update({
      sostenidaPor: 'u-camila',
      sostenidaHasta: SOSTENIDA_HASTA,
    }),
  );
});

test('sostener no permite cambiar el lugar ni la cotizacion de paso', async () => {
  await assertFails(
    comoAna().doc('horasAbiertas/h-libre').update({
      sostenidaPor: 'u-ana',
      sostenidaHasta: SOSTENIDA_HASTA,
      centavosCotizados: 1,
    }),
  );
});

// --- La carrera por la hora ------------------------------------------------
//
// **Copiada de la 021**, que a su vez siguio el molde de los ocho pagos
// concurrentes de la 020. Dos `await` del mismo proceso SE SERIALIZAN, asi que
// una prueba secuencial no mide nada: el control 5 de la 020 siguio en verde
// hasta que se sembraron ocho de verdad, y su propio comentario dice que «se
// arreglo la prueba, no el control».

test('ocho retenciones simultaneas de una hora resuelven a EXACTAMENTE una', async () => {
  const cuantas = 8;

  const intentos = await Promise.allSettled(
    Array.from({ length: cuantas }, (_, i) =>
      entorno
        .authenticatedContext(`u-${i}`, { rol: 'nadador' })
        .firestore()
        .doc('horasAbiertas/h-libre')
        .update({
          sostenidaPor: `u-${i}`,
          sostenidaHasta: SOSTENIDA_HASTA,
        }),
    ),
  );

  const quePasaron = intentos.filter((r) => r.status === 'fulfilled').length;

  if (quePasaron !== 1) {
    throw new Error(
      `${quePasaron} de ${cuantas} retenciones simultaneas pasaron, y solo puede ` +
        'pasar UNA. Dos familias llegarian a pagar la misma hora, y devolverle ' +
        'el dinero a una es peor que hacer esperar a la otra.',
    );
  }
});

// --- Confirmar y soltar ----------------------------------------------------

// **INVERTIDA POR LA 029, y el producto era lo que estaba mal.**
//
// Esto afirmaba que quien sostiene una hora **la declara pagada**, y la rama 2
// del `update` lo permitia: sin comprobar pago ninguno. **Sostener no es
// pagar.** La afirmacion era fiel a la regla, y la regla regalaba el producto.
//
// Confirmar es del servidor desde la 029 —el unico que sabe que el pago se
// aprobo— y escribe por el SDK de administrador, que no pasa por reglas.
//
// **Esta es una de las DOS unicas afirmaciones existentes que la 029 invierte**
// (con «una cita nace sin trasladar»), y las dos afirman la misma puerta
// abierta. La prohibicion de la FR-020 cubre las suites de SUSCRIPCION, no
// esta, y la T065 lo comprueba con `git diff --stat`.
test('quien sostiene la hora NO la confirma: eso lo hace el pago', async () => {
  await assertFails(
    comoAna().doc('horasAbiertas/h-sostenida').update({
      reservadaPor: 'u-ana',
      reservadaEn: serverTimestamp(),
    }),
  );
});

test('quien NO la sostiene no la confirma', async () => {
  await assertFails(
    comoCamila().doc('horasAbiertas/h-sostenida').update({
      reservadaPor: 'u-camila',
      reservadaEn: serverTimestamp(),
    }),
  );
});

test('confirmar no permite cambiar la cotizacion de paso (FR-012)', async () => {
  await assertFails(
    comoAna().doc('horasAbiertas/h-sostenida').update({
      reservadaPor: 'u-ana',
      reservadaEn: serverTimestamp(),
      centavosCotizados: 1,
    }),
  );
});

test('quien sostiene la hora la suelta', async () => {
  await assertSucceeds(
    comoAna().doc('horasAbiertas/h-sostenida').update({
      sostenidaPor: deleteField(),
      sostenidaHasta: deleteField(),
    }),
  );
});

test('otra no suelta la hora que sostiene una', async () => {
  await assertFails(
    comoCamila().doc('horasAbiertas/h-sostenida').update({
      sostenidaPor: deleteField(),
      sostenidaHasta: deleteField(),
    }),
  );
});

// --- El entrenador cambia lugar y cotizacion -------------------------------

test('el entrenador cambia la cotizacion de una hora sin pagar', async () => {
  await assertSucceeds(
    comoElEntrenador().doc('horasAbiertas/h-libre').update({
      centavosCotizados: 12000000,
    }),
  );
});

test('pero NO la de una hora ya pagada (FR-012, I24)', async () => {
  await assertFails(
    comoElEntrenador().doc('horasAbiertas/h-de-ana').update({
      centavosCotizados: 12000000,
    }),
  );
});

// --- Las citas -------------------------------------------------------------

test('una familia lee su propia cita', async () => {
  await assertSucceeds(comoAna().doc('citasPresenciales/u-ana-h-de-ana').get());
});

test('otra familia NO lee la cita de una', async () => {
  await assertFails(comoCamila().doc('citasPresenciales/u-ana-h-de-ana').get());
});

test('su entrenador lee su cita', async () => {
  await assertSucceeds(
    comoElEntrenador().doc('citasPresenciales/u-ana-h-de-ana').get(),
  );
});

// **INVERTIDA POR LA 029, y el producto era lo que estaba mal.**
//
// Esto hacia que Ana creara su propia cita **como cliente raso**, con el
// importe en la mano, y afirmaba que lo CONSEGUIA. El `create` no la ataba a
// ningun pago, asi que **una cita era gratis** y esta prueba lo llamaba
// correcto. Nadie lo vio porque nada en `lib/` llamo jamas a
// `confirmarLaCita`: el camino se escribio, se afirmo y no se camino nunca.
//
// Lo que se queria probar —que una cita nace sin trasladar— **sigue probado**,
// ahora donde de verdad se crea: el servidor. Lo que se retira es la afirmacion
// de que un cliente puede crearla.
test('un cliente NO crea su propia cita: una cita la crea el pago', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-nueva').set({
      horaId: 'h-libre',
      nadadorId: 'u-ana',
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: serverTimestamp(),
    }),
  );
});

test('una cita NO nace ya trasladada: se gastaria su unico traslado sola', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-nueva').set({
      horaId: 'h-libre',
      nadadorId: 'u-ana',
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: true,
      pagadaEn: serverTimestamp(),
    }),
  );
});

test('una cita NO se crea en nombre de otra', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-camila-nueva').set({
      horaId: 'h-libre',
      nadadorId: 'u-camila',
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: serverTimestamp(),
    }),
  );
});

test('una cita NO nace ya devuelta', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-nueva').set({
      horaId: 'h-libre',
      nadadorId: 'u-ana',
      centavosPagados: COTIZADO,
      lugar: LUGAR,
      yaSeTraslado: false,
      pagadaEn: serverTimestamp(),
      devueltaEn: serverTimestamp(),
    }),
  );
});

// --- El traslado unico, I23 ------------------------------------------------

test('una cita se traslada UNA vez', async () => {
  await assertSucceeds(
    comoAna().doc('citasPresenciales/u-ana-h-de-ana').update({
      horaId: 'h-libre',
      yaSeTraslado: true,
    }),
  );
});

test('y una ya trasladada NO se traslada otra vez (I23)', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-trasladada').update({
      horaId: 'h-sostenida',
      yaSeTraslado: true,
    }),
  );
});

test('`yaSeTraslado` no vuelve a falso', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-trasladada').update({
      yaSeTraslado: false,
    }),
  );
});

test('trasladar no permite cambiar lo cobrado de paso (I24)', async () => {
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-h-de-ana').update({
      horaId: 'h-libre',
      yaSeTraslado: true,
      centavosPagados: 1,
    }),
  );
});

test('otra familia no traslada la cita de una', async () => {
  await assertFails(
    comoCamila().doc('citasPresenciales/u-ana-h-de-ana').update({
      horaId: 'h-libre',
      yaSeTraslado: true,
    }),
  );
});

// --- La devolucion, solo por SU ausencia -----------------------------------

test('el entrenador devuelve el dinero por su propia ausencia', async () => {
  await assertSucceeds(
    comoElEntrenador().doc('citasPresenciales/u-ana-h-de-ana').update({
      devueltaEn: serverTimestamp(),
    }),
  );
});

test('la familia NO llega a la devolucion, y eso es a proposito', async () => {
  // La D2 no le da ninguna via, asi que ofrecerle una muerta seria una promesa
  // falsa. Y esto no convierte al entrenador en arbitro: **la unica culpa que se
  // juzga es la suya**.
  await assertFails(
    comoAna().doc('citasPresenciales/u-ana-h-de-ana').update({
      devueltaEn: serverTimestamp(),
    }),
  );
});

test('el entrenador no devuelve dos veces', async () => {
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc('citasPresenciales/u-ana-h-de-ana').update({
      devueltaEn: EMPIEZA,
    });
  });
  await assertFails(
    comoElEntrenador().doc('citasPresenciales/u-ana-h-de-ana').update({
      devueltaEn: serverTimestamp(),
    }),
  );
});

test('devolver no permite cambiar lo cobrado de paso', async () => {
  await assertFails(
    comoElEntrenador().doc('citasPresenciales/u-ana-h-de-ana').update({
      devueltaEn: serverTimestamp(),
      centavosPagados: 1,
    }),
  );
});

test('una cita NO se borra nunca: el principio V hace suyo su registro', async () => {
  await assertFails(comoAna().doc('citasPresenciales/u-ana-h-de-ana').delete());
  await assertFails(
    comoElEntrenador().doc('citasPresenciales/u-ana-h-de-ana').delete(),
  );
});
