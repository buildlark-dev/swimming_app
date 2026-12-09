# Feature Specification: The composite repetition

**Feature Branch**: `015-composite-repetition`

**Created**: 2026-12-09

**Status**: Draft

**Input**: User description: "La repetición compuesta: una repetición hecha de tramos, para que la técnica se transfiera al nado completo dentro de un mismo 50. Hoy una Serie es homogénea —una distancia, una zona, un ejercicio— y el entrenador escribe cosas como 6x50 L (25 Rozando superficie + 25N), 4x50 (25A3 + 25A1) y 4x50 (35N + 15A3). Desbloquea la técnica según la longitud de piscina y el final de la parte inicial con un estímulo más fuerte A2/A3."

## Why this feature exists

A repetition is not always one thing. The coach writes:

```
6x50 L (25 Rozando superficie + 25N)
4x50 (25A3 + 25A1)
4x50 (35N + 15A3)
```

The first is how a drill becomes swimming — in his words, *"esto lo utilizo mucho
en transferencia de ejercicios al nado completo"*. The swimmer feels the
correction for 25 metres and then has 25 metres to keep it while swimming
normally, without stopping. Writing it as two separate lines would destroy the
point: the transfer happens **because** there is no pause between the two.

The second and third are how a warm-up ends when the body has to be ready for
the central block, which he stated on 2026-12-09: *"Para muchas sesiones la parte
inicial la finalizo con un estímulo más fuerte A2/A3 para preparar el cuerpo para
la parte central y me gusta más de esta manera así que podemos priorizarlo así."*
Note that `35N + 15A3` is not a half: the split is arbitrary metres inside one
repetition.

Today the app cannot hold any of this. A series is homogeneous — one distance,
one zone, one exercise — so the app can only store a flattened version that is
either wrong or unreadable.

**And this is also what two of the six differences he judged are waiting on.**
Technique following the pool length needs it, because in a 50 m pool a 25 m drill
has to be half of a 50. And the stronger ending needs it by definition.

**One correction, found while planning.** He wrote *"Rozando superficie"*; the
Library spells that exercise `ROZAR SUPERFICIE`. FR-004 of feature 002 requires
the Library’s own spelling, so this specification uses it. Whether the glossary
should accept his inflection as a synonym is a question for him, not something to
encode by guessing.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The coach writes a composite repetition and the app does not lose it (Priority: P1)

The coach types `6x50 L (25 ROZAR SUPERFICIE + 25N)` into the editor. The app
reads it, shows it back exactly as he wrote it, counts its metres in the right
zones, and when he reopens the plan tomorrow it still says the same thing.

**Why this priority**: Without this, nothing else in the feature can exist, and
the risk it carries is the whole reason this feature goes first. Twelve files
read a series' single zone today, and `metrosPorZona` charges every metre of a
series to one zone. A composite that those paths do not understand would not
fail loudly — it would quietly report a session the swimmer is not swimming.

**Independent Test**: Type each of his three real lines into the editor, read
the rendered notation back, and check the audit's zone distribution against the
metres by hand. Fully testable with no generator and no UI changes beyond
display.

**Acceptance Scenarios**:

1. **Given** the coach types `6x50 L (25 ROZAR SUPERFICIE + 25N)`, **When** the
   app reads it, **Then** it stores one series of 6 repetitions of 50 m with two
   stretches, and renders it back character-for-character as he typed it.
2. **Given** a session holding `4x50 (25A3 + 25A1)`, **When** the audit measures
   the zone distribution, **Then** it reports 100 m of A3 and 100 m of A1, not
   200 m of either.
3. **Given** a session holding `6x50 L (25 ROZAR SUPERFICIE + 25N)`, **When**
   the technical percentage is measured, **Then** 150 m count as technical work
   and 150 m as full swimming.
4. **Given** a plan with composite repetitions, **When** it is saved and read
   back, **Then** every stretch survives with its distance, zone and exercise.
5. **Given** a composite repetition, **When** the audit runs criterion 11,
   **Then** it reports no pending fragments.

---

### User Story 2 - The swimmer reads it and knows what to do in each stretch (Priority: P2)

The swimmer opens today's session and sees one line with its two stretches, in
the order she swims them, with the effort of each said out loud. She does not
have to work out that the line means something different in its first half.

**Why this priority**: A repetition the app stores correctly but displays
confusingly is the defect this project has already shipped once — a session whose
label contradicted its content. The swimmer is the one who has to execute the
transfer, and she is often someone who has never been coached.

