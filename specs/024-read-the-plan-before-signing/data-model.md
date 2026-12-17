# Phase 1 — the data model

**This feature adds no entity, no field and no collection.** The hierarchy it
renders already exists and is recorded here as it is, so the implement reads it
rather than re-deriving it.

## The hierarchy as stored

```text
Macrociclo                       macrociclos/{id}
├── estructura: EstructuraConfirmada
│   └── bloques: List<BloqueConfirmado>      ← the PHASE level
│       ├── fase: FaseAtr?                     (null in categories without ATR)
│       ├── desde / hasta: DateTime
│       └── porQue: String
├── mesociclos: List<String>                 ← identifiers, NOT nested documents
├── fechaDeCompetencia: DateTime
├── estado: EstadoPlan
└── ultimoReajuste: ReajusteAnunciado?

Plan                             planes/{id}                ← the MESOCYCLE level
├── macrocicloId: String?          (null when the plan goes on its own)
├── ordenEnElMacrociclo: int?
├── microciclos: List<Microciclo>            ← the MICROCYCLE level
├── sesiones: List<Sesion>                   ← the SESSION level
├── faseAtr: FaseAtr?
├── estado: EstadoPlan
└── sesionesDe(microcicloId) → List<Sesion>  ← the existing single mapping
```

**The one fact that shapes the whole design**: `mesociclos` holds identifiers.
A macrocycle's sessions cost one document read per mesocycle, and the microcycles
and sessions then come free from the `Plan` already in memory. Nothing is read
when a microcycle expands, because a microcycle is not a document.

## Levels, and which exist when

| Level | Comes from | Present in a macrocycle | Present in a requested plan |
|---|---|---|---|
| Phase | `Macrociclo.estructura.bloques` | Yes, several | **No** — but `Plan.faseAtr` names one |
| Mesocycle | a `Plan` with `macrocicloId` set | Yes, one per id | **No** — `macrocicloId` is null |
| Microcycle | `Plan.microciclos` | Yes | Yes |
| Session | `Plan.sesiones`, grouped by `sesionesDe` | Yes | Yes |

A requested plan therefore renders as phase → microcycles → sessions. Showing it
an empty mesocycle level would be the screen asserting a level of the methodology
that the plan does not have. See research.md, decision 4.

## Reading states, which FR-008 makes distinct

Not a stored field — a distinction the screens must keep. Today two of these
three collapse into each other, which is the defect FR-008 names.

| State | What it means | What the screen must say |
|---|---|---|
| **Present** | The macrocycle or plan was read and holds sessions | The sessions |
| **Genuinely empty** | Read successfully, holds none | «No tiene sesiones» — a true statement |
| **Not read** | The read failed or the document is missing | That it could not be read |

`hub._verSuMacrociclo` currently turns *not read* into *genuinely empty* for a
mesocycle (`if (plan != null) mesociclos.add(plan)`) and into *nothing happened*
for the macrocycle (`if (macrociclo == null) return;`). Both are the same error
in two shapes: a failure wearing the face of an answer.

## Validation rules this feature must honour, all pre-existing

- **A signed plan is immutable** (FR-025 of feature 001). `firestore.rules`
  enforces it; FR-007 keeps the UI from offering what the server refuses.
- **`Plan.sePuedeBorrar => macrocicloId == null`**. A mesocycle of a macrocycle
  is not deletable from the plan list, because the macrocycle points at it. This
  feature makes mesocycles easier to reach and **must not** add a delete there.
  Test T049 of feature 017 stands guard over that day arriving.
- **`faltasParaElMacrociclo(ficha)`** is the single answer to what a record is
  missing for a macrocycle. User Story 4 reads it and does not restate it.
- **`Plan.sesionesDe(microcicloId)`** is the single mapping from microcycle to
  sessions. Both coach screens use it; neither may filter `sesiones` by hand.

## What User Story 4 writes

The only write in this feature: two fields on an existing `Nadador` record,
typed by the coach.

| Field | Type | Rule |
|---|---|---|
| `estiloObjetivo` | `Estilo?` | Must survive the round trip under both spellings, enum name and display name — 023 measured that it does, `Estilo.combinado` («CI») included |
| `pruebaObjetivo` | `String` | Non-blank; `faltasParaElMacrociclo` treats whitespace as absent |

No other field of the record is touched, and nothing of the generator's request
may reach these two beyond the merge that already exists — a test reserves that
for him.
