# Specification Quality Checklist: The Coach Enrols a Swimmer (028)

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-24
**Feature**: [spec.md](../spec.md)

## Content Quality

- [X] No implementation details (languages, frameworks, APIs)
- [X] Focused on user value and business needs
- [X] Written for non-technical stakeholders
- [X] All mandatory sections completed

## Requirement Completeness

- [X] No [NEEDS CLARIFICATION] markers remain
- [X] Requirements are testable and unambiguous
- [X] Success criteria are measurable
- [X] Success criteria are technology-agnostic (no implementation details)
- [X] All acceptance scenarios are defined
- [X] Edge cases are identified
- [X] Scope is clearly bounded
- [X] Dependencies and assumptions identified

## Feature Readiness

- [X] All functional requirements have clear acceptance criteria
- [X] User scenarios cover primary flows
- [ ] Feature meets measurable outcomes defined in Success Criteria
- [X] No implementation details leak into specification

## Notes

**Fifteen of sixteen, and the sixteenth is unchecked on purpose.**

*Feature meets measurable outcomes* cannot be checked while **D1 is open**, and
pretending otherwise would be the dishonesty this checklist exists to catch.
SC-002 and SC-005 are the ones that move: whether the product can tell "he
invited" from "she asked" afterwards, and which identifier a claimed profile
ends up carrying, both depend on whether the invitation writes her request for
her or gets a path of its own. The other five outcomes hold under either answer.

This is the same shape as 022's checklist, which ran at fifteen of sixteen for
the same reason and reached sixteen when the coach answered.

### On the ones that do pass, and why some were close

- *No implementation details* — file paths, rule predicates and collection names
  appear, but only in the measurement sections that exist so the plan does not
  rediscover them. No requirement names a mechanism. The line was closest in
  FR-003, which describes what the rules must permit; it is phrased as the
  permission boundary rather than as rule syntax, and that boundary **is** the
  business rule here.
- *Requirements testable* — FR-005 and FR-020 are unusual in that they require
  the **tests** to have a specific shape. They are kept as requirements rather
  than demoted to plan notes because the defect this feature repairs was
  invisible for three features precisely through test shape, and twice more in
  the walk of 2026-12-24. A requirement that only the plan carries is one the
  spec did not make.
- *Edge cases* — eight, and the first three are the ones measuring surfaced
  rather than imagination: an invited person who already has an account, a
  request and an invitation crossing in flight, and the same person invited
  twice by two channels.
- *Scope bounded* — 029 stays out with its reason, and so do bulk enrolment and
  suggesting who to invite.
- *Dependencies identified* — baseline measured on `main` (cf33b47) the same
  day: analyze clean, **4188 + 1**, rules **410**, functions **200**.

### What measuring found before any decision was asked

The roadmap row called this "the one direction that does not exist". It is more
than that: **the direction was specified in 012 as FR-013 and the access rules
forbid it.** A coach may create a swimmer profile only without a `comunidadId`;
membership *is* `comunidadId`; his list queries it. So a profile he creates is
guaranteed invisible to him, and the update rule means it can never acquire a
community later by any client path.

The single test covering it writes `{ nombre: 'Ana' }` with no community and
asserts success — green because it never attempts what FR-013 requires — while
every test that needs a swimmer to belong to him seeds the field through the
**admin** path, which does not pass through rules. **The third instance in two
days of a suite green over something the product cannot do.**

That is why the spec has two halves and why the repair is P1: a merged
requirement the system forbids has to be made true or retired in writing, and
either way it has to happen before an invitation has anywhere to land.

**And one thing the history says plainly**: `perfil.ts` records that 004
*assumed* the coach enrolled people, and that it was abandoned because the app is
open to anyone and consent is keyed to a profile id that did not exist yet. This
feature is not reversing that. It adds a second door and leaves the open one
open, which FR-021 states as a requirement rather than an intention.
