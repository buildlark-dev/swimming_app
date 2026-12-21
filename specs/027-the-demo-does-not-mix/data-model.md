# Phase 1 — Data model: The demo does not mix with the real thing

**No new entity, no new field, no new collection.** Everything this feature needs
is already stored. What changes is what one query keeps of what it already reads.

## What already exists and is only read

### `MesDeDemostracion` (feature 013) — unchanged

Lives in `mesesDeDemostracion`, one document per swimmer, with its own `sesiones`
subcollection. **Never in `planes/`** — FR-011 states this so nobody later
"normalises" it there.

Its plan carries **the swimmer's own identifier**, deliberately: «no hay
documento en `planes/` que le corresponda, el del mes es el suyo, así que el del
plan también». This feature depends on that and does not change it.

### `RegistroDeSesion` — unchanged

Already carries `nadadorId`, `planId`, `sesionId` and `registradoEn`. Written
through a single code path that stamps `planId` with whatever plan is current, so
a demo answer carries the swimmer's id as its plan id.

**This is the field FR-001 and FR-004 both read.** Nothing is added to it.

### `Nadador.miembroDesde` (feature 012) — read, never written

Server-written. Read only to state that the line between before and after exists;
**not** used as the demo signal — see D4 of `research.md`, where measuring showed
a demo record can postdate it.

### `QueToca` (feature 013) — unchanged

`ElDelEntrenador` / `ElDeDemostracion` / `ElDeDemostracionVencido` / `Nada`, all
four carrying her month whether it wins or not. **This feature does not widen
it**: the information it needs is already in the case itself — if the answer is
`ElDeDemostracion` or `ElDeDemostracionVencido`, what she is being shown is the
trial month, and that is exactly what her label states.

## What changes: one return shape

### `RepositorioRegistros.nadadoresConRegistros()`

| | Today | After |
|---|---|---|
| Returns | the set of swimmers who answered **anything** | which plans each swimmer has answered |
| Reads | `nadadorId` out of each fetched document | `nadadorId` **and** `planId` out of the same document |
| Queries | one per batch of 30 swimmers | **identical** |
| Documents fetched | all of her records | **identical** |

**The cost does not move.** The documents are already fetched and already parsed;
`planId` sits in them. This is the whole reason D1 puts the fix here instead of
in the domain, which cannot filter on information the query discarded.

**Invariant**: a swimmer with records appears with at least one plan id. A
swimmer with none does not appear. Empty is absent, never a swimmer mapped to an
empty set — the same «absent, not zero» rule feature 026 held for its collapsed
line.

### `ResumenDelEntrenador.de(...)`

`enUso` stops asking *«did any of this plan's swimmers answer anything?»* and
starts asking *«did any of this plan's swimmers answer **this plan**?»*.

**Derived, never stored.** The project's rule since the 009 defect: a count that
is kept can disagree with what it counts. `enUso` is computed from what it is
given, every time.

## Invariants this feature must hold

- **I1 — Nothing of hers is lost.** Her demo sessions and answers are the same
  before and after, counted rather than eyeballed (SC-002).
- **I2 — One decision about what she trains.** `quePlanToca` stays the only
  answer; this feature adds no second one (FR-005). **Structural: proven by
  reading the source, not by running it.**
- **I3 — The demo plan is not in `planes/`** (FR-011). **Structural, same.**
- **I4 — A plan counts as in use only on answers to itself** (FR-001).
- **I5 — Nothing of the demo is presented unlabelled** (FR-003), including while
  the month is running, which is the case that has no label today.
- **I6 — A molestia from the trial month still reaches him** (FR-004), labelled
  for what it is. Subject to the gate confirming D5 first.
- **I7 — The counting query's cost does not grow.** Two reads for the seeded
  group, two at thirty swimmers, three at sixty. A per-swimmer query is a
  regression of D10 and is rejected by name.
