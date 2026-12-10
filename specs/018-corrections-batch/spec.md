# Feature Specification: The corrections batch

**Feature Branch**: `018-corrections-batch`

**Created**: 2026-12-09

**Status**: Draft

**Input**: User description: the ten findings recorded under "018 — The
corrections batch" in `docs/ROADMAP.md`, brought forward ahead of 017 by the
coach on 2026-12-09.

## Why this feature exists

Ten findings, all his. Four of them break his own journey and have been known
since the walk of 2026-12-09. He was told explicitly that 018 is what breaks his
own walk, chose hardest-first anyway for 015 and 016, and on 2026-12-09 decided
to bring 018 forward ahead of 017. The roadmap's declared order changes with
this feature, which principle VII requires to be written down rather than
implied.

**Three of the ten are not what the roadmap says they are.** Each was checked
against the code before this spec was written, and where the roadmap's
hypothesis was wrong the finding is restated here with what the code actually
does. The roadmap is corrected by this feature, not quietly contradicted.

**One finding is blocked on the coach, not on code.** Finding 10 needs ~70
Library exercises classified as kick-only or arm-only. That is methodology, and
principle IV reserves it for him, so no part of this feature guesses it.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A generated plan survives being generated (Priority: P1)

The coach asks the generator for a week, the plan opens in the editor, and he
leaves the screen. Today it is gone: nothing persisted it, so it never reaches
`Ver Plan`, and it has no delete button either — the delete control exists and
is only offered to a saved plan. He loses the generated week every time.

**Why this priority**: It is the defect that makes the generator unusable as a
working tool rather than a demo, and the generator is the core of the product.

**Independent Test**: Generate a week, leave the screen, open `Ver Plan`, and
find the plan there as a draft that can be opened, edited and deleted.

**Acceptance Scenarios**:

1. **Given** the coach has generated a week, **When** he leaves the editor,
   **Then** the plan is listed in `Ver Plan` as a draft.
2. **Given** a generated plan is listed, **When** he opens it, **Then** it
   carries the same series, metres and methodology stamp it was generated with.
3. **Given** a generated plan is listed, **When** he deletes it, **Then** it is
   removed, under the same rule feature 001 already enforces: only a draft, and
   never a mesocycle belonging to a macrocycle.
4. **Given** a generated plan was never saved before this feature, **When** the
   coach opens `Ver Plan`, **Then** nothing claims a plan exists that does not.

---

### User Story 2 - The HUB stops showing a list from before (Priority: P1)

The coach accepts a join request. The swimmer appears in `Análisis` and does
**not** appear in the `Nadadores` tab of `Ver Plan`. Separately, his Home never
tells him a join request arrived at all, so the only way to find one is to go
looking.

**The roadmap says this is a filter. It is not.** Both screens read the same
repository through the same query; what differs is *when* they read it. The HUB
keeps every destination alive in an `IndexedStack` — its own documentation says
so — and both `PantallaPerfiles` and `PantallaAnalisis` read their list once, in
`initState`, with no stream and no re-read. A destination the coach had already
visited holds the list from before the change; one he opens for the first time
after it reads the new list. That is why the same accepted swimmer is in one
screen and not the other.

So this is not one screen's filter: it is any kept-alive destination that reads
a list once. The fix has to be the reading, not that one tab.

**Why this priority**: Accepting a swimmer and not seeing her is the kind of
defect that makes a coach distrust the whole screen, and it affects every list
in the HUB rather than one.

**Independent Test**: With `Ver Plan` already visited, accept a join request
from the queue, return to `Ver Plan` without restarting the app, and find the
new swimmer in the `Nadadores` tab.

**Acceptance Scenarios**:

1. **Given** the coach has already opened `Ver Plan`, **When** he accepts a join
   request and returns, **Then** the accepted swimmer is in the `Nadadores` tab.
2. **Given** the coach has already opened `Análisis`, **When** he accepts a join
   request and returns, **Then** the accepted swimmer is there too.
3. **Given** a swimmer is removed from the community, **When** the coach returns
   to a destination he had already visited, **Then** she is no longer listed.
4. **Given** a join request is waiting, **When** the coach looks at his Home,
   **Then** it says so and takes him to the queue.
5. **Given** no request is waiting, **When** he looks at his Home, **Then**
   nothing invents one.

---

### User Story 3 - The gate tells the swimmer the truth (Priority: P2)

A swimmer opens the request screen and is told her coach has to complete her
category and her target event. Her category is already set, so the message is
false about half of what it says, and she has no way to tell which half.

**What the code does.** The gate requires `categoria != null` **and**
`pruebaObjetivo` non-empty. Sign-up stores the category and not the event, so
the gate's second condition is the one that fails. The message blames both.

