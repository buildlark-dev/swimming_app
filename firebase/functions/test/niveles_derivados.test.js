// The server's copy of the tiers cannot disagree with the Dart (feature 020).
//
// **This is the test that makes the generated file a derivation rather than a
// second home.** The constitution requires one source of truth for every price,
// quota and cap, and that source is Dart. The server needs the same figures,
// because it decides what to charge and whether a place is left, and neither
// may ever come from the client.
//
// Without this test the TypeScript would be a copy, and a copy drifts the first
// time someone changes a price and forgets. With it, the Dart is the only
// authored home: change it without regenerating and this suite goes red.
//
// It is the same relationship `microciclosDeUnMes` has with the month's length.
// A derivation has no figures of its own, so it has nothing to disagree with.

const assert = require('node:assert/strict');
const { test } = require('node:test');
const fs = require('node:fs');

const { salidaEsperada, DESTINO } = require('../tools/generar_niveles.js');

test('the generated tiers match the Dart they come from', () => {
  const enDisco = fs.readFileSync(DESTINO, 'utf8').split('\r\n').join('\n');
  assert.equal(
    enDisco,
    salidaEsperada(),
    'src/niveles.generado.ts is out of step with ' +
      'lib/dominio/suscripcion/niveles.dart. Regenerate it:\n' +
      '  node firebase/functions/tools/generar_niveles.js',
  );
});

test('CONTROL: the comparison would notice a changed figure', () => {
  // Without this, a generator that produced an empty file would make the test
  // above pass against an empty file on disk. It is the trap feature 026 paid
  // for: a matcher that matches nothing reads exactly like clean code.
  const salida = salidaEsperada();
  assert.ok(salida.includes('precioAlMes'), 'the generator produced nothing');
  assert.ok(
    salida.match(/precioAlMes: [1-9][0-9]+/),
    'the generator produced no real price, so the comparison is empty',
  );
  assert.ok(
    salida.match(/plazas: [1-9][0-9]*/),
    'the generator produced no cap, so the cap cannot drift-check',
  );
});
