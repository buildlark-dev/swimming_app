# Specification Quality Checklist: Subscription and payment

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-23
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
- [X] Feature meets measurable outcomes defined in Success Criteria
- [X] No implementation details leak into specification

## Notes

**16 of 16.** Thirteen on the first pass; the three clarifications were
answered on 2026-12-23 and are written into the spec with their reasoning.

**The cap was revised the same day it was given.** The coach answered 100
places, the arithmetic was put beside it — 100 Premium subscribers is 100
meetings and 300 videos a month, about 19 hours a week on top of coaching — and
he lowered it to 50, which is about 9. Both numbers are recorded, because the
constitution requires a cap that is **real** and this is the only place anyone
checks that. The episode is also the argument for the implementation
requirement that followed: changing the cap must cost one line.

**Wompi is named, and that is a product decision rather than an implementation
leak.** Which gateway takes the money is the scope fork the coach was asked to
settle, and the answer changes what the feature is — webhooks, retries and
automatic renewal rather than a link reconciled by hand. The spec records what
follows from the choice and explicitly defers Wompi's own behaviour to the
planning phase, to be **read from current documentation rather than from
memory**, including anything it does not support that this spec assumed.

**The other named internals were reviewed again and kept.** `comunidadId`,
`vistoEn`, `canjear`, `nadadores/{id}` and feature 013's four constants by file
and line are facts measured about the existing system, sitting in «What was
measured» and «What this feature inherits» rather than in the requirements. No
functional requirement names a file, a type or a framework. Feature 019 paid
for the alternative: its plan re-derived that `PuertaFirestore` was already
parameterised by scope, which its spec could have told it.

Reviewed for the trap features 025, 026 and 027 each paid for — an assertion
conditioned on the same thing it guards passes in a vacuum. SC-002 and SC-008
are the pair for the single source of truth, and US3's scenario 6 moves the
tier axis against the quota axis rather than only the quota.
