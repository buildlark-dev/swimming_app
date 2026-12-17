# Phase 1 — Data model: Análisis leads with today

**Feature**: 026 | **Date**: 2026-12-17

**Nothing is stored by this feature.** No entity gains a persisted field, no
document shape changes, and `firestore.rules` is untouched. What follows is the
shape of what is *computed when read*.

## What already exists and is reused unchanged

| Thing | Where | Used here for |
|-------|-------|---------------|
| `Sesion` | `lib/dominio/entidades/sesion.dart` | its `fecha`, which may be null. Read only. |
| `Plan` | `lib/dominio/entidades/plan.dart` | its `sesiones`. Read only. |
| `RespuestaASesion` | `lib/dominio/analisis/respuesta_a_sesion.dart` | one per scheduled session, answered or not. Read only. |
| `LecturaDelNadador.respuestas` | `lib/dominio/analisis/lectura_del_nadador.dart` | the single list every group below is derived from. |
| `ProgresoEnElMacrociclo.todasLasSesiones` | `lib/dominio/macrociclo/progreso_en_el_macrociclo.dart` | the macrocycle's sessions, already flattened. The reading already holds a `progreso`. |
| `QueTocaHoy` and its three cases | `lib/dominio/calculo/sesion_del_dia.dart` | the decision about which session is now, and the difference between «hoy» and «la próxima». |

## The one change to an existing rule: a second door, not a second rule

`queTocaHoy` answers over a `Plan`, but **only ever reads `plan.sesiones`**
(measured — research.md, Measurement B). It is widened to answer over the set of
sessions it was already working on:

```text
queTocaDeEstas(List<Sesion> sesiones, DateTime hoy) -> QueTocaHoy
queTocaHoy(Plan plan, DateTime hoy) -> QueTocaHoy        // delegates
```

**Rules this carries forward unchanged**, because they are the rule and not
decoration:

- Compared **by whole date, not by instant**. Two sessions on the same day are on
  the same day whether one says 06:00 and the other 18:00.
- **Undated sessions do not enter.** They cannot be said to fall today or
  tomorrow, and assuming would be inventing (rule R3, principle IV).
- The three answers stay the three answers: `SesionDeHoy`, `SinSesionHoy` with
  the next one and when, and `SinSesionesPorDelante`.

**Validation**: the existing call site in `lib/ui/nadador/estado_nadador.dart`
and the existing tests of this rule must keep passing **without being edited**.
If widening requires editing them, behaviour changed and that is a defect, not a
step.

## What `LecturaDelNadador` gains: four derived groups

Each is a **getter over `respuestas`**, never a stored field. The file already
states this pattern and its reason about `conMolestia` and `esperandoQueLasMire`:
«Es un getter y no un campo a propósito: así no puede discrepar de `respuestas`.»

| Getter | What it holds | Order | Rule |
|--------|---------------|-------|------|
| `laQueEncabeza` | the single session presented first, or none | — | today's if there is one; else the nearest upcoming; else the most recent whose date has passed. Decided by `queTocaDeEstas`, never by a comparison written here (FR-001, FR-003). |
| `lasQueYaPasaron` | sessions whose date is before today | most recent first | **answered or not** (FR-002). A skipped session is in the past, and its silence is part of what the coach reads. |
| `lasQueVienen` | upcoming sessions **other than** `laQueEncabeza` | nearest first | the group the collapsed line holds. Excludes the leading session, so the count never double-counts it (FR-009). |
| `lasSinFecha` | sessions with no date | input order, stable | present, unmarked, **and outside `lasQueVienen`** (FR-006). An undated session is not known to be ahead, and placing it in a group labelled as upcoming would be the app stating that it is. |

### Invariants these four must satisfy

- **I1 — Nothing is lost.** The four groups together, plus the leading session,
  hold exactly the sessions in `respuestas`: same set, no duplicates, no
  omissions. This is FR-004 and SC-003, and it is checked by comparing sets, not
  by counting.
- **I2 — The leading session appears once.** It is not also inside
  `lasQueVienen` or `lasQueYaPasaron`.
- **I3 — The count is the group.** The number the collapsed line states is
  `lasQueVienen.length`, read from the same getter the line opens to. **There is
  no count to store and therefore none to get wrong** (FR-009, SC-005).
- **I4 — Empty is empty.** When `lasQueVienen` is empty there is no collapsed
  line at all: not an empty one, not one that says zero (FR-010).
- **I5 — The groups do not decide the screen's message.** Whether the swimmer has
  no plan or her plan could not be read is answered where it is answered today;
  grouping an existing reading cannot produce either sentence (FR-007). A failed
  read still raises, so there is no reading to group.

## What the reading must NOT gain

- **No stored count.** See I3. A written figure is how feature 025's defect
  survived two features.
- **No second «which session is now» decision.** The groups ask the shared rule;
  they do not re-derive it (FR-003, SC-004).
- **No recalculated adherence.** `ProgresoEnElMacrociclo` computes it and the
  reading reads it. Lock:
  `test/dominio/analisis/la_adherencia_no_se_recalcula_test.dart`.
- **No member that looks at external and internal load together** (principle
  VIII, decision D8).
- **No change to `sinSesion` or `conMolestia`.** Orphan answers and pain reports
  keep their own sections above this list, and the collapsed group holds only
  sessions still ahead (FR-011).

## State transitions

None. A session does not change state in this feature; which group it falls into
is a function of `hoy` and its own date, recomputed on every read. **That is the
point**: a stored grouping would be stale by tomorrow morning, which is the same
reason `LecturaDelNadador` is built when looked at rather than saved.