**Independent Test**: Open a session containing each of the three real lines on a
phone-sized screen and confirm each stretch's distance, effort and exercise are
readable without expanding anything.

**Acceptance Scenarios**:

1. **Given** a session with `6x50 L (25 ROZAR SUPERFICIE + 25N)`, **When** the
   swimmer reads it, **Then** she sees the two stretches in order, the first
   naming the exercise and the second saying it is full swimming.
2. **Given** a composite whose stretches are in different zones, **When** she
   reads it, **Then** each stretch states its own effort in words, not only a
   zone abbreviation.
3. **Given** a composite repetition, **When** she reads the rest between
   repetitions, **Then** one rest is shown for the whole repetition and none
   between its stretches.

---

### User Story 3 - The generator writes the transfer repetition itself (Priority: P3)

The coach asks for a week. Where the methodology calls for transferring a drill
into full swimming, the engine writes it as one composite repetition instead of
two separate lines. The technique it writes follows the pool the swimmer actually
trains in.

**Why this priority**: This is the half that reaches a swimmer who has no coach
typing for her, which is most of the app's users. It depends on User Story 1 and
nothing else.

**Independent Test**: Generate a week for a 50 m pool and a 25 m pool in each
category and check the technique distances and the transfer repetitions against
the rules below.

**Acceptance Scenarios**:

1. **Given** a swimmer who trains in a 50 m pool, **When** a session with
   technique is generated, **Then** the technique is written over 50 m.
2. **Given** a swimmer who trains in a 25 m pool and is in Tecnificación,
   Precompetitivo, Competitivo or Alto rendimiento, **When** technique is
   generated, **Then** it is written as `2×25` or `25`.
3. **Given** a swimmer in Iniciación in a 25 m pool, **When** technique is
   generated, **Then** 25 m technique is allowed.
4. **Given** a generated session that transfers a drill to full swimming,
   **When** it is read, **Then** the drill and the full swim are one repetition
   with two stretches and not two consecutive lines.
5. **Given** any generated session, **When** the audit runs, **Then** the zone
   distribution still matches the phase within its tolerance, counting each
   stretch in its own zone.

---

### User Story 4 - The initial part may end on a stronger stimulus (Priority: P4)

The warm-up does not just taper off. Where the session has a demanding central
block, the initial part finishes with something that wakes the body up —
`4x50 (25A3 + 25A1)` or `4x50 (35N + 15A3)` — and the swimmer arrives at the
central block ready instead of cold.

**Why this priority**: It is the smallest of the four and the only one that is a
preference rather than a correctness problem. He said to prioritise it, and it is
last only because it cannot be built before the three above.

**Independent Test**: Generate sessions whose central block carries A3 or harder
and confirm the initial part ends on a stronger stretch, and that the session's
total zone distribution still holds.

**Acceptance Scenarios**:

1. **Given** a session whose central block carries A3 or harder, **When** the
   initial part is generated, **Then** its last repetition ends on a stretch
   harder than the one it opens with.
2. **Given** a session whose central block is entirely A1, **When** the initial
   part is generated, **Then** no stronger ending is forced.
3. **Given** a stronger ending was added, **When** the audit measures the phase
   distribution, **Then** the metres it moved are accounted for and the
   distribution still passes.

---

### Edge Cases

- **Stretches that do not add up.** `4x50 (25A3 + 20A1)` is 45 of a 50. The app
  must refuse it rather than silently pad or truncate, and say which number is
  wrong.
- **A stretch shorter than the pool.** `35N + 15A3` inside a 50 m pool means the
  swimmer changes effort in open water, mid-length, which is exactly what he
  intends. In a 25 m pool a 35 m stretch crosses a wall. Both are legal; neither
  is the app's business to prevent.
- **A single stretch.** `4x50 (50N)` is just `4x50 N`. It should read as the
  simple form rather than as a composite with one stretch.
- **A composite in a velocity band**, where repetitions may be odd and a rest is
  long. The even-repetition rule and the composite must not contradict each
  other.
- **An existing plan with no composites**, read by the new version. Nothing may
  change in how it reads, renders or audits.
- **A composite whose stretches are the same zone and same exercise** — the
  honest reading is that the coach wrote something redundant, and the app keeps
  it as typed rather than rewriting his line.

## Requirements *(mandatory)*

