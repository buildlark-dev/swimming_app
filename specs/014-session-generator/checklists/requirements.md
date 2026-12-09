# Specification Quality Checklist: The session generator

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-07
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details)
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

Two questions were open on the first pass and the coach answered both on 2026-12-07:

- **What happens to what is already composed** → nothing. A demo month is born published
  and never rewritten, and feature 013 promised the swimmer that her month does not change
  by itself. Now FR-037 and SC-012.
- **Whether weekly progression is in scope** → yes, and the rule comes from him. He then
  stated it, from his own `Macrociclo - Precompetitivo Agosto.xlsx`: volume rises 5% for
  three microcycles and falls 5% on the fourth, repeating for as long as the mesocycle
  lasts; the intensity ceiling rises across the mesocycle and the hardest band the phase
  admits enters only at the end, in a single session. Now User Story 5, FR-022 to FR-031,
  SC-010 and SC-011.

He also corrected the framing: **a mesocycle is not four weeks by decree.** Its length
follows from the competition date and from when the macrocycle was asked for, the app
already proposes it, and the trial month is the four-week case and not the rule. FR-022
and FR-033 say so.

The last input arrived the same day, and it turned one rule into three. The coach was
asked what the pulling-back week does phase by phase and answered that Transformation
holds volume and ceiling, and that Realisation drops volume and holds the ceiling. So the
three-up-one-down rule is **Accumulation's**, not the engine's: accumulate, hold, taper.
FR-023 to FR-027 say so, and User Story 5 is no longer blocked.

**Nothing in this spec is waiting on anybody.** All five stories can be planned. P1 alone
is a viable slice — a week whose intensity adds up is the difference between output that
can be swum and output that cannot.

One disagreement is recorded rather than resolved, in *One cell that disagrees* at the end
of the Requirements: his Transformation rule says volume is held, and his own Transformation
has one week that dips. The rule is what gets built; the dip is written down so the next
reader does not think one of the two is a mistake.

**On the two file paths in *Why this feature exists***: `presupuesto.dart` and
`generador.dart` are named there on purpose. They are not implementation instructions; they
are where the two causes were found during the walk of 2026-12-07, and dropping the pointer
would cost the next reader the same afternoon. Everything in Requirements and Success
Criteria is stated without them.
