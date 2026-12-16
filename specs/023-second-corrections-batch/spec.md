# Feature Specification: The second corrections batch

**Feature Branch**: `023-second-corrections-batch`

**Created**: 2026-12-15

**Status**: Draft

**Input**: The coach's own walk of the app on 2026-12-15. Nine findings, in his
words first, in `docs/recorridos/2026-12-15-los-nueve-hallazgos-del-entrenador.md`.
One of them (his finding 8) was fixed inside feature 017 as A4, because the
collision only existed since that feature opened the generator door. **This
feature carries the other eight.**

## Why this batch exists

Feature 018 was the first corrections batch, built from ten findings of his.
This is the second, and it has the same shape for the same reason: **the only
person who knows what the methodology was meant to do is him**, and he finds
things no walk by the person who wrote the code ever finds.

Six of the eight have their cause located in the code already, and one of those
is proven by a test that fails today. Two are not diagnosed, and this spec says
so by name rather than pretending otherwise.

**Three of the eight are the same defect the project keeps meeting**: one fact
has two homes or two spellings, and the writer and the reader each know only
one. Counting the category one, this is its eleventh appearance.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - What he signs stays signed (Priority: P1)

The coach approves a plan. It becomes approved, and if it cannot, the screen
tells him why.

**Why this priority**: Nothing else he does lands. He approved from two
different screens and the plans stayed in draft, and neither screen said a word
about it. A coach who cannot sign cannot deliver.

**Independent Test**: Approve a plan and read its state back from storage.

**Acceptance Scenarios**:

1. **Given** a draft plan that the audit allows, **When** the coach approves it
   from the plan list, **Then** its stored state is approved, with its
   methodology version and approval date stamped.
2. **Given** the same plan, **When** he approves it from the generator's queue,
   **Then** the result is identical — the door he used does not change the
   outcome.
3. **Given** a plan the audit refuses, **When** he tries to approve it,
   **Then** the screen names what is blocking it and the plan stays in draft.
   **A button that does nothing and does not say why is a defect on its own**,
   whatever the underlying cause turns out to be.

### User Story 2 - Whoever signs up can ask, and whoever has no coach is told (Priority: P2)

A swimmer who completed onboarding and belongs to a community can request a
training plan. One who belongs to no community is told so plainly, instead of
being allowed to send a request nobody will ever see.

**Why this priority**: Both halves are broken today and they fail in opposite
directions. A stranger with no coach sends requests into the void and the app
answers «Esperando a tu entrenador». A real swimmer who filled in everything is
refused because the app cannot read back her own category.

**Independent Test**: Two accounts — one in a community, one not — and the
request screen for each.

**Acceptance Scenarios**:

1. **Given** a swimmer who chose her level during onboarding, **When** she
   opens the request screen, **Then** she can ask, and she is not told her
   record is incomplete.
2. **Given** a swimmer who belongs to no community, **When** she opens the
   request screen, **Then** she is told no coach is reading yet and **no
   request can be sent**.
3. **Given** a record stored before this fix, with the category written in the
   spelling the app could not read, **When** it is read now, **Then** the
   category is recovered and she is not asked to set it again.

### User Story 3 - An adult the coach enrols is not treated as a minor (Priority: P3)

The coach records a swimmer's age when he enrols her, and an adult's plan is
delivered without waiting for a guardian who does not exist.

**Why this priority**: The consent gate is doing exactly what it should —
without an age and without a declaration, it holds, and the reason is written
into it. What is missing is the field that feeds it.

**Independent Test**: Enrol an adult and deliver her a plan.

**Acceptance Scenarios**:

1. **Given** the coach is filling in a new swimmer, **When** he reaches the
   record, **Then** he can record her date of birth, or record that she has
   declared herself of age.
2. **Given** an adult recorded either way, **When** a plan is delivered to her,
   **Then** nothing is held waiting for a guardian.
3. **Given** a minor, **When** a plan is delivered, **Then** it is still held
   until the guardian consents. **The age rule itself does not change.**

### User Story 4 - A plan has somebody, or it can be removed (Priority: P4)

A plan cannot be delivered without a swimmer to deliver it to, and any plan can
be deleted with its cost stated.

**Why this priority**: He found plans published and delivered pointing at
nobody, and no way to remove them. The system already knew that state existed
and merely made it invisible.

**Independent Test**: Try to deliver an unassigned plan; delete a delivered one.

**Acceptance Scenarios**:

1. **Given** an approved plan with no swimmer assigned, **When** delivery is
   attempted, **Then** it is refused and the screen says a plan is delivered to
   somebody, not to nobody.
