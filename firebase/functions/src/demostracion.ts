/**
 * The demo month's catalogue (feature 013).
 *
 * **Why this is a server operation at all.** Everything else about the demo
 * month happens on the swimmer's device: the methodology composes her month in
 * Dart, and nothing of hers travels (research D1). The catalogue is the one
 * exception, and the reason is narrow:
 *
 * > What she receives is what the coach approved in advance, and that is the
 * > only thing keeping principle IV intact. The catalogue is a signature. A
 * > signature the client can write is not a signature, and the rules cannot
 * > check a signature.
 *
 * So `estructurasDeDemostracion` is `allow create: if false` for every client,
 * his own included, and this is the only thing that writes it. This is the
 * eighth server operation and `index.ts` carries the discussion (research D9).
 *
 * **What this does NOT do, and must never do** (guarantee S7): it generates
 * nothing. No methodology, no composition, no audit, no plan. It stores what he
 * confirmed. `index.ts` says what never enters the server, and this does not
 * change it.
 *
 * ---
 *
 * **The one concession, written down because it is a duplicate.** Two checks
 * here need a methodology fact: whether a category plans in ATR phases, and how
 * many sessions a week it prescribes. The source of truth is
 * `Categoria` in `lib/dominio/metodologia/categorias.dart`, and `LAS_CATEGORIAS`
 * below is a mirror of five rows of it.
 *
 * It is a mirror and not a rewrite: no methodology is computed here, and the
 * two facts are copied verbatim. The alternative was leaving both checks to the
 * coach's client, which would let a hand-rolled call store a structure the
 * engine refuses to compose — and the failure would reach *her* when she chose
 * it, not *him* when he signed it.
 *
 * A drift between the mirror and the enum is a real defect, so it is measured:
 * `test/datos/servidor/el_servidor_conoce_las_categorias_test.dart` reads this
 * file and fails if the five rows stop matching the enum. Session length is
 * **not** mirrored — it needs `EstimacionDuracion`, which is real computation —
 * and stays where the methodology lives, asserted by the domain constructor.
 */

import { Firestore, getFirestore } from 'firebase-admin/firestore';
import { CallableRequest, HttpsError, onCall } from 'firebase-functions/v2/https';

const COL_ESTRUCTURAS = 'estructurasDeDemostracion';
const COL_USUARIOS = 'usuarios';

/**
 * Three, or the demo month is not offered.
 *
 * Mirrors `estructurasQueHacenFalta` in
 * `lib/dominio/demostracion/catalogo_de_demostracion.dart`. Principle VI says
 * she chooses among three, so two is not a smaller catalogue: it is no
 * catalogue (FR-003).
 */
export const estructurasPorCategoria = 3;

/** The mirror. See the note at the top of this file before changing it. */
export const LAS_CATEGORIAS: Record<
  string,
  { usaAtr: boolean; sesionesPorSemana: number }
> = {
  iniciacion: { usaAtr: false, sesionesPorSemana: 2 },
  tecnificacion: { usaAtr: false, sesionesPorSemana: 2 },
  precompetitivo: { usaAtr: true, sesionesPorSemana: 3 },
  competitivo: { usaAtr: true, sesionesPorSemana: 5 },
  altoRendimiento: { usaAtr: true, sesionesPorSemana: 10 },
};

/** `FaseAtr` in `lib/dominio/metodologia/fases_atr.dart`. */
const LAS_FASES = ['acumulacion', 'transformacion', 'realizacion'];

/** `Estilo` in `lib/dominio/metodologia/estilos.dart`. */
const LOS_ESTILOS = [
  'libre',
  'espalda',
  'pecho',
  'mariposa',
  'combinado',
  'general',
];

/**
 * What this answers when he confirms.
 *
 * **Not called `EstructuraConfirmada`**, deliberately: that name is taken in the
 * domain by the coach's confirmed macrocycle structure, and data-model.md says
 * the two must not be conflated. A demo structure is not one of those.
 */
export interface ConfirmacionGuardada {
  id: string;
  version: number;
  /** The id of the version this one replaced, or null for a first version. */
  reemplaza: string | null;
}

export interface PeticionDeConfirmacion {
  entrenadorId: string;
  categoria?: unknown;
  componenteAcentuado?: unknown;
  faseAtr?: unknown;
  titulo?: unknown;
  paraQueSirve?: unknown;
  estiloObjetivo?: unknown;
  pruebaObjetivo?: unknown;
  diasPorSemana?: unknown;
  duracionSesionMinutos?: unknown;
  versionMetodologia?: unknown;
  /** When editing: the id of the `vigente` version being replaced. */
  reemplazaA?: unknown;
}

