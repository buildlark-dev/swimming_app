# Feature Specification: The plan can be read before it is signed

**Feature Branch**: `024-read-the-plan-before-signing`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: findings 5, 11 and 10 of the coach's walk of the
deployed PWA on 2026-12-16, recorded in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`, together with
what measuring them produced, in the same document and in
`specs/023-second-corrections-batch/research.md`.

## Why this feature exists

**He signed a macrocycle for a swimmer without having seen a single session of
it.** His words:

> Este se dejó seguir muy bien y se dejó firmar y entregar a la nadadora de
> prueba. Faltó: No se observaron las sesiones que el generador creó, así que se
> firmó sin verlas.

Feature 023 made his signature land in storage. It did not make the thing he was
signing visible. **A signature over invisible content is worse than a signature
that was not being saved**: the one that was not saved announced itself the next
morning, when the plan still said «Borrador». This one never announces itself.
The methodology exists so the coach's judgement decides, and his judgement
cannot act on what it cannot see — which is principle IV read from the other
side.

### Why these three findings are one feature and not three

They are one walk looked at in three places:

| | Where he is | What stops him |
|---|---|---|
| Finding 10 | About to start a macrocycle | A refusal that names what is missing and does not lead there |
| Finding 11 | About to sign what the generator produced | The sessions are nowhere on screen |
| Finding 5 | About to answer a plan a swimmer requested | The plan is not detailed |

All three end the same way: he acts on a macrocycle without its contents in front
of him. All three live in the same screens. Splitting them would put three
branches on the same widgets, which is the kind of collision this project does
not need.

### What 023 already did, and must not be done again

**Half of finding 11 was a data defect and it is closed.** `listar()` reads a
plan's document and not its sessions subcollection, so every plan on the list
arrived with none, and the detail screen was opened with the list's copy: «0 m»
and «0 sesiones» of a plan that had twelve. 023 closed that as task A1 — the
detail is now read by identifier — and A3 followed it into the deletion
confirmation. **This feature does not touch the reading.** What is left of
finding 11 is navigation: there is nowhere that shows a macrocycle's sessions
before it is signed, and nowhere that shows them afterwards from the swimmer's
record.

### Finding 10 is here because it was measured here, not argued here

The criterion was fixed before measuring: if his record **had** the event and the
target style and the gate still refused, it was feature 023's reading defect
coming out through another field and belonged in that batch; if it **had
neither**, the gate is telling the truth and the walk is what is wrong.

It had neither, measured in two steps:

1. The reading is sound. A record written with the enum spelling and one written
   with the display spelling both come back whole, `Estilo.combinado` included —
   which is where the defect would have hidden, since it displays as «CI».
2. A record as sign-up leaves it is missing exactly those two fields. The sign-up
   function writes three things into a swimmer's record — name, date of birth
   and, if given, category — and never the event or the target style. No other
   server function writes them either.

**So the gate is not changed by this feature.** It asks for those two fields
because they genuinely are not there, and asking is correct. What is missing is
that the refusal leads nowhere. It is the same shape as the finding 023 closed as
task A6: a door that names a path owes the path an answer.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - He sees the sessions before he signs the macrocycle (Priority: P1)

The coach asks for a macrocycle, the generator produces it, and before he signs
he can open the structure down to each session and read what that session
actually says: its parts, its series, its metres, its technical objective.

**Why this priority**: It is the finding with no recovery. An unsaved signature
is discovered; a signature over unread content is not. Everything else in this
feature is navigation convenience next to this.

**Independent Test**: Ask for a macrocycle, walk to the review step, open a
session from the structure, and confirm that what the generator wrote is on
screen. Fully testable without stories 2 and 3.

**Acceptance Scenarios**:

1. **Given** a generated macrocycle awaiting his signature, **When** he opens its
   structure, **Then** he can reach every session it contains and read the
   contents of each.
2. **Given** a session open over the structure, **When** he dismisses it,
   **Then** he returns to the same place in the structure he came from, not to
   the top and not to another screen.
3. **Given** a macrocycle whose sessions could not be read, **When** he opens the
   structure, **Then** it says that they could not be read rather than showing an
   empty structure — a session list that is empty because nothing loaded must not
   look like a macrocycle with no sessions.
4. **Given** a generated macrocycle, **When** he has not opened any session,
   **Then** signing is still possible but the screen has told him, in words, that
   he has not looked at them.

### User Story 2 - The sessions are still there after it is delivered (Priority: P1)

Once the macrocycle is signed and delivered, the coach opens the swimmer's record
and can still reach every session of it. His words: «al ver su macrociclo en la
pantalla de Ver Plan > Nadadores, no se deja ver tampoco las sesiones creadas».

**Why this priority**: Same loss, later in time. He said it himself — «para
corregir las sesiones hay que arreglar esto» — so this is the prerequisite for
anything he wants to do about a session afterwards.

**Independent Test**: With a delivered macrocycle seeded against a swimmer, open
her record and reach a session's contents. Testable without story 1.

**Acceptance Scenarios**:

1. **Given** a swimmer with a delivered macrocycle, **When** he opens her record,
   **Then** he can reach its structure and from there every session.
2. **Given** a swimmer with no macrocycle, **When** he opens her record, **Then**
   it says she has none, and does not show an empty structure.
3. **Given** a delivered macrocycle, **When** he opens one of its sessions,
   **Then** it is presented as a record of what was delivered and offers no way
   to alter it, because a signed plan is immutable (FR-025 of feature 001).

### User Story 3 - A requested plan is detailed before he answers it (Priority: P2)

A swimmer requests a plan; the coach opens the request and sees the plan that was
drafted for her laid out in the methodology's own order — phase, mesocycle,
microcycle, session — and can open any session over that list before approving or
rejecting.

**Why this priority**: He already approves from here, so the same exposure
exists; it is P2 only because the queue's draft is regenerated each time he opens
it, so an unseen approval here costs less than one over a stored macrocycle.

**Independent Test**: Seed a waiting request, open it, and reach a session from
the listing. Testable without stories 1 and 2.

**Acceptance Scenarios**:

1. **Given** a waiting request with a drafted plan, **When** he opens it,
   **Then** the plan is laid out as phase, mesocycle, microcycle, session.
2. **Given** that listing, **When** he opens a session, **Then** it appears over
   the listing and dismissing it returns him to the listing.
3. **Given** a request he has already answered, **When** he opens it, **Then** he
   can still read what was drafted, and cannot answer it again — feature 023
   closed re-answering as task A4 and this story must not reopen it.

### User Story 4 - The refusal to start a macrocycle leads somewhere (Priority: P2)

The coach picks a swimmer and starts a macrocycle. Her record is missing the
event and the target style, so instead of a dead end he is asked for them right
there, and once given, the macrocycle he asked for starts.

**Why this priority**: It blocks the walk completely — he cannot start at all —
but it blocks it visibly and with a message that is true, which is a different
class of problem from signing something unseen.

**Independent Test**: With a swimmer whose record lacks both fields, start a
macrocycle, supply them when asked, and confirm the macrocycle proceeds. Testable
on its own.

**Acceptance Scenarios**:

1. **Given** a swimmer whose record lacks the event and the target style,
   **When** he starts a macrocycle for her, **Then** he is asked for them in that
   flow rather than told to go elsewhere.
2. **Given** that he supplies them, **When** he confirms, **Then** they are saved
   to her record and the macrocycle he was starting proceeds without him having
   to find his way back.
3. **Given** that he declines to supply them, **When** he leaves, **Then** her
   record is unchanged and nothing has been started.
4. **Given** a swimmer whose record already has both, **When** he starts a
   macrocycle, **Then** he is not asked for anything — the prompt appears because
   something is missing, not on every start.
5. **Given** a swimmer whose record is missing something **else** the macrocycle
   needs, **When** he starts one, **Then** that is named too; the gate's answer
   is not hard-coded to these two fields.

### Edge Cases

- A macrocycle whose structure derives fewer sessions than the arithmetic
  suggests — a 14-week structure yielding 13 microcycles and 39 sessions — must
  not look like sessions failed to load. The reason already exists inside the
  derivation's warnings; this feature shows what is there and must not invent
  what is not. **Raising that reason to the screen is not this feature's**: it
  belongs to the derivation, which is feature 009's, and is recorded in the
  roadmap as its own decision.
- A session with no contents at all — no parts, no series — must read as an empty
  session, not as a loading failure.
- A macrocycle with many weeks must stay navigable: he has to be able to reach
  the last session without reading every one before it.
- A session opened over the structure while the plan is still being read must not
  show a half-loaded plan as a complete one.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The structure of a macrocycle MUST be presentable down to the
  individual session, in the methodology's own order: phase, then mesocycle, then
  microcycle, then session.
- **FR-002**: A session MUST be openable from that structure and MUST show what
  the session contains — its parts, its series with repetitions and distances,
  its metres, and its stated objectives.
- **FR-003**: An opened session MUST appear over the structure it was opened
  from, and dismissing it MUST return to the same position in that structure.
- **FR-004**: The structure MUST be reachable before the macrocycle is signed.
- **FR-005**: The structure MUST remain reachable after the macrocycle is
  delivered, from the swimmer's record.
- **FR-006**: A plan drafted in answer to a swimmer's request MUST be presentable
  the same way, before the coach answers the request.
- **FR-007**: A session shown for a signed or delivered plan MUST offer no way to
  alter it. A signed plan is immutable (FR-025 of feature 001) and the server
  enforces it; offering an edit that will be refused is worse than offering none.
- **FR-008**: Where sessions could not be read, the screen MUST say so. It MUST
  NOT present «no sessions» for «sessions not loaded»: the two are different
  statements and the project has paid for conflating them before.
- **FR-009**: Signing a macrocycle whose sessions he has not opened MUST remain
  possible, and the screen MUST tell him that he has not opened them. The decision
  stays his; what it must not be is silent.
- **FR-010**: Starting a macrocycle for a swimmer whose record is missing what the
  macrocycle needs MUST ask for the missing fields within that flow.
- **FR-011**: Supplying them MUST save them to her record and MUST continue the
  macrocycle he was starting, without requiring him to navigate back.
- **FR-012**: Declining to supply them MUST leave her record unchanged and start
  nothing.
- **FR-013**: The list of what is missing MUST come from the existing rule that
  decides it, not from a second list written for this screen. One fact, one home.
- **FR-014**: The existing gate MUST NOT be loosened. It refuses because the
  fields are genuinely absent, which was measured, and a macrocycle built over a
  missing target would be a skeleton built on a hole with his signature on it.

### Key Entities

- **Macrocycle structure**: the existing hierarchy of phases, mesocycles and
  microcycles. Already modelled since feature 009; this feature reads it and does
  not redefine it.
- **Session**: the existing unit with parts, series, metres and objectives.
  Already modelled; read here.
- **Swimmer record**: the existing record carrying the event and the target style
  among other fields. Written here only by User Story 4, and only with what the
  coach supplies.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: From a generated macrocycle awaiting signature, the coach can read
  the contents of any one of its sessions without leaving the review, and return
  to where he was.
- **SC-002**: From a delivered macrocycle on a swimmer's record, the coach can
  read the contents of any one of its sessions.
- **SC-003**: From a waiting request, the coach can read the contents of the
  drafted plan's sessions before answering it.
- **SC-004**: Starting a macrocycle for a swimmer with an incomplete record ends
  in a started macrocycle rather than in a dead end, in the same flow, with no
  navigation away and back.
- **SC-005**: Every screen in this feature distinguishes «there are none» from
  «they could not be read», and a test proves the distinction by removing the
  distinction and watching a test fall.
- **SC-006**: No signed or delivered plan becomes editable. The rules test suite
  stays at its current count or grows, and none of its prohibitions is replaced
  by its opposite.
- **SC-007**: The walk he reported — Generar > El Macrociclo > Pedir el
  Macrociclo > Aprobar — can be completed with every session read first, and the
  walk is written up in `docs/recorridos/`.

## Assumptions

These are decisions taken so the spec is complete, not facts he confirmed. Each
one is his to overturn.

- **Reading, not correcting.** His words «para corregir las sesiones hay que
  arreglar esto» are read as making visibility the prerequisite, not as asking for
  correction in this feature. An opened session is therefore presented and not
  edited. Correcting a *draft's* sessions already exists in the editor; correcting
  a signed plan is impossible by FR-025 and would need a new version, which is a
  decision of its own and is not taken here.
- **Completing the record continues the flow**, rather than returning him to the
  swimmer list. This follows his own sentence: «empezar un macrociclo debe dirigir
  a generarle un macrociclo a este deportista y ahí se define la prueba y el
  estilo objetivo» — the definition happens inside the start, and the start
  continues.
- **The overlay is a sheet or dialog over the structure**, not a pushed screen.
  He asked for «un widget superpuesto». A pushed screen also loses its place on
  return, which is what FR-003 exists to prevent.
- **Nothing here changes what the generator produces.** The missing-week question
  — 13 microcycles and 39 sessions where the arithmetic says 14 and 42 — stays
  with the derivation, which is feature 009's.

## Dependencies

- Feature 009 for the macrocycle hierarchy and its derivation.
- Feature 017 for the structure screen this feature extends downward.
- Feature 023 for reading a plan by identifier with its sessions, which tasks A1
  and A3 closed. Without it, every session count on these screens would be zero.
- Feature 023 task A4 for the rule that an answered request cannot be answered
  again, which User Story 3 must not reopen.

## Out of scope

- Findings 1 and 2 — what the session's words mean, and how its repetitions are
  grouped. Those are feature 025.
- Finding 3 — the order of sessions in Análisis.
- Finding 12 — clearing demo data when a swimmer joins a community.
- The derivation's missing week, which belongs to feature 009 and needs its own
  decision.
- Correcting a session after the plan is signed.

## Amended after planning, 2026-12-16

**User Story 3, scenario 1, is narrowed.** It asks for the plan laid out as
«phase, mesocycle, microcycle, session». A plan drafted from a swimmer's request
has no mesocycle level: it carries a phase and its microcycles, and it belongs to
no macrocycle. Showing an empty mesocycle level there would be the screen
asserting a level of the methodology that the plan does not have, which is the
same restraint this spec applies to the derivation's missing week. **The levels
that exist are shown and no more.** The intent of the story is unchanged: he can
read the plan before answering it. Recorded in `research.md`, decision 4.
