/**
 * Garantia S6 — editar una estructura es **un acto**, no dos escrituras.
 *
 * > Media edicion es un catalogo con dos versiones vigentes diciendo cosas
 * > distintas, o con ninguna, y una nadadora que no puede elegir nada.
 *
 * Por eso la version nueva nace y la anterior se retira en una transaccion, y
 * por eso esto se prueba contra el emulador y no contra un doble: una
 * transaccion que no es atomica se comporta igual que una que si lo es hasta el
 * dia que falla a la mitad. Es la misma forma que `aceptarIngreso` tomo en la
 * feature 012, por la misma razon.
 *
 * **Y por eso dos de estas pruebas son raras.** Desde fuera no se puede ver
 * «las dos juntas»; lo que si se puede ver es lo que queda cuando algo falla a
 * la mitad, y lo que queda cuando dos ediciones llegan a la vez. Las dos cosas
 * las distinguen una implementacion transaccional y una que escribe en orden.
 *
 * Se ejecutan contra el emulador:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const { confirmarEstructuraDe } = require('../lib/demostracion');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'demostracion-tx-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

const E_UNO = 'e-uno';

beforeEach(async () => {
  for (const coleccion of ['estructurasDeDemostracion', 'usuarios']) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
  await db().collection('usuarios').doc(E_UNO).set({
    nombre: 'Sebastian Gallon',
  });
});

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

const leer = (id) =>
  db().collection('estructurasDeDemostracion').doc(id).get();

const vigentes = async () => {
  const leido = await db()
    .collection('estructurasDeDemostracion')
    .where('categoria', '==', 'precompetitivo')
    .where('vigente', '==', true)
    .get();
  return leido.docs;
};

describe('una edicion: la nueva nace y la anterior se retira', () => {
  it('deja una sola vigente, la nueva', async () => {
    const una = await confirmarEstructuraDe(db(), peticion());

    const dos = await confirmarEstructuraDe(
      db(),
      peticion({
        reemplazaA: una.id,
        titulo: 'Un mes de fondo, mejor explicado',
        paraQueSirve: 'Para aguantar mas, y para que el final no se te caiga.',
      }),
    );

    assert.equal(dos.version, 2);
    assert.equal(dos.reemplaza, una.id);

    const ahora = await vigentes();
    assert.equal(ahora.length, 1, 'tiene que quedar una sola vigente');
    assert.equal(ahora[0].id, dos.id);

    const nueva = (await leer(dos.id)).data();
    assert.equal(nueva.version, 2);
    assert.equal(nueva.versionAnterior, una.id);
    assert.equal(nueva.titulo, 'Un mes de fondo, mejor explicado');
  });

  it('la anterior sigue ahi, y solo le cambio `vigente`', async () => {
    // **FR-006, y la razon de ser de toda la feature.** Un mes ya generado
    // apunta a esta version por identificador. Si editar alcanzara hacia atras,
    // lo que ella sigue seria algo sobre lo que el ya cambio de opinion.
    const una = await confirmarEstructuraDe(db(), peticion());
    const antes = (await leer(una.id)).data();

    await confirmarEstructuraDe(
      db(),
      peticion({
        reemplazaA: una.id,
        componenteAcentuado: 'Ritmo',
        faseAtr: 'transformacion',
        titulo: 'Un mes de ritmo',
        duracionSesionMinutos: 75,
      }),
    );

    const despues = (await leer(una.id)).data();
    assert.ok(despues, 'la anterior no se borra');
    assert.equal(despues.vigente, false);

    // Campo por campo: lo unico distinto tiene que ser `vigente`.
    for (const campo of Object.keys(antes)) {
      if (campo === 'vigente') continue;
      assert.deepEqual(
        despues[campo],
        antes[campo],
        `editar cambio \`${campo}\` de la version anterior`,
      );
    }
    assert.deepEqual(
      Object.keys(despues).sort(),
      Object.keys(antes).sort(),
      'editar le anadio o le quito campos a la version anterior',
    );
  });

  it('una tercera version apunta a la segunda, no a la primera', async () => {
    const una = await confirmarEstructuraDe(db(), peticion());
    const dos = await confirmarEstructuraDe(
      db(),
      peticion({ reemplazaA: una.id, titulo: 'Segunda' }),
    );
    const tres = await confirmarEstructuraDe(
      db(),
      peticion({ reemplazaA: dos.id, titulo: 'Tercera' }),
    );

    assert.equal(tres.version, 3);
    assert.equal((await leer(tres.id)).data().versionAnterior, dos.id);
    assert.equal((await vigentes()).length, 1);
  });

  it('editar no ocupa un cupo nuevo: siguen siendo tres', async () => {
    // S3 y S6 juntas. Si la edicion contara como una cuarta, la unica forma de
    // corregir una errata seria retirar algo a mano antes.
    const una = await confirmarEstructuraDe(db(), peticion());
    await confirmarEstructuraDe(
      db(),
      peticion({ componenteAcentuado: 'Tecnica', titulo: 'Tecnica' }),
    );
    await confirmarEstructuraDe(
      db(),
      peticion({
        componenteAcentuado: 'Ritmo',
        faseAtr: 'transformacion',
        titulo: 'Ritmo',
      }),
    );
    assert.equal((await vigentes()).length, 3);

    const dos = await confirmarEstructuraDe(
      db(),
      peticion({ reemplazaA: una.id, titulo: 'Fondo, v2' }),
    );

    const ahora = await vigentes();
    assert.equal(ahora.length, 3, 'una edicion no es una cuarta');
    assert.ok(ahora.some((d) => d.id === dos.id));
    assert.ok(!ahora.some((d) => d.id === una.id));
  });
});

// --- Los dos estados que no deben poder existir -----------------------------

describe('los dos estados imposibles', () => {
  it('una edicion que se niega no deja media edicion', async () => {
    // **La prueba que distingue las dos implementaciones.** Si se escribiera
    // la nueva primero y se comprobara despues, aqui quedarian dos vigentes.
    // Si se retirara la anterior primero, quedaria ninguna.
    const una = await confirmarEstructuraDe(db(), peticion());
    await confirmarEstructuraDe(
      db(),
      peticion({ componenteAcentuado: 'Tecnica', titulo: 'Tecnica' }),
    );

    // La edicion choca con el acento de la otra vigente (S4).
    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({
            reemplazaA: una.id,
            componenteAcentuado: 'Tecnica',
            titulo: 'Fondo que se vuelve tecnica',
          }),
        ),
      { code: 'failed-precondition' },
    );

    const ahora = await vigentes();
    assert.equal(ahora.length, 2, 'ni dos de mas ni una de menos');
    assert.ok(
      ahora.some((d) => d.id === una.id),
      'la anterior tiene que seguir vigente: su edicion no ocurrio',
    );
    assert.equal(
      (await db().collection('estructurasDeDemostracion').get()).size,
      2,
      'no tiene que haber quedado una version nueva huerfana',
    );
  });

  it('dos ediciones a la vez de la misma version: solo una pasa', async () => {
    // Si las dos escrituras no fueran una, las dos ediciones retirarian la
    // misma version y crearian dos vigentes: dos opciones iguales para ella y
    // un catalogo con cuatro. La transaccion hace que una de las dos vea que la
    // version que iba a reemplazar ya no esta vigente.
    const una = await confirmarEstructuraDe(db(), peticion());

    const resultados = await Promise.allSettled([
      confirmarEstructuraDe(
        db(),
        peticion({ reemplazaA: una.id, titulo: 'Por aqui' }),
      ),
      confirmarEstructuraDe(
        db(),
        peticion({ reemplazaA: una.id, titulo: 'Por alla' }),
      ),
    ]);

    const pasaron = resultados.filter((r) => r.status === 'fulfilled');
    assert.equal(pasaron.length, 1, 'solo una de las dos ediciones vale');

    const ahora = await vigentes();
    assert.equal(ahora.length, 1, 'tiene que quedar una sola vigente');
    assert.equal(ahora[0].id, pasaron[0].value.id);
    assert.equal(ahora[0].data().version, 2);
  });

  it('no se puede editar una version ya retirada', async () => {
    // Retirar dos veces la misma version dejaria el catalogo diciendo dos
    // cosas. Es la misma invariante que el dominio afirma en
    // `editarEstructura`.
    const una = await confirmarEstructuraDe(db(), peticion());
    await confirmarEstructuraDe(
      db(),
      peticion({ reemplazaA: una.id, titulo: 'Segunda' }),
    );

    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({ reemplazaA: una.id, titulo: 'Otra segunda' }),
        ),
      { code: 'failed-precondition' },
    );

    assert.equal((await vigentes()).length, 1);
  });

  it('no se puede editar algo que no existe', async () => {
    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({ reemplazaA: 'nunca-existio', titulo: 'De la nada' }),
        ),
      { code: 'failed-precondition' },
    );

    assert.equal((await vigentes()).length, 0);
  });

  it('una edicion no cambia de categoria', async () => {
    // Cambiar de categoria editando moveria la estructura de un catalogo a
    // otro y dejaria el cupo del primero mal contado.
    const una = await confirmarEstructuraDe(db(), peticion());

    await assert.rejects(
      () =>
        confirmarEstructuraDe(
          db(),
          peticion({
            reemplazaA: una.id,
            categoria: 'tecnificacion',
            faseAtr: null,
            diasPorSemana: 2,
          }),
        ),
      { code: 'failed-precondition' },
    );

    assert.equal((await vigentes()).length, 1);
    assert.equal((await leer(una.id)).data().vigente, true);
  });

  it('CONTROL: despues de todas esas negativas, editar sigue funcionando', async () => {
    // Sin este control, las seis de arriba pasarian contra una funcion que
    // niega toda edicion.
    const una = await confirmarEstructuraDe(db(), peticion());
    const dos = await confirmarEstructuraDe(
      db(),
      peticion({ reemplazaA: una.id, titulo: 'Si se puede' }),
    );

    assert.equal(dos.version, 2);
    assert.equal((await vigentes())[0].id, dos.id);
  });
});
