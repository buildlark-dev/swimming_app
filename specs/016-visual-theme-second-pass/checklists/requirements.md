# Specification Quality Checklist: Visual theme, second pass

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

Three things were asked rather than assumed, because each one changed the size of
the work and none had a defensible default:

1. **Scope** → the twenty screens of the existing bench, chosen over a partial
   pass so no screen is left with the old style beside a new one.
2. **Width when there is room** → a centred column capped at a reading width.
3. **Dark mode** → the same system with inverted values.

**Two file paths appear in the spec and both are deliberate.** `paleta.dart` and
`pantallasDeLaApp()` are named because the requirements are *about* them — the
colour-literal lock and the measurement bench are existing contracts this feature
must keep, not implementation choices it gets to make. Naming them is what makes
FR-011 and SC-001 testable.

**SC-010 cannot be closed by a test and says so.** The three complaints were
aesthetic judgements; whether they are addressed is the coach's answer, and
principle IV reserves it for him. Every other criterion is measurable without
him.

**One requirement is a prohibition on this feature's own appetite.** FR-027
forbids rewording any copy except the explanation text, because he said the app
is not offered to anyone outside yet and a visual pass is not a licence to
rewrite what things say.

## Corrected after Phase 0 measured the bench

**The bench holds twenty-one screens, not twenty.** The first draft of this spec
said twenty, from counting labels by eye. Mounting them counted twenty-one, and
every figure in `research.md` is from the mounting.

**And the measurement found a defect, which became FR-013a and FR-013b.** The
theme's text scale leaves one style slot unset, so the framework's 11 px default
passes straight through a floor of 13 px that `tipografia.dart` declares and
explains: *«algunos de quienes leen esto tienen nueve años»*. Two screens render
at 11 px today.

That defect belongs to feature 005, and it is fixed here on purpose. The floor is
a type rule, this is the type pass, and restyling everything around a known 11 px
on a screen a nine-year-old reads would be indefensible. It is also the **seventh
time** this project has produced the same shape: a rule stated in one place and a
path that never heard of it — here the framework's own default scale.
