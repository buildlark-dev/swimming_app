/**
 * The data subject's own data: correcting it, and erasing it.
 *
 * **Why this is on the server at all.** The rules say `registros` is
 * `allow delete: if false`, `nadadores` is written by the coach only and
 * `usuarios` by nobody. `DerechosDelTitular` in the Dart domain has described
 * what erasure means since feature 004, with tests, and against Firestore it
 * could never run: its tests pass because they run against in-memory
 * repositories. The rule's own comment reserved this to the server — «el
 * derecho al borrado del principio V se ejerce por la vía del servidor, que
 * puede dejar constancia de que se ejerció» — and this is that way (D6).
 *
 * **Why correcting a profile is not `guardarPerfil`.** That one demands
 * `versionDeTerminos` and writes `terminos: { version, aceptadaEn:
 * serverTimestamp() }`. Reusing it to fix a surname would say the person
 * accepted today's version today, when they accepted another one a month ago
 * and nobody has shown them the new one. That falsifies a legal record, so
 * **the word `terminos` must never appear in `corregirPerfilDe`** — and a Dart
 * contract test reads this file to make sure it does not (D5, H21).
 *
 * The logic lives in exported functions and the callable wrappers are thin, so
 * the emulator tests exercise the real code instead of a replica of it.
 */

