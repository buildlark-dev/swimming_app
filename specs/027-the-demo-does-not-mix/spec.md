# Feature Specification: The demo does not mix with the real thing

**Feature Branch**: `027-the-demo-does-not-mix`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: finding 12 of the coach's walk of the deployed PWA on
2026-12-16, recorded in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`.

## Why this feature exists

His words:

> Si el nadador entra a una comunidad, luego de haber estado sin comunidad y
> haber realizado un mesociclo de demostración, la app debe limpiarle la interfaz
> de los datos de demostración, para que el plan nuevo que solicite o los planes
> que le lleguen no se mezclen con lo que haya de demostración.

Feature 013 gave the free tier a demo month so that someone with no coach is not
sitting in a waiting room. It works. What it does not do is stand aside when a
real coach arrives. A swimmer who trained a demo mesocycle and then joins a
community has both on screen at once, and nothing says which is which.

**The harm is not clutter.** A plan she follows that neither she nor her coach
chose is the app making a training decision, which is what principle IV reserves
for him. He cannot read her progress against a plan he did not write, and she
cannot tell whose plan she is swimming.

## The question this feature has to answer first, and why it is not mine to answer

He said «limpiar». The constitution says the opposite about deleting:

> Al terminar el mes, lo generado pasa a **solo lectura**, igual que al vencer
> una suscripción.

and principle VI's reading of expiry is that it is the least destructive one:
read-only, **not** deleted and not held hostage. A demo month that she trained is
also her own record of her own training — what she swam, on which days, with what
she answered — and principle V makes her data hers.

So «limpiar» has two readings, and they are not equivalent:

| Reading | What it does | What it costs |
|---|---|---|
| **Set aside** | The demo stops being presented as her current plan; it stays reachable as what she trained | Nothing is lost; she can still see her own history |
| **Delete** | The demo and its records are removed | Contradicts the constitution's read-only rule and takes away a record of her own training |

**This spec is written for the first reading**, and that is not a preference: it
is what the constitution already requires, and changing it would need an
amendment rather than a feature. If he wants deletion, that is a constitutional
decision and this spec is revised after it, not before.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Joining a community puts the demo behind her (Priority: P1)

A swimmer who trained a demo month joins a coach's community. From that moment
the app presents the coach's plan as what she trains, and the demo is no longer
offered as her current plan.

**Why this priority**: It is the finding. Everything else here is about not
destroying anything while doing it.

**Independent Test**: Seed a swimmer with a trained demo month, accept her into a
community, and confirm what her Home presents as current.

**Acceptance Scenarios**:

1. **Given** a swimmer with a demo month and no community, **When** her coach
   accepts her, **Then** the demo stops being presented as her current plan.
2. **Given** she has joined and her coach has not delivered a plan yet, **When**
   she opens the app, **Then** it says she is waiting for her coach's plan — not
   that she has no plan, and not the demo's next session.
3. **Given** her coach has delivered a plan, **When** she opens the app, **Then**
   that plan is what she trains, with no demo session mixed into it.
4. **Given** she joined and then left or was removed, **When** she opens the app,
   **Then** the demo is **not** silently reinstated as her current plan. Leaving a
   community is not starting a demo.

### User Story 2 - Nothing of hers is destroyed (Priority: P1)

What she trained during the demo month — the sessions and what she answered —
stays hers and stays readable.

**Why this priority**: Same priority as story 1 and inseparable from it. A story 1
built by deletion would pass story 1's tests and break the constitution.

**Independent Test**: After joining, confirm the demo's sessions and her answers
are still retrievable.

**Acceptance Scenarios**:

1. **Given** she joined a community, **When** she looks for what she trained
   before, **Then** the demo month's sessions and her answers are still there,
   marked as the demo.
2. **Given** she joined a community, **When** her data is exported under Ley 1581,
   **Then** the demo month and its records are included — they are her training.
3. **Given** she joined a community, **When** anything of the demo is presented,
   **Then** it is labelled as the demo and never as her coach's plan.

### User Story 3 - Her coach is not shown the demo as his own work (Priority: P2)

The coach reading his new swimmer's progress sees what he planned. The demo month
is not folded into his analysis as though he had written it.

**Why this priority**: It is the other half of the mixing, from his side. P2 only
because he can currently tell the difference by reading dates, with effort.

**Independent Test**: With a swimmer who trained a demo and then joined, open the
coach's reading of her and confirm what is attributed to him.

**Acceptance Scenarios**:

1. **Given** a swimmer who trained a demo before joining, **When** her coach reads
   her progress, **Then** the demo's sessions are not presented as his plan.
2. **Given** the same, **When** he reads her progress, **Then** if the demo appears
   at all it is identified as training from before she joined.
3. **Given** a swimmer who never trained a demo, **When** he reads her progress,
   **Then** nothing about a demo appears — the distinction is not drawn where it
   does not apply.

### Edge Cases

- She joins **while** a demo session is in progress or answered-but-unsent. The
  answer must not be lost and must not arrive attributed to the coach's plan.
- She joins before the demo month ends. The month's remaining sessions stop being
  offered as current; they are not retroactively marked as completed.
- She requests a plan from her new coach and it has not arrived. This is a waiting
  state and must read as one, which is the distinction feature 011 established
  between «no hay» and «todavía no se sabe».
- She is accepted into a community and the acceptance is only partly applied —
  the server's own guarantee makes this impossible, but if it happened the app
  must not claim she belongs while also not presenting a plan.
- She joins a second community later. Nothing of the first coach's plan is demo
  data and nothing here applies to it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: When a swimmer joins a community, the demo month MUST stop being
  presented as her current plan.
- **FR-002**: The demo month's sessions and her answers to them MUST NOT be
  deleted. The constitution requires generated demo content to become read-only
  rather than disappear, and principle V makes her training record hers.
- **FR-003**: Demo content that remains visible MUST be labelled as the demo
  wherever it is shown, to her and to her coach.
- **FR-004**: After joining and before a plan arrives, the app MUST present a
  waiting state, distinct both from «she has no plan» and from the demo's next
  session.
- **FR-005**: Leaving or being removed from a community MUST NOT reinstate the
  demo as her current plan.
- **FR-006**: The coach's reading of a swimmer MUST NOT attribute demo sessions to
  his own plan.
- **FR-007**: An answer to a demo session that has not yet been sent MUST NOT be
  lost when she joins, and MUST NOT be sent as an answer to the coach's plan.
- **FR-008**: A swimmer's data export MUST continue to include the demo month and
  its records.
- **FR-009**: Which plan is current MUST be decided in one place. Setting the demo
  aside MUST NOT introduce a second answer to «what is she training», which is the
  defect this project has closed twelve times.
- **FR-010**: Joining MUST NOT end or alter her membership state in any other way.
  Principle VI is explicit that expiry does not end a membership, and the same
  restraint applies here: this feature changes what is presented, not what she
  belongs to.

### Key Entities

- **Demo month**: existing, from feature 013. Its lifecycle gains one more
  transition — she joined — alongside the existing one — the month ended. Both
  lead to the same place: read-only.
- **Membership**: existing, from feature 012. Read here as the trigger. Not
  written by this feature.
- **The current plan**: not a new entity. The existing decision about what she
  trains, which FR-009 requires stays single.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A swimmer who trained a demo month and then joined a community sees
  exactly one thing presented as her current training, and it is her coach's.
- **SC-002**: After joining, everything she trained during the demo is still
  retrievable, and a test proves it by counting her sessions and answers before and
  after.
- **SC-003**: Nothing of the demo is ever presented unlabelled after she joins.
- **SC-004**: Her Ley 1581 export after joining contains the demo month, proven by
  a test rather than by inspection.
- **SC-005**: Removing the single «what is she training» decision and substituting
  a local one makes a test fall.
- **SC-006**: The walk he described — no community, demo mesocycle trained, then
  joining — is completed end to end and written up in `docs/recorridos/`.

## Assumptions

- **«Limpiar» means set aside, not delete**, because the constitution already
  requires read-only rather than removal and principle V makes her training record
  hers. **This is governance, not a guess.** Deletion would need an amendment
  first; the spec is revised after that, not before.
- **The trigger is joining, not requesting.** She can request a plan from a coach
  before being accepted; until she is accepted she has no coach, so the demo is
  still the only thing she has to train. His sentence says «si el nadador entra a
  una comunidad».
- **This feature presents; it does not write her membership or her plans.**

## Dependencies

- Feature 013 for the demo month and its read-only transition.
- Feature 012 for membership, which is the trigger.
- Feature 011 for the distinction between «there is none» and «it is not known
  yet», which FR-004's waiting state relies on.
- Feature 023 task A6, which made joining answer at all — before it, joining said
  nothing back and showed nothing pending, so there was no moment at which this
  feature's trigger was visible to her.

## Out of scope

- Findings 5, 10 and 11 — reading a plan before signing it. Feature 024.
- Findings 1 and 2 — what a session's words mean. Feature 025.
- Finding 3 — the order of sessions in Análisis. Feature 026.
- Deleting demo data, which needs a constitutional decision first.
- Anything about charging, tiers or limits. The demo month's existence is
  settled by the constitution; this feature is only about what happens when a
  coach arrives.