/**
 * Only the coach, and only because he is the one whose name goes on it.
 *
 * Exported so the tests can exercise S1 directly: the gate is the whole of that
 * guarantee, and a guarantee only the `onCall` wrapper enforces is a guarantee
 * nothing measures.
 */
export function soloElEntrenador(auth: CallableRequest['auth']): string {
  if (!auth) {
    throw new HttpsError('unauthenticated', 'Hay que entrar primero.');
  }
  if (auth.token?.['rol'] !== 'entrenador') {
    throw new HttpsError(
      'permission-denied',
      'Solo el entrenador confirma lo que se ofrece con su nombre.'
    );
  }
  return auth.uid;
}

function texto(valor: unknown, que: string, maximo = 160): string {
  const limpio = String(valor ?? '').trim();
  if (!limpio) {
    throw new HttpsError('invalid-argument', `Falta ${que}.`);
  }
  if (limpio.length > maximo) {
    throw new HttpsError('invalid-argument', `${que} es demasiado largo.`);
  }
  return limpio;
}

function entero(valor: unknown, que: string): number {
  const numero = Number(valor);
  if (!Number.isInteger(numero) || numero <= 0) {
    throw new HttpsError('invalid-argument', `${que} tiene que ser un entero positivo.`);
  }
  return numero;
}

/** Null and the empty string mean the same thing here: no phase. */
function faseOpcional(valor: unknown): string | null {
  if (valor === null || valor === undefined || valor === '') return null;
  const limpio = String(valor).trim();
  if (!limpio) return null;
  if (!LAS_FASES.includes(limpio)) {
    throw new HttpsError('invalid-argument', 'Esa fase ATR no existe.');
  }
  return limpio;
}

/**
 * Confirms a structure, or confirms an edit of one.
 *
 * Exported apart from the `onCall` wrapper so the emulator tests can drive it
 * with a `Firestore` of their own, the same way features 006, 007, 008 and 012
 * do.
 */
