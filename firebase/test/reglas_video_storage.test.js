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
// Esa frase llevaba sin poder cumplirse desde que se escribio. Aqui se cumple.
//
// ## Las dos reglas de esta suite, heredadas de reglas_frontera.test.js
//
// 1. **Las pruebas que importan son las que PASAN.** Contra un fichero de
//    reglas que niega todo, cualquier negacion pasa. Cada negacion de aqui
//    tiene su contraparte positiva: si la entrenadora de Ana deja de poder ver
//    su video, esta suite se cae, y eso es lo que impide confundir «cerrado»
//    con «no funciona nada».
//
// 2. **Los dos ejes varian.** El consentimiento decide si el archivo puede
//    existir; la pertenencia decide quien lo mira. Una prueba que solo mueva
//    uno pasa en vacio —la trampa que dejo hueca la T038 de la 025, la
//    compuerta de la 026 en su primer intento y el control 10 de la 027—.
//
// Se ejecutan contra el emulador:  npm --prefix firebase test

const assert = require('node:assert/strict');
const { test } = require('node:test');

// --------------------------------------------------------------------------
// MARCADOR DE ARRANQUE (T006)
// --------------------------------------------------------------------------
//
// **Esta prueba falla a proposito, y es lo unico que hay aqui todavia.**
//
// Una suite nueva que sale en verde desde el primer segundo no demuestra que
// este corriendo: demuestra que no tiene nada que decir, y las dos cosas se
// parecen demasiado desde fuera. Esta falla hasta que la T027 escriba la
// primera regla de lectura, y entonces se va.
test('marcador: la suite de Storage esta enganchada al runner', () => {
  assert.fail(
    'Marcador de la T006. Si lees esto en rojo, el runner recoge esta suite. ' +
      'Lo quita la T027, cuando haya una regla de verdad que probar.',
  );
});
