# Specification Quality Checklist: The session says what it means

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-16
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

**The generator output in «Why this feature exists» is a measurement, not an
implementation detail.** The roadmap required finding 2 to be measured before
anything was touched, because a disagreement between a part's total and its
series would have meant broken arithmetic underneath. It agrees exactly, and
printing that is what justifies the whole feature being presentation-only. It is
evidence, and no requirement depends on it.

**One thing is knowingly not measurable by a count: SC-005.** Whether a person who
has never trained understands the session is confirmed by him on a walk. Replacing
it with a number — how many terms have meanings — would measure the filling of a
table, not the understanding, and this project has learned that a test which
passes because it found nothing is indistinguishable from one that passes because
the code is right.

**Two things depend on him and are named as such**: writing the meanings is
methodology (principle IV), and his grouped-line notation is adopted because he
offered it and invited an alternative.

## Re-validated 2026-12-16, after feature 024

The sixteen items still pass. The spec was not rewritten; three things changed
and each is justified here.

**1. The premise of finding 2 was wrong, and measuring it is what found that.**
The spec said the problem was «three lines where one would read better». It is
not: the line is already one, and it states the **first series' repetition
count** while standing for several. Three series of `2×25` print as `2×25`.
Sessions were generated for Iniciación, Precompetitivo/Acumulación and
Precompetitivo/Transformación, and every part's metres equalled the sum of its
series — so the arithmetic underneath is sound and the number on screen is the
only thing wrong. US1 is now a correctness requirement, FR-001b holds a line's
stated repetitions against its own metres, and SC-001 is the check that every
line of every part adds up to that part's total.

**This is the second time on this project that measuring before building changed
what got built**, after finding 10 of the 023. Reasoning would have produced a
nicer-looking line with the same false number in it.

**2. Two facts from 024 that the spec predated.** The session view now serves two
readers, and a session now opens from four places instead of one. Both are
written into a new section before the stories, because they widen US1 — a wrong
count is wrong in the two places he reads **before signing** — and because US2
had to say which reader it is for.

**3. Two decisions he took on 2026-12-16**, both recorded in Assumptions rather
than left implicit: the false count stays inside this feature as US1 rather than
being split out, and asking what a term means is for **both** readers.

Still open and still his, unchanged: writing the meanings is methodology, and a
better form than `6x25 (2: ...)` is a `/plan` decision. What is no longer open is
the count itself.
