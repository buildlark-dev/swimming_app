// Pruebas de las reglas de acceso de Firestore.
//
// El principio III de la constitucion exige probarlas automaticamente,
// incluidos los casos negativos: una regla que permite lo que no deberia es un
// fallo de la misma gravedad que un calculo equivocado.
//
// Se ejecutan contra el emulador:  npm --prefix firebase test

const assert = require('node:assert/strict');
const { test, before, after, beforeEach } = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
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

beforeEach(async () => {
  await entorno.clearFirestore();
});

/** Cliente del entrenador, con el rol que las reglas esperan. */
function comoEntrenador() {
  return entorno
    .authenticatedContext('entrenador-1', { rol: 'entrenador' })
    .firestore();
}

/** Cliente sin autenticar. */
function sinAutenticar() {
  return entorno.unauthenticatedContext().firestore();
}

/** Cliente de un nadador, con el rol que viaja en su token. */
function comoNadador(uid) {
  return entorno.authenticatedContext(uid, { rol: 'nadador' }).firestore();
}

/** Escribe saltandose las reglas, para dejar el escenario montado. */
async function sembrar(escribir) {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await escribir(contexto.firestore());
  });
}

/**
 * Deja una cuenta de nadador lista: su vinculo con el perfil y, si procede,
 * su consentimiento vigente.
 *
 * Las dos cosas las escribe el servidor en la app real, nunca el cliente, asi
 * que aqui se siembran saltandose las reglas: montar el escenario por la via
 * del cliente seria probar que el cliente puede hacer algo que no debe poder.
 */
async function darDeAlta(uid, nadadorId, { conConsentimiento = false } = {}) {
  await sembrar(async (db) => {
    await db.collection('usuarios').doc(uid).set({ nadadorId });
    if (conConsentimiento) {
      await db.collection('consentimientos').doc(nadadorId).set({
        vigente: true,
        otorgadoEn: '2026-10-14T10:00:00.000Z',
        alcances: ['datosDeEntrenamiento'],
      });
    }
  });
}

const planBorrador = {
  nombre: 'Tecnica de eficiencia',
  categoria: 'Precompetitivo',
  estiloObjetivo: 'Libre',
  estado: 'borrador',
};

// --- Casos negativos: lo que NO debe poder hacerse ------------------------

test('un cliente sin autenticar no puede leer planes', async () => {
  await assertFails(sinAutenticar().collection('planes').doc('p1').get());
});

test('un cliente sin autenticar no puede escribir planes', async () => {
  await assertFails(
    sinAutenticar().collection('planes').doc('p1').set(planBorrador),
  );
});

test('un cliente sin autenticar no puede leer nadadores', async () => {
  await assertFails(sinAutenticar().collection('nadadores').doc('n1').get());
});

test('un cliente sin autenticar no puede leer sesiones', async () => {
  await assertFails(
    sinAutenticar()
      .collection('planes')
      .doc('p1')
      .collection('sesiones')
      .doc('s1')
      .get(),
  );
});

test('una coleccion no contemplada esta cerrada', async () => {
  await assertFails(
    comoEntrenador().collection('coleccionCualquiera').doc('x').set({ a: 1 }),
  );
});

test('no se puede crear un plan directamente en estado aprobado', async () => {
  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-nuevo')
      .set({ ...planBorrador, estado: 'aprobado' }),
  );
});

test('no se puede escribir sobre un plan aprobado', async () => {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await contexto
      .firestore()
      .collection('planes')
      .doc('p-aprobado')
      .set({ ...planBorrador, estado: 'aprobado' });
  });

  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-aprobado')
      .update({ nombre: 'Otro nombre' }),
  );
});

test('no se puede escribir sobre un plan publicado', async () => {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await contexto
      .firestore()
      .collection('planes')
      .doc('p-publicado')
      .set({ ...planBorrador, estado: 'publicado' });
  });

  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-publicado')
      .update({ nombre: 'Otro nombre' }),
  );
});

