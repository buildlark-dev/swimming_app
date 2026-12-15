# Specification Quality Checklist: The macrocycle from the generator

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-14
**Feature**: [spec.md](../spec.md)

## Content Quality

- [X] No implementation details (languages, frameworks, APIs)
- [X] Focused on user value and business needs
- [X] Written for non-technical stakeholders
- [X] All mandatory sections completed

## Requirement Completeness

- [ ] No [NEEDS CLARIFICATION] markers remain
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
- [ ] No implementation details leak into specification

## Notes

**Three [NEEDS CLARIFICATION] markers remain, all of them methodology, all of them
his** (FR-010, FR-011, FR-018). They are not gaps that a reasonable default could
close: principle IV reserves steps 2 and 3 of section 4 to the coach, and picking
a block to absorb leftover weeks, or deciding what a too-short run-up is allowed
to drop, is exactly that. Guessing would be the software taking his decision.

**On "no implementation details"**: the spec names `PriorizacionEstilos`, the
`borrador` state, and section 12's block durations. These are kept on purpose —
they are the project's own vocabulary and the constitution's, not a tech stack,
and removing them would make three requirements untestable.

Items marked incomplete require answers before `/speckit-plan`.
