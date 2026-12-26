// **Un solo sitio crea citas** (029, control 12).
//
// ## Por que esto es una ADICION y no una retirada
//
// Los otros once controles quitan un comportamiento y miran que prueba se cae.
// Este **anade** uno: un segundo sitio que cree citas **hace lo mismo bien** y
// pasa todas las pruebas de comportamiento. Es la forma de la segunda ruta de
// subida de la 019b, del cerrojo de no-grabacion de la 021 y del otorgamiento
// duplicado de la 028 — tres veces ya, asi que no es una hipotesis.
//
// Y es el sitio donde mas dolerian dos: **una cita se crea cuando un pago se
// aprueba**, y un segundo creador es un segundo camino por el que una cita
// puede nacer sin que nadie haya pagado, que es el defecto que esta feature
// entera repara.
//
// ## Cuenta, no compara
//
// Dos creadores que hacen lo mismo coinciden por suerte igual que por diseno.
// Solo contar los caza.

const assert = require('node:assert/strict');
const { readFileSync, readdirSync } = require('node:fs');
const { join } = require('node:path');
const { describe, it } = require('node:test');

const { COL_CITAS_PRESENCIALES } = require('../lib/suscripcion');

const SRC = join(__dirname, '..', 'src');

/** Quita comentarios: un recorrido de fuente que los lea falla sobre su propia prosa. */
function soloCodigo(texto) {
  return texto
    .split('\n')
    .filter((l) => {
      const limpia = l.trimStart();
      return (
        !limpia.startsWith('//') &&
        !limpia.startsWith('*') &&
        !limpia.startsWith('/*')
      );
    })
    .join('\n');
}

function fuentes() {
  const todas = {};
  for (const nombre of readdirSync(SRC)) {
    if (!nombre.endsWith('.ts')) continue;
    todas[nombre] = soloCodigo(readFileSync(join(SRC, nombre), 'utf8'));
  }
  return todas;
}

// **Los dos sitios legitimos, nombrados**, y ninguno mas.
//
// - `crearLaCitaPagada`: la crea el pago aprobado.
// - `usarElPagoEnOtraHora`: la crea el pago YA aprobado, en otra hora, sin
//   cobrar nada mas (FR-015b). Es el mismo dinero, no uno nuevo.
const CREADORES_PERMITIDOS = 2;

describe('solo el pago crea una cita', () => {
  it('hay exactamente dos sitios que escriben en la coleccion de citas', () => {
    const todas = fuentes();

    // **Guarda anti-vacio**: un recuento sobre cero archivos sale a cero y se
    // pondria verde sin medir nada.
    assert.ok(
      Object.keys(todas).length > 3,
      `solo se encontraron ${Object.keys(todas).length} archivos en src/: ` +
        'este recuento NO MIDE NADA',
    );

    const sitios = [];
    for (const [nombre, codigo] of Object.entries(todas)) {
      // Se cuenta por la CONSTANTE y no por el literal: una afirmacion que
      // vigila una sola grafia es ciega, y el recuento de otorgamientos de la
      // 028 dejo pasar un duplicado escrito de otra forma.
      const porConstante = codigo.split('COL_CITAS_PRESENCIALES').length - 1;
      const porLiteral = codigo.split(`'${COL_CITAS_PRESENCIALES}'`).length - 1;
      // La declaracion de la propia constante no cuenta como creador.
      const declara = codigo.includes(
        `export const COL_CITAS_PRESENCIALES = '${COL_CITAS_PRESENCIALES}'`,
      );
      const usos = porConstante + porLiteral - (declara ? 2 : 0);
      for (let i = 0; i < usos; i++) sitios.push(nombre);
    }

    assert.equal(
      sitios.length,
      CREADORES_PERMITIDOS,
      `la coleccion de citas se toca en ${sitios.length} sitios ` +
        `(${sitios.join(', ')}) y solo deberia tocarse en ` +
        `${CREADORES_PERMITIDOS}: el pago que la crea y el pago ya aprobado ` +
        'que se usa en otra hora. Un segundo creador hace lo mismo bien y pasa ' +
        'todas las pruebas de comportamiento, y es un camino mas por el que ' +
        'una cita puede nacer sin que nadie haya pagado.',
    );
  });

  it('y la constante existe, para que el recuento no pase por vacio', () => {
    assert.equal(COL_CITAS_PRESENCIALES, 'citasPresenciales');
  });
});
