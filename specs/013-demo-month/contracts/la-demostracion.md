# Contract: the demo month

**Feature**: 013 | **Date**: 2026-12-01

Three interfaces cross a boundary in this feature, so three things are promised here: a
**domain interface** the app programs against, a **server operation** the client calls, and a
set of **access rules** that are the only enforcement that counts. Everything else is
internal and belongs in the code.

Guarantees are numbered `D#` so tests and tasks can cite them.

---

## 1. Domain interface — `RepositorioDemostracion`

Declared in `lib/dominio/repositorios/repositorios.dart`, beside the others. Pure Dart, no
Firebase import, so every guarantee below is provable with a double and no server.

```dart
abstract class RepositorioDemostracion {
  /// El catálogo vigente de una categoría. Tres estados, no dos.
  ///
  /// **NUNCA devuelve una lista vacía para decir «no se pudo leer»** (FR-005).
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria);

  /// El mes de esta nadadora, si lo tiene. `null` significa que no lo tiene.
  ///
  /// Un fallo de lectura **lanza**; no devuelve `null` (D4).
  Future<MesDeDemostracion?> elMioDe(String nadadorId);

  /// Guarda el mes recién armado. Es la única escritura, y ocurre una vez.
  ///
  /// Si ya existe uno, **lanza `YaTieneSuMes`** y no escribe nada (D5).
  Future<void> guardarElMes(MesDeDemostracion mes);
}
```

And two pure functions that are not repository methods because they touch nothing:

```dart
/// Compone el mes. Determinista: misma entrada, mismo plan (D7).
MesDeDemostracion armarElMes({
  required EstructuraDeDemostracion estructura,
  required Nadador nadadora,
  required DateTime empieza,
  required Biblioteca biblioteca,
  required String versionMetodologia,
});

/// Qué plan manda hoy. El del entrenador gana (D8).
QueToca queTocaHoy({
  Plan? delEntrenador,
  MesDeDemostracion? demo,
  required DateTime hoy,
});
```

### Guarantees

- **D1 — Three or none.** `catalogoDe` returns `HayTres` only with exactly three `vigente`
  structures. With one or two it returns `NoHaySuficientes` carrying the real count. It never
  returns a partial chooser (FR-003, FR-004).
- **D2 — Unreadable is its own answer.** A read failure returns `NoSePudoLeer`, which is a
  distinct type from `NoHaySuficientes`. The app cannot accidentally render one as the other,
  because the compiler will not let it (FR-005, SC-008).
- **D3 — Nothing is offered that he did not confirm.** `catalogoDe` returns only documents
  with `confirmadaEn` set and `vigente: true`. There is no code path that composes a month
  from anything else (FR-002, principle IV).
- **D4 — `null` means "she has none", never "we could not tell".** `elMioDe` throws on
  failure. The fourth instalment of this project's recurring defect would be a swimmer being
  offered a second demo month because her first one failed to load.
- **D5 — One, ever, and the refusal is loud.** `guardarElMes` throws `YaTieneSuMes` if one
  exists, and the thrown error carries enough to say why to her (FR-033). The rules enforce
  the same thing independently (R4); the domain's job is to explain it, not to be the guard.
- **D6 — Her pool length is the only profile field that varies the plan.** Two swimmers of
  the same category who choose the same structure on the same day, with the same pool length,
  get identical plans. Any other difference is a defect (FR-015, SC-004).
- **D7 — `armarElMes` is pure and total.** No clock, no random, no map ordering, no network.
  It takes `empieza` as an argument precisely so the test can hold the day still. It composes
  four microcycles, at the frequency and within the volume range the category publishes
  (FR-016, FR-017, SC-010).
- **D8 — The coach's plan wins, and the answer never varies by caller.** `queTocaHoy` returns
  `ElDelEntrenador` whenever a published plan of his covers today, `ElDeDemostracion` when
  only the demo does, `ElDeDemostracionVencido` when the demo covers today but `hoy` is past
  `termina`, and `Nada` otherwise. Every screen calls it; no screen decides for itself
  (FR-036).
- **D9 — Nothing here claims a model of the swimmer.** `MesDeDemostracion` has no field for
  one and `armarElMes` takes no argument that could become one (FR-013, SC-006).

---

## 2. Server operation — `confirmarEstructura`

One new callable. The server's surface goes from seven operations to eight, and research D9
is the discussion that `index.ts` asks for before a new one is written.

```ts
// firebase/functions/src/demostracion.ts
export const confirmarEstructura = onCall(async (peticion) => { ... });
```

**Request**: the category, the accented component, the optional ATR phase, the title, the
text for the swimmer, the sessions-per-week, the session length, the methodology version,
and — when editing — the id of the version being replaced.

**Response**: the new structure's id and version.

### Guarantees