export async function confirmarEstructuraDe(
  db: Firestore,
  datos: PeticionDeConfirmacion
): Promise<ConfirmacionGuardada> {
  const entrenadorId = texto(datos.entrenadorId, 'quien confirma', 128);

  const categoria = texto(datos.categoria, 'la categoria', 40);
  const loQueLaCategoriaDice = LAS_CATEGORIAS[categoria];
  if (!loQueLaCategoriaDice) {
    throw new HttpsError('invalid-argument', 'Esa categoria no existe.');
  }

  const componenteAcentuado = texto(
    datos.componenteAcentuado,
    'el componente acentuado',
    80
  );
  const titulo = texto(datos.titulo, 'el titulo', 80);
  const paraQueSirve = texto(datos.paraQueSirve, 'para que sirve', 400);
  const pruebaObjetivo = texto(datos.pruebaObjetivo, 'la prueba objetivo', 60);

  const estiloObjetivo = texto(datos.estiloObjetivo, 'el estilo objetivo', 40);
  if (!LOS_ESTILOS.includes(estiloObjetivo)) {
    throw new HttpsError('invalid-argument', 'Ese estilo no existe.');
  }

  // **S5, in both directions.** The spec said a phase was optional in the
  // categories that use ATR; reading `ValidacionPeticion` says otherwise — it
  // refuses a request with no phase there. A structure without one would be
  // ungenerable, and she would meet the failure when she chose it.
  const faseAtr = faseOpcional(datos.faseAtr);
  if (loQueLaCategoriaDice.usaAtr && faseAtr === null) {
    throw new HttpsError(
      'failed-precondition',
      'Esta categoria planifica por fases ATR: hace falta decir en cual.'
    );
  }
  if (!loQueLaCategoriaDice.usaAtr && faseAtr !== null) {
    throw new HttpsError(
      'failed-precondition',
      'Esta categoria no usa el modelo ATR: una fase aqui no se puede componer.'
    );
  }

  // FR-016. The frequency is the category's, not the request's.
  const diasPorSemana = entero(datos.diasPorSemana, 'los dias por semana');
  if (diasPorSemana !== loQueLaCategoriaDice.sesionesPorSemana) {
    throw new HttpsError(
      'failed-precondition',
      `Esta categoria entrena ${loQueLaCategoriaDice.sesionesPorSemana} veces por semana.`
    );
  }

  const duracionSesionMinutos = entero(
    datos.duracionSesionMinutos,
    'la duracion de la sesion'
  );
  const versionMetodologia = texto(
    datos.versionMetodologia,
    'la version de la metodologia',
    40
  );

  const reemplazaA =
    datos.reemplazaA === null ||
    datos.reemplazaA === undefined ||
    datos.reemplazaA === ''
      ? null
      : texto(datos.reemplazaA, 'que version se reemplaza', 128);

  // **S2 — the signature is the server's to write.**
  //
  // His name comes from `usuarios/{uid}`, which only the server writes, and the
  // moment comes from this clock. Whatever the request said about either is
  // ignored rather than distrusted: those are not inputs.
  const suFicha = await db.collection(COL_USUARIOS).doc(entrenadorId).get();
  const confirmadaPor = String(suFicha.data()?.['nombre'] ?? '').trim();
  if (!confirmadaPor) {
    throw new HttpsError(
      'failed-precondition',
      'Esta cuenta no tiene nombre con el que firmar.'
    );
  }
  const confirmadaEn = new Date().toISOString();

  const nueva = db.collection(COL_ESTRUCTURAS).doc();

  // **S6 — the edit is one act.** The new version is born and the old one is
  // retired together or not at all. Half an edit is a catalogue with two
  // `vigente` versions saying different things, or with none.
  return db.runTransaction(async (t) => {
    const vigentes = await t.get(
      db
        .collection(COL_ESTRUCTURAS)
        .where('categoria', '==', categoria)
        .where('vigente', '==', true)
    );

    const anterior = reemplazaA
      ? (vigentes.docs.find((d) => d.id === reemplazaA) ?? null)
      : null;
    if (reemplazaA && !anterior) {
      // Either it never existed or it was already retired. Retiring the same
      // version twice would leave the catalogue saying two things.
      throw new HttpsError(
        'failed-precondition',
        'La version que se quiere reemplazar no esta vigente en esta categoria.'
      );
    }

    // The ones the new structure has to coexist with: everything vigente except
    // the one it replaces.
    const otras = vigentes.docs.filter((d) => d.id !== reemplazaA);

    // **S3 — a fourth is refused**, and nothing is retired to make room. A
    // function that made room would change what he signed without being asked,
    // and a month already generated points at that version by id.
    if (otras.length >= estructurasPorCategoria) {
      throw new HttpsError(
        'failed-precondition',
        `Esta categoria ya tiene sus ${estructurasPorCategoria} estructuras. Para cambiar una, se edita.`
      );
    }

    // **S4 — no two accents the same.** What distinguishes the three is the
    // accented component (FR-008). Two the same would be two options she cannot
    // tell apart, and choosing between them would not be choosing.
    const acento = componenteAcentuado.toLowerCase();
    if (
      otras.some(
        (d) =>
          String(d.data()['componenteAcentuado'] ?? '')
            .trim()
            .toLowerCase() === acento
      )
    ) {
      throw new HttpsError(
        'failed-precondition',
        'Ya hay una estructura vigente de esta categoria acentuando lo mismo.'
      );
    }

    let version = 1;
    if (anterior) {
      if (anterior.data()['categoria'] !== categoria) {
        throw new HttpsError(
          'failed-precondition',
          'Una edicion no cambia de categoria.'
        );
      }
      version = Number(anterior.data()['version'] ?? 1) + 1;
      // Only `vigente`. It is not deleted and nothing else of it is touched:
      // a month already generated reads this document (FR-006).
      t.update(anterior.ref, { vigente: false });
    }

    t.set(nueva, {
      categoria,
      componenteAcentuado,
      faseAtr,
      titulo,
      paraQueSirve,
      estiloObjetivo,
      pruebaObjetivo,
      diasPorSemana,
      duracionSesionMinutos,
      confirmadaPor,
      confirmadaEn,
      version,
      vigente: true,
      versionAnterior: reemplazaA,
      versionMetodologia,
    });

    return { id: nueva.id, version, reemplaza: reemplazaA };
  });
}

/**
 * He confirms a structure, or an edit of one.
 *
 * **Who he is comes from the token.** A caller who could name the confirmer
 * would be able to put somebody else's name on the catalogue, which is the one
 * thing this operation exists to prevent.
 */
export const confirmarEstructura = onCall(async (peticion) => {
  const entrenadorId = soloElEntrenador(peticion.auth);
  const datos = (peticion.data ?? {}) as Record<string, unknown>;

  return confirmarEstructuraDe(getFirestore(), {
    entrenadorId,
    categoria: datos['categoria'],
    componenteAcentuado: datos['componenteAcentuado'],
    faseAtr: datos['faseAtr'],
    titulo: datos['titulo'],
    paraQueSirve: datos['paraQueSirve'],
    estiloObjetivo: datos['estiloObjetivo'],
    pruebaObjetivo: datos['pruebaObjetivo'],
    diasPorSemana: datos['diasPorSemana'],
    duracionSesionMinutos: datos['duracionSesionMinutos'],
    versionMetodologia: datos['versionMetodologia'],
    reemplazaA: datos['reemplazaA'],
  });
});