**And there are two definitions of a complete profile, not one.** The gate uses
category plus target **event**. The coach's own profile screen uses
`Nadador.faltas` — name, category and target **style** — and enables its save
button when those three are filled. `pruebaObjetivo` is not in that list. So the
coach can fill in everything his own screen asks of him, save a profile it calls
complete, and the swimmer still gets refused. This is the seventh appearance of
the defect shape this project keeps finding: a second place to read the same
fact, and the first one left behind.

**And the gate is circular.** The screen it guards already asks her, as its
first two questions, «¿Qué quieres trabajar?» — the target style — and
«¿Qué prueba te viene?» — the target event. So it refuses her entry to the
screen whose own questions fill the field it is waiting for, and it blames the
coach for not having filled in what the design puts in her hands. Nobody can
satisfy it from where it puts them.

**The coach decided this on 2026-12-09.** A complete profile is **name and
category, and nothing else**. The target event and the target style are the
request's, answered by the swimmer in the generator request — which is what the
request screen already does. So the target style leaves the profile completeness
rule too, not only the target event.

**Why this priority**: It blocks a swimmer from the one thing the app is for,
and it blames a person who did nothing wrong.

**Independent Test**: Set a swimmer's name and category and nothing else, then
open her request screen and check that she gets the questions rather than a
refusal, and that the event and style she chooses there reach the plan.

**Acceptance Scenarios**:

1. **Given** a swimmer with a name and a category, **When** she opens the request
   screen, **Then** she is let through to the questions.
2. **Given** she answers the style and the event in the request, **When** the
   coach generates from it, **Then** the plan carries the event and style she
   chose.
3. **Given** a profile with no category, **When** she is refused, **Then** the
   message names the category alone and says the coach fills it.
4. **Given** the question of what "complete" means, **When** the code is read,
   **Then** there is one definition — name and category — and every screen that
   asks uses it.
5. **Given** the audit and the aggregation need a plan's target style, **When** a
   plan is generated from a request, **Then** they still get it, now from the
   request rather than from the profile.

---

### User Story 4 - The glossary accepts how he writes, and never swallows a drill (Priority: P2)

He writes *"Rozando superficie"*. The Library spells that exercise
`ROZAR SUPERFICIE`. Today the two do not match, and what happens next is worse
than a failed match: **the drill disappears in silence.** The
suspicious-word check only considers tokens written entirely in uppercase, so a
near-miss spelling in mixed case produces no correction and no warning either —
the exercise simply is not in the session.

Synonyms fix the match; the silence is a separate defect and neither is worth
doing without the other. FR-004 of feature 002 still holds: the Library's own
spelling is what gets stored. What changes is that his inflection is
**recognised** and resolved to the Library entry.

**Why this priority**: A tool that drops part of what he typed without saying so
is worse than one that refuses it, because he cannot see what he lost.

**Independent Test**: Type a session using his inflections in mixed case, audit
it, and check that every drill either resolves to a Library entry under the
Library's spelling or is reported — and that none vanishes.

**Acceptance Scenarios**:

1. **Given** he writes "Rozando superficie", **When** the plan is audited,
   **Then** it resolves to the Library's `ROZAR SUPERFICIE` and is stored under
   the Library's spelling.
2. **Given** he writes an exercise that is not in the Library in mixed case,
   **When** the plan is audited, **Then** it is reported, exactly as it would be
   in capitals.
3. **Given** a drill cannot be resolved, **When** the session is produced,
   **Then** it is never silently removed.
4. **Given** a synonym is added, **When** the Library's spelling is read back,
   **Then** FR-004 of feature 002 still holds.

---

### User Story 5 - Three demo months that actually differ (Priority: P2)

A stranger is offered three structures for her category and picks one. Two of
the three — Iniciación and Tecnificación — are the same month, series for
series. It was invisible because the control compared labels: the technical
objective carried the accentuated component inside it, so three identical plans
with three different sentences passed as three.

A second finding sits underneath: the accentuated component names the microcycle
and changes nothing that is swum. Without ATR the zone split does not move with
it.

Both are honesty defects before they are anything else. Offering a choice
between three that train the same is the invented scarcity principle VI forbids.

**Why this priority**: It is the first thing a stranger sees, and principle VI
names it as prohibited rather than merely undesirable.

**Independent Test**: Build the three proposals for each category and compare
them series by series, not label by label.

**Acceptance Scenarios**:

1. **Given** the three proposals for a category, **When** they are compared
   series by series, **Then** no two are the same month.
