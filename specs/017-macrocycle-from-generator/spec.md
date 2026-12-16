# Feature Specification: The macrocycle from the generator

**Feature Branch**: `017-macrocycle-from-generator`

**Created**: 2026-12-14

**Status**: Draft

**Input**: User description: "El macrociclo desde el generador. Hoy el generador solo deja pedir una semana […] Esta feature abre esa misma capacidad desde el generador, que es donde él ya está cuando piensa en planificar. NO se construye un segundo motor […] Lo segundo que trae es que la duración de las fases siga a la fecha de competencia […] El límite importante: la confirmación de la estructura sigue siendo UN acto suyo […] Es la feature 017 del roadmap."

## What this feature is, in one line

The coach can ask for a whole macrocycle from the screen he is already on when he
thinks about planning, instead of only the week that screen offers today.

**It adds a door, not an engine.** Feature 009 already derives a macrocycle from a
confirmed structure. This feature does not derive anything itself and does not
produce sessions by any other route. A second path that produced sessions
differently would be a second methodology, which principle I forbids in substance.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Asking for a macrocycle from where he already is (Priority: P1)

The coach opens the generator to plan. Today the only thing he can ask for is a
handful of days — between one and seven — and what comes back is a loose
microcycle. To get a macrocycle he has to leave, go to `Ver Plan`, find the
swimmer in `Nadadores`, and start one from there. He is asked for the same facts
twice, in two different places, in two different orders.

This story lets him say, in the generator, that what he wants is the whole
macrocycle. What he has already filled in there — category, target style, target
event, pool length, session length, diagnosis, injuries — travels with him, and
what he still has to decide (the competition date and the shape of the phases) is
asked in **the structure screen that already exists**, not a copy of it.

**Why this priority**: it is the feature. Everything else here refines what
happens once he is on that path.

**Independent Test**: from the generator, ask for a macrocycle, confirm the
structure, and check that a macrocycle exists with its mesocycles, microcycles and
sessions — and that nothing was asked twice.

**Acceptance Scenarios**:

1. **Given** the coach is on the generator with category, target event and pool
   length already filled in, **When** he asks for a macrocycle instead of a week,
   **Then** he reaches the structure confirmation carrying every one of those
   values, with none of them asked again.
2. **Given** he is on that structure confirmation, **When** he confirms it once,
   **Then** the whole macrocycle is derived — mesocycles, microcycles and sessions
   — with no further confirmation asked between levels.
3. **Given** he asked for a macrocycle and reached the structure screen, **When**
   he goes back without confirming, **Then** nothing has been derived and nothing
   has been saved.
4. **Given** he asks for a week instead, **When** the generator runs, **Then** it
   behaves exactly as it does today and no macrocycle is created.

---

### User Story 2 - The phases follow the competition date (Priority: P2)

The skeleton is already counted backwards from the competition using the block
durations section 12 cites, and the screen already offers six ready-made spans —
8, 12, 14, 16, 20 or 24 weeks — or picking the exact day. What is not settled is
what happens at the two edges: when the day he picks falls between those spans,
and when there is less time between today and the competition than the phases
need.

Both edges are methodology, and the answers are his. What this story fixes is that
the app must **say which case it is in and what it did about it**, rather than
silently producing a skeleton that does not match the date.

**Why this priority**: it is the second thing he asked for, and it only matters
once the door in US1 exists. It is also where a wrong answer is invisible — a
skeleton that quietly does not reach the competition still looks like a plan.

**Independent Test**: pick a competition date that falls between two offered
spans, and one that is sooner than the phases need, and check what is proposed and
what is said about it in each case.

**Acceptance Scenarios**:

1. **Given** a competition date that falls between two of the offered spans,
   **When** the skeleton is proposed, **Then** the proposal covers the real span
   exactly and the screen states how the leftover weeks were placed.
2. **Given** a competition date sooner than the proposed phases need, **When** the
   skeleton is proposed, **Then** the app says so in plain words before he
   confirms anything, and does not present a skeleton that silently stops short of
   the competition.
3. **Given** any proposed skeleton, **When** the coach edits a block's phase or
   its number of weeks, **Then** his edit stands and is not overwritten by a new
   proposal.

---

### User Story 3 - Told what it will cost before, not after (Priority: P3)

Asking for a macrocycle creates many drafts at once. Feature 018's walk measured
that **a mesocycle inside a macrocycle carries no delete control** — the screen
does not offer one — while a loose generated plan does. So a macrocycle asked for
by mistake, or with the wrong category, leaves drafts he cannot remove one by one.

This story says that is told to him **before** he confirms, not discovered after.

**Why this priority**: it does not block the feature, and the honest alternative —
building deletion for mesocycles — is its own feature. Saying so costs a sentence
and stops the worst version of this: a coach who tries it once to see what happens
and is stuck with the result.

