// El cobro de una sesion presencial (022).
//
// **Lo unico que esta suite existe para demostrar: el importe NO llega del
// pagador.** La FR-008 no se defiende con una firma —no hay ningun parametro
// `centavos` que defender, porque aceptarlo seria el agujero—, sino no leyendo
// nunca un importe que quien paga pueda poner. Una familia que tiene el enlace
// puede cambiar todo lo que manda; no puede cambiar lo que esta funcion lee de
// este lado.
//
// **Y por eso la prueba central MANDA UN IMPORTE MANIPULADO.** El control 9 esta
// predicho a NO DISPARAR salvo que alguien lo mande: contra una suite que solo
// manda entradas honestas, aceptar `centavos` pasaria en verde, igual que el
// control 5 de la 020 siguio verde hasta sembrar ocho pagos concurrentes de
// verdad.
//
// Corre contra el emulador:  npm --prefix firebase/functions test

const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  iniciarElPago,
  COL_SOLICITUDES_DE_PAGO,
  COL_HORAS_ABIERTAS,
  SUELO_PRESENCIAL,
} = require('../lib/suscripcion');
const { resumirToken } = require('../lib/consentimiento');

let app;
const AHORA = new Date('2026-12-24T12:00:00.000Z');
const COTIZADO = SUELO_PRESENCIAL + 15000;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'cita-presencial-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

async function borrarTodo() {
  for (const col of [COL_SOLICITUDES_DE_PAGO, COL_HORAS_ABIERTAS]) {
    const foto = await db().collection(col).get();
    await Promise.all(foto.docs.map((d) => d.ref.delete()));
  }
}

beforeEach(borrarTodo);

/** Siembra una hora cotizada y el enlace que la nombra. */
async function conLaCita(token, { cotizados = COTIZADO, horaId = 'h-uno' } = {}) {
  await db().collection(COL_HORAS_ABIERTAS).doc(horaId).set({
    empiezaEn: new Date('2026-12-30T15:00:00.000Z'),
    lugar: 'Piscina publica donde entrena el equipo',
    centavosCotizados: cotizados,
  });
  await db().collection(COL_SOLICITUDES_DE_PAGO).doc('s-cita').set({
    nadadorId: 'u-ana',
    resumenDelToken: resumirToken(token),
    venceEn: new Date('2099-01-01T00:00:00.000Z'),
    usadaEn: null,
    // **Que hora es tampoco lo nombra quien llama**: se apunto al sostenerla.
    horaId,
  });
}

describe('el importe de una cita sale del documento, por token', () => {
  it('cobra lo cotizado', async () => {
    await conLaCita('enlace-de-cita');
    const salida = await iniciarElPago(
      db(),
      { token: 'enlace-de-cita' },
      AHORA,
    );
    assert.equal(salida.nadadorId, 'u-ana');
    assert.equal(salida.centavos, COTIZADO * 100);
  });

  it('NO necesita que le digan ningun nivel ni ciclo', async () => {
    // Una cita no tiene nivel ni ciclo: el camino de la suscripcion rechazaria
    // esto con «Ese nivel no se cobra», y por eso la rama de la cita va antes.
    await conLaCita('enlace-de-cita');
    const salida = await iniciarElPago(
      db(),
      { token: 'enlace-de-cita' },
      AHORA,
    );
    assert.ok(salida.referencia.includes('|cita|'));
  });

  it('CON UN IMPORTE MANIPULADO, cobra lo mismo', async () => {
    // **Esta es la prueba.** Se manda todo lo que un pagador podria inventarse.
    await conLaCita('enlace-de-cita');
    const salida = await iniciarElPago(
      db(),
      {
        token: 'enlace-de-cita',
        centavos: 100,
        centavosCotizados: 100,
        importe: 100,
        monto: 1,
        nivel: 'gratis',
        ciclo: 'anual',
        horaId: 'h-que-no-existe',
      },
      AHORA,
    );
    assert.equal(
      salida.centavos,
      COTIZADO * 100,
      'el importe llego del pagador: una familia podria pagar lo que quisiera ' +
        'por una sesion de cualquier precio',
    );
  });

  it('y ni siquiera elige QUE hora paga', async () => {
    // Nombrar otra hora mas barata seria la misma manipulacion por otra via.
    await conLaCita('enlace-de-cita');
    await db().collection(COL_HORAS_ABIERTAS).doc('h-barata').set({
      empiezaEn: new Date('2026-12-30T17:00:00.000Z'),
      lugar: 'Piscina publica donde entrena el equipo',
      centavosCotizados: SUELO_PRESENCIAL,
    });
    const salida = await iniciarElPago(
      db(),
      { token: 'enlace-de-cita', horaId: 'h-barata' },
      AHORA,
    );
    assert.equal(salida.centavos, COTIZADO * 100);
  });

  it('una cotizacion bajo el suelo no llega a un formulario de pago', async () => {
    await conLaCita('enlace-de-cita', { cotizados: SUELO_PRESENCIAL - 1 });
    await assert.rejects(
      () => iniciarElPago(db(), { token: 'enlace-de-cita' }, AHORA),
      (e) => e.clase === 'fallo' || /cotizaci/i.test(e.message),
    );
  });

  it('una hora que ya no esta se niega como enlace invalido', async () => {
    await conLaCita('enlace-de-cita');
    await db().collection(COL_HORAS_ABIERTAS).doc('h-uno').delete();
    await assert.rejects(() =>
      iniciarElPago(db(), { token: 'enlace-de-cita' }, AHORA),
    );
  });

  it('un enlace ya usado se niega aunque nombre una cita', async () => {
    await conLaCita('enlace-de-cita');
    await db()
      .collection(COL_SOLICITUDES_DE_PAGO)
      .doc('s-cita')
      .update({ usadaEn: AHORA });
    await assert.rejects(() =>
      iniciarElPago(db(), { token: 'enlace-de-cita' }, AHORA),
    );
  });

  it('sin token no hay cita que pagar', async () => {
    await assert.rejects(() => iniciarElPago(db(), {}, AHORA));
  });
});

describe('el suelo no se desincroniza entre Dart y TypeScript', () => {
  it('el suelo del servidor es el mismo que el de la fuente unica', () => {
    // **Un suelo que el servidor no conoce es un suelo que no puede hacer
    // cumplir**, asi que la cifra esta en los dos sitios a proposito. Esto es lo
    // que impide que se separen: sin este cerrojo, cambiar uno dejaria al otro
    // callado, que es la forma exacta del defecto que la 021 encontro cuando dos
    // capas no se pusieron de acuerdo en el significado de un campo.
    const dart = readFileSync(
      join(__dirname, '..', '..', '..', 'lib', 'dominio', 'suscripcion', 'niveles.dart'),
      'utf8',
    );
    const hallado = dart.match(
      /const int sueloDeLaSesionPresencial = (\d+);/,
    );
    assert.ok(hallado, 'no se halla el suelo en la fuente unica de Dart');
    assert.equal(
      Number(hallado[1]),
      SUELO_PRESENCIAL,
      'el suelo de Dart y el del servidor no coinciden: uno de los dos dejaria ' +
        'pasar lo que el otro niega',
    );
  });
});
