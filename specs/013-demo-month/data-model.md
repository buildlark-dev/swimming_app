# Data Model: The demo month

**Feature**: 013 | **Date**: 2026-12-01 | **Plan**: [plan.md](./plan.md)

Two new collections, one corrected rules function, one extended server function, and **no
change to the shape of any existing document**. `Plan`, `Nadador`, `Macrociclo`,
`asignaciones`, `registros` and `comunidades` are read as they are.

---

## `EstructuraDeDemostracion` — what the coach confirmed

Firestore: `estructurasDeDemostracion/{estructuraId}`.
Dart: `lib/dominio/demostracion/estructura_de_demostracion.dart`.

**Written only by the server** (callable `confirmarEstructura`). **Read by anyone signed
in** — deliberately, see research D3.

| Field | Type | Constraint |
|---|---|---|
| `id` | String | Document id. Assigned by the server |
| `categoria` | `Categoria` | One of the five. Required |
| `componenteAcentuado` | String | Required, non-empty. **The axis that distinguishes the three** (FR-008). No two confirmed structures of the same category may share it (FR-008a) |
| `faseAtr` | `FaseAtr?` | **Null exactly when `categoria.usaAtr` is false, and non-null exactly when it is true.** Not optional: `ValidacionPeticion` refuses a phase where ATR is unused *and* a missing phase where it is used (FR-008b, corrected 2026-12-06) |
| `titulo` | String | Required, non-empty. What she reads in the chooser |
| `estiloObjetivo` | `Estilo` | Required. **Comes from the structure, never from her profile** (FR-009b) |
| `pruebaObjetivo` | String | Required, non-empty. See `estiloObjetivo`: a stranger has neither, and the engine refuses an empty target event |
| `paraQueSirve` | String | Required, non-empty. Written for the swimmer, saying what it is for and how it differs from the other two (FR-007) |
| `diasPorSemana` | int | Required. MUST equal the frequency the methodology publishes for `categoria` (FR-016) |
| `duracionSesionMinutos` | int | Required, positive, **and large enough for the category's minimum per-session volume** — `ValidacionPeticion._duracion` would otherwise refuse every session |
| `confirmadaPor` | String | The coach's **name**, not an identifier (FR-009a, principle V) |
| `confirmadaEn` | DateTime | Server timestamp. The moment of his signature |
| `version` | int | Starts at 1. A new version is a **new document** (see below) |
| `vigente` | bool | Whether this version is the one currently offered |
| `versionAnterior` | String? | The id of the version this one replaced. Null for version 1 |
| `versionMetodologia` | String | The methodology version in force when he confirmed |

**What is NOT here, and must never be**: `modeloDeLaPrueba` and `modeloDelNadador`. A
structure confirmed before she existed cannot hold a model of her (FR-013, spec decision 2).
A structure is not an `EstructuraConfirmada`, and the two types must not be conflated.

### Versioning (FR-006)

Editing a confirmed structure **creates a new document** with `version + 1`,
`versionAnterior` pointing at the old id, `vigente: true` on the new one and `vigente: false`
on the old one. The old document is never deleted and never altered, because a demo month
already generated from it points at it by id.

This is the gate the plan says to read twice: if an edit could reach backwards, the coach's
signature would be on a moving object.

### State transitions

```text
(nothing)  --confirmarEstructura-->  version 1, vigente
version N, vigente  --confirmarEstructura(edita)-->  version N, no vigente
                                                  +  version N+1, vigente
```

There is no `borrador` state here. He confirms or he does not; the editing he does before
confirming happens on his screen, not in the collection. *(Alternative considered and
rejected: mirroring `borrador → aprobado` would add a state in which a structure exists but
is offered to nobody, which `vigente: false` already expresses.)*

---

## `CatalogoDeDemostracion` — a read model, not a collection

Dart only: `lib/dominio/demostracion/catalogo_de_demostracion.dart`. Nothing is stored.

The confirmed, `vigente` structures for one category, in **three states that must stay
distinguishable** (FR-005, SC-008) — this is the whole of the entity:

```dart
sealed class CatalogoDeDemostracion {}

/// Exactly three. The only state in which a demo month is offered.
class HayTres extends CatalogoDeDemostracion { ... }   // three structures

/// Fewer than three, including none. FR-003: the demo is not offered.
class NoHaySuficientes extends CatalogoDeDemostracion { ... }  // how many there are

/// It could not be read. **Not an empty catalogue** (FR-005).
class NoSePudoLeer extends CatalogoDeDemostracion { ... }      // the failure
```

More than three `vigente` structures for one category is a **server-side invariant**:
`confirmarEstructura` refuses the fourth. If it is ever violated, the domain reports
`NoHaySuficientes` with the real count rather than silently taking the first three — a
catalogue that is wrong in the other direction is still wrong, and picking three of four
would be the software choosing what he offers.