import { getAuth } from 'firebase-admin/auth';
import { getStorage } from 'firebase-admin/storage';
import { FieldValue, Firestore, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

const COL_USUARIOS = 'usuarios';
const COL_NADADORES = 'nadadores';
const COL_REGISTROS = 'registros';
const COL_ASIGNACIONES = 'asignaciones';
const COL_CONSENTIMIENTOS = 'consentimientos';

/// Her demo month (feature 013). **The document id is the swimmer's**, which
/// is what makes FR-034 a fact of the key rather than a counter: nothing here
/// survives the deletion of an account in order to count demo months.
const COL_MESES_DEMOSTRACION = 'mesesDeDemostracion';

/// Plan requests (feature 008). **Not `solicitudes`**, which holds the consent
/// requests of feature 004: two different things under one name in the same
/// database is how a rule gets written against the wrong collection, and these
/// rules guard a minor's data.
const COL_PETICIONES = 'peticionesDePlan';

// Her videos (feature 019). The documents live here; the bytes live in the
// bucket, and both go when she asks for everything to go.
const COL_VIDEOS = 'videos';

/** Oldest birth date we accept. Anything before this is a typo, not a person. */
const ANO_MINIMO = 1900;

/** Must match `mayoriaDeEdad` in lib/dominio/cuentas/edad.dart. */
const MAYORIA_DE_EDAD = 18;

export type Correccion = {
  nombre?: string;
  fechaNacimiento?: string;
  pais?: string | null;
};

/** Years completed at a date. Same calculation as edad.dart, deliberately. */
function edadA(nacimiento: Date, referencia: Date): number {
  let edad = referencia.getUTCFullYear() - nacimiento.getUTCFullYear();
  const cumpleEsteAno = new Date(
    Date.UTC(
      referencia.getUTCFullYear(),
      nacimiento.getUTCMonth(),
      nacimiento.getUTCDate()
    )
  );
  if (referencia < cumpleEsteAno) edad--;
  return edad;
}

/**
 * Correct the caller's own profile. Takes no uid: a uid that comes from the
 * client is a uid somebody can point at another person.
 *
 * Writes the name in **both** places it lives — the account document and the
 * swimmer record — because otherwise the coach's panel would keep showing the
 * old one, and the same person would have two names on two screens (H22).
 */
export async function corregirPerfilDe(
  db: Firestore,
  uid: string,
  datos: Correccion
): Promise<{ nombre: string; esMenor: boolean }> {
  const limpio = (datos.nombre ?? '').trim();
  if (!limpio) {
    throw new HttpsError('invalid-argument', 'Falta el nombre.');
  }
  if (limpio.length > 80) {
    throw new HttpsError('invalid-argument', 'Ese nombre es demasiado largo.');
  }

  if (!datos.fechaNacimiento) {
    throw new HttpsError('invalid-argument', 'Falta la fecha de nacimiento.');
  }
  const nacimiento = new Date(datos.fechaNacimiento);
  if (Number.isNaN(nacimiento.getTime())) {
    throw new HttpsError('invalid-argument', 'Esa fecha no se entiende.');
  }
  const ahora = new Date();
  if (nacimiento > ahora || nacimiento.getUTCFullYear() < ANO_MINIMO) {
    throw new HttpsError(
      'invalid-argument',
      'Esa fecha de nacimiento no puede ser.'
    );
  }

  // The country is optional on purpose: it only informs, and a field that
  // decides nothing should not block anybody.
  const pais = datos.pais ?? null;
  if (pais != null && !/^[A-Z]{2}$/.test(pais)) {
    throw new HttpsError('invalid-argument', 'Ese país no se entiende.');
  }

  const usuario = db.collection(COL_USUARIOS).doc(uid);
  const nadadorId = (await usuario.get()).data()?.['nadadorId'] as
    | string
    | undefined;

  // Merge, so this never wipes the `nadadorId` the server put there. That link
  // is the whole reason this collection is server-only.
  await usuario.set(
    { nombre: limpio, fechaNacimiento: datos.fechaNacimiento, pais },
    { merge: true }
  );

  if (nadadorId) {
    await db
      .collection(COL_NADADORES)
      .doc(nadadorId)
      // Merge, so correcting a name never wipes the category the coach set.
      .set(
        { nombre: limpio, fechaNacimiento: datos.fechaNacimiento },
        { merge: true }
      );
  }

  return {
    nombre: limpio,
    esMenor: edadA(nacimiento, ahora) < MAYORIA_DE_EDAD,
  };
}

export type Suprimido = {
  registrosEliminados: number;
  asignacionesRetiradas: number;
  perfilEliminado: boolean;
  cuentaEliminada: boolean;
  /// Feature 013. Someone exercising their right to erasure has a right to be
  /// told what went, and a month of twenty-eight days of training is not a
  /// detail.
  mesDeDemostracionEliminado: boolean;
  sesionesDelMesEliminadas: number;
  /// Feature 019. Same reasoning: someone exercising erasure has a right to be
  /// told what went, and a video of their daughter is not a detail either.
  videosDestruidos: number;
};

/**
 * Erase the caller's personal data, and their account.
 *
 * Same order `DerechosDelTitular.eliminar` established: what the swimmer
 * wrote first, the account link last.
 *
 * **What survives**: the record that consent was given, with its date. It is
 * the proof that the earlier processing was authorised, and destroying it
 * would leave the coach unable to show he acted with authorisation (guarantee
 * C8 of feature 004). So the consent is revoked and its `historial` is left
 * alone.
 *
 * **The identity account goes too** (D7), confirmed by the coach on
 * 2026-10-27: the email address is personal data, and leaving the account
 * alive would turn the right to erasure into a wipe that leaves the person
 * registered with nothing.
 */
export async function suprimirDatosDe(
  db: Firestore,
  uid: string,
  opciones: { borrarCuenta?: boolean } = {}
): Promise<Suprimido> {
  const usuario = db.collection(COL_USUARIOS).doc(uid);
  const nadadorId =
    ((await usuario.get()).data()?.['nadadorId'] as string | undefined) ?? uid;

  // 1. What the swimmer wrote.
  const registros = await db
    .collection(COL_REGISTROS)
    .where('nadadorId', '==', nadadorId)
    .get();
  await Promise.all(registros.docs.map((d) => d.ref.delete()));

  // 2. What was delivered to them. The plans themselves are the coach's
  //    professional work and carry nobody's data: what goes is the assignment.
  const asignaciones = await db
    .collection(COL_ASIGNACIONES)
    .where('nadadorId', '==', nadadorId)
    .get();
  await Promise.all(asignaciones.docs.map((d) => d.ref.delete()));

  // 2b. Her demo month, **and its `sesiones` subcollection** (feature 013,
  //     FR-034a, guarantee S8).
  //
  //     **Deleting a Firestore document does not delete its subcollections.**
  //     The month would vanish from every query and its twenty-eight days of
  //     sessions would stay behind, with their dates and their ids: exactly
  //     the residue FR-034a forbids. Nothing would fail, and nobody would
  //     notice, which is why `suprimir_el_mes.test.js` counts them.
  //
  //     The plan inside the month is the coach's design and carries no data of
  //     hers — the same reasoning that leaves `planes` alone in step 2 — but
  //     here it goes anyway: the document *is* her account, so there is no
  //     separating one from the other, and that is the point of FR-034.
  const suMes = db.collection(COL_MESES_DEMOSTRACION).doc(nadadorId);
  const sesionesDelMes = await suMes.collection('sesiones').get();
  await Promise.all(sesionesDelMes.docs.map((d) => d.ref.delete()));
  const teniaMes = (await suMes.get()).exists;
  if (teniaMes) await suMes.delete();

  // 3. Their swimmer record.
  const nadador = db.collection(COL_NADADORES).doc(nadadorId);
  const existia = (await nadador.get()).exists;
  if (existia) await nadador.delete();

  // 4. Their personal fields on the account document. The document itself is
  //    deleted, link included: there is no account left to link.
  await usuario.delete();

  // 4b. What they asked for, and the history of what they asked before. It
  //     is theirs: it carries what they answered about their own training.
  const peticion = db.collection(COL_PETICIONES).doc(nadadorId);
  const historialDePeticiones = await peticion.collection('historial').get();
  await Promise.all(historialDePeticiones.docs.map((d) => d.ref.delete()));
  if ((await peticion.get()).exists) await peticion.delete();

  // 5. Revoke the consent, and **leave its `historial` subcollection alone**.
  //    That history is the proof the earlier processing was authorised
  //    (guarantee C8), so it is not deleted here and must not be: it is the
  //    one thing that survives this call.
  const consentimiento = db.collection(COL_CONSENTIMIENTOS).doc(nadadorId);
  if ((await consentimiento.get()).exists) {
    await consentimiento.set(
      {
        vigente: false,
        revocadoEn: FieldValue.serverTimestamp(),
        revocadoPor: 'supresion',
      },
      { merge: true }
    );
  }

  // 5b. Her videos, **bytes and documents** (feature 019, FR-018).
  //
  //     This goes inside suprimirMisDatos and nowhere else. A second deletion
  //     path that did not know about this one is the project's recurring
  //     defect in its most expensive form: a family asks for everything to be
  //     deleted and the videos stay.
  //
  //     **Bytes first, document after** — the mirror of how they were written.
  //     If this stops halfway, what is left is an object with no document:
  //     nobody can read it, because the Storage rule requires the document,
  //     and the bucket lifecycle removes it by age. The other order would
  //     leave readable bytes that nothing in Firestore knows about, which is
  //     residue nobody would ever find.
  const susVideos = await db
    .collection(COL_VIDEOS)
    .where('nadadorId', '==', nadadorId)
    .get();

  await Promise.all(
    susVideos.docs.map(async (d) => {
      await destruirLosBytesDelVideo(nadadorId, d.id);
      await d.ref.delete();
    })
  );

  // 6. The identity account.
  let cuentaEliminada = false;
  if (opciones.borrarCuenta !== false) {
    try {
      await getAuth().deleteUser(uid);
      cuentaEliminada = true;
    } catch (_) {
      // If the account cannot be deleted, the data is already gone and that is
      // the right the person exercised. Failing the whole call here would make
      // them think nothing happened.
    }
  }

  return {
    registrosEliminados: registros.size,
    asignacionesRetiradas: asignaciones.size,
    perfilEliminado: existia,
    cuentaEliminada,
    mesDeDemostracionEliminado: teniaMes,
    sesionesDelMesEliminadas: sesionesDelMes.size,
    videosDestruidos: susVideos.size,
  };
}

/**
 * Destroys a video's bytes. **Destroys, not sets aside** (D3, FR-017a).
 *
 * Feature 027 decided to set the demo month aside rather than delete it, and
 * that decision stands for the month. This is a different thing: a video of a
 * minor that someone asked to have deleted. Setting it aside and calling it
 * deleted would be a lie told to a family about their daughter's recording.
 *
 * A failure here does not fail the caller. The document goes either way, and
 * without a document the bytes are unreadable — the Storage rule requires one
 * — and the bucket lifecycle removes them by age. Failing the whole call would
 * tell someone exercising a legal right that nothing happened, when almost
 * everything did.
 */
async function destruirLosBytesDelVideo(
  nadadorId: string,
  videoId: string
): Promise<void> {
  try {
    await getStorage()
      .bucket()
      .file(`videos/${nadadorId}/${videoId}`)
      .delete();
  } catch (_) {
    // Already gone, or the bucket cannot be reached. Either way the document
    // goes and the bytes become unreachable.
  }
}

/**
 * Destroys every video of hers, by the same route (FR-017b).
 *
 * **This is the spec's reading, not the coach's answer.** On 2026-12-22 he
 * answered about DELETING: that it destroys rather than sets aside. He was not
 * asked about REVOKING, and this is what the spec concluded from his answer:
 * that withdrawing the video scope destroys the videos already stored, not
 * only stops new ones.
 *
 * The argument: a consent that was withdrawn is a consent that no longer
 * authorises keeping what it authorised collecting. Keeping the videos would
 * mean a family who said "stop" still has their daughter's recordings on a
 * server.
 *
 * **If he overturns this, this function is what changes** — it is written in
 * one place so that overturning it is one edit, not a hunt.
 */
export async function destruirSusVideos(
  db: Firestore,
  nadadorId: string
): Promise<number> {
  const susVideos = await db
    .collection(COL_VIDEOS)
    .where('nadadorId', '==', nadadorId)
    .get();

  await Promise.all(
    susVideos.docs.map(async (d) => {
      await destruirLosBytesDelVideo(nadadorId, d.id);
      await d.ref.delete();
    })
  );

  return susVideos.size;
}

export const corregirPerfil = onCall(async (peticion) => {
  const uid = peticion.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Hay que haber entrado.');
  }

  return corregirPerfilDe(
    getFirestore(),
    uid,
    (peticion.data ?? {}) as Correccion
  );
});

export const suprimirMisDatos = onCall(async (peticion) => {
  const uid = peticion.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Hay que haber entrado.');
  }

  // The second step of the confirmation, reaching the server. A loose call
  // deletes nothing (H27).
  const { confirmado } = (peticion.data ?? {}) as { confirmado?: boolean };
  if (confirmado !== true) {
    throw new HttpsError(
      'failed-precondition',
      'La supresión necesita confirmarse.'
    );
  }

  return suprimirDatosDe(getFirestore(), uid);
});
