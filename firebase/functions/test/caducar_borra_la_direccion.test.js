/**
 * **Al caducar, la direccion YA NO ESTA** (feature 028, FR-009c, T040–T042).
 *
 * ## Por que esto se lee COMO ADMINISTRADOR y no a traves de reglas
 *
 * Es el mal comportamiento predicho del control 6, escrito por adelantado: una
 * regla puede **ocultar** un campo que sigue ahi. Leer el documento a traves de
 * reglas y no verlo no prueba que se haya borrado; prueba que no se puede leer,
 * que es otra cosa. Estas pruebas usan el SDK de administrador a proposito,
 * que no pasa por reglas, y afirman que la clave **no esta en el documento**.
 *
 * ## Por que un barrido y no caducar al leerse
 *
 * La 022 acepto que el campo rancio sobreviva porque una retencion rancia es un
 * campo inofensivo. **Una direccion rancia de una menor es el dato todavia
 * ahi.** La FR-009c exige borrado, no desatencion.
 *
 * ## Y por que no es un segundo trabajo programado
 *
 * Es trabajo dado al que YA corre, `renovacionDiaria` ('0 7 * * *',
 * America/Bogota). La 022 descarto un barrido porque una retencion medida en
 * horas no espera a algo que corre una vez al dia; una ventana medida en DIAS
 * si espera. El cerrojo que afirma `hasLength(1)` sobre los `onSchedule(` sigue
 * verde sin tocarlo.
 *
 * Se ejecutan con:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  caducarLasInvitaciones,
  emitirInvitacionPara,
} = require('../lib/comunidad');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'caducar-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const coleccion of [
    'solicitudesDeIngreso',
    'nadadores',
    'comunidades',
    'usuarios',
  ]) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
});

const CUENTA_DEL_ENTRENADOR = 'e-uno';
// **Distintos a la vista**, otra vez: es la linea que sostiene la feature.
const CUENTA_DE_ANA = 'u-ana';
const FICHA_DE_ANA = 'ficha-ana';
const SU_DIRECCION = 'acudiente@ejemplo.com';

const AYER = new Date(Date.now() - 24 * 60 * 60 * 1000);
const DENTRO_DE_UNA_SEMANA = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);

async function sembrarLaFicha() {
  await db()
    .collection('nadadores')
    .doc(FICHA_DE_ANA)
    .set({ nombre: 'Ana', comunidadId: CUENTA_DEL_ENTRENADOR });
}

/** El documento tal cual esta, SIN pasar por reglas. */
async function comoLoVeElAdministrador() {
  const doc = await db()
    .collection('solicitudesDeIngreso')
    .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
    .get();
  return doc;
}

/** Una invitacion por correo que ya se paso de plazo. */
async function unaInvitacionVencida() {
  await sembrarLaFicha();
  await emitirInvitacionPara(db(), {
    nadadorId: FICHA_DE_ANA,
    entrenadorId: CUENTA_DEL_ENTRENADOR,
    correo: SU_DIRECCION,
  });
  // Se mueve el plazo hacia atras en vez de esperar treinta dias.
  await db()
    .collection('solicitudesDeIngreso')
    .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
    .update({ caducaEn: AYER });
}

