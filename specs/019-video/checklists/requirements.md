# Specification Quality Checklist: Video

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-22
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
- [X] No implementation details leak into specification

## What measuring changed, before this checklist was filled

Two premises were checked against the code on 2026-12-22 and both were wrong.
They are written at the top of the spec rather than buried, because each one
changes the size of the feature.

**The video scope is not consented.** The roadmap said this feature "does not go
back to the families." It does. The only consent request the app makes passes no
scopes and so falls to training data alone, which means no family has ever
granted video. What feature 004 bought was that adding the scope does not
invalidate what they already gave — which is real, and different from what the
roadmap claimed. This turned a flag into US1.

**A "feedback video" has no sender.** The tiers sell a feedback video, which is
his to send; the field that exists hangs on her request; and feature 010 decided
on purpose that there is no reply channel at all. Those three cannot all stand.
It became Q1, and it is the coach's to answer because one of the options
reverses a decision he made for a stated reason.

## Notes

- Three open questions remain, recorded as Q1, Q2 and Q3 in the spec's own
  section rather than as inline markers, so that the surrounding requirements
  stay readable. **The checklist is not complete until they are answered**:
  - **Q1** decides whether this feature reverses feature 010's "no written
    reply" decision. It is a scope question, not a detail.
  - **Q2** decides retention length and who sets it. Principle V requires a
    declared period but names none.
  - **Q3** decides whether deleting is setting aside, as feature 027 chose for
    the demo month, or destroying.
- Everything else was resolved with a documented default rather than a question,
  per the three-marker limit. Who may watch was not asked: principle V settles it.