### Functional Requirements

**The repetition and its stretches**

- **FR-001**: A series MUST be able to carry an ordered list of stretches, each
  with its own distance, and optionally its own zone and its own exercise.
- **FR-002**: The stretches of a repetition MUST sum exactly to the repetition's
  distance. A series whose stretches do not sum MUST be rejected with a message
  naming the discrepancy.
- **FR-003**: A series with no stretches MUST behave exactly as it does today, in
  storage, notation, audit, generation and display. This feature adds a form; it
  does not replace the existing one.
- **FR-004**: A stretch MUST be able to name an exercise from the Library, and
  the exercise's name MUST be preserved exactly as the Library writes it, as
  FR-004 of feature 002 already requires of a series.
- **FR-005**: A stretch MAY omit its exercise, in which case it is full swimming.
  A stretch MAY omit its zone, in which case it is swum at the series' zone.
- **FR-006**: A repetition MAY carry any number of stretches whose distances sum
  to the repetition's distance. A 100 may be written `25 PN + 25 BR + 50N`.
- **FR-007**: A stretch written as `N` MUST mean full swimming **at the softest
  zone the part carries**. Both halves of that are deliberate: no exercise, and
  the gentlest effort of that part, whatever the series around it is doing.
- **FR-007a**: The softest zone a part carries MUST be read from the part itself
  once it is built — the gentlest zone actually present among its series — and
  never from what the phase would allow.
- **FR-007b**: Where a part holds no zone at all, an `N` stretch MUST be left
  without a zone and MUST count toward the audit's unassigned metres, rather
  than being given a zone by assumption.

**Notation, which is the contract**

- **FR-008**: The notation MUST read his three real lines — `6x50 L (25 Rozando
  superficie + 25N)`, `4x50 (25A3 + 25A1)` and `4x50 (35N + 15A3)` — and any
  line of the same shape.
- **FR-009**: Rendering a composite series and reading it again MUST produce the
  same series, with every stretch's distance, zone and exercise intact.
- **FR-010**: A composite series MUST render in the coach's own format, with the
  stretches inside parentheses, separated as he writes them, in the order they
  are swum.
- **FR-011**: A line that opens a stretch list and does not close it MUST become
  a pending fragment the coach can see and fix, never a silently dropped
  stretch.

**What the numbers must say**

- **FR-012**: Metres per zone MUST count each stretch under its own zone. A
  `4x50 (25A3 + 25A1)` contributes 100 m to A3 and 100 m to A1.
- **FR-013**: The technical percentage MUST count a stretch as technical work
  when that stretch names an exercise, and as full swimming when it does not.
- **FR-014**: Metres without a zone MUST count the stretches that have none,
  rather than the whole series, so that the audit's honesty about unassigned
  metres survives.
- **FR-015**: The eleven audit criteria MUST each give the same verdict on a
  composite series as they would on the equivalent separate lines, except where
  this specification says otherwise.

**Rest and effort**

- **FR-016**: A composite repetition MUST carry one rest for the whole
  repetition. No rest is written between stretches, because the transfer depends
  on there being none.
- **FR-017**: Where a send-off is computed from a measured critical speed, it
  MUST be computed over the repetition's full distance, using each stretch's own
  zone for its own metres.
- **FR-018**: Each stretch MUST state its effort in words, drawn from the zone's
  own RPE as feature 014 established.

**What the generator does with it**

- **FR-019**: Technique MUST be written over 50 m for a swimmer training in a
  50 m pool.
- **FR-020**: Technique for a swimmer training in a 25 m pool MUST be written as
  `2×25` or `25` for Tecnificación, Precompetitivo, Competitivo and Alto
  rendimiento.
- **FR-021**: Iniciación MUST be allowed 25 m technique in a 25 m pool.
- **FR-022**: Where the generator transfers a drill into full swimming, it MUST
  write one composite repetition rather than two consecutive lines.
- **FR-023**: The generator MUST create composite repetitions in exactly two
  places and nowhere else: transferring a drill into full swimming, and ending
  the initial part on a stronger stimulus. Everywhere else it writes the
  homogeneous series it writes today.
- **FR-023a**: A session MUST NOT be given more than one generated stronger
  ending, and the transfer MUST NOT be applied to every technical series of a
  session — a session of nothing but split repetitions is the readability defect
  this project has already shipped once.