describe('la direccion solo vive mientras viva la invitacion', () => {
  it('mientras espera, la direccion esta guardada', async () => {
    // **La positiva va primero**, porque sin ella la negativa de abajo pasaria
    // igual contra una invitacion que nunca guardo nada.
    await sembrarLaFicha();
    await emitirInvitacionPara(db(), {
      nadadorId: FICHA_DE_ANA,
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      correo: SU_DIRECCION,
    });

    const doc = await comoLoVeElAdministrador();
    assert.equal(doc.exists, true);
    assert.equal(doc.data().correo, SU_DIRECCION);
    assert.equal(doc.data().origen, 'invitacion');
  });

  it('al caducar, la clave NO ESTA en el documento', async () => {
    await unaInvitacionVencida();

    const caducadas = await caducarLasInvitaciones(db(), new Date());
    assert.equal(caducadas, 1);

    const doc = await comoLoVeElAdministrador();
    assert.equal(doc.exists, true, 'el registro se queda, marcado');
    assert.equal(doc.data().estado, 'caducada');

    // **Leido como ADMINISTRADOR**: no hay regla que pueda estar ocultandolo.
    assert.equal(
      Object.hasOwn(doc.data(), 'correo'),
      false,
      'la direccion tiene que estar BORRADA, no oculta por una regla',
    );
    assert.equal(
      Object.hasOwn(doc.data(), 'codigo'),
      false,
      'el codigo tambien se va: un codigo caducado que sigue ahi se puede probar',
    );
  });

  it('la que sigue viva NO se toca', async () => {
    // Sin esto, un barrido que borrara todo pasaria la prueba de arriba.
    await sembrarLaFicha();
    await emitirInvitacionPara(db(), {
      nadadorId: FICHA_DE_ANA,
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      correo: SU_DIRECCION,
    });
    await db()
      .collection('solicitudesDeIngreso')
      .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
      .update({ caducaEn: DENTRO_DE_UNA_SEMANA });

    const caducadas = await caducarLasInvitaciones(db(), new Date());
    assert.equal(caducadas, 0);

    const doc = await comoLoVeElAdministrador();
    assert.equal(doc.data().estado, 'esperando');
    assert.equal(doc.data().correo, SU_DIRECCION);
  });

  it('una SOLICITUD suya no la toca el barrido', async () => {
    // El barrido filtra por `origen: 'invitacion'`. Caducar lo que ella pidio
    // seria cerrarle una solicitud que nadie contesto todavia, y el camino de
    // la 012 no cambia (FR-008b).
    await sembrarLaFicha();
    await db()
      .collection('solicitudesDeIngreso')
      .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
      .set({
        nadadorId: FICHA_DE_ANA,
        comunidadId: CUENTA_DEL_ENTRENADOR,
        estado: 'esperando',
        caducaEn: AYER,
      });

    const caducadas = await caducarLasInvitaciones(db(), new Date());
    assert.equal(caducadas, 0, 'sin `origen` es una solicitud, y no caduca');

    const doc = await comoLoVeElAdministrador();
    assert.equal(doc.data().estado, 'esperando');
  });
});

describe('la ficha sobrevive a la invitacion que nadie contesto', () => {
  it('caducar NO borra la ficha que el creo', async () => {
    // **D4.** La ficha es trabajo suyo —una persona real, quiza con planes
    // escritos contra ella— y una ficha nunca reclamada es el ESTADO FINAL
    // ESPERADO de una invitacion sin respuesta, no un fallo. Borrarla al
    // caducar borraria su trabajo.
    await unaInvitacionVencida();

    await caducarLasInvitaciones(db(), new Date());

    const ficha = await db().collection('nadadores').doc(FICHA_DE_ANA).get();
    assert.equal(ficha.exists, true, 'la ficha se queda');
    assert.equal(ficha.data().nombre, 'Ana');
    assert.equal(
      ficha.data().comunidadId,
      CUENTA_DEL_ENTRENADOR,
      'y sigue siendo suya: sacarla de su lista seria quitarle su trabajo',
    );
  });

  it('y la ficha no es su cuenta, que no existe', async () => {
    // FR-020. La ficha existe; la cuenta de ella no tiene por que existir, y
    // en este caso no existe.
    await unaInvitacionVencida();
    await caducarLasInvitaciones(db(), new Date());

    const cuenta = await db().collection('usuarios').doc(CUENTA_DE_ANA).get();
    assert.equal(cuenta.exists, false);
    assert.notEqual(FICHA_DE_ANA, CUENTA_DE_ANA);
  });

  it('caducar dos veces no cuenta dos veces', async () => {
    await unaInvitacionVencida();

    assert.equal(await caducarLasInvitaciones(db(), new Date()), 1);
    // Ya no esta `esperando`, asi que la segunda pasada no la ve.
    assert.equal(await caducarLasInvitaciones(db(), new Date()), 0);
  });
});
