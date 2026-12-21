# Feature Specification: The demo does not mix with the real thing

**Feature Branch**: `027-the-demo-does-not-mix`

**Created**: 2026-12-16

**Re-validated**: 2026-12-20, and measuring moved where the mixing happens

**Status**: Ready for planning

**Input**: User description: finding 12 of the coach's walk of the deployed PWA on
2026-12-16, recorded in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`.

## Why this feature exists

His words:

> Si el nadador entra a una comunidad, luego de haber estado sin comunidad y
> haber realizado un mesociclo de demostración, la app debe limpiarle la
> interfaz de los datos de demostración, para que el plan nuevo que solicite o
> los planes que le lleguen no se mezclen con lo que haya de demostración.

Feature 013 gave the free tier a demo month so that someone with no coach is not
sitting in a waiting room.

**The harm is not clutter.** A plan she follows that neither she nor her coach
chose is the app making a training decision, which is what principle IV reserves
for him. He cannot read her progress against a plan he did not write, and she
cannot tell whose plan she is swimming.

## What measuring changed, and it moved the feature to the other side of the app

**The first version of this spec aimed at her screen. Her screen is already
right.** The three features before this one each found their own premise wrong by
measuring, so this one was measured before a line was rewritten.

### Measurement A — which plan is presented, with both seeded at once

Seeding a swimmer with a demo month **and** a coach's plan and asking the rule:

| Situation | What is presented | Carries her month |
|---|---|---|
| Just accepted, mid-month | **The coach's plan** | yes |
| Two days later | **The coach's plan** | yes |
| Accepted, no plan delivered yet | Her demo month, running | yes |
| Month expired, no coach plan | Her demo month, read-only | yes |
| Month expired, coach plan old | **The coach's plan** | yes |

**The coach's plan already wins whenever it covers today.** This is not an
accident of ordering: `quePlanToca` was written for FR-036 of feature 013, it is
a pure function, it is called from exactly one place, and
`la_demostracion_esta_cableada_test.dart` fails if anybody reimplements it.
Feature 013 also already holds that joining does not remove her month (FR-035)
and that leaving does not grant another (FR-037), each with its own test.

**So FR-001, FR-002 and FR-005 of the first version of this spec were already
built, by the feature that created the problem they describe.**

### Measurement B — how the demo is distinguished from the real thing

A demo plan is **not** marked by a field. It is distinguished structurally:

- It lives inside a `MesDeDemostracion`, a different type.
- It is stored in its own collections (`mesesDeDemostracion`), never in `planes`.
- **Its plan's identifier is the swimmer's own identifier**, because no document
  in `planes/` corresponds to it.

That last fact is the hinge of this whole feature, and it is where the mixing
comes from.

### Measurement C — where the two actually mix, and it is his first screen

Answering any session — demo or real — goes through **one** code path, which
stamps the record with `planId` of whatever plan is current. For a demo session
that identifier is **hers**.

The query behind his HUB counter asks for records **by swimmer and not by plan**.
Measured end to end: with a published plan of his delivered to her, and **not one
answer to any of his sessions**, his HUB counts that plan under

> **En uso** — Entregados, y su nadador ya respondió algo

**It is true that she answered something. It is false that she answered his
plan.** The mixing his finding describes is real, and it is on the first screen
he opens, not on hers.

The same query shape carries pain reports: a molestia she recorded while training
her demo month reaches him with nothing saying when it was.

### Measurement D — joining is an observable moment

Her profile already carries `miembroDesde`, written by the server when she is
accepted. **Anything dated before it is from before she was his.** This feature
needs no new field to draw the line.

### What her side still lacks

While the demo month is running and is what she is shown, **nothing says it is
the demo**. The existing notice speaks only when the month is nearly over or has
ended — deliberately, because an always-on banner stops being read. So she can be
training the demo with no label anywhere, which is FR-003's half that is real.

## The question above this feature, answered on 2026-12-20

He said «limpiar». The constitution says the opposite about deleting:

> Al terminar el mes, lo generado pasa a **solo lectura**, igual que al vencer
> una suscripción.

and principle VI reads expiry as the least destructive option: read-only, **not**
deleted and not held hostage. Principle V makes her training record hers.

So «limpiar» had two readings, and they are not equivalent:

| Reading | What it does | What it costs |
|---|---|---|
| **Set aside** | The demo stops being presented as her current plan; it stays reachable as what she trained | Nothing is lost; she can still see her own history |
| **Delete** | The demo and its records are removed | Contradicts the constitution's read-only rule and takes away a record of her own training |

**Asked and answered on 2026-12-20: set aside, not delete.** He chose this over
deleting outright and over setting aside now and deciding deletion later. **No
amendment is needed and this spec is not waiting on one.** The table stays because
it records why, not because the choice is still open.

**Asked and answered the same day**: a molestia she reported during the demo month
**does** reach her new coach, **labelled** as being from before she joined. A pain
report is about her body, not about a plan, and hiding it would be the app
deciding what he does not need to know.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - His counters stop crediting a plan he did not write (Priority: P1)

The coach's HUB tells him which of his delivered plans are being trained. A plan
counts as in use when the swimmer answered **his** sessions, not when she answered
anything at all.

**Why this priority**: It is the measured defect, on the first screen he opens,
and it is the half of his finding that is still untrue today.

**Independent Test**: Seed a swimmer who answered only demo sessions, deliver her
a plan, and read his HUB counter.

**Acceptance Scenarios**:

1. **Given** a swimmer who answered only her demo month, **When** he delivers her
   a plan and opens his HUB, **Then** that plan is **not** counted under «En uso».
2. **Given** the same swimmer, **When** she answers one session of his plan,
   **Then** it is counted under «En uso».
3. **Given** a swimmer who never trained a demo, **When** she answers his plan,
   **Then** the count is exactly what it is today — this changes no case that
   does not involve a demo.
4. **Given** a swimmer who answered her demo month and whose coach has delivered
   nothing, **When** he opens his HUB, **Then** no plan of his is credited to her
   activity.

### User Story 2 - What is hers stays hers, and says what it is (Priority: P1)

What she trained during the demo month stays readable and is labelled as the demo
wherever it appears — to her and to him.

**Why this priority**: Same priority as story 1 and inseparable from it. A story 1
built by hiding or discarding demo records would pass story 1's tests and break
the constitution.

**Independent Test**: After joining, count her demo sessions and answers, and
check every place they appear for a label.

**Acceptance Scenarios**:

1. **Given** she joined a community, **When** she looks for what she trained
   before, **Then** the demo month's sessions and her answers are still there,
   marked as the demo.
2. **Given** she joined a community, **When** her data is exported under Ley 1581,
   **Then** the demo month and its records are included — they are her training.
3. **Given** the demo month is running and is what she is shown, **When** she
   opens the app, **Then** it says that what she is training is her trial month.
4. **Given** she reported a molestia during her demo month, **When** her new coach
   reads it, **Then** it reaches him and is identified as being from before she
   joined.

### User Story 3 - Her coach is not shown the demo as his own work (Priority: P2)

Reading his new swimmer's progress, the coach sees what he planned. Nothing from
the demo month is folded in as though he had written it.

**Why this priority**: P2 because measuring showed the reading itself is already
clean — the demo lives in collections the reading never queries, and records are
fetched per plan through its lineage. What is left is confirming it stays that
way and labelling what does cross.

**Independent Test**: With a swimmer who trained a demo and then joined, open his
reading of her and confirm what is attributed to him.

**Acceptance Scenarios**:

1. **Given** a swimmer who trained a demo before joining, **When** her coach reads
   her progress, **Then** no demo session is presented as his plan.
2. **Given** the same, **When** anything of the demo appears at all, **Then** it is
   identified as training from before she joined.
3. **Given** a swimmer who never trained a demo, **When** he reads her progress,
   **Then** nothing about a demo appears — the distinction is not drawn where it
   does not apply.

### Edge Cases

- She joins **while** a demo session is answered-but-unsent. The answer must not
  be lost and must not be credited to the coach's plan.
- She joins before the demo month ends. Its remaining sessions stop being offered
  as current — already true — and are not retroactively marked as completed.
- She requests a plan and it has not arrived. A waiting state, which is the
  distinction feature 011 established between «no hay» and «todavía no se sabe».
- She joins a second community later. Nothing of the first coach's plan is demo
  data and nothing here applies to it.
- A swimmer whose demo plan identifier collides with a real plan identifier.
  It cannot happen — the demo's identifier is hers — but the rule must be stated
  so nobody later introduces a demo plan into `planes/`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A delivered plan MUST be counted as in use only when the swimmer
  answered a session **of that plan**. Answers to her demo month MUST NOT credit
  any plan of his.
- **FR-002**: The demo month's sessions and her answers MUST NOT be deleted. The
  constitution requires generated demo content to become read-only rather than
  disappear, and principle V makes her training record hers.
- **FR-003**: Demo content that is visible MUST be identifiable as the demo
  wherever it is shown, to her and to him — including while the month is running
  and is what she is being shown.
- **FR-004**: A molestia reported during the demo month MUST still reach her
  coach, and MUST be identified as being from before she joined.
- **FR-005**: Which plan is current MUST stay decided in one place. This feature
  MUST NOT introduce a second answer to «what is she training»; the existing rule
  is widened if it needs to be, never copied.
- **FR-006**: The coach's reading of a swimmer MUST NOT attribute demo sessions to
  his own plan.
- **FR-007**: An answer to a demo session that has not yet been sent MUST NOT be
  lost when she joins, and MUST NOT be sent as an answer to the coach's plan.
- **FR-008**: A swimmer's data export MUST continue to include the demo month and
  its records.
- **FR-009**: Joining MUST NOT end or alter her membership state in any other way.
  Principle VI is explicit that expiry does not end a membership, and the same
  restraint applies here: this feature changes what is presented and what is
  counted, not what she belongs to.
- **FR-010**: Leaving or being removed from a community MUST NOT reinstate the
  demo as her current plan. Already held by feature 013's FR-037; restated here so
  this feature's changes are measured against it.
- **FR-011**: The demo's plan MUST NOT be written into the collection of real
  plans. Its identifier is the swimmer's, and the separation this feature relies
  on is structural.

### Key Entities

- **Demo month**: existing, from feature 013. Stored apart, carrying a plan whose
  identifier is the swimmer's. Not changed by this feature.
- **Membership**: existing, from feature 012. Its `miembroDesde` is read here as
  the line between before and after. Not written by this feature.
- **Session record**: existing. Already carries the plan identifier that makes
  FR-001 answerable; this feature reads it where today it is ignored.
- **The current plan**: not a new entity. The existing single decision, which
  FR-005 requires stays single.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A coach whose swimmer answered only her demo month sees **zero** of
  his plans counted as in use, proven by a test that seeds exactly that.
- **SC-002**: After joining, everything she trained during the demo is still
  retrievable, proven by counting her sessions and answers before and after rather
  than by inspection.
- **SC-003**: Nothing of the demo is presented without being identifiable as the
  demo, including while the month is running.
- **SC-004**: Her Ley 1581 export after joining contains the demo month, proven by
  a test.
- **SC-005**: Removing the single «what is she training» decision and substituting
  a local one makes a test fall.
- **SC-006**: Restoring the unfiltered «who has answered» query makes a test fall.
  It does not today, which is why this feature exists.
- **SC-007**: The walk he described — no community, demo mesocycle trained, then
  joining — is completed end to end and written up in `docs/recorridos/`, **or**
  the step that cannot be walked is named with its reason.

## Assumptions

- **«Limpiar» means set aside, not delete.** Decided 2026-12-20. It is what the
  constitution already required, so no amendment is involved.
- **A demo-month molestia reaches him, labelled.** Decided 2026-12-20.
- **The trigger is joining, not requesting.** She can request a plan before being
  accepted; until she is accepted she has no coach, so the demo is still the only
  thing she has to train. His sentence says «si el nadador entra a una comunidad».
- **This feature presents and counts; it does not write her membership or her
  plans.**
- **`miembroDesde` is sufficient to draw the line**, measured in D. No new field.

## Dependencies

- Feature 013 for the demo month, its read-only transition, and the precedence
  rule this feature must not duplicate.
- Feature 012 for membership and for the per-coach filtering the counting queries
  already carry.
- Feature 011 for the distinction between «there is none» and «it is not known
  yet».
- Feature 023 task A6, which made joining answer at all.

## Known obstacle to the walk

The walk of feature 026, on 2026-12-17, recorded that **a swimmer the coach
creates from «Nuevo perfil» never enters his own list**: the save omits
`comunidadId` by design, since feature 012 made membership server-written, and
the list filters on it — with no screen anywhere in the coach's app that enrols
her. It is written up in
`docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md`, section 1.

**So the trigger of this feature cannot today be reached end to end through the
app's own screens.** This spec does not assume it can. SC-007 allows the walk to
name the step it cannot take, and fixing enrolment is not in this feature's scope.

## Out of scope

- Findings 5, 10 and 11 — reading a plan before signing it. Feature 024.
- Findings 1 and 2 — what a session's words mean. Feature 025.
- Finding 3 — the order of sessions in Análisis. Feature 026.
- Deleting demo data, settled against on 2026-12-20.
- Building the missing enrolment door, named above as an obstacle.
- Anything about charging, tiers or limits.
