# Specification Quality Checklist: The demo does not mix with the real thing

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-16
**Re-validated**: 2026-12-20, and measuring moved the feature to the other side of the app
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

## Re-validated 2026-12-20, and measuring moved where the mixing happens

The three features before this one each found their own premise wrong by
measuring. So this spec was measured before it was rewritten, and the same thing
happened a fourth time.

**The first version aimed at her screen. Her screen is already right.**

| Measured | Result |
|---|---|
| Which plan is presented with both seeded | **The coach's wins whenever it covers today**, in every case |
| Who decides it | One pure function, one call site, with a structural lock against reimplementation |
| Joining removes her month | **No** — feature 013 FR-035, with its own test |
| Leaving grants another | **No** — feature 013 FR-037, with its own test |
| How a demo plan is marked | **Not by a field**: separate type, separate collections, and its plan's id is the swimmer's own |
| Can the demo reach his reading of her | **No** — the reading never queries those collections, and records are fetched per plan |
| **His HUB «En uso» counter** | **Credits his plan on her demo answers.** Measured end to end with zero answers to any of his sessions |
| Molestias from the demo | Reach him the same way, with nothing saying when they are from |
| Is joining observable | **Yes** — `miembroDesde` already exists, written by the server |
| Label while the month runs | **None.** The notice speaks only near the end, deliberately |

So **three of the original FRs were already built by feature 013**, the feature
that created the problem they describe, and the mixing his finding names is real
but lives **on the first screen he opens**, not on hers. The spec was rewritten
around the measurement rather than around the assumption.

**Two decisions were his and were taken on 2026-12-20:**

1. **«Limpiar» is set aside, not delete.** This closes the constitutional
   question the first version left open: no amendment, no waiting, no later
   revision.
2. **A molestia from the demo month reaches him, labelled** as being from before
   she joined. A pain report is about her body and not about a plan.

**One obstacle is named rather than assumed away**: the walk of feature 026 found
that no screen in the coach's app enrols a swimmer, so this feature's trigger
cannot be reached end to end through the app today. SC-007 allows the walk to say
so instead of pretending otherwise.

## Notes

- Items marked incomplete require spec updates before `/speckit-clarify` or `/speckit-plan`
