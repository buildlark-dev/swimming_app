# Specification Quality Checklist: The composite repetition

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-09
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

All three markers were resolved by the coach on 2026-12-09, as questions rather
than guesses. His standing instruction is the reason:

> No siempre lo hago así, no nos podemos fiar 100% de la hoja que hay de muestra,
> así que me debes preguntar.

- **FR-006** — any number of stretches that sum to the distance.
- **FR-007** — `N` is full swimming at the softest zone the part carries. The
  consequence is written into the spec rather than left in code: a transfer
  repetition inside an A2 block carries its second half at A1, which moves
  metres out of A2.
- **FR-023** — the generator writes composites in two places only, the transfer
  and the stronger warm-up ending.

One item is worth recording rather than checking: the spec names a measured fact
about the current code — `metrosPorZona` charges every metre of a series to one
zone, and twelve files read a series' single zone — because that fact is the
whole reason this feature is first in the order and not fourth.