- **S1 — Only the coach.** It refuses anyone whose role claim is not `entrenador`.
- **S2 — The signature is the server's to write.** `confirmadaEn` is the server's timestamp
  and `confirmadaPor` is read from his profile, not from the request. A client-supplied
  confirmation moment or confirmer name is ignored, not trusted (research D3).
- **S3 — A fourth is refused.** With three `vigente` structures already in a category, it
  refuses rather than creating a fourth or silently retiring one (invariant I1).
- **S4 — No two accents the same.** It refuses a structure whose `componenteAcentuado`
  matches a `vigente` one in the same category (FR-008a, invariant I2).
- **S5 — The phase goes exactly where the engine admits one.** It refuses a non-null
  `faseAtr` when the category has `usaAtr: false`, **and a null one when it is true**
  (FR-008b, invariant I3). *Corrected 2026-12-06 while implementing: the second direction was
  missing here, and `ValidacionPeticion` refuses a request with no phase in those categories,
  so a structure without one would be ungenerable.* Both checks need a methodology fact the
  server did not have; see the Phase 3 checkpoint in [tasks.md](../tasks.md) for the mirror
  this cost and the lock that measures it.
- **S6 — Editing never touches the old version.** Confirming an edit writes the new document
  and flips `vigente` on the old one **in one transaction**. Half an edit — a new version
  live while the old one is still live, or neither live — must be impossible. This is the same
  reason `aceptarIngreso` exists as one server act in feature 012 (FR-006, invariant I4).
- **S7 — It generates nothing.** No methodology, no composition, no audit. It stores what he
  confirmed. `index.ts` says what never enters there, and this does not change it.

### And one existing function grows

`suprimirMisDatos` in `datos_personales.ts` deletes `mesesDeDemostracion/{nadadorId}` and its
`sesiones` subcollection along with everything else of hers.

- **S8 — Erasure leaves no residue of this feature.** After it runs, nothing anywhere counts
  a demo month against her, which is what FR-034a means by "deleting an account MUST remain a
  deletion".

---

## 3. Access rules — the only enforcement that counts

In `firebase/firestore.rules`. Everything above is a convenience; these are the guarantees.

### `estructurasDeDemostracion/{estructuraId}`

- **R1 — Anyone signed in may read.** Deliberate: the swimmer being served belongs to no
  community, so no membership predicate can admit her (FR-009, research D3).
- **R2 — No client may write.** Not the swimmer, **not the coach**. Create, update and delete
  are all `false`; the only writer is `confirmarEstructura` through the Admin SDK.

### `mesesDeDemostracion/{nadadorId}`

- **R3 — She reads hers; her coach reads it if she is his.** `soyEseNadador(nadadorId)` or
  `esDeMiComunidad(nadadorId)`, composed with the consent gate exactly as `registros` is. A
  coach who is not hers reads nothing — feature 012's boundary is not reopened here.
- **R4 — She creates it once, and only for herself.** `allow create: if
  soyEseNadador(nadadorId)` on a document whose id is her `nadadorId`. A create against an
  existing document fails in Firestore by definition, so "one, ever" needs no counter
  (FR-033, FR-034).
- **R5 — No client ever updates it.** `allow update: if false`. This is how FR-029 is kept:
  read-only at the end of the month is the absence of a write path from the beginning, not a
  flag someone has to remember to set.
- **R6 — No client deletes it.** `allow delete: if false`. Erasure goes through the server, so
  that it can leave a record of having been exercised — the same rule `registros` already
  follows.

### `mesesDeDemostracion/{nadadorId}/sesiones/{sesionId}`

- **R7 — Created with the month, never after.** Create requires the parent document to be
  hers; update and delete are `false`. Each session carries `fecha`, because R8 reads it.

### `registros` — the corrected guard

- **R8 — The date guard works for a demo month.** `elDiaDeLaSesionYaLlego` resolves the
  session under `mesesDeDemostracion/{planId}/sesiones/{sesionId}` as well as under
  `planes/...`, and **for the demo path it is strict**: a missing session document is a
  refusal, not a pass. The existing leniency stays only on the `planes` path, where the known
  gap of feature 009 lives, and it stays with its comment.
- **R9 — The suite that proves R8 has a passing success in it.** An `assertFails` for a
  record dated tomorrow proves nothing on its own: a rules suite with no rules loaded passes
  every refusal. The same file asserts that a record for **today's** demo session succeeds
  (principle III, and feature 012's measured lesson about `assertSucceeds`).

### Unchanged, and checked

- **R10 — `planes` is not touched.** No rule of that collection is relaxed, widened or
  reworded by this feature. Its create rule still reads `esEntrenador() && estado ==
  'borrador'`, which is principle IV's enforcement, and this feature leaves it alone
  (research D2).
- **R11 — `nadadores` is not touched.** No field of hers is written, so her membership is
  identical before and after her demo month, field by field (FR-031, SC-009).