2. **Given** a proposal names an accentuated component, **When** its sessions
   are read, **Then** what is swum differs according to that component.
3. **Given** a control that compares proposals, **When** it runs, **Then** it
   compares what is swum and not the sentence describing it.

---

### User Story 6 - The diagnosis comes from the catalogue, not from prose (Priority: P3)

The coach types the diagnosis and the limitations as free text, and the engine is
left to guess an exercise from his sentence. The catalogue already exists: every
Library exercise carries its `errorQueCorrige` field — the technical error or
objective it corrects — with `indice_terminos.dart` on top of it.

**Why this priority**: It improves what the generator is given rather than
repairing something broken, and the generator already works without it.

**Independent Test**: Open the screen that asks for a diagnosis and check that it
offers the catalogue's own entries, and that what it hands the engine is a
chosen entry rather than a sentence.

**Acceptance Scenarios**:

1. **Given** the coach is stating a diagnosis, **When** the screen asks,
   **Then** it offers the catalogue's entries to choose from.
2. **Given** he chooses one, **When** the generator receives it, **Then** it
   receives the catalogue entry and does not parse prose to find it.

---

### User Story 7 - One declaration of how hard a zone is (Priority: P3)

`ordenDeZonas` in `lib/dominio/generacion/reparto.dart` repeats by hand the order
in which `lib/dominio/metodologia/zonas.dart` declares its seven zones. Today the
two agree exactly. Reordering or inserting a zone in the enum would make them
diverge with nothing failing, and the readers that compare hardness — the rest
suggestion, the strong ending, the softest zone of a part — would quietly
disagree with the readers that use the enum's own index.

**Why this priority**: Nothing is broken today. It is a trap set for whoever
touches the zones next, and it costs little to remove now.

**Independent Test**: Insert a zone into the enum in a test and check that
something fails loudly instead of the two orders disagreeing in silence.

**Acceptance Scenarios**:

1. **Given** the zones' hardness order, **When** the code is read, **Then** it
   is declared once.
2. **Given** a zone is inserted or reordered in the enum, **When** the suite
   runs, **Then** it fails rather than letting two readers disagree.

---

### User Story 8 - The generator can write an implement (Priority: P3)

Every generated session today carries zero implements. `generador.dart` never
sets the field, and the only two places that touch it copy what was already
there. Asked on 2026-12-09 whether a composite repetition carries implements, he
answered about where implements go instead, and the answer reaches much further
than the question:

> «Implementos se utilizan mucho: En ejercicios de solo patada el 90% de las
> veces es con aletas, lo mismo en ejercicios de solo brazada y lo demás se
> distribuye en el bloque central.»

**What blocks this is data, and the first step is his.** The Library has no field
saying whether an exercise is kick-only or arm-only, and the name cannot stand in
for it: `BRAZADA CORTA – CODOS JUNTOS` is full swimming with a short stroke, not
arms alone. Classifying the exercises is the coach's judgement that principle IV
reserves for him. The packaged Library holds exactly **seventy** of them: 23
Libre, 18 General, 10 Espalda, 10 Pecho, 9 Mariposa.

**He decided on 2026-12-09 that the classification is inside this feature.** He
is given the seventy to mark and his answers ship with it, so this story closes
on real data rather than on an empty field.

**He answered the rest on 2026-12-09, and the 90% stopped being a percentage.**

- **Kick-only work carries fins, except breaststroke kick.** His "90% of the
  time" was "almost always", and the exception is a rule he stated rather than a
  probability: a fin fights the breaststroke kick. So the generator does not roll
  anything — it reads the classification and the style.
- **Arm-only work carries paddles, not fins.** His "lo mismo" meant the same
  pattern with its own implement. No exception was stated for arm-only, so none
  is applied; if one exists it will surface while he marks the seventy, and the
  per-exercise marking can carry "no implement" for any exercise the rule does
  not fit.
- **Nothing in the central block is automatic.** Fins, paddles, small paddles,
  pull buoy and snorkel are what belong there — fins included, even when the
  swimming is full stroke — but he places them himself when he edits. The
  generator writes implements on kick-only and arm-only work and nowhere else.

That makes the whole rule deterministic by construction: it depends on his
classification and on the style, never on a count or a position.

**Why this priority**: It is the largest of the ten and the only one whose first
step is not code. It is last so that the nine that can be finished are not held
behind it.

**Independent Test**: With the seventy classified, generate a session and check
that kick-only work carries fins by a rule that is written down, and that the
same request generated twice gives the same implements.

**Acceptance Scenarios**:

1. **Given** a kick-only exercise in a style other than breaststroke, **When** a
   session is generated with it, **Then** the series carries fins.
