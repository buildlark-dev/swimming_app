# Feature Specification: Análisis leads with today

**Feature Branch**: `026-analysis-leads-with-today`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: finding 3 of the coach's walk of the deployed PWA on
2026-12-16, recorded in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`.

## Why this feature exists

His words:

> En análisis debería mostrarse en orden invertido las sesiones, que la primera
> que uno encuentre sea la de hoy o la próxima.

Análisis is where the coach reads what his swimmers answered after training. It
currently leads with the oldest session of the plan, so the session he actually
wants — the one that just happened, or the one about to — is the furthest down a
list that grows every week. A plan of twelve sessions buries today's behind
eleven.

### It is not a reversal, and that distinction is the whole feature

«Orden invertido» and «la de hoy o la próxima» are two different instructions,
and only the second is what he needs. Reversing the list puts the **last** session
first. For a plan still in progress the last session is weeks away, and today's
would be buried again — at the other end. The app already decides which session
is the current one, and that decision already lives in one place because a
previous feature paid for it living in two: feature 009's walk found a swimmer
whose Home said «Hoy no hay sesión» while she had one, because two screens chose
«the current plan» differently.

**So this feature is small but has a sharp trap**, and a test that only checks the
list is reversed would pass over exactly the defect it is supposed to prevent.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The session he wants is the first one he sees (Priority: P1)

The coach opens Análisis for a swimmer and the first session presented is today's
if there is one, or the next one if there is not. The sessions already trained
follow, most recent first.

**Why this priority**: It is the whole finding. Without it the feature does
nothing.

**Independent Test**: Seed a plan with past, present and future sessions, open
Análisis, and confirm which session is first.

**Acceptance Scenarios**:

1. **Given** a plan with a session dated today, **When** he opens Análisis,
   **Then** today's session is the first one presented.
2. **Given** a plan whose sessions are all in the future, **When** he opens
   Análisis, **Then** the nearest upcoming session is first — not the furthest.
3. **Given** a plan whose sessions are all in the past, **When** he opens
   Análisis, **Then** the most recent one is first.
4. **Given** a plan with sessions on both sides of today and none on it, **When**
   he opens Análisis, **Then** the nearest upcoming one is first and the trained
   ones follow, most recent first.
5. **Given** any of the above, **When** he counts what is on screen, **Then** the
   same sessions are present as before this feature — reordering MUST NOT drop or
   add one.

### User Story 2 - Which one is today's is visible, not inferred from position (Priority: P2)

The session that is today's, or the next one, is marked as such where it is
presented, so he does not have to read a date to know why that one is at the top.

**Why this priority**: Position alone is ambiguous — a list that leads with the
nearest upcoming session looks identical to one that leads with the oldest, if
every session's date has to be read to tell. P2 because the order is the fix and
this makes the order legible.

**Independent Test**: With a plan containing today's session, confirm it carries a
marking the others do not.

**Acceptance Scenarios**:

1. **Given** a plan with a session dated today, **When** Análisis presents it,
   **Then** that session is marked as today's.
2. **Given** a plan with no session today, **When** Análisis presents the nearest
   upcoming one first, **Then** it is marked as the next one rather than as
   today's. Calling a future session «hoy» would be the app stating something
   false.
3. **Given** a session already trained, **When** it is presented, **Then** it
   carries neither marking.

### Edge Cases

- A session with no date at all. It must not be treated as today's, and it must
  not disappear from the list: the project's rule is that «no se sabe» is not
  «no».
- Two sessions dated the same day. Both must appear; which leads is not
  methodology and either is acceptable, but one must not hide the other.
- A swimmer with no plan, and a swimmer whose plan could not be read. These are
  different statements and Análisis must keep saying which is which — the ordering
  must not be what decides that message.
- A session dated today that was already answered. It is still today's.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Análisis MUST present a swimmer's sessions leading with today's
  session if one exists, otherwise the nearest upcoming one.
- **FR-002**: Sessions already trained MUST follow, most recent first.
- **FR-003**: Which session is current MUST be decided by the existing rule that
  already decides it elsewhere in the app, not by a second rule written for this
  screen. **This is the requirement that carries the feature's risk**: two rules
  for «which session is now» is the defect this project has closed repeatedly, and
  feature 009's walk paid for it once already.
- **FR-004**: Reordering MUST NOT change which sessions are present. A test MUST
  compare the set before and after.
- **FR-005**: The session presented first MUST be marked as today's when it is
  today's, and as the next one when it is not. The app MUST NOT describe a future
  session as today's.
- **FR-006**: A session with no date MUST remain in the list and MUST NOT be
  presented as today's or as next.
- **FR-007**: Análisis MUST keep distinguishing «this swimmer has no plan» from
  «her plan could not be read», and the ordering MUST NOT be what produces that
  message.

### Key Entities

- **Session**: existing, with its date. Read here; not modified.
- **The current session**: not a new entity. It is the existing decision about
  which session is now, reused.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: With a plan containing a session dated today, the first session in
  Análisis is that one, in zero scrolls.
- **SC-002**: With a plan whose sessions are all ahead, the first is the nearest,
  not the furthest — the failure a plain reversal would produce.
- **SC-003**: The set of sessions presented is identical before and after this
  feature, proven by a test that compares them rather than by inspection.
- **SC-004**: Removing the shared «which session is now» rule and substituting a
  local one makes a test fall. If no test falls, the rule is not actually shared
  and the feature has not been built.
- **SC-005**: He opens Análisis for a swimmer mid-plan and finds what he came for
  without scrolling, confirmed on a walk.

## Assumptions

- **«Orden invertido» is read as «today or next first, then most recent
  backwards»**, because his second clause says exactly which session he wants in
  front and a literal reversal would not put it there. If he meant a plain
  reversal, User Story 1's scenario 2 changes and the spec is revised.
- **This feature only reorders and marks.** It does not change what Análisis shows
  about a session, nor how a swimmer's answers are read.

## Dependencies

- Feature 010 for Análisis itself.
- Feature 009 for the existing «which session is now» decision that FR-003
  requires reusing.

## Out of scope

- Findings 5, 10 and 11 — reading a plan before signing it. Feature 024.
- Findings 1 and 2 — what a session's words mean and how its repetitions group.
  Feature 025.
- Finding 12 — the demo month mixing with a real plan. Feature 027.
- Anything about what Análisis shows per session, as opposed to the order it shows
  them in.

## A note on this feature's size

It is the smallest of the four this walk produced, and it is its own feature
rather than part of a batch for one reason: feature 027 carries a question that
touches the constitution, and bundling a day's work behind it would hold the
small fix hostage to the large decision. One PR per feature means the PR stays
open until the feature is complete, and these two complete at very different
times. If his next walk turns up more small findings, they belong here, before
this is planned.