- **FR-024**: Where a session's central block carries A3 or harder, the initial
  part's last repetition MUST end on a stretch harder than the one it opened
  with.
- **FR-025**: A session whose central block is entirely A1 MUST NOT be given a
  forced stronger ending.
- **FR-026**: Every generated session containing composite repetitions MUST
  still pass the eleven audit criteria with no blocking finding, and its zone
  distribution MUST still match its phase within the existing tolerance.
- **FR-027**: Composite repetitions MUST obey the even-repetition rule of feature
  014 and its velocity-band exception, since the rule is about how many times the
  swimmer leaves the wall and a composite changes nothing about that.

**What must not change**

- **FR-028**: Plans composed before this feature MUST read, render and audit
  exactly as they do now.
- **FR-029**: A demo month, which feature 013 promised never changes by itself,
  MUST NOT be rewritten by this feature. The change reaches what is composed from
  the moment it lands.
- **FR-030**: The coach's manual corrections MUST keep prevailing over
  interpretation, at stretch level as they already do at series level.

### Key Entities

- **Stretch (tramo)**: a part of one repetition, swum without stopping before the
  next. Carries a distance, and optionally a zone and an exercise. Has no
  identity of its own: it exists only inside a repetition, and it is never
  counted as a series.
- **Series (serie)**: unchanged in everything it already is, and now able to
  carry an ordered list of stretches. A series with no stretches is the
  homogeneous series the app has had since feature 001.

## What the answers of 2026-12-09 decide, and what follows from them

Three questions were put to him rather than guessed, because the notation is
his. The answers have consequences worth stating in writing, where he can see
them and say so if one is not what he meant.

**`N` is full swimming at the softest zone of the part.** So in
`6x50 L (25 ROZAR SUPERFICIE + 25N)` placed in a central block that is working
A2, the second 25 is **A1** — the drill's correction is carried at the part's
gentlest effort, not at A2. That makes the transfer a recovery as much as a
transfer, and it moves metres: a session with six of those moves 150 m out of A2
and into A1. The audit will show it, which is the point.

**A repetition may carry any number of stretches that sum to its distance.** A
100 may be `25 PN + 25 BR + 50N`. The entity does not need re-opening later,
and nothing forces the engine to use more than two.

**The generator writes composites in two places only** — the transfer and the
stronger ending. Everywhere else it writes what it writes today. He can still
type a composite anywhere he likes; the restriction is on the engine, not on
him.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Each of the coach's three real lines is typed into the editor,
  read, rendered and read again, and comes back identical.
- **SC-002**: A session's zone distribution, computed with composite
  repetitions present, matches a by-hand count of the metres, stretch by stretch,
  with zero discrepancy.
- **SC-003**: A generated week for a swimmer in a 50 m pool contains no technique
  written over a distance other than 50 m.
- **SC-004**: Of the sessions generated whose central block carries A3 or harder,
  100% end their initial part on a stronger stretch, and 0% of the sessions whose
  central block is entirely A1 do.
- **SC-005**: Every generated session across the five categories, the three ATR
  phases and both pool lengths passes the eleven audit criteria with no blocking
  finding.
- **SC-006**: Every plan composed before this feature produces, after the change,
  byte-identical notation and an identical audit verdict.
- **SC-007**: A swimmer reading a composite repetition on a phone can state, from
  the screen alone, what she does in each stretch and how long she rests, without
  expanding or scrolling anything.
- **SC-008**: No generated session contains more than one stronger warm-up
  ending, and in no generated session is more than half of the technical work
  written as transfer repetitions.

## Assumptions

- **Stretches are swum in the order written.** `25 Rozando superficie + 25N` is
  the drill first, which is what makes it a transfer.
- **A stretch is not a series.** It never carries its own repetition count, its
  own send-off or its own rest, and it never appears as a line of its own.
- **The split is in metres, not halves.** `35N + 15A3` is deliberate, so stretch
  distances must not be restricted to equal parts or to multiples of the pool
  length.
- **The pool length is already known.** The swimmer or the coach chooses it, and
  the request already carries it.
- **One rest per repetition.** Reading his own sheets, a rest is always written
  against the set, never against a part of a repetition.
- **Implements belong to the series, not the stretch**, until he says otherwise.
  None of his three examples puts an implement on one stretch only, and guessing
  that it is allowed would invent notation he has not written.
- **This feature stores and writes composites; it does not add a new screen.**
  Display changes are confined to how an existing session reads.
