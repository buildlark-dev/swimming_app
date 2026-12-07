#!/usr/bin/env node
/**
 * Age a demo month, so the end of it can be walked without waiting a month.
 *
 *   node firebase/functions/tools/envejecer-mes.js <nadadorId> [dias]
 *   node firebase/functions/tools/envejecer-mes.js --instantanea <nadadorId>
 *
 * V6 of feature 013's quickstart needs a month that started 29 days ago, and
 * nothing creates one: a month is born on the day she chooses it. So she picks
 * one in the app and this moves it back.
 *
 * **It moves the sessions too.** `termina` is derived (`empieza` + 28 days) and
 * never stored, so moving `empieza` alone would end the month while leaving
 * every session dated in the future — a state the app can never reach on its
 * own, and walking against it would prove nothing about the real one.
 *
 * `--instantanea` writes nothing. It dumps the month, its sessions and her
 * `nadadores` document as sorted JSON, which is what makes "byte-for-byte what
 * it was at birth" (FR-031) and "identical field by field" (SC-009) checkable
 * instead of asserted. Take one after ageing, one after the app has read the
 * expired month, and diff them.
 *
 * Admin SDK, so Firestore rules do not apply: that is the point. R5 forbids
 * *her* from updating her month, and this is not her. It only ever runs against
 * the emulator.
 */

const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const COLECCION = 'mesesDeDemostracion';
const SESIONES = 'sesiones';

/** El día, sin hora: es como se guarda `empieza` y la `fecha` de una sesión. */
function moverDias(diaIso, dias) {
  const cuando = new Date(`${diaIso}T00:00:00Z`);
  if (Number.isNaN(cuando.getTime())) {
    throw new Error(`No es una fecha legible: ${diaIso}`);
  }
  cuando.setUTCDate(cuando.getUTCDate() - dias);
  return cuando.toISOString().split('T')[0];
}

/** Las claves ordenadas, para que dos volcados se puedan comparar de verdad. */
function estable(valor) {
  if (Array.isArray(valor)) return valor.map(estable);
  if (valor && typeof valor === 'object' && !(valor instanceof Date)) {
    return Object.fromEntries(
      Object.keys(valor)
        .sort()
        .map((clave) => [clave, estable(valor[clave])]),
    );
  }
  return valor;
}

async function leerTodo(db, nadadorId) {
  const mes = await db.collection(COLECCION).doc(nadadorId).get();
  if (!mes.exists) {
    throw new Error(
      `No hay mes de demostración para ${nadadorId}. ` +
        'Elige uno en la app primero.',
    );
  }

  const sesiones = await db
    .collection(COLECCION)
    .doc(nadadorId)
    .collection(SESIONES)
    .get();

  const ficha = await db.collection('nadadores').doc(nadadorId).get();

  return {
    mes: mes.data(),
    sesiones: Object.fromEntries(
      sesiones.docs
        .map((d) => [d.id, d.data()])
        .sort(([a], [b]) => a.localeCompare(b)),
    ),
    nadadores: ficha.exists ? ficha.data() : null,
  };
}

async function main() {
  const instantanea = process.argv[2] === '--instantanea';
  const nadadorId = instantanea ? process.argv[3] : process.argv[2];
  const dias = Number(process.argv[3] ?? 29);

  if (!nadadorId) {
    console.error(
      'Uso: envejecer-mes <nadadorId> [dias]  |  envejecer-mes --instantanea <nadadorId>',
    );
    process.exit(2);
  }

  initializeApp({ projectId: process.env.GCLOUD_PROJECT || 'demo-natacion' });
  const db = getFirestore();

  if (instantanea) {
    const todo = await leerTodo(db, nadadorId);
    console.log(JSON.stringify(estable(todo), null, 2));
    return;
  }

  const antes = await leerTodo(db, nadadorId);
  const empieza = antes.mes.empieza;

  await db
    .collection(COLECCION)
    .doc(nadadorId)
    .update({ empieza: moverDias(empieza, dias) });

  let movidas = 0;
  for (const [id, sesion] of Object.entries(antes.sesiones)) {
    if (typeof sesion.fecha !== 'string') continue;
    await db
      .collection(COLECCION)
      .doc(nadadorId)
      .collection(SESIONES)
      .doc(id)
      .update({ fecha: moverDias(sesion.fecha, dias) });
    movidas += 1;
  }

  console.log('');
  console.log(`Mes de    : ${nadadorId}`);
  console.log(`empieza   : ${empieza}  →  ${moverDias(empieza, dias)}`);
  console.log(`termina   : ${moverDias(empieza, dias - 28)} (derivado, no guardado)`);
  console.log(`sesiones  : ${movidas} movidas ${dias} días atrás`);
  console.log('');
  console.log('Toma una instantánea ahora, antes de abrir la app:');
  console.log(`  node firebase/functions/tools/envejecer-mes.js --instantanea ${nadadorId}`);
  console.log('');
}

main().catch((error) => {
  console.error(error.message || error);
  process.exit(1);
});
