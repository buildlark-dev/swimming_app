/**
 * **Quien dispara el otorgamiento: la tabla 2, como cuatro pruebas**
 * (feature 028, D1, T021).
 *
 * ## Por que es una TABLA y no una lista
 *
 * Dos ejes: de donde viene el registro (`origen`) y quien llama. Las dos
 * celdas que conceden son faciles; **las dos que niegan son lo que la convierte
 * en tabla**. Sin ellas, una puerta que siempre dijera que si pasaria todas las
 * pruebas positivas, que es exactamente la trampa que dejo hueca la T038 de la
 * 025, la compuerta de la 026 y el control 10 de la 027.
 *
 * | | el entrenador llama | ella llama |
 * |---|---|---|
 * | `origen: 'solicitud'` | **concede** (el camino de la 012, sin tocar) | **niega**: se estaria aprobando a si misma |
 * | `origen: 'invitacion'` | **niega**: estaria aceptando en nombre de ella | **concede** (el camino nuevo) |
 *
 * **Los dos ejes varian en cada celda**, que es lo unico que hace que la tabla
 * mida algo.
 *
 * ## Un solo otorgamiento (FR-008a)
 *
 * Las cuatro llaman a `aceptarIngresoDe`. No hay un segundo sitio donde se
 * conceda una pertenencia, y el control 11 lo mide **anadiendo** un duplicado,
 * porque un segundo otorgamiento pasa todas las pruebas de comportamiento: hace
 * lo mismo bien.
 *
 * ## Los dos identificadores, con valores distintos (FR-020)
 *
 * La cuenta de ella es `u-ana`; su ficha es `ficha-ana`. Pasar uno donde va el
 * otro rompe la prueba, que es lo que no pasaba cuando 4175 pruebas Dart y 410
 * de reglas estaban verdes sobre dos features muertas.
 *
 * Se ejecutan con:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const { aceptarIngresoDe } = require('../lib/comunidad');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'quien-dispara-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const coleccion of ['solicitudesDeIngreso', 'nadadores', 'comunidades']) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
});

// Su cuenta ES su comunidad: `miComunidad()` devuelve `request.auth.uid`.
const CUENTA_DEL_ENTRENADOR = 'e-uno';
// Id de FICHA. Una ficha que el crea existe antes que cualquier cuenta, asi que
// su id no puede ser un uid. La cuenta de ella seria `u-ana`.
const FICHA_DE_ANA = 'ficha-ana';

async function sembrar({ origen }) {
  await db().collection('comunidades').doc(CUENTA_DEL_ENTRENADOR).set({
    entrenadorId: CUENTA_DEL_ENTRENADOR,
    nombre: 'Club Acuatico',
  });
  await db().collection('nadadores').doc(FICHA_DE_ANA).set({
    nombre: 'Ana Maria Restrepo',
    categoria: 'precompetitivo',
  });

  const documento = {
    nadadorId: FICHA_DE_ANA,
    comunidadId: CUENTA_DEL_ENTRENADOR,
    estado: 'esperando',
  };
  // **Ausente significa `solicitud`**: una fila de la tabla lo deja fuera a
  // proposito, para que se vea que ningun documento viejo necesita migracion.
  if (origen === 'invitacion') {
    documento.origen = 'invitacion';
    documento.invitadaPor = CUENTA_DEL_ENTRENADOR;
    documento.codigo = 'BCDFGHJKMN';
    documento.caducaEn = '2099-01-01T00:00:00.000Z';
  }

  await db()
    .collection('solicitudesDeIngreso')
    .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
    .set(documento);
}

const otorgar = (quienDispara) =>
  aceptarIngresoDe(db(), {
    entrenadorId: CUENTA_DEL_ENTRENADOR,
    nadadorId: FICHA_DE_ANA,
    quienDispara,
  });

async function suComunidad() {
  const ficha = await db().collection('nadadores').doc(FICHA_DE_ANA).get();
  return ficha.data()?.comunidadId ?? '';
}

describe('la tabla de quien dispara el otorgamiento', () => {
  it('solicitud + el entrenador: concede', async () => {
    // El camino que lleva funcionando desde la 012. Sus pruebas pasan **sin
    // editarlas** (FR-008b), y esta es la contraparte que demuestra que el
    // cambio no lo movio.
    await sembrar({ origen: undefined });

    const salida = await otorgar('entrenador');

    assert.equal(salida.comunidadId, CUENTA_DEL_ENTRENADOR);
    assert.equal(await suComunidad(), CUENTA_DEL_ENTRENADOR);
  });

  it('solicitud + ella: NIEGA, porque se estaria aprobando a si misma', async () => {
    await sembrar({ origen: undefined });

    await assert.rejects(() => otorgar('nadadora'), (error) => {
      assert.equal(error.code, 'permission-denied');
      assert.match(error.message, /la acepta el entrenador/);
      return true;
    });

    // Y nada cambio: media negativa seria peor que ninguna.
    assert.equal(await suComunidad(), '');
  });

  it('invitacion + ella: concede', async () => {
    await sembrar({ origen: 'invitacion' });

    const salida = await otorgar('nadadora');

    assert.equal(salida.comunidadId, CUENTA_DEL_ENTRENADOR);
    assert.equal(await suComunidad(), CUENTA_DEL_ENTRENADOR);
  });

  it('invitacion + el entrenador: NIEGA, porque aceptaria en nombre de ella', async () => {
    // **El fallo que la D1 rechazo**: si el pudiera aceptar su propia
    // invitacion, ella no habria actuado nunca y el producto tendria escrito
    // que si.
    await sembrar({ origen: 'invitacion' });

    await assert.rejects(() => otorgar('entrenador'), (error) => {
      assert.equal(error.code, 'permission-denied');
      assert.match(error.message, /la acepta ella/);
      return true;
    });

    assert.equal(await suComunidad(), '');
  });

  it('y por defecto dispara el entrenador, que es el camino de siempre', async () => {
    // Sin `quienDispara`, como llamaba la 012. Si esto se rompiera, la suite
    // existente habria tenido que editarse, y editarla es justo la senal de que
    // el cambio se fue mas lejos de lo que debia.
    await sembrar({ origen: undefined });

    await aceptarIngresoDe(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    assert.equal(await suComunidad(), CUENTA_DEL_ENTRENADOR);
  });

  it('el otorgamiento sigue siendo UNO solo, contado en la fuente', async () => {
    // **Predicho a no disparar por comportamiento** (control 11): un segundo
    // otorgamiento hace lo mismo bien y pasaria todas las de arriba. Solo lo
    // caza contar en la fuente donde se escribe la pertenencia.
    const fs = require('node:fs');
    const path = require('node:path');
    const fuente = fs.readFileSync(
      path.join(__dirname, '..', 'src', 'comunidad.ts'),
      'utf8',
    );

    assert.ok(fuente.length > 1000, 'la fuente salio casi vacia');

    // Los comentarios pueden nombrarlo: explicar por que algo esta es parte de
    // que este. Se cuenta el codigo.
    const codigo = fuente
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

    // **Por GRAFIA no sirve, y el control 11 lo midio.** La version anterior
    // buscaba el literal `{ comunidadId, miembroDesde }`: un segundo
    // otorgamiento escrito con las propiedades explicitas pasaba de largo, y
    // paso —no disparo—. Una afirmacion que vigila una sola forma de escribir
    // una cosa es una afirmacion ciega, que es la leccion de la 019.
    //
    // Ahora se cuenta por VECINDAD: cada sitio donde `miembroDesde` se escribe
    // como clave, mirando si `comunidadId` se escribe tambien cerca. Eso es lo
    // que tiene forma de otorgamiento, se escriba como se escriba.
    const lineas = codigo.split('\n');
    const sitios = [];
    for (let i = 0; i < lineas.length; i += 1) {
      if (!/\bmiembroDesde\b/.test(lineas[i])) continue;
      // **No se exige los dos puntos**, porque la escritura de verdad usa la
      // forma corta —`{ comunidadId, miembroDesde }`— y exigirlos daba CERO
      // sitios, que es una afirmacion igual de ciega por el otro lado.
      //
      // Lo que se descarta es lo que NO escribe una pertenencia:
      // - una DECLARACION de tipo (`miembroDesde: string;`);
      // - BORRARLO, que es la forma contraria (cuando ella se va);
      // - CALCULARLO en una variable;
      // - DEVOLVERLO en el resultado.
      if (/\bmiembroDesde\s*:\s*[A-Za-z<>\[\]| ]+;\s*$/.test(lineas[i])) continue;
      if (/FieldValue\.delete\(\)/.test(lineas[i])) continue;
      if (/^\s*(const|let|var)\s/.test(lineas[i])) continue;
      if (/^\s*return\b/.test(lineas[i])) continue;
      const desde = Math.max(0, i - 4);
      const hasta = Math.min(lineas.length, i + 5);
      const cerca = lineas.slice(desde, hasta).join('\n');
      if (/\bcomunidadId\b/.test(cerca)) sitios.push(i + 1);
    }

    const veces = codigo.split('miembroDesde').length - 1;
    assert.equal(
      sitios.length,
      1,
      `la pertenencia se escribe en ${sitios.length} sitios (lineas ` +
        `${sitios.join(', ')}); tiene que ser 1 (FR-008a). ` +
        `\`miembroDesde\` aparece ${veces} veces en total, contando la ` +
        `interfaz y el calculo, que no son escrituras.`,
    );
  });
});
