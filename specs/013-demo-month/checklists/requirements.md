# Specification Quality Checklist: The demo month

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-01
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

**All items pass.** The three [NEEDS CLARIFICATION] markers were resolved by the coach on
2026-12-01 and recorded in the spec's Clarifications section:

- **FR-008 — what distinguishes the three structures.** The accented training component,
  in all five categories. It is an input the generator already accepts
  (`PeticionGeneracion.componenteAcentuado`), so the rule needs no exception for the two
  categories where `usaAtr: false` makes an ATR phase impossible. FR-008a forbids two
  structures of a category sharing an accent, and FR-008b allows a phase alongside it
  where the category uses phases.
- **FR-009 — whose catalogue a swimmer with no coach receives.** The catalogue of the
  coach who runs the app's own community, attributed to him by name. Feature 012 recorded
  that a coach's training design is what still travels through `planes`; here it travels
  deliberately, as the product's shop window, which is a decision only he could take and
  which he took.
- **FR-034 — per account or per person.** Per account, with nothing counting it allowed to
  survive a deletion. A per-person count would mean a counter that outlives the deletion
  the app already offers in Ajustes, which would make deleting not deleting — principle
  V's territory and Ley 1581's. The cost of the chosen rule is stated outright in FR-034a
  and in the edge cases: re-registering yields another demo month, accepted rather than
  prevented.

Everything named in the roadmap as undecided is decided in the spec and recorded: a demo
month is a mesocycle and not a macrocycle (FR-010, FR-011); it does not claim a model of
the swimmer (FR-013); joining a coach mid-demo does not destroy it and the coach's plan
wins (FR-035, FR-036); and the two states the project keeps confusing — nothing to offer
versus could not be read — must stay distinguishable (FR-005, SC-008).

Ready for `/speckit-plan`.
