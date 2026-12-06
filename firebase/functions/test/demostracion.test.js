/**
 * `confirmarEstructura` — las cinco negativas S1-S5, y el control que las mide.
 *
 * **Lo que esta funcion defiende.** El catalogo del mes de demostracion es una
 * firma: lo que ella recibe es lo que el entrenador aprobo por adelantado, y
 * eso es lo unico que mantiene intacto el principio IV. Una firma que el
 * cliente pueda escribir no es una firma, y las reglas no pueden comprobar una
 * firma —de ahi esta funcion, y de ahi que `estructurasDeDemostracion` sea
 * `allow create: if false` para todo cliente, tambien el suyo.
 *
 * **El control esta primero a proposito.** Cinco pruebas que solo comprueban
 * que algo se niega pasan igual contra una funcion que lo niega todo. Asi que
 * la primera prueba del archivo es una confirmacion valida que tiene que
 * funcionar, y cada negativa lleva al lado su caso aceptado.
 *
 * Se ejecutan contra el emulador:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  confirmarEstructuraDe,
  soloElEntrenador,
  estructurasPorCategoria,
} = require('../lib/demostracion');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'demostracion-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

const E_UNO = 'e-uno';

beforeEach(async () => {
  for (const coleccion of [
    'estructurasDeDemostracion',
    'usuarios',
    'nadadores',
    'planes',
    'mesesDeDemostracion',
  ]) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
  // Su nombre vive en `usuarios/{uid}`, que solo escribe el servidor. De ahi lo
  // lee la firma (S2).
  await db().collection('usuarios').doc(E_UNO).set({
    nombre: 'Sebastian Gallon',
  });
});

/// Una peticion valida de categoria precompetitivo, que **si usa ATR**.
const peticion = (extra = {}) => ({
  entrenadorId: E_UNO,
  categoria: 'precompetitivo',
  componenteAcentuado: 'Base aerobia',
  faseAtr: 'acumulacion',
  titulo: 'Un mes de fondo',
  paraQueSirve: 'Para aguantar mas sin cansarte tanto al final.',
  estiloObjetivo: 'libre',
  pruebaObjetivo: '200 Libre',
  diasPorSemana: 3,
  duracionSesionMinutos: 90,
  versionMetodologia: '3.6.0',
  ...extra,
});

/// Una peticion valida de categoria tecnificacion, que **no usa ATR**.
const sinAtr = (extra = {}) =>
  peticion({
    categoria: 'tecnificacion',
    faseAtr: null,
    diasPorSemana: 2,
    duracionSesionMinutos: 60,
    ...extra,
  });

const laEstructura = (id) =>
  db().collection('estructurasDeDemostracion').doc(id).get();

const vigentesDe = async (categoria) => {
  const leido = await db()
    .collection('estructurasDeDemostracion')
    .where('categoria', '==', categoria)
    .where('vigente', '==', true)
    .get();
  return leido.docs;
};

/// Deja la categoria **llena**: las tres que el principio VI promete.
async function tresYa() {
  const unos = await confirmarEstructuraDe(db(), peticion());
  const dos = await confirmarEstructuraDe(
    db(),
    peticion({ componenteAcentuado: 'Tecnica', titulo: 'Un mes de tecnica' }),
  );
  const tres = await confirmarEstructuraDe(
    db(),
    peticion({
      componenteAcentuado: 'Ritmo',
      faseAtr: 'transformacion',
      titulo: 'Un mes de ritmo',
    }),
  );
  return [unos, dos, tres];
}

// --- El control, antes de las negativas --------------------------------------

describe('EL CONTROL: una confirmacion valida funciona', () => {
  it('guarda la estructura, con su firma y su version 1', async () => {
    // Sin esta prueba, las cinco de abajo pasarian contra una funcion que
    // lanza siempre. Es la mitad que mide.
    const hecho = await confirmarEstructuraDe(db(), peticion());

    assert.ok(hecho.id, 'tiene que devolver el identificador');
    assert.equal(hecho.version, 1);
    assert.equal(hecho.reemplaza, null);

    const guardada = await laEstructura(hecho.id);
    assert.ok(guardada.exists, 'tiene que existir el documento');

    const datos = guardada.data();
    assert.equal(datos.categoria, 'precompetitivo');
    assert.equal(datos.componenteAcentuado, 'Base aerobia');
    assert.equal(datos.faseAtr, 'acumulacion');
    assert.equal(datos.vigente, true);
    assert.equal(datos.version, 1);
    assert.equal(datos.versionAnterior, null);
  });

  it('y las tres de una categoria se pueden confirmar', async () => {
    const tres = await tresYa();

    assert.equal(tres.length, estructurasPorCategoria);
    assert.equal((await vigentesDe('precompetitivo')).length, 3);
  });

  it('una categoria sin ATR se confirma sin fase', async () => {
    // El control de S5 por el otro lado: que la fase nula no sea «falta algo».
    const hecho = await confirmarEstructuraDe(db(), sinAtr());

    const datos = (await laEstructura(hecho.id)).data();
    assert.equal(datos.faseAtr, null);
    assert.equal(datos.categoria, 'tecnificacion');
  });
});

// --- S1: solo el entrenador --------------------------------------------------

describe('S1 — solo el entrenador', () => {
  it('niega a quien no ha entrado', () => {
    assert.throws(() => soloElEntrenador(undefined), { code: 'unauthenticated' });
  });

  it('niega a una nadadora, aunque haya entrado', () => {
    // Que el catalogo lo escriba quien no lo firma seria, literalmente,
    // falsificar su firma: el documento lleva su nombre encima (FR-009).
    assert.throws(
      () => soloElEntrenador({ uid: 'u-ana', token: { rol: 'nadador' } }),
      { code: 'permission-denied' },
    );
  });

  it('niega a quien no trae rol ninguno', () => {
    assert.throws(
      () => soloElEntrenador({ uid: 'u-ana', token: {} }),
      { code: 'permission-denied' },
    );
  });

  it('CONTROL: al entrenador le devuelve su uid', () => {
    assert.equal(
      soloElEntrenador({ uid: E_UNO, token: { rol: 'entrenador' } }),
      E_UNO,
    );
  });
});

// --- S2: la firma es del servidor -------------------------------------------

describe('S2 — la firma la escribe el servidor, no la trae la peticion', () => {
  it('ignora el `confirmadaPor` que venga en la peticion', async () => {
    // **Ignora, no desconfia y lanza.** Lo que el cliente mande en este campo
    // no es una entrada: es ruido. Se sobrescribe con lo que dice su ficha.
    const hecho = await confirmarEstructuraDe(
      db(),
      peticion({ confirmadaPor: 'Otra Persona' }),
    );

    const datos = (await laEstructura(hecho.id)).data();
    assert.equal(datos.confirmadaPor, 'Sebastian Gallon');
  });

  it('ignora el `confirmadaEn` que venga en la peticion', async () => {
    const antes = new Date().toISOString();

    const hecho = await confirmarEstructuraDe(
      db(),
      peticion({ confirmadaEn: '1999-01-01T00:00:00.000' }),
    );

    const datos = (await laEstructura(hecho.id)).data();
    assert.notEqual(datos.confirmadaEn, '1999-01-01T00:00:00.000');
    assert.ok(
      datos.confirmadaEn >= antes,
      'la hora tiene que ser la del reloj del servidor',
    );
  });

  it('ignora `version` y `vigente` que vengan en la peticion', async () => {
    // Una peticion que pudiera decir «version 7» podria poner una estructura
    // por delante de la que el ya firmo sin pasar por una edicion.
    const hecho = await confirmarEstructuraDe(
      db(),
      peticion({ version: 7, vigente: false, versionAnterior: 'inventado' }),
    );

    const datos = (await laEstructura(hecho.id)).data();
    assert.equal(datos.version, 1);
    assert.equal(datos.vigente, true);
    assert.equal(datos.versionAnterior, null);
  });

  it('lleva su nombre y no su identificador', async () => {
    // FR-009a y principio V: lo que ella ve es un nombre.
    const hecho = await confirmarEstructuraDe(db(), peticion());

    const datos = (await laEstructura(hecho.id)).data();
    assert.equal(datos.confirmadaPor, 'Sebastian Gallon');
    assert.ok(
      !JSON.stringify(datos).includes(E_UNO),
      'el identificador de la cuenta no tiene que aparecer en lo que ella lee',
    );
  });

  it('niega la firma si su ficha no tiene nombre', async () => {
    // Firmar con la cadena vacia seria una estructura «confirmada por nadie».
    await db().collection('usuarios').doc(E_UNO).set({});

    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion()),
      { code: 'failed-precondition' },
    );
  });
});

// --- S3: una cuarta se niega -------------------------------------------------

describe('S3 — una cuarta se niega, y no se retira nada en su lugar', () => {
  it('niega la cuarta de la categoria', async () => {
    await tresYa();

    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({
            componenteAcentuado: 'Velocidad',
            titulo: 'Un mes de velocidad',
          }),
        ),
      { code: 'failed-precondition' },
    );
  });

  it('y despues siguen siendo tres, las mismas', async () => {
    // **La parte que importa.** Una funcion que «hiciera sitio» retirando la
    // mas vieja cambiaria lo que el firmo sin que el lo pidiera; y un mes ya
    // generado apunta a esa version por identificador.
    const tres = await tresYa();

    await assert.rejects(
      () =>
        confirmarEstructuraDe(db(), peticion({ componenteAcentuado: 'Fuerza' })),
      { code: 'failed-precondition' },
    );

    const vigentes = await vigentesDe('precompetitivo');
    assert.equal(vigentes.length, 3);
    assert.deepEqual(
      vigentes.map((d) => d.id).sort(),
      tres.map((h) => h.id).sort(),
    );
  });

  it('CONTROL: la cuarta de OTRA categoria si entra', async () => {
    // Lo que se niega es el cupo de una categoria, no la cuarta llamada.
    await tresYa();

    const hecho = await confirmarEstructuraDe(db(), sinAtr());
    assert.ok(hecho.id);
  });
});

// --- S4: dos acentos iguales no ---------------------------------------------

describe('S4 — en una categoria no hay dos acentos iguales', () => {
  it('niega repetir el componente acentuado', async () => {
    // FR-008: lo que distingue a las tres es **el componente acentuado**. Dos
    // iguales serian dos opciones que ella no puede diferenciar, y elegir
    // entre ellas no seria elegir nada.
    await confirmarEstructuraDe(db(), peticion());

    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({ titulo: 'Otro mes de fondo', faseAtr: 'transformacion' }),
        ),
      { code: 'failed-precondition' },
    );
  });

  it('lo niega aunque cambie las mayusculas y los espacios', async () => {
    await confirmarEstructuraDe(db(), peticion());

    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({ componenteAcentuado: '  BASE AEROBIA  ' }),
        ),
      { code: 'failed-precondition' },
    );
  });

  it('CONTROL: el mismo acento en otra categoria si entra', async () => {
    // Las tres de Precompetitivo y las tres de Tecnificacion son catalogos
    // distintos: «Base aerobia» puede estar en los dos.
    await confirmarEstructuraDe(db(), peticion());

    const hecho = await confirmarEstructuraDe(
      db(),
      sinAtr({ componenteAcentuado: 'Base aerobia' }),
    );
    assert.ok(hecho.id);
  });

  it('CONTROL: un acento retirado deja su sitio libre', async () => {
    // Si no, editar y volver al acento anterior seria imposible para siempre.
    const una = await confirmarEstructuraDe(db(), peticion());
    await db()
      .collection('estructurasDeDemostracion')
      .doc(una.id)
      .update({ vigente: false });

    const otra = await confirmarEstructuraDe(db(), peticion());
    assert.ok(otra.id);
  });
});

// --- S5: ninguna fase donde el motor la prohibe, y ninguna donde la exige ---

describe('S5 — la fase ATR va exactamente donde el motor la admite', () => {
  it('niega una fase en una categoria que no usa ATR', async () => {
    // Iniciacion y Tecnificacion no usan el modelo ATR (seccion 11 de la
    // metodologia). Una fase ahi es una estructura que el motor no puede
    // componer, y el fallo le saldria a ella al elegirla, no a el al firmarla.
    await assert.rejects(
      () => confirmarEstructuraDe(db(), sinAtr({ faseAtr: 'acumulacion' })),
      { code: 'failed-precondition' },
    );
  });

  it('niega la falta de fase en una categoria que si lo usa', async () => {
    // **La direccion que la spec decia opcional y no lo es.**
    // `ValidacionPeticion` rechaza una peticion sin fase en estas categorias,
    // asi que una estructura sin fase seria ingenerable.
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ faseAtr: null })),
      { code: 'failed-precondition' },
    );
  });

  it('niega una fase que no existe', async () => {
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ faseAtr: 'descanso' })),
      { code: 'invalid-argument' },
    );
  });

  it('CONTROL: las dos formas buenas entran', async () => {
    // Sin esto, las tres de arriba pasarian contra una funcion que niega
    // cualquier fase y cualquier ausencia de fase.
    assert.ok((await confirmarEstructuraDe(db(), peticion())).id);
    assert.ok((await confirmarEstructuraDe(db(), sinAtr())).id);
  });
});

// --- Lo que el motor ya decidio, y aqui no se puede desmentir ---------------

describe('la frecuencia es la de la categoria, no la que venga', () => {
  it('niega una frecuencia que no es la de su categoria', async () => {
    // FR-016. El dominio lo afirma al construir la estructura; si el servidor
    // dejara pasar un 4, el catalogo guardaria algo que la app no puede leer.
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ diasPorSemana: 4 })),
      { code: 'failed-precondition' },
    );
  });

  it('CONTROL: la frecuencia de la categoria entra', async () => {
    assert.ok((await confirmarEstructuraDe(db(), peticion())).id);
  });

  it('niega una categoria que no existe', async () => {
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ categoria: 'elite' })),
      { code: 'invalid-argument' },
    );
  });
});

// --- S7: no genera nada ------------------------------------------------------

describe('S7 — no genera nada', () => {
  it('guarda lo que el confirmo y ni un campo mas', async () => {
    // `index.ts` dice lo que nunca entra al servidor: metodologia, generacion
    // de planes, auditoria, ni ninguna regla del dominio. Esto no lo cambia.
    const hecho = await confirmarEstructuraDe(db(), peticion());

    const datos = (await laEstructura(hecho.id)).data();
    for (const campo of [
      'plan',
      'mesociclos',
      'microciclos',
      'sesiones',
      'auditoria',
      'modeloDelNadador',
      'modeloDeLaPrueba',
    ]) {
      assert.ok(
        !(campo in datos),
        `la estructura no tiene que llevar \`${campo}\``,
      );
    }
  });

  it('no escribe un plan en ninguna parte', async () => {
    await confirmarEstructuraDe(db(), peticion());

    assert.equal((await db().collection('planes').get()).size, 0);
    assert.equal((await db().collection('mesesDeDemostracion').get()).size, 0);
  });

  it('CONTROL: los campos que si lleva, los lleva', async () => {
    // El control de la prueba de arriba: una lista de ausencias pasa sola
    // sobre un documento vacio.
    const hecho = await confirmarEstructuraDe(db(), peticion());

    const datos = (await laEstructura(hecho.id)).data();
    for (const campo of [
      'categoria',
      'componenteAcentuado',
      'titulo',
      'paraQueSirve',
      'estiloObjetivo',
      'pruebaObjetivo',
      'diasPorSemana',
      'duracionSesionMinutos',
      'confirmadaPor',
      'confirmadaEn',
      'versionMetodologia',
    ]) {
      assert.ok(campo in datos, `le falta \`${campo}\``);
    }
  });
});

// --- Lo que ella lee tiene que estar escrito para ella ----------------------

describe('los textos que ella lee', () => {
  it('niega un titulo vacio', async () => {
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ titulo: '   ' })),
      { code: 'invalid-argument' },
    );
  });

  it('niega un «para que sirve» vacio', async () => {
    // FR-007: ella elige entre tres, y sin esto elegiria entre tres titulos.
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ paraQueSirve: '' })),
      { code: 'invalid-argument' },
    );
  });

  it('niega una prueba objetivo vacia', async () => {
    // FR-009b: la prueba viene de la estructura, no de su ficha, porque una
    // desconocida no tiene prueba. Vacia, el motor no compone.
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ pruebaObjetivo: '' })),
      { code: 'invalid-argument' },
    );
  });

  it('niega un estilo que no existe', async () => {
    await assert.rejects(
      () => confirmarEstructuraDe(db(), peticion({ estiloObjetivo: 'delfin' })),
      { code: 'invalid-argument' },
    );
  });
});