2. **Given** any plan in any state, **When** he chooses to delete it, **Then**
   he is first told what is being lost — how many sessions, whether it has been
   delivered, and whether she has already swum any of it — and nothing is
   deleted until he confirms.
3. **Given** he declines the confirmation, **Then** the plan is untouched.

### User Story 5 - The app warns instead of refusing, with his own paces (Priority: P5)

A session the coach declares is generated, and if the category's volume does
not fit the minutes, the app says so and how much does fit, and lets him
decide.

**Why this priority**: His words: «debe ser más flexible para aprobar». A
60-minute precompetitive session was refused outright because an estimate
nobody had ever checked said it needed 72.

**Independent Test**: Request a 60-minute precompetitive session.

**Acceptance Scenarios**:

1. **Given** a 60-minute precompetitive request, **When** he generates,
   **Then** it generates.
2. **Given** a request whose declared minutes cannot hold the category's
   minimum volume, **When** he generates, **Then** he is warned, told **how
   much volume does fit in those minutes**, and allowed to continue.
3. **Given** he continues anyway, **Then** the plan records that he was told
   and decided.

### User Story 6 - The swimmer says when she competes (Priority: P6)

A swimmer whose competition is not two, four, eight or twelve weeks away can
still say when it is.

**Why this priority**: His words: «Si la fecha de competencia no está en
ninguna de esas opciones que ofrece la app entonces deja al nadador sin
opciones.» He has a day picker on his own screen; she does not.

**Independent Test**: Request a plan for a competition six weeks out.

**Acceptance Scenarios**:

1. **Given** the request screen, **When** she wants a date none of the
   shortcuts covers, **Then** she can give the exact day.
2. **Given** the four shortcuts, **Then** they still work as shortcuts.
3. **Given** she does not know, **Then** «No lo sé» still works and the coach
   still decides.

### User Story 7 - Onboarding does not hide its own button (Priority: P7)

Someone setting their date of birth during onboarding can still reach
«Continuar» afterwards.

**Why this priority**: It stops a first-time user dead, on the screen that
decides whether they ever become a user. It is last only because it is **not
reproduced yet** and may be smaller than it looks.

**Independent Test**: Walk onboarding on the web and on the phone, entering the
date through the edit button, which is how he hit it.

**Acceptance Scenarios**:

1. **Given** the birth-date step, **When** the picker is opened through the
   edit button and closed, **Then** «Continuar» is reachable.
2. **Given** the same step on a phone, **Then** the same holds.

### Edge Cases

- A record stored with the old category spelling, read after this change.
- A record stored with the **new** spelling, read by anything that still
  expects the old one.
- A swimmer who belongs to a community whose membership has ended.
- A swimmer with no date of birth and no declaration — still a minor, by the
  rule that does not change.
- Deleting a plan that belongs to a macrocycle: the sentence feature 017 shows
  on the structure screen stops being true the moment this ships.
- Deleting a plan a swimmer has already swum part of.
- A request whose declared minutes hold **more** than the category's maximum
  volume, not less.
- A 50 m pool, where the estimate has never looked at the pool at all.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST store and read a swimmer's category using one
  spelling, so that a category chosen during onboarding is readable afterwards.
- **FR-002**: Reading MUST recover a category stored in the earlier spelling,
  so that no existing swimmer has to set hers again.
- **FR-003**: The category round trip MUST be verified for **every** category,
  not one: two of the five survive today by a coincidence of spelling, so a
  check using one of those would prove nothing.
- **FR-004**: A swimmer who belongs to no community MUST NOT be able to send a
  training request, and MUST be told that no coach is reading yet.
- **FR-005**: A swimmer who belongs to a community and whose record is complete
  MUST be able to send one.
- **FR-006**: The coach's swimmer record MUST be able to carry a date of birth
  and a declaration of adulthood.
- **FR-007**: The rule deciding whether a guardian is required MUST NOT change.
  Where it holds today for lack of information, it holds because the
  information is missing, and this feature supplies it.
- **FR-008**: Approving a plan MUST result in a stored approved state, from
  every screen that offers approval.
- **FR-009**: When approval is refused, the screen MUST say what refused it.
- **FR-010**: The cause of the approval regression MUST be **measured**, not
  assumed. If the measurement contradicts the stated hypothesis, the
  contradiction is recorded and the hypothesis is abandoned.
- **FR-011**: Delivering a plan MUST require a swimmer assigned to it.
- **FR-012**: Any plan MUST be deletable, in any state.
- **FR-013**: Before deleting, the system MUST state what is lost: the number
  of sessions, whether it has been delivered, and whether the swimmer has
  recorded anything against it.
