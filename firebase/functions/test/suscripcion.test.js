// Suite for feature 020's server side.
//
// It starts with a marker that FAILS ON PURPOSE, because a brand new suite
// that is green from its first second does not demonstrate that the runner
// picked the file up at all. T073 removes it once there are real assertions.

const { test } = require('node:test');
const assert = require('node:assert');

test('MARKER: this suite is collected (T005, removed by T073)', () => {
  assert.fail(
    'Deliberate failure proving functions/test/suscripcion.test.js is ' +
      'collected by the runner. Removed by T073.',
  );
});
