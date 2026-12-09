# Phase 1 — Data model: the composite repetition

**Date**: 2026-12-09 · **Feature**: `015-composite-repetition`

## 1. `Tramo` — the new entity

A part of one repetition, swum without stopping before the next. It has no
identity of its own: it exists only inside a `Serie`, is never a line, and is
never counted as a series.

| Field | Type | Rule |
|---|---|---|
| `distancia` | `int` | Metres. MUST be > 0. No multiple-of-pool-length rule: `35N + 15A3` is deliberate (FR-002, Assumptions). |
| `zona` | `Zona?` | The stretch's own band. `null` means it takes the series' zone (FR-005). |
| `ejercicio` | `Ejercicio?` | From the Library, spelled exactly as the Library spells it (FR-004). `null` means full swimming. |
| `esNormal` | `bool` | True when the coach wrote `N`. Decides rendering; the resolved band lives in `zona` (research Decision 4). |
| `textoOriginal` | `String` | What he typed for this stretch, for faithful round-tripping and for the pending-fragment message. |

**Derived**

- `esTecnica` → `ejercicio != null`. A stretch is technical work when it names an
  exercise, exactly as a series is (FR-013).

**Invariants**

- **T1**: `distancia > 0`.
- **T2**: A stretch with `esNormal == true` has `ejercicio == null`. `N` means
  full swimming; naming a drill and calling it normal is a contradiction.
- **T3**: A stretch's `textoOriginal` is never empty when it came from typed
  notation. A generated stretch may have it empty.

## 2. `Serie` — what changes

One field is added. Nothing is removed and nothing changes meaning.

| Field | Type | Rule |
|---|---|---|
| `tramos` | `List<Tramo>` | Default `const []`. Empty **is** the homogeneous series the app has had since feature 001 (FR-003). |

**Invariants**

- **S1**: `tramos` is either empty, or its distances sum exactly to `distancia`.
  A series that violates this MUST be rejected at construction with a message
  naming the discrepancy (FR-002). This is the invariant the whole feature rests
  on: if it can be broken, `metros` lies.
- **S2**: A single stretch covering the whole distance is **not** a composite.
  `4x50 (50N)` collapses to the simple form (spec edge case), so `tramos.length`
  is never 1.
- **S3**: `metros` keeps meaning `repeticiones * distancia`, unchanged. The
  stretches partition that number; they never add to it.
- **S4**: `tramos` is ordered and the order is the order swum (FR-001).

**Derived, and this is the one every counter must use**

- `repartoPorZona` → for each distinct zone present, the metres this series
  contributes to it, and how many of those metres are technical work.
  - With no stretches: one entry — `zona`, `metros`, technical if `esTecnica`.
    Today's behaviour, expressed through the new path.
  - With stretches: one entry per stretch, metres `repeticiones * tramo.distancia`,
    the stretch's zone falling back to the series' zone when it has none.
- `esTecnica` keeps its current meaning for the series as a whole (any stretch or
  the series itself naming an exercise), because the UI uses it as a label. The
  **percentage** is computed from `repartoPorZona`, not from this flag (FR-013).

## 3. What reads it, and what each one must do

Measured, not assumed: twelve files read `serie.zona` today.

| Reader | Change |
|---|---|
| `calculo/agregacion_plan.dart` `metrosPorZona` | MUST read `repartoPorZona` (FR-012). This is the defect that makes `4x50 (25A3 + 25A1)` report 200 m of A3. |
| `agregacion_plan.dart` `metrosSinZona` | MUST count stretches without a zone, not whole series (FR-014). |
| `entidades/plan.dart` / `calculo_sesion.dart` technical percentage | MUST count technical metres per stretch (FR-013). |
| `auditoria/criterios.dart` | Reads the aggregation, so it inherits the fix. C11 MUST see no pending fragment for a well-formed composite (FR-011, FR-015). |
| `notacion/analizador.dart` | Reads a stretch list; reports an unresolvable stretch itself rather than inheriting the silent drop (research Decision 6). |
| `notacion/renderizador.dart` | Writes the stretch list back in his format (FR-009, FR-010). |
| `datos/serializacion.dart` | Additive `tramos` key; absent means empty (FR-028, Decision 5). |
| `generacion/*` | Writes composites in two places only (FR-023). |
| `ui/nadador/sesion_en_lectura.dart` | Shows the stretches in order with each effort in words (FR-018, US2). |
| `ui/componentes/etiqueta_de_zona.dart`, `ui/editor/panel_avisos.dart`, `ui/analisis/*`, `ui/planes/*`, `metodologia/ritmos_competencia.dart` | **No change.** These label or filter by the series' own band, which stays correct. Listed so the decision is deliberate rather than an omission. |

## 4. Notation

**Shape**: `<reps>x<dist> [style] (<stretch> + <stretch> [+ ...])`

A parenthesis group is a stretch list when its content holds at least one
distance — a number that is not a zone abbreviation. `(A1)` has none and remains
a zone (research Decision 1).

A stretch is `<distance>` followed, in any order, by an optional zone, an
optional exercise name, and optionally the letter `N`.

**Real lines this must read, with the Library's own spelling:**

```
6x50 L (25 ROZAR SUPERFICIE + 25N)
4x50 (25A3 + 25A1)
4x50 (35N + 15A3)
```

**Round trip**: rendering then reading MUST return the same series, every
stretch's distance, zone, exercise and `N` intact (FR-009). This is the contract
feature 002 already holds itself to and the reason C11 exists.

## 5. Invariants this feature adds to the eleven criteria

- **I1**: No session stores a series whose stretches do not sum to its distance.
  Unbreakable by S1, and the test is that construction refuses.
- **I2**: The zone distribution of any plan equals a by-hand count of its
  stretches, with zero discrepancy (SC-002).
- **I3**: A plan composed before this feature renders byte-identically and
  audits identically after it (FR-028, SC-006).
- **I4**: No generated session carries more than one stronger warm-up ending,
  and no more than half of a generated session's technical metres are written as
  transfer repetitions (FR-023a, SC-008).

## 6. What this feature does not model

- **Implements on a single stretch.** None of his three lines does it, and
  inventing the notation would be guessing (spec Assumptions).
- **A send-off or a rest on a stretch.** One rest per repetition, FR-016.
- **A repetition count on a stretch.** A stretch is not a series.
