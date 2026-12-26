// **Que se compro se decide ANTES de que nada actue** (029, T020, T021, T023).
//
// ## El defecto que esta suite existe para cerrar, y por que fue tan caro
//
// La referencia de un pago de cita es `${nadadorId}|cita|${horaId}|${ts}`. El
// handler la partia por `|` y leia **`partes[1]` como el NIVEL y `partes[2]`
// como el CICLO**, asi que llamaba al otorgamiento con nivel `cita`, y ese
// **LANZA** `No existe el nivel cita.`
//
// Nadie lo capturaba, y la transaccion se anota `APPROVED` **ANTES** de
// descodificar, asi que **cada reintento se descartaba como `repetida`**. El
// dinero se movia y la cita no se creaba nunca, por ningun camino. La unica
// prueba que tocaba esto afirmaba el FORMATO de la referencia al emitirla y
// **jamas la metia de vuelta por el webhook**.
//
// ## Por que las afirmaciones NOMBRAN la cita que no se creo
//
// El control 1 esta predicho a **disparar por la razon EQUIVOCADA**: volver a
// leer `partes[1]` como nivel hace que el otorgamiento LANCE, y una prueba que
// solo afirme «algo fallo» se pone verde igual con el defecto viejo de vuelta.
// Asi que se afirma **que la cita existe**, por su documento.
//
// Corre contra el emulador:  npm --prefix firebase/functions test

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  queSeCompro,
  crearLaCitaPagada,
  COMPRA_DE_CITA,
  COL_HORAS_ABIERTAS,
  COL_CITAS_PRESENCIALES,
  COL_PETICIONES_DE_DEVOLUCION,
  COL_COMPRAS_SIN_RECONOCER,
  SUELO_PRESENCIAL,
} = require('../lib/suscripcion');

let app;
const AHORA = new Date('2026-12-26T12:00:00.000Z');
const COTIZADO = SUELO_PRESENCIAL + 15000;
const FICHA = 'ficha-ana';
const OTRA = 'ficha-camila';
const LUGAR = 'Piscina publica donde entrena el equipo';

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'que-se-compro-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const col of [
    COL_HORAS_ABIERTAS,
    COL_CITAS_PRESENCIALES,
    COL_PETICIONES_DE_DEVOLUCION,
    COL_COMPRAS_SIN_RECONOCER,
  ]) {
    const foto = await db().collection(col).get();
    await Promise.all(foto.docs.map((d) => d.ref.delete()));
  }
});

/** Una hora, libre o ya tomada por otra familia. */
async function conLaHora(horaId, { tomada = false } = {}) {
  await db()
    .collection(COL_HORAS_ABIERTAS)
    .doc(horaId)
    .set({
      empiezaEn: new Date('2026-12-30T15:00:00.000Z'),
      lugar: LUGAR,
      centavosCotizados: COTIZADO,
      ...(tomada ? { reservadaPor: OTRA, reservadaEn: AHORA } : {}),
    });
}

describe('lo que dice la referencia', () => {
  it('una cita se reconoce por partes[1], no por el hueco del nivel', () => {
    const compra = queSeCompro([FICHA, COMPRA_DE_CITA, 'h-uno', '123']);
    assert.equal(compra.tipo, 'cita');
    assert.equal(compra.nadadorId, FICHA);
    assert.equal(compra.horaId, 'h-uno');
  });

  it('una suscripcion sigue reconociendose por su nivel y su ciclo', () => {
    const compra = queSeCompro([FICHA, 'basico', 'mensual']);
    assert.equal(compra.tipo, 'suscripcion');
    assert.equal(compra.nivel, 'basico');
    assert.equal(compra.ciclo, 'mensual');
  });

  it('un nivel que no existe NO lanza: se queda sin reconocer', () => {
    // **Esto es lo que impedia recuperar el pago.** El otorgamiento lanza sobre
    // un nivel que no existe, y pasado `APPROVED` un lanzamiento la vuelve
    // irrecuperable para siempre. Aqui se decide antes y no se lanza.
    const compra = queSeCompro([FICHA, 'nivel-que-no-existe', 'mensual']);
    assert.equal(compra.tipo, 'sinReconocer');
    assert.equal(compra.razon, 'nivel que no existe');
  });

  it('una cita sin hora en la referencia se queda sin reconocer', () => {
    const compra = queSeCompro([FICHA, COMPRA_DE_CITA, '']);
    assert.equal(compra.tipo, 'sinReconocer');
  });
});