2. **Given** a kick-only exercise swum in breaststroke, **When** a session is
   generated with it, **Then** the series carries no fins.
3. **Given** an arm-only exercise, **When** a session is generated with it,
   **Then** the series carries paddles and not fins.
4. **Given** an exercise classified as neither, **When** a session is generated,
   **Then** no implement is invented for it.
5. **Given** a series in the central block that is neither kick-only nor
   arm-only, **When** a session is generated, **Then** it carries no implement,
   and the coach can add one while editing.
6. **Given** the same request twice, **When** sessions are generated, **Then**
   the implements are identical, because nothing here depends on a count, a
   position or chance.

---

### Edge Cases

- What happens to a generated plan that was open in the editor when the app was
  closed, before this feature saved anything?
- What does the coach's Home show when the request count cannot be read because
  there is no connection?
- What happens when his inflection could resolve to two Library exercises in
  different styles — the ambiguity feature 002 already refuses?
- What happens when a synonym he writes collides with the exact name of a
  different Library exercise?
- What happens to a demo month a stranger already chose, built from two
  proposals that were the same month?
- How does a 90% rule behave on the single session where rounding makes 90% and
  100% the same thing?
- What happens when the coach has filled a target style but no target event, now
  that one definition of "complete" has to serve both screens?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A plan produced by the generator MUST be persisted as a draft
  without the coach doing anything to save it, and MUST appear in `Ver Plan`.
- **FR-002**: A persisted generated plan MUST be deletable under the rule feature
  001 already enforces: only a draft, and never a mesocycle that a macrocycle
  points at.
- **FR-003**: A kept-alive HUB destination MUST re-read the lists it shows when
  what they read has changed, so that two destinations never disagree about who
  belongs to the community.
- **FR-004**: The coach's Home MUST show that a join request is waiting, and MUST
  show nothing when none is.
- **FR-005**: A completeness rule for a swimmer's profile MUST be declared once
  and used by every screen that asks whether a profile is complete. That rule is
  **name and category**, by the coach's decision of 2026-12-09.
- **FR-005a**: The target event and the target style MUST NOT be part of the
  profile completeness rule. They belong to the request, where the swimmer
  answers them, and the request screen already asks both.
- **FR-005b**: A generated plan MUST still carry a target style, taken from the
  request, because the audit criteria and the plan aggregation read it.
- **FR-006**: When a swimmer is refused for an incomplete profile, the message
  MUST name only the fields actually missing, and MUST say who fills them.
- **FR-007**: The glossary MUST resolve the coach's inflections to the Library
  entry they mean, while what is stored remains the Library's own spelling, as
  FR-004 of feature 002 requires.
- **FR-008**: An exercise that cannot be resolved to a Library entry MUST be
  reported regardless of the capitalisation it was written in, and MUST NOT be
  removed from the session without a report.
- **FR-009**: The three demo proposals offered for a category MUST differ in what
  is swum, compared series by series.
- **FR-010**: A named accentuated component MUST change what is swum, not only
  the microcycle's name.
- **FR-011**: A control that asserts two plans differ MUST compare what is swum
  and MUST NOT pass on differing descriptions alone.
- **FR-012**: The screen that asks for a diagnosis MUST offer the Library's own
  catalogue of corrected errors, and MUST hand the generator a chosen entry
  rather than prose. The list is built from the exercises' `errorQueCorrige`
  values **and** the terms index, by the coach's decision of 2026-12-09.
- **FR-012a**: Free text MUST be kept as an escape hatch, so a diagnosis the
  catalogue has no entry for can still be stated.
- **FR-013**: The hardness order of the zones MUST have exactly one declaration,
  and reordering or inserting a zone MUST make the suite fail rather than let two
  readers disagree.
- **FR-014**: The Library MUST be able to carry, per exercise, whether it is
  kick-only or arm-only, and that classification MUST come from the coach and
  never be inferred from the exercise's name.
- **FR-014a**: This feature MUST include the coach's classification of **all
  seventy** exercises of the packaged Library, by his decision of 2026-12-09. He
  is given the seventy to mark, and his answers are what ships — the feature does
  not close on an empty field.
- **FR-015**: The generator MUST write fins on a kick-only series, MUST NOT write
  fins when that series is swum in breaststroke, MUST write paddles on an
  arm-only series, and MUST write no implement on anything else, by the coach's
  decisions of 2026-12-09.
- **FR-015a**: The generator MUST remain deterministic in this: the implement
  follows the classification and the style, never a count, a position or chance.
- **FR-015b**: The per-exercise marking MUST be able to say "no implement" for an
  exercise the rule does not fit, so an exception the coach finds while marking
  the seventy does not need a code change.