// Hallazgo 2 del recorrido de la PWA: el entrenador necesita quitar de `Ver
// Plan` los borradores que el generador deja sin firmar. La regla ya lo
// permitia desde la feature 001; lo que faltaba era probarlo por el lado que
// si, y la app por donde pedirlo.
//
// **Sin esta, la de debajo no dice nada**: una regla que negara todo borrado
// la pasaria igual.
test('el entrenador si puede borrar un borrador, con sus sesiones', async () => {
  await sembrar(async (db) => {
    await db.collection('planes').doc('p-borrador').set(planBorrador);
    await db
      .collection('planes')
      .doc('p-borrador')
      .collection('sesiones')
      .doc('s1')
      .set({ microcicloId: 'm1', metros: 1600 });
  });

  await assertSucceeds(
    comoEntrenador()
      .collection('planes')
      .doc('p-borrador')
      .collection('sesiones')
      .doc('s1')
      .delete(),
  );
  await assertSucceeds(
    comoEntrenador().collection('planes').doc('p-borrador').delete(),
  );
});

test('un nadador no borra un plan, ni en borrador', async () => {
  await darDeAlta('u-n1', 'n1', { conConsentimiento: true });
  await sembrar(async (db) => {
    await db.collection('planes').doc('p-borrador').set(planBorrador);
  });

  await assertFails(
    comoNadador('u-n1').collection('planes').doc('p-borrador').delete(),
  );
});

test('el entrenador SI puede borrar un plan publicado', async () => {
  // Su hallazgo 5, 2026-12-15: no habia por donde quitar lo que habia
  // publicado hacia nadie. Esta prueba decia lo contrario, con el motivo de
  // que un plan publicado es lo que alguien esta entrenando. El motivo era
  // bueno y lo decidio igual, advertido de que puede dejar a una nadadora sin
  // el plan que seguia.
  await sembrar(async (db) => {
    await db
      .collection('planes')
      .doc('p-publicado')
      .set({ ...planBorrador, estado: 'publicado' });
  });

  await assertSucceeds(
    comoEntrenador().collection('planes').doc('p-publicado').delete(),
  );
});

test('y uno aprobado', async () => {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await contexto
      .firestore()
      .collection('planes')
      .doc('p-aprobado')
      .set({ ...planBorrador, estado: 'aprobado' });
  });

  await assertSucceeds(
    comoEntrenador().collection('planes').doc('p-aprobado').delete(),
  );
});

test('pero BORRAR NO ES EDITAR: lo firmado sigue sin modificarse', async () => {
  // **La prueba que protege el FR-025 de la feature 001, que no es nuestro
  // para derogarlo.** Al aflojar el borrado se afloja el mismo predicado que
  // protege la edicion, y la diferencia entre las dos cosas no se razona: se
  // mide. Quitar un plan entero deja un hueco que se ve; modificarlo por
  // detras deja una firma sobre un contenido que ya no es el que se firmo.
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await contexto
      .firestore()
      .collection('planes')
      .doc('p-firmado')
      .set({ ...planBorrador, estado: 'aprobado' });
  });

  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-firmado')
      .update({ nombre: 'otro nombre' }),
  );
});

test('ni sus sesiones', async () => {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await contexto
      .firestore()
      .collection('planes')
      .doc('p-firmado')
      .set({ ...planBorrador, estado: 'aprobado' });
  });

  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-firmado')
      .collection('sesiones')
      .doc('s1')
      .set({ objetivoTecnico: 'x' }),
  );
});

test('las sesiones de un plan firmado SI se borran, porque el plan se borra', async () => {
  // **Hueco de la propia 023, que encontro el recorrido del 2026-12-15.** Se
  // afloja el borrado del documento del plan y no el de sus sesiones, que es
  // lo que el repositorio borra PRIMERO porque Firestore no borra
  // subcolecciones. El resultado era un «no se pudo» sobre algo que la app
  // acababa de ofrecer.
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    const db = contexto.firestore();
    await db
      .collection('planes')
      .doc('p-con-sesiones')
      .set({ ...planBorrador, estado: 'publicado' });
    await db
      .collection('planes')
      .doc('p-con-sesiones')
      .collection('sesiones')
      .doc('s1')
      .set({ objetivoTecnico: 'x' });
  });

  await assertSucceeds(
    comoEntrenador()
      .collection('planes')
      .doc('p-con-sesiones')
      .collection('sesiones')
      .doc('s1')
      .delete()
  );
});