// --- Tabla 1 de `data-model.md`, LAS CUATRO CELDAS -------------------------
//
// **Los dos ejes varian en cada celda**: que se compro × el estado de la hora.
// Una prueba que solo mueva un eje no mide nada, y esa trampa dejo hueca la
// T038 de la 025, la compuerta de la 026 y el control 10 de la 027.
describe('tabla 1: que se compro x el estado de la hora', () => {
  it('cita + hora libre -> LA CITA EXISTE, y la hora queda reservada', async () => {
    await conLaHora('h-libre');

    const salida = await crearLaCitaPagada(db(), {
      nadadorId: FICHA,
      horaId: 'h-libre',
      referencia: `${FICHA}|cita|h-libre|1`,
      ahora: AHORA,
    });

    assert.equal(salida, 'otorgada');

    // **Se nombra la cita que antes no se creaba**, no solo que algo salio
    // bien: con `partes[1]` leido como nivel, el otorgamiento lanzaba y una
    // afirmacion de «algo fallo» se pondria verde con el defecto de vuelta.
    const cita = await db()
      .collection(COL_CITAS_PRESENCIALES)
      .doc(`${FICHA}-h-libre`)
      .get();
    assert.ok(cita.exists, 'la cita pagada no se creo');
    assert.equal(cita.data().nadadorId, FICHA);
    assert.equal(cita.data().yaSeTraslado, false);

    // **El importe sale de la cotizacion de la hora, nunca de una entrada.**
    assert.equal(cita.data().centavosPagados, COTIZADO);

    const hora = await db().collection(COL_HORAS_ABIERTAS).doc('h-libre').get();
    assert.equal(hora.data().reservadaPor, FICHA);
  });

  it('cita + hora ya tomada -> NINGUNA cita, y una peticion de devolucion', async () => {
    await conLaHora('h-tomada', { tomada: true });
    const referencia = `${FICHA}|cita|h-tomada|1`;

    const salida = await crearLaCitaPagada(db(), {
      nadadorId: FICHA,
      horaId: 'h-tomada',
      referencia,
      ahora: AHORA,
    });

    assert.equal(salida, 'ignorada');

    // **Una cita que no se ha confirmado NO DEBE EXISTIR** (FR-012): ensenarle
    // una sesion que no compro seria fingir que se pago algo que no se entrego.
    const cita = await db()
      .collection(COL_CITAS_PRESENCIALES)
      .doc(`${FICHA}-h-tomada`)
      .get();
    assert.equal(cita.exists, false, 'se escribio una cita fantasma');

    // La peticion es **registro propio**, con QUE PAGO y **ningun destino**.
    const peticion = await db()
      .collection(COL_PETICIONES_DE_DEVOLUCION)
      .doc(referencia)
      .get();
    assert.ok(peticion.exists, 'el pago se quedo sin hora y sin peticion');
    assert.equal(peticion.data().referencia, referencia);
    assert.equal(peticion.data().resueltaEn, null);

    // Y la hora sigue siendo de quien la tomo: no se le quita a nadie.
    const hora = await db().collection(COL_HORAS_ABIERTAS).doc('h-tomada').get();
    assert.equal(hora.data().reservadaPor, OTRA);
  });

  it('suscripcion + hora libre -> se reconoce como suscripcion, no como cita', () => {
    const compra = queSeCompro([FICHA, 'basico', 'mensual']);
    assert.equal(compra.tipo, 'suscripcion');
  });

  it('suscripcion + hora TOMADA -> se reconoce IGUAL', async () => {
    // **La celda que falla si la rama nueva lee la referencia con holgura.** El
    // estado de una hora no tiene nada que ver con una suscripcion, asi que
    // tener horas tomadas no puede cambiar en nada lo que se reconoce.
    await conLaHora('h-tomada', { tomada: true });
    const compra = queSeCompro([FICHA, 'basico', 'mensual']);
    assert.equal(compra.tipo, 'suscripcion');
    assert.equal(compra.nivel, 'basico');
  });
});

describe('una compra que no se reconoce se registra y se saca a la vista', () => {
  it('no lanza, y deja fila con su razon y sin resolver', async () => {
    const { anotarCompraSinReconocer } = require('../lib/suscripcion');
    await anotarCompraSinReconocer(db(), {
      id: 'ref-rara',
      razon: 'nivel que no existe',
      ahora: AHORA,
    });
    const fila = await db()
      .collection(COL_COMPRAS_SIN_RECONOCER)
      .doc('ref-rara')
      .get();
    assert.ok(fila.exists);
    assert.equal(fila.data().resueltaEn, null);
  });

  it('una hora que ya no existe tampoco lanza', async () => {
    const salida = await crearLaCitaPagada(db(), {
      nadadorId: FICHA,
      horaId: 'h-que-no-esta',
      referencia: `${FICHA}|cita|h-que-no-esta|1`,
      ahora: AHORA,
    });
    assert.equal(salida, 'ignorada');
    const fila = await db()
      .collection(COL_COMPRAS_SIN_RECONOCER)
      .doc(`${FICHA}|cita|h-que-no-esta|1`)
      .get();
    assert.ok(fila.exists, 'el pago se perdio sin dejar rastro');
  });
});