---

## `MesDeDemostracion` — the month she holds

Firestore: `mesesDeDemostracion/{nadadorId}` — **the document id is her `nadadorId`**, and
that single fact carries FR-033, FR-034 and FR-034a.
Dart: `lib/dominio/demostracion/mes_de_demostracion.dart`.

Created **once** by her device. **Never updated by any client.** Deleted only by
`suprimirMisDatos`.

| Field | Type | Constraint |
|---|---|---|
| `nadadorId` | String | Equals the document id. Required |
| `estructuraId` | String | The exact version she received. Required, and MUST exist |
| `estructuraVersion` | int | Copied at birth, so the lineage is readable without a second get |
| `confirmadaPor` | String | The coach's name, copied at birth (FR-009a) |
| `componenteAcentuado` | String | Copied at birth. What she chose, in her own record |
| `empieza` | DateTime (date) | The day she chose. Required |
| `termina` | DateTime (date) | `empieza + 28 días`. Four weeks (FR-017, assumption) |
| `plan` | `Plan` | The composed mesocycle. `origen: automatico`, `estado: publicado` |
| `longitudPiscina` | int | Hers, copied at birth. The one profile field expected to vary the plan |
| `versionMetodologia` | String | The stamp every plan carries (FR-012) |
| `auditoria` | Map | The audit snapshot every plan carries (FR-012) |

Sessions: `mesesDeDemostracion/{nadadorId}/sesiones/{sesionId}`, written at birth, same shape
as `planes/{planId}/sesiones/{sesionId}` — **including `fecha`**, because that is the field
the date guard reads (research D4).

### Derived, never stored

- `bool haTerminado(DateTime hoy) => hoy.isAfter(termina);`
- `int diasQueQuedan(DateTime hoy)`

**Nothing is written when the month ends.** That is the point of D2: read-only is the absence
of an update rule, not the presence of a flag, so there is no job to run and no state that
can be wrong.

### What is deliberately absent

- **No `comunidadId`.** This feature does not read or write her membership (FR-031, SC-009).
- **No `terminado` boolean.** See above.
- **No counter anywhere.** "One demo month per account" is the document id (FR-034).
- **No `modeloDelNadador`.** FR-013.

---

## `Nadador` *(exists, unchanged)*

No field is added. Her `comunidadId` is not read and not written by this feature. The demo
month is found by her id, in a collection she owns.

Recorded because the spec's Key Entities originally left the door open to adding something
here, and the answer the clarification produced is: nothing.

---

## `Plan` *(exists, unchanged)*

A demo month holds one. `origen` stays `OrigenPlan.automatico` (research D6), `estado` is
`publicado`, and `esInmutable` is therefore true from birth. The lifecycle is not
re-implemented and no second lifecycle is invented (spec assumption).

---

## `registros` *(exists, rule corrected)*

Her records point at `planId == nadadorId` (her demo month's id) and `sesionId`. No field
changes.

**The rule changes.** `elDiaDeLaSesionYaLlego(planId, sesionId)` resolves the session in
`planes/.../sesiones/...` today and **permits the write when it finds nothing**. It must
also resolve `mesesDeDemostracion/.../sesiones/...`, and for that path it must be strict,
because demo sessions are always written. Research D4 has the reasoning and the negative
control.

---

## Invariants worth testing as invariants

| # | Invariant | Where it is enforced | Where it is proven |
|---|---|---|---|
| I1 | A category offers three structures or none | `confirmarEstructura` refuses a fourth; `CatalogoDeDemostracion` reports the count | domain test + server test |
| I2 | No two `vigente` structures of a category share `componenteAcentuado` | `confirmarEstructura` | server test |
| I3 | `faseAtr` is null when `categoria.usaAtr` is false | `confirmarEstructura` and the domain constructor | domain test, both directions |
| I4 | Editing a structure cannot alter a month already generated from it | immutability of the old version document | **the first test to write** (US1 scenario 3) |
| I5 | One demo month per account, ever | the document id is the `nadadorId`; `allow create` on a document that exists fails | rules suite |
| I6 | A demo month is never updated by a client | `allow update: if false` | rules suite, with a passing `assertSucceeds` beside it |
| I7 | A record for a future demo session is refused | the corrected date guard | rules suite — this is the negative control the plan names |
| I8 | Same structure + same pool length + same start date produces the same plan | the engine is deterministic | domain test, composing twice |
| I9 | A demo month respects its category's frequency and volume range | the engine plus `Categoria` | domain test, all five categories |
| I10 | Her membership is identical before and after expiry | this feature writes nothing to `nadadores` | integration test, field by field (SC-009) |