test('pero no se modifican: borrar no es editar, tambien aqui', async () => {
  // EL CONTROL de la de arriba. Si `allow delete` se hubiera escrito como
  // `allow write`, esta pasaria y el FR-025 quedaria derogado por la puerta de
  // atras: una firma sobre un contenido que ya no es el que se firmo.
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    const db = contexto.firestore();
    await db
      .collection('planes')
      .doc('p-con-sesiones')
      .set({ ...planBorrador, estado: 'publicado' });
    await db
      .collection('planes')
      .doc('p-con-sesiones')
      .collection('sesiones')
      .doc('s1')
      .set({ objetivoTecnico: 'x' });
  });

  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-con-sesiones')
      .collection('sesiones')
      .doc('s1')
      .update({ objetivoTecnico: 'otro' })
  );
});

test('y un nadador no borra un plan firmado, ni entregado a el', async () => {
  // Aflojar el borrado para el entrenador no lo afloja para nadie mas.
  await darDeAlta('u-n1', 'n1', { conConsentimiento: true });
  await sembrar(async (db) => {
    await db
      .collection('planes')
      .doc('p-suyo')
      .set({ ...planBorrador, estado: 'publicado' });
    await db
      .collection('asignaciones')
      .doc('a1')
      .set({ planId: 'p-suyo', nadadorId: 'n1' });
  });

  await assertFails(
    comoNadador('u-n1').collection('planes').doc('p-suyo').delete(),
  );
});

test('no se pueden escribir sesiones de un plan aprobado', async () => {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await contexto
      .firestore()
      .collection('planes')
      .doc('p-aprobado')
      .set({ ...planBorrador, estado: 'aprobado' });
  });

  await assertFails(
    comoEntrenador()
      .collection('planes')
      .doc('p-aprobado')
      .collection('sesiones')
      .doc('s1')
      .set({ objetivoTecnico: 'x' }),
  );
});

// --- Casos positivos: lo que SI debe poder hacerse ------------------------

test('el entrenador crea un plan en borrador', async () => {
  await assertSucceeds(
    comoEntrenador().collection('planes').doc('p-borrador').set(planBorrador),
  );
});

test('el entrenador edita un plan en borrador', async () => {
  await comoEntrenador().collection('planes').doc('p-borrador').set(planBorrador);

  await assertSucceeds(
    comoEntrenador()
      .collection('planes')
      .doc('p-borrador')
      .update({ nombre: 'Ritmo competitivo' }),
  );
});

test('el entrenador lee sus planes', async () => {
  await assertSucceeds(
    comoEntrenador().collection('planes').doc('p-borrador').get(),
  );
});

test('el entrenador escribe sesiones de un plan en borrador', async () => {
  await comoEntrenador().collection('planes').doc('p-borrador').set(planBorrador);

  await assertSucceeds(
    comoEntrenador()
      .collection('planes')
      .doc('p-borrador')
      .collection('sesiones')
      .doc('s1')
      .set({ objetivoTecnico: 'Tecnica de espalda' }),
  );
});

test('el entrenador gestiona nadadores', async () => {
  await assertSucceeds(
    comoEntrenador().collection('nadadores').doc('n1').set({ nombre: 'Ana' }),
  );
});

// ---------------------------------------------------------------------------
// Registros del nadador (feature 003)
//
// Lo que se prueba es lo que hay: sin identidad de nadador, la regla solo puede
// distinguir entrenador de no-entrenador. Las reglas por nadador llegan con la
// feature 004, y entonces se anaden sus casos aqui.
// ---------------------------------------------------------------------------

/// Deja a la nadadora n1 dentro de la comunidad del entrenador de estas
/// pruebas.
///
/// **Hasta la feature 012 no hacia falta decirlo**: la regla era
/// `esEntrenador()`, sin mas, y cualquier entrenador leia a cualquier
/// nadadora. Ahora la pertenencia es la frontera, asi que sin esto n1 no es de
/// nadie y A5 se queda sin sujeto.
async function sembrarLaPertenencia() {
  await sembrar(async (db) => {
    await db
      .collection('comunidades')
      .doc('entrenador-1')
      .set({ entrenadorId: 'entrenador-1', nombre: 'Club de prueba' });
    await db
      .collection('nadadores')
      .doc('n1')
      .set({ nombre: 'Nadadora de prueba', comunidadId: 'entrenador-1' });
  });
}

const unRegistro = {
  nadadorId: 'n1',
  planId: 'p1',
  sesionId: 's1',
  versionDePlan: '3.5.0',
  realizada: true,
  registradoEn: '2026-10-14T07:30:00.000',
  rpePercibido: 7,
};

