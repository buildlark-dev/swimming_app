/**
 * **La ventana se usa de verdad, y las dos capas dicen el mismo numero**
 * (feature 028, control 7).
 *
 * ## Por que existe este archivo
 *
 * El control 7 —dejar de usar la ventana— **NO disparo**. Las pruebas del
 * barrido mueven `caducaEn` hacia atras a mano, asi que el valor de la ventana
 * les da igual: otra prueba ciega, que es lo que la 019 midio tres veces.
 *
 * ## Y la segunda mitad, que es la que mordio en la 021
 *
 * Un defecto real aparece cuando **dos capas tienen que ponerse de acuerdo en
 * un numero o en el nombre de un campo**. La ventana esta escrita dos veces
 * —`diasDeUnaInvitacion` en Dart, `DIAS_DE_UNA_INVITACION` aqui— y nada las
 * ataba. Esta prueba las ata.
 *
 * ## Lo que la ventana NO es
 *
 * No es escasez: una invitacion no sostiene nada escaso. Es un **limite de
 * retencion de datos** —cuanto puede el producto guardar una forma de
 * contactar a quien no ha consentido nada— y por eso caducar BORRA.
 * **Y nunca es `DIAS_DE_VIGENCIA`**, que vale 7 y es del enlace de
 * consentimiento: reutilizar una ventana por reflejo ya salio mal en la 022.
 *
 * Se ejecutan con:  npm --prefix firebase/functions test
 */

const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { after, before, beforeEach, describe, it } = require('node:test');

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const { emitirInvitacionPara } = require('../lib/comunidad');

let app;

before(() => {
  assert.ok(
    process.env.FIRESTORE_EMULATOR_HOST,
    'Esto solo corre contra el emulador.',
  );
  app = initializeApp({ projectId: 'demo-natacion' }, 'la-ventana-test');
});

after(async () => {
  if (app) await deleteApp(app);
});

const db = () => getFirestore(app);

beforeEach(async () => {
  for (const coleccion of ['solicitudesDeIngreso', 'nadadores']) {
    const existentes = await db().collection(coleccion).get();
    await Promise.all(existentes.docs.map((d) => d.ref.delete()));
  }
});

const CUENTA_DEL_ENTRENADOR = 'e-uno';
const FICHA_DE_ANA = 'ficha-ana';

/** Quita los comentarios ANTES de mirar, que es la leccion de la 021. */
function soloCodigo(texto) {
  return texto
    .split('\n')
    .filter((l) => {
      const s = l.trimStart();
      return !s.startsWith('//') && !s.startsWith('///') && !s.startsWith('*');
    })
    .join('\n');
}

describe('la ventana de una invitacion', () => {
  it('se usa de verdad al emitir', async () => {
    // **La que derrota al control 7.**
    await db()
      .collection('nadadores')
      .doc(FICHA_DE_ANA)
      .set({ nombre: 'Ana', comunidadId: CUENTA_DEL_ENTRENADOR });

    const antes = Date.now();
    await emitirInvitacionPara(db(), {
      entrenadorId: CUENTA_DEL_ENTRENADOR,
      nadadorId: FICHA_DE_ANA,
    });

    const doc = await db()
      .collection('solicitudesDeIngreso')
      .doc(`${FICHA_DE_ANA}|${CUENTA_DEL_ENTRENADOR}`)
      .get();

    const caduca = new Date(doc.data().caducaEn).getTime();
    const dias = (caduca - antes) / (24 * 60 * 60 * 1000);

    // Una ventana que no se usa da o cero dias o un siglo. Las dos caen aqui.
    assert.ok(dias > 29, `caduca en ${dias} dias, y tendrian que ser 30`);
    assert.ok(dias < 31, `caduca en ${dias} dias, y tendrian que ser 30`);
  });

  it('las DOS capas dicen el mismo numero', () => {
    // El defecto de la 021 en su forma de numero: dos sitios que tienen que
    // ponerse de acuerdo y nada que lo compruebe.
    const raiz = join(__dirname, '..', '..', '..');

    const dart = soloCodigo(
      readFileSync(join(raiz, 'lib/dominio/suscripcion/niveles.dart'), 'utf8'),
    );
    const ts = soloCodigo(
      readFileSync(join(raiz, 'firebase/functions/src/comunidad.ts'), 'utf8'),
    );

    const enDart = dart.match(/diasDeUnaInvitacion\s*=\s*(\d+)/);
    const enTs = ts.match(/DIAS_DE_UNA_INVITACION\s*=\s*(\d+)/);

    assert.ok(enDart, 'falta `diasDeUnaInvitacion` en niveles.dart');
    assert.ok(enTs, 'falta `DIAS_DE_UNA_INVITACION` en comunidad.ts');
    assert.equal(
      enDart[1],
      enTs[1],
      'la ventana esta escrita dos veces y las dos tienen que decir lo mismo',
    );
  });

  it('y NO es la del enlace de consentimiento', () => {
    // `DIAS_DE_VIGENCIA` vale 7 y es de otra cosa. Reutilizar una ventana por
    // reflejo ya salio mal una vez (022).
    const raiz = join(__dirname, '..', '..', '..');
    const ts = soloCodigo(
      readFileSync(join(raiz, 'firebase/functions/src/comunidad.ts'), 'utf8'),
    );

    assert.equal(
      ts.includes('DIAS_DE_VIGENCIA'),
      false,
      'la ventana de una invitacion es propia: es un limite de retencion de '
        + 'datos, no la vigencia de un enlace de consentimiento',
    );
  });
});
