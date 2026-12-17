# Feature Specification: Análisis leads with today

**Feature Branch**: `026-analysis-leads-with-today`

**Created**: 2026-12-16

**Re-validated**: 2026-12-17 — **measuring reversed this spec's premise**, and his
decision on the remaining future sessions was asked for and answered. See
«What measuring changed» below.

**Status**: Ready for planning

**Input**: User description: finding 3 of the coach's walk of the deployed PWA on
2026-12-16, recorded in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`.

## Why this feature exists

His words:

> En análisis debería mostrarse en orden invertido las sesiones, que la primera
> que uno encuentre sea la de hoy o la próxima.

Análisis is where the coach reads what his swimmers answered after training. The
session he actually wants — the one that just happened, or the one about to — is
not the one he finds first.

## What measuring changed, 2026-12-17

**This spec said Análisis leads with the oldest session. It does not, and the
truth is the opposite.** The original text read «It currently leads with the
oldest session of the plan» and «A plan of twelve sessions buries today's behind
eleven». Both were written from his phrase «orden invertido» without looking.

Measured on the live reading with past, present and future seeded, `hoy` =
2026-12-17:

| Position | Session |
|----------|---------|
| 1 | three months ahead |
| 2 | one month ahead |
| 3 | three days ahead |
| **4** | **today's** |
| 5 | a week ago |
| 6 | two weeks ago |
| 7 | no date |

Análisis **already sorts descending by date**, and has since feature 010 — the
reading carries the intent in writing: «lo que acaba de nadar es lo primero que
el entrenador quiere leer», with an undated session deliberately last. The
screen does not reorder what it receives.

### So the reversal is already there, and the reversal is the defect

This is the heart of the feature, and it inverts what the spec previously said
the risk was.

The original spec identified a trap: that «orden invertido» and «la de hoy o la
próxima» are different instructions, and that a plain reversal would satisfy the
first while failing the second. **That trap is not a future implementation risk.
It is the shipped behaviour, and the app fell into it before this feature
existed.** His first clause asks for something already done; his second clause is
the correction *to* it.

The consequence is concrete, and it is why this is not a cosmetic ordering
question: a swimmer mid-macrocycle has most of her sessions still ahead of her.
With a 39-session macrocycle in week two, every upcoming session sits above the
one he is looking for, and the whole top of the screen is training that has not
happened yet.

**A test that only checks the list is reversed would pass today, over the
defect.** The inherited test that guards the current order
(`las sesiones vienen de la más reciente a la más antigua`) seeds three dates
that are all in the past — the one case where descending and correct agree. That
is why it has been green while the defect was live.

## His decision of 2026-12-17: the remaining future sessions

Asked where the rest of the upcoming sessions go once today's leads, he chose:
**collapsed, counted and expandable** — a single line such as «otras 35 sesiones
programadas» that opens when he taps it. He chose it over placing them
unexpanded at the end, over placing them chronologically right behind the
leader, and over not showing them at all.

**This makes the feature larger than an ordering change**: it adds a control to
the screen that was not there. The note on this feature's size at the end of
this spec has been corrected accordingly.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The session he wants is the first one he sees (Priority: P1)

The coach opens Análisis for a swimmer and the first session presented is today's
if there is one, or the next one if there is not. The sessions whose date has
already passed follow, most recent first.

**Why this priority**: It is the finding. Without it the feature does nothing.

**Independent Test**: Seed a plan with past, present and future sessions, open
Análisis, and confirm which session is first.

**Acceptance Scenarios**:

1. **Given** a plan with a session dated today, **When** he opens Análisis,
   **Then** today's session is the first one presented.
2. **Given** a plan whose sessions are all in the future, **When** he opens
   Análisis, **Then** the nearest upcoming session is first — **not the
   furthest, which is what it does today**.
3. **Given** a plan whose sessions are all in the past, **When** he opens
   Análisis, **Then** the most recent one is first.
4. **Given** a plan with sessions on both sides of today and none on it, **When**
   he opens Análisis, **Then** the nearest upcoming one is first and the ones
   whose date has passed follow, most recent first.
5. **Given** any of the above, **When** he counts what is on screen, **Then** the
   same sessions are present as before this feature — reordering MUST NOT drop or
   add one.

### User Story 2 - Which one is today's is visible, not inferred from position (Priority: P2)

The session that is today's, or the next one, is marked as such where it is
presented, so he does not have to read a date to know why that one is at the top.

**Why this priority**: Position alone is ambiguous. P2 because the order is the
fix and this makes the order legible.

**Independent Test**: With a plan containing today's session, confirm it carries a
marking the others do not.

**Acceptance Scenarios**:

1. **Given** a plan with a session dated today, **When** Análisis presents it,
   **Then** that session is marked as today's.
2. **Given** a plan with no session today, **When** Análisis presents the nearest
   upcoming one first, **Then** it is marked as the next one rather than as
   today's. Calling a future session «hoy» would be the app stating something
   false.
3. **Given** a session whose date has passed, **When** it is presented,
   **Then** it carries neither marking.

### User Story 3 - The rest of what is scheduled is counted, not spread (Priority: P3)

The upcoming sessions other than the leading one are presented as one collapsed
line that says how many there are, and opens to show them.

**Why this priority**: P3 because US1 and US2 already put the right session in
front and say why it is there. This stops the ones he is not reading from
pushing the ones he is reading off the screen. It is also the only story that
adds a control rather than changing an order.

**Independent Test**: Seed a plan with one session today and several ahead, open
Análisis, confirm one collapsed line is present with the real count, open it, and
confirm the sessions it names are there.

**Acceptance Scenarios**:

1. **Given** a plan with a leading session and several upcoming ones after it,
   **When** Análisis is presented, **Then** the remaining upcoming sessions are
   behind a single collapsed line that states how many they are.
2. **Given** that line, **When** he opens it, **Then** the sessions it was
   holding are presented.
3. **Given** the collapsed line, **When** its number is compared with what it
   opens to, **Then** they agree. **An invented count is worse than no collapse
   at all**, because nobody opens a group to check it.
4. **Given** a plan with no upcoming session beyond the leading one, **When**
   Análisis is presented, **Then** no collapsed line appears — not an empty one,
   and not one that says zero.
5. **Given** the collapsed line, **When** the sessions present on screen are
   counted with it closed and with it open, **Then** no session has been lost:
   collapsing hides, it does not drop.
6. **Given** a swimmer who reported pain, **When** Análisis is presented with the
   group closed, **Then** the pain report is still presented in its own section
   above the list. A session that is still ahead has nothing reported about it
   yet, so the group cannot swallow one — **and that is stated as a requirement
   rather than left to be discovered.**

### Edge Cases

- **A session with no date at all.** It must not be treated as today's, and it
  must not disappear: «no se sabe» is not «no». It also MUST NOT be placed inside
  the collapsed group of upcoming sessions, because that group says those
  sessions are ahead and an undated session is not known to be ahead — saying so
  would be the app inventing. It stays visible at the end, outside the group and
  unmarked.
- **Two sessions dated the same day.** Both must appear; which leads is not
  methodology and either is acceptable, but one must not hide the other.
- **A swimmer with no plan, and a swimmer whose plan could not be read.** These
  are different statements and Análisis must keep saying which is which — the
  ordering must not be what decides that message.
- **A session dated today that was already answered.** It is still today's.
- **A plan whose sessions are all in the past.** The most recent of them leads
  and no collapsed group is shown.
- **The leading session is not inside the collapsed group.** It is presented
  once; the count covers what the group holds, not what is above it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Análisis MUST present a swimmer's sessions leading with today's
  session if one exists, otherwise the nearest upcoming one, otherwise the most
  recent one whose date has passed.
- **FR-002**: Sessions whose date has already passed MUST follow the leading
  session, most recent first — **whether or not she answered them**. An
  unanswered session scheduled for last Tuesday is not «upcoming» and MUST NOT be
  collapsed with what is ahead: its silence is part of what he reads.
- **FR-003**: Which session is current MUST be decided by the existing rule that
  already decides it elsewhere in the app, not by a second rule written for this
  screen. **This is the requirement that carries the feature's risk.** The
  existing rule answers over a single plan, while Análisis reads a whole
  macrocycle with its mesocycles flattened into one list; **how that rule is
  applied across mesocycles is the plan's to resolve and MUST NOT become a second
  rule.** Two rules for «which session is now» is the defect feature 009's walk
  already paid for — a swimmer's Home said «Hoy no hay sesión» on a day she had
  one.
- **FR-004**: Reordering MUST NOT change which sessions are present. A test MUST
  compare the set before and after.
- **FR-005**: The session presented first MUST be marked as today's when it is
  today's, and as the next one when it is not. The app MUST NOT describe a future
  session as today's.
- **FR-006**: A session with no date MUST remain in the list, MUST NOT be
  presented as today's or as next, and MUST NOT be placed inside the group of
  upcoming sessions.
- **FR-007**: Análisis MUST keep distinguishing «this swimmer has no plan» from
  «her plan could not be read», and the ordering MUST NOT be what produces that
  message.
- **FR-008**: Upcoming sessions other than the leading one MUST be presented
  collapsed behind one line that can be opened, and that line MUST state how many
  sessions it holds.
- **FR-009**: The number that line states MUST equal the number of sessions it
  opens to. It MUST NOT be an estimate, and it MUST NOT count the leading session.
- **FR-010**: When there is no upcoming session other than the leading one, the
  collapsed line MUST NOT be presented at all.
- **FR-011**: Collapsing MUST NOT remove anything the coach is owed elsewhere. A
  pain report and an answer that cannot be placed in her plan each already have
  their own section above this list, and the collapsed group holds only scheduled
  sessions that are still ahead.

### Key Entities

- **Session**: existing, with its date. Read here; not modified.
- **The current session**: not a new entity. It is the existing decision about
  which session is now, reused.
- **The group of upcoming sessions**: not stored and not a new kind of thing. It
  is a way of presenting sessions that are already in the list, with a count
  derived from them.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: With a plan containing a session dated today, the first session in
  Análisis is that one, in zero scrolls.
- **SC-002**: With a plan whose sessions are all ahead, the first is the nearest,
  not the furthest. **This is the behaviour measured as live on 2026-12-17**, so
  this criterion is a before-and-after, not a hypothetical.
- **SC-003**: The set of sessions presented is identical before and after this
  feature, proven by a test that compares them rather than by inspection.
- **SC-004**: Removing the shared «which session is now» rule and substituting a
  local one makes a test fall. If no test falls, the rule is not actually shared
  and the feature has not been built.
- **SC-005**: The count on the collapsed line equals what it opens to, proven by a
  test that derives both from the same seeded plan rather than asserting a figure
  written by hand.
- **SC-006**: With a 39-session macrocycle in its second week, the number of
  sessions above today's is zero, where today it is every session still ahead.
- **SC-007**: He opens Análisis for a swimmer mid-plan and finds what he came for
  without scrolling, confirmed on a walk.

## What the plan must measure before building *(Phase 0)*

- **Whether every session derived for a macrocycle carries a date.** A generated
  session gets one only when the request supplies a day for it, so an undated
  session is a real case rather than a hypothetical. How many there are changes
  where the collapsed group sits and how much weight the FR-006 edge carries.
  **Measured, not assumed.**
- **How the existing «which session is now» rule behaves across several
  mesocycles**, since it answers over one plan at a time and this screen holds a
  macrocycle. FR-003 forbids a second rule; the plan has to say which existing
  one answers and over what.

## Assumptions

- **«Orden invertido» is read as subordinate to «la de hoy o la próxima».** The
  2026-12-17 measurement settles what was previously an assumption: a literal
  reversal is what the app already does, and it is what he is complaining about.
  Reading his first clause literally would be reading it as a request for the
  status quo.
- **This feature reorders, marks and collapses.** It does not change what Análisis
  shows about a session, nor how a swimmer's answers are read.

## Dependencies

- Feature 010 for Análisis itself, and for the descending order this feature
  replaces.
- Feature 009 for the existing «which session is now» decision that FR-003
  requires reusing.

## Out of scope

- Findings 5, 10 and 11 — reading a plan before signing it. Feature 024, merged.
- Findings 1 and 2 — what a session's words mean and how its repetitions group.
  Feature 025.
- Finding 12 — the demo month mixing with a real plan. Feature 027.
- Anything about what Análisis shows per session, as opposed to the order it
  shows them in and which of them are collapsed.
- Changing what is stored about a session or a plan. This feature reads.

## A note on this feature's size

The original spec called this «a day's work» and the smallest of the four this
walk produced. **The second is still true; the first is no longer.** His decision
to collapse and count the remaining upcoming sessions adds a control to the
screen rather than only an order, and the count has to be derived rather than
written, which is a requirement with a test of its own.

It remains its own feature rather than part of a batch for the original reason:
feature 027 carries a question that touches the constitution, and bundling this
behind it would hold the smaller fix hostage to the larger decision. One PR per
feature means the PR stays open until the feature is complete, and these two
complete at very different times.