- **FR-015c**: The implements of the central block MUST stay the coach's to
  place. Fins, paddles, small paddles, pull buoy and snorkel are the ones that
  belong there — fins included even in full stroke — and the generator MUST NOT
  distribute them by itself.
- **FR-016**: `docs/ROADMAP.md` MUST record that 018 was brought forward ahead of
  017 on 2026-12-09, and by whom, because principle VII requires the order to be
  declared there.
- **FR-017**: Where this feature found the roadmap's description of a finding to
  be wrong — findings 3, 5 and the shape of 1 — the roadmap MUST be corrected
  rather than left disagreeing with the code.
- **FR-018**: No visible text of the app changes beyond the messages these
  findings require, because the app is not offered to anyone outside until it is
  complete and working.
- **FR-019**: Every requirement above MUST be measured by a test with a negative
  control that fails when the behaviour is removed, as principle III requires.

### Key Entities

- **A generated plan**: a draft produced by the generator, with the same
  identity, lifecycle and audit a hand-written draft has. What this feature adds
  is that it exists after the screen closes.
- **A profile completeness rule**: the single answer to "can this swimmer be
  given a plan?", today answered differently in two places.
- **A synonym**: an inflection the coach writes that denotes a Library exercise.
  It resolves to the entry; it never replaces the entry's spelling.
- **An exercise classification**: per Library exercise, whether it is kick-only,
  arm-only, or neither. The coach's data, not the software's inference.
- **The zones' hardness order**: one ordering of the seven zones, declared once.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The coach can generate a week, leave the screen, and find that week
  in `Ver Plan` on his next visit, every time.
- **SC-002**: Accepting a swimmer makes her visible in every screen that lists
  swimmers without the coach restarting the app.
- **SC-003**: A waiting join request is visible from the coach's Home without him
  going to look for it.
- **SC-004**: A swimmer with a name and a category reaches the request's
  questions, and the event and style she answers there reach her plan.
- **SC-005**: No refusal message names a field that is already filled.
- **SC-006**: Every exercise the coach writes in his own inflections resolves to
  a Library entry or is reported; none disappears.
- **SC-007**: No two of the three demo proposals for a category are the same
  month, measured series by series.
- **SC-008**: Inserting a zone into the enum makes the suite fail.
- **SC-009**: Generating the same session twice produces identical implements.
- **SC-009a**: All seventy Library exercises carry a kick-only / arm-only /
  neither classification that came from the coach, and none was inferred from a
  name.
- **SC-009b**: A generated session carries fins on every kick-only series except
  breaststroke kick, paddles on every arm-only series, and no implement anywhere
  else.
- **SC-010**: The ten findings of the roadmap's 018 section are each either
  closed or, where the coach's data is still needed, left with what is missing
  written down and nothing guessed in its place.
- **SC-011**: `flutter analyze` is clean and the whole suite passes, with a
  measured negative control for every behaviour this feature adds.

## Assumptions

- **The source of record for findings 1–5 is `docs/ROADMAP.md` and nothing
  else.** The walk of 2026-12-09 that produced them was never written to
  `docs/recorridos/`; the walk stored under that date in that folder is the PWA
  walk of 2026-12-07, whose eleven findings were closed in PR #24. This feature
  does not reconstruct the missing walk document.
- The ten findings are taken as the whole of this feature. Anything else found
  along the way is recorded and not folded in, as the roadmap's own practice has
  been.
- Feature 017 is not touched. The generator still only takes a two-week request;
  asking it for a whole macrocycle stays 017's job. Moving the target event and
  style to the request does not need 017: the request screen asks both questions
  today.
- **The 90% is not a percentage in the code.** He settled it on 2026-12-09: fins
  on kick-only work except breaststroke kick, paddles on arm-only work, nothing
  automatic in the central block. One open detail is left for planning and it is
  small: when a kick-only exercise's own Library style is General and the series
  declares the style it is swum in, the style that decides the breaststroke
  exception is the one the series is swum in, not the catalogue's. This is stated
  as the reading rather than asked, because it is the only reading under which
  his rule means what he said.
- No exception was stated for arm-only work, so none is applied. FR-015b leaves
  room for one without a code change.
- Prices, tier quotas and the paid tiers stay out of the repository, as the
  constitution requires. Nothing here touches them.
- The repository is public by the coach's decision, so no credential, key or
  personal identifier enters it, and nothing is logged that names a person.
- Firestore rules continue to deny by default, and verifiable guardian consent
  continues to gate a minor's data.
- Everything published to GitHub is in English; the app's visible vocabulary
  stays in Spanish.