**Independent Test**: ask for a macrocycle and read what the confirmation says
before confirming.

**Acceptance Scenarios**:

1. **Given** he is about to confirm a structure asked for from the generator,
   **When** the confirmation is shown, **Then** it states how many sessions will
   be created and that the mesocycles cannot be deleted one by one afterwards.
2. **Given** he reads that and backs out, **When** he returns to the generator,
   **Then** nothing has been created.

---

### Edge Cases

- **The competition date is in the past, or is today.** No skeleton can be counted
  back from it.
- **The competition date is further out than the longest phase sequence needs.**
  There is more time than the methodology asks for; the leftover has to go
  somewhere, and silently stretching every phase is a methodology decision.
- **The target style is backstroke.** `PriorizacionEstilos` has no row for it, so
  the derived macrocycle produces a plan the audit refuses to approve. This is a
  known open item of the coach's, recorded on the roadmap, and this feature must
  not pretend it is solved: asking for a backstroke macrocycle must not end in a
  silent wall at approval time.
- **The coach already has a macrocycle in flight for that swimmer.** A second one
  asked from a different door must not silently replace or interleave with it.
- **He asks for a macrocycle and leaves the app mid-way**, before confirming.
- **The generator's own request is incomplete** — no target event, or a category
  that does not use ATR phases.
- **The device is a phone.** The sub-tab strips in `Generar` scroll sideways with
  no affordance (feature 018, measured on the Pixel 7), so a new option placed in
  that strip can be invisible on open.

## Requirements *(mandatory)*

### The door, and the one engine

- **FR-001**: The generator MUST offer the coach a choice between the span it
  offers today and a whole macrocycle.
- **FR-002**: Choosing the macrocycle MUST lead to the **same structure
  confirmation** feature 009 already uses, not a second screen that asks the same
  things.
- **FR-003**: The system MUST NOT derive mesocycles, microcycles or sessions by
  any path other than the one feature 009 already uses. There is no second engine.
- **FR-004**: Every value the coach already supplied in the generator MUST travel
  to the structure confirmation, and MUST NOT be asked a second time.
- **FR-005**: What is derived MUST be born as `borrador` and MUST be marked with
  how it was generated, exactly as everything else that reaches a swimmer is
  (constitution, principle IV).

### The single confirmation, which does not become two

- **FR-006**: The system MUST NOT derive any part of a macrocycle before the coach
  has confirmed the structure.
- **FR-007**: The system MUST NOT ask for a second confirmation between derived
  levels. Asking from the generator MUST NOT add a confirmation step that the
  other door does not have (constitution principle IV; feature 009 FR-003).
- **FR-008**: Leaving the structure confirmation without confirming MUST leave
  nothing derived and nothing saved.

### The phases follow the date

- **FR-009**: The proposed skeleton MUST be counted back from the competition date
  using the block durations section 12 cites, as it already is.
- **FR-010**: When the competition date does not fall on one of the offered spans,
  the system MUST propose a skeleton that covers the real span exactly, placing
  every week the ready-made shape does not account for in the **accumulation
  block**, and MUST state that it did so. Transformation and tapering keep the
  lengths section 12 cites; accumulation is the block that stretches or shrinks.
  *(Decided by the coach on 2026-12-14.)*
- **FR-011**: When there is less time between today and the competition than the
  proposed phases need, the system MUST name the shortfall before the coach
  confirms anything — how many weeks there are and how many the phases ask for —
  and MUST NOT present a skeleton that stops short of the competition without
  saying so. **It MUST NOT choose what to do about it.** It offers the coach the
  ways out and he picks, every time: another date, the shortest skeleton the
  methodology allows with what was dropped named, or a compressed skeleton marked
  as below the cited minimums. *(Decided by the coach on 2026-12-14: no fixed
  rule — the app asks.)*
- **FR-011a**: Each option offered under FR-011 MUST say what it costs before it
  is chosen: which phase is dropped, or which minimum is breached.
- **FR-011b**: The system MUST NOT remember a previous answer to FR-011 and apply
  it to the next short run-up. The decision is taken per case.
- **FR-012**: The coach's edits to a block — its phase, its number of weeks — MUST
  stand, and MUST NOT be overwritten by a re-proposal. Steps 2 and 3 of section 4
  are his.
- **FR-013**: A competition date that is today or in the past MUST be refused with
  a reason, before any skeleton is proposed.

### Saying what it costs

- **FR-014**: Before the coach confirms a structure asked for from the generator,
  the system MUST state how many sessions it is about to create.
- **FR-015**: That same statement MUST say that the mesocycles created this way
  cannot be deleted one by one, for as long as that remains true.