test('sin autenticar no se leen registros del nadador', async () => {
  await assertFails(sinAutenticar().collection('registros').doc('r1').get());
});

test('sin autenticar no se escriben registros del nadador', async () => {
  await assertFails(
    sinAutenticar().collection('registros').doc('r1').set(unRegistro),
  );
});

test('sin autenticar no se borra un registro', async () => {
  await assertFails(sinAutenticar().collection('registros').doc('r1').delete());
});

test('sin autenticar no se listan los registros de nadie', async () => {
  await assertFails(sinAutenticar().collection('registros').get());
});

test('A5 — el entrenador lee los registros pero NO los escribe', async () => {
  // Cambio deliberado de la feature 004. En la 003 el entrenador era el unico
  // que podia escribir aqui, porque no habia identidad de nadador y dejar la
  // coleccion abierta era peor. Con cuentas, lo que el nadador responde solo
  // lo escribe el nadador: es su carga interna, no la del entrenador.
  await sembrarLaPertenencia();
  await sembrar(async (db) => {
    await db.collection('registros').doc('r1').set(unRegistro);
  });

  await assertSucceeds(comoEntrenador().collection('registros').doc('r1').get());
  await assertFails(
    comoEntrenador().collection('registros').doc('r2').set(unRegistro),
  );
});

// --- Y la CONSULTA, que es la que hace la app ---------------------------
//
// Las pruebas de arriba leen un registro por su identificador. La app no hace
// eso: pide *los de este nadador en este plan*, con una consulta. Y en
// Firestore una consulta no se evalua documento a documento — el servidor
// exige poder demostrar, mirando solo los filtros, que todo lo que podria
// devolver es legible.
//
// Es el mismo hueco que la feature 009 encontro en los macrociclos: siete
// positivas sobre la coleccion y ninguna hacia la consulta de la app, asi que
// la pantalla fallaba con el dato bien guardado. Aqui se escribe antes de que
// la nadadora lea su historial del servidor.

test('la nadadora consulta SUS registros de un plan', async () => {
  await darDeAlta('u-n1', 'n1', { conConsentimiento: true });
  await sembrar(async (db) => {
    await db.collection('registros').doc('n1|p1|s1|3.5.0').set(unRegistro);
  });

  await assertSucceeds(
    comoNadador('u-n1')
      .collection('registros')
      .where('nadadorId', '==', 'n1')
      .where('planId', '==', 'p1')
      .get(),
  );
});

test('la nadadora NO consulta por plan a secas', async () => {
  // Sin decir de quien, la consulta devolveria los de sus companeros.
  await darDeAlta('u-n1', 'n1', { conConsentimiento: true });
  await sembrar(async (db) => {
    await db.collection('registros').doc('n1|p1|s1|3.5.0').set(unRegistro);
  });

  await assertFails(
    comoNadador('u-n1')
      .collection('registros')
      .where('planId', '==', 'p1')
      .get(),
  );
});

test('la nadadora NO consulta los registros de otra', async () => {
  await darDeAlta('u-n1', 'n1', { conConsentimiento: true });
  await sembrar(async (db) => {
    await db
      .collection('registros')
      .doc('n2|p1|s1|3.5.0')
      .set({ ...unRegistro, nadadorId: 'n2' });
  });

  await assertFails(
    comoNadador('u-n1')
      .collection('registros')
      .where('nadadorId', '==', 'n2')
      .where('planId', '==', 'p1')
      .get(),
  );
});

test('reenviar el mismo registro lo sobrescribe, no lo duplica', async () => {
  // El identificador del documento es el identificador determinista del
  // registro: dos envios escriben el mismo documento (FR-020, decision D2).
  // Ahora lo escribe el nadador, que es de quien es.
  await darDeAlta('u-n1', 'n1', { conConsentimiento: true });

  const db = comoNadador('u-n1');
  const id = 'n1|p1|s1|3.5.0';

  await assertSucceeds(db.collection('registros').doc(id).set(unRegistro));
  await assertSucceeds(
    db.collection('registros').doc(id).set({ ...unRegistro, rpePercibido: 9 }),
  );

  const leido = await db.collection('registros').doc(id).get();
  if (leido.data().rpePercibido !== 9) {
    throw new Error('El reenvio no sobrescribio el registro');
  }
});