- **FR-014**: Declining the deletion MUST leave everything untouched.
- **FR-015**: A session volume that does not fit the declared minutes MUST warn
  rather than refuse.
- **FR-016**: That warning MUST state how much volume fits in the declared
  minutes, not only that the minimum does not.
- **FR-017**: A plan generated past that warning MUST record that it was
  generated past it.
- **FR-018**: The estimated pace MUST use the values he confirmed on
  2026-12-15: Iniciación 25, Tecnificación 35, Precompetitivo 50, Competitivo
  65, Alto Rendimiento 75 metres per minute.
- **FR-019**: Where those values live MUST state, in his words, that they are
  **effective swimming time** and that explanation time is on top of them.
- **FR-020**: The estimate MUST take the pool length into account, and MUST
  state that this remains an assumption of ours rather than a rule of his
  methodology.
- **FR-021**: A swimmer MUST be able to give an exact competition date, and the
  existing shortcuts MUST keep working.
- **FR-022**: Onboarding MUST keep its continue control reachable after the
  date picker closes, on web and on a phone.

### Key Entities

- **Swimmer record** — gains a date of birth and a declaration of adulthood on
  the coach's side; its category becomes readable again.
- **Plan** — its delivery gains a precondition (a swimmer), and its deletion
  loses one (any state).
- **Pace estimate** — gains the pool length and his confirmed numbers, and
  keeps its standing declaration that it is an assumption of ours.
- **Request validation** — the volume-versus-minutes check moves from refusing
  to warning.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A swimmer who completes onboarding choosing any of the five
  categories can request a plan immediately afterwards, without being told
  anything is missing.
- **SC-002**: A person with no coach cannot send a request, and the screen says
  why.
- **SC-003**: An adult the coach enrolled receives a delivered plan with no
  guardian step.
- **SC-004**: A plan approved from either screen reads back as approved.
- **SC-005**: No plan can be delivered to nobody.
- **SC-006**: Every plan can be deleted, and no deletion happens without the
  cost being shown first.
- **SC-007**: A 60-minute precompetitive session generates.
- **SC-008**: A swimmer can request a plan for a competition six weeks away.
- **SC-009**: Onboarding can be completed end to end on a phone and on the web,
  entering the date through the edit button.
- **SC-010**: Every control declared for this batch is **observed failing**, or
  is named as not measured and why. Feature 017 closed at seven of eleven and
  named the four; this one does the same rather than reporting a number it did
  not earn.

## Assumptions

- **Existing categories are recovered by reading, not by migration.** The
  stored value is intact; only the reader was looking for a different spelling.
  Accepting both on read heals every existing record with no data rewrite,
  which is the least destructive option and the one that costs him nothing.
- **The pool factor is small and is written down as such.** Short course is
  **faster**, because there are twice as many push-offs, so taking the pool
  into account makes a 50 m pool ask for slightly **more** minutes, not fewer —
  around 2%, which is under a minute on a 36-minute session. This was stated to
  him when he asked for it. What unblocks his 60-minute session is FR-015, not
  this.
- **He chose to be able to delete delivered plans**, after being told it can
  leave a swimmer without the plan she was following. FR-013 exists so that it
  never happens blindly.
- **The approval regression has a named suspect and no diagnosis.** Approval
  asks the audit for impediments first and leaves the plan in draft if there
  are any; feature 015 introduced the composite repetition, a shape of
  repetition that did not exist when the criteria were written. FR-010 makes
  measuring it a requirement rather than a hope.
- **The onboarding layout bug is not reproduced.** It is specified by what it
  must not do, not by a cause.
- **Every UI check asserts that what it is about to inspect exists.** Feature
  017 ended with a control that passed over an empty screen, which is
  indistinguishable from passing because the code is right. That lesson is
  carried here as a standing rule for this batch.

## Out of Scope

- **The floating button covering a name** in the generator's swimmer list, and
  **confirming that A4 resolved the late incomplete-record message**. Both live
  in files feature 017 created; they belong to that feature.
- **A derived week producing no session.** A 14-week macrocycle yields 13
  microcycles and 39 sessions where the arithmetic says 14 and 42, and the
  reason stays inside the derivation's own warnings. That belongs to feature
  009 and needs a decision of its own: either the derivation stops losing the
  week, or it says out loud which week it dropped and why. It is why feature
  017's FR-014 had to say «hasta 42».
- **Any change to the age rule, the consent gate's refusal, or the audit's
  criteria.** Three of this batch's findings look like rules behaving wrongly
  and are not: they are rules behaving correctly on information nobody gave
  them.