- **FR-016**: When the target style is one the style-priority table has no row
  for, the system MUST say so **before** deriving, not at approval time.

### Where it lands

- **FR-017**: A macrocycle asked for from the generator MUST be reachable
  afterwards from the same places a macrocycle started the other way is reachable.
- **FR-018**: Asking for a macrocycle MUST NOT silently replace, truncate or
  interleave with a macrocycle already in flight for the same swimmer. When one is
  in flight, the system MUST offer to **replace** it and MUST NOT act until the
  coach confirms that replacement explicitly. One macrocycle lives per swimmer at
  a time; replacing is a deliberate act, never a side effect of asking.
  *(Decided by the coach on 2026-12-14.)*
- **FR-018a**: The offer to replace MUST state what is being replaced — which
  macrocycle, and how much of it has already been swum — before the coach answers.
- **FR-018b**: Declining the replacement MUST leave the existing macrocycle
  untouched and derive nothing.

### Key Entities

- **Generation request**: what the coach fills in on the generator — category,
  target style, target event, pool length, session length, available days,
  diagnosis, injuries. This feature adds **what span he is asking for**, and
  nothing else.
- **Temporal skeleton**: the blocks, each with its ATR phase and its length,
  counted back from the competition. Already exists; this feature changes only
  what happens at its two edges.
- **Macrocycle**: what is derived from a confirmed skeleton. Unchanged.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: From the generator, the coach reaches a derived macrocycle by
  confirming **exactly once**, with no fact asked twice.
- **SC-002**: Going from the generator to a derived macrocycle takes fewer steps
  than the route that exists today, measured as screens visited.
- **SC-003**: For every competition date the app accepts, the proposed skeleton's
  blocks add up to the span between the start and the competition — no leftover is
  left unplaced and no block runs past the date.
- **SC-004**: A competition date the methodology cannot serve is named as such
  before any structure is confirmed, in 100% of cases, rather than at approval
  time or not at all.
- **SC-005**: The number of sessions about to be created, and the fact that the
  mesocycles cannot be removed one by one, are both stated before confirmation in
  100% of macrocycles asked for this way.
- **SC-006**: Both doors — the generator and the swimmer list — produce the same
  macrocycle from the same structure, confirmed by comparing what each derives.
- **SC-007**: On a phone screen, the new option is reachable without horizontal
  scrolling that gives no visible sign it is needed.

## Assumptions

- **The structure screen is reused as it is**, not forked. Where it needs to know
  it was reached from the generator (to carry values in, to return there), that is
  a parameter and not a second screen.
- **The macrocycle belongs to a swimmer.** Feature 009's door starts from one, and
  what is derived is assigned. The generator can be opened without a swimmer in
  mind, so asking for a macrocycle there implies naming the swimmer; if none is
  named, the macrocycle cannot be assigned and the request cannot complete.
- **The six offered spans stay.** They are a convenience over picking the day, and
  nothing here removes them.
- **Backstroke is not fixed here.** `PriorizacionEstilos` having no backstroke row
  is the coach's open decision, recorded on the roadmap. This feature only has to
  stop it from becoming an invisible wall.
- **Deleting a mesocycle is not built here.** Feature 018's walk measured it
  missing; building it is its own feature. This one only has to say so in advance.
- **No language model is involved** in any field of what is derived. The route is
  deterministic, which is why one confirmation is enough (constitution principle
  IV, M9).
- **Nothing about what is already derived changes.** A macrocycle created through
  the existing door behaves exactly as it does today.

## What he decided, 2026-12-14

Three questions were left open because principle IV reserves steps 2 and 3 of
section 4 to him. He answered all three:

| | Question | His answer |
|---|---|---|
| **Q1** | Which block absorbs the weeks a ready-made span does not account for | **Accumulation.** The longest and least date-sensitive block stretches; transformation and tapering keep their cited lengths. |
| **Q2** | What happens when the run-up is shorter than the phases need | **No fixed rule — the app asks.** It names the shortfall and offers the ways out; he picks, every time. |
| **Q3** | What happens when a macrocycle is already in flight | **Offer to replace, and he confirms.** One macrocycle per swimmer at a time, and replacing is never a side effect. |

**Q2 is the one with teeth.** The other two are rules the app follows; this one
is a rule that the app must *not* decide. It is principle I's R3 — «ante datos
faltantes el sistema pregunta» — applied to a case where every available answer
costs something real: a phase dropped, or a minimum breached. A default here
would be the software choosing which part of his methodology to give up, quietly,
on a date he did not pick. That is why FR-011b forbids remembering the answer.

## Dependencies

- Feature 009's derivation and its structure confirmation, reused whole.
- Feature 002's deterministic session generator, reached once per microcycle, as
  feature 009 already reaches it.
- The audit of section 16, which every derived session already passes before it
  can be approved.
