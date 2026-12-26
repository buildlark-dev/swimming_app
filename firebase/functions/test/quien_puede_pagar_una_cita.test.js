// **Quien puede pagar una cita** (029, T016, T018, T019).
//
// ## Por que esta puerta vive FUERA del `onCall`
//
// La 028 midio una puerta que vivia dentro de uno y **que ninguna prueba
// alcanzaba**: pasaba verde sin hacer nada. Una puerta que merezca la pena es
// una puerta que una prueba pueda preguntarle directamente, asi que
// `puedePagarEstaHora` esta exportada y esto la interroga sin montar un
// `onCall` de mentira.
//
// ## La tabla 2 entera, y los DOS ejes varian en cada celda
//
// ¿Sostiene el llamante esta hora? x ¿sigue viva la retencion?
//
// Solo la celda de arriba a la izquierda abre un formulario de pago, y **las dos
// celdas de «no la sostiene» son las que impiden que una familia pague por una
// hora que nunca sostuvo**. Una prueba que solo mueva un eje no mide nada: esa
// trampa dejo hueca la T038 de la 025, la compuerta de la 026 y el control 10
// de la 027.

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');

const { puedePagarEstaHora } = require('../lib/suscripcion');

const AHORA = new Date('2026-12-26T12:00:00.000Z');
const ELLA = 'cuenta-ana';
const OTRA = 'cuenta-camila';

/** Un `Timestamp` como el que Firestore devuelve: con `toDate()`. */
const comoFirestore = (fecha) => ({ toDate: () => fecha });

const VIVA = comoFirestore(new Date(AHORA.getTime() + 10 * 60 * 1000));
const VENCIDA = comoFirestore(new Date(AHORA.getTime() - 1 * 60 * 1000));

describe('tabla 2: la sostiene x sigue viva', () => {
  it('la sostiene + viva -> SI abre el pago', () => {
    const puerta = puedePagarEstaHora(
      { sostenidaPor: ELLA, sostenidaHasta: VIVA },
      ELLA,
      AHORA,
    );
    assert.equal(puerta.puede, true);
  });

  it('la sostiene + VENCIDA -> no', () => {
    const puerta = puedePagarEstaHora(
      { sostenidaPor: ELLA, sostenidaHasta: VENCIDA },
      ELLA,
      AHORA,
    );
    assert.equal(puerta.puede, false);
    assert.equal(puerta.codigo, 'deadline-exceeded');
  });

  it('la sostiene OTRA + viva -> no, y es la celda que importa', () => {
    // **Esta es una de las dos que impiden pagar por una hora que no se
    // sostuvo.** Sin ella, bastaria mandar el id de una hora ajena.
    const puerta = puedePagarEstaHora(
      { sostenidaPor: OTRA, sostenidaHasta: VIVA },
      ELLA,
      AHORA,
    );
    assert.equal(puerta.puede, false);
    assert.equal(puerta.codigo, 'permission-denied');
  });

  it('no la sostiene nadie + sin retencion -> no', () => {
    const puerta = puedePagarEstaHora({}, ELLA, AHORA);
    assert.equal(puerta.puede, false);
    assert.equal(puerta.codigo, 'permission-denied');
  });
});

describe('la retencion vence al LEERSE, no por un barrido', () => {
  it('sin `sostenidaHasta` la retencion esta acabada, no es eterna', () => {
    // **Nada se fia de que `sostenidaHasta` este presente** (I21). Un documento
    // sin ese campo es una retencion que ya no vale; tratarlo como «sin
    // vencimiento» la haria eterna, y la 022 la eligio corta a proposito.
    const puerta = puedePagarEstaHora({ sostenidaPor: ELLA }, ELLA, AHORA);
    assert.equal(puerta.puede, false);
    assert.equal(puerta.codigo, 'deadline-exceeded');
  });

  it('se compara contra el AHORA que se le pasa, no contra el reloj', () => {
    // La misma hora, dos momentos: viva antes y vencida despues. Si comparase
    // contra `Date.now()` esto no se podria preguntar.
    const hora = { sostenidaPor: ELLA, sostenidaHasta: VIVA };
    assert.equal(puedePagarEstaHora(hora, ELLA, AHORA).puede, true);
    const despues = new Date(AHORA.getTime() + 20 * 60 * 1000);
    assert.equal(puedePagarEstaHora(hora, ELLA, despues).puede, false);
  });
});

describe('al segundo pagador se le niega ANTES del formulario', () => {
  it('una hora ya reservada se niega aunque la retencion fuera suya y viva', () => {
    // **FR-014b por construccion y no por disculpa**: se le niega antes de que
    // se abra ningun pago, que es lo unico que permite prometer que no se le
    // cobra. Y los dos ejes siguen variando: la sostiene Y sigue viva, y aun
    // asi se niega, porque el eje que manda aqui es que ya esta pagada.
    const puerta = puedePagarEstaHora(
      { reservadaPor: OTRA, sostenidaPor: ELLA, sostenidaHasta: VIVA },
      ELLA,
      AHORA,
    );
    assert.equal(puerta.puede, false);
    assert.equal(puerta.codigo, 'failed-precondition');
  });

  it('y lo dice con la redaccion del entrenador, caracter a caracter', () => {
    const puerta = puedePagarEstaHora({ reservadaPor: OTRA }, ELLA, AHORA);
    assert.equal(
      puerta.porque,
      'Este espacio ya fue tomado por otra persona, escoge otro horario',
    );
  });
});
