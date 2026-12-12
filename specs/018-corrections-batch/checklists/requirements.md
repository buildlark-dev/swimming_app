# Specification Quality Checklist: The corrections batch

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

**Three markers were raised and the coach answered all three on 2026-12-09.**

- **FR-005** — a complete profile is **name and category**, nothing else. The
  target event and the target style belong to the request, which the swimmer
  answers. His answer went further than the three options offered: the target
  *style* leaves the profile rule too, not only the event. It turned out to
  match what the code already does, since the request screen's first two
  questions are «¿Qué quieres trabajar?» and «¿Qué prueba te viene?».
- **FR-012** — the diagnosis list is built from the exercises' `errorQueCorrige`
  values and the terms index, and free text stays as an escape hatch.
- **FR-014** — the classification of all seventy exercises is inside this
  feature. He marks them; his answers ship.

**The two that were open are closed too**, answered on 2026-12-09, and the 90%
stopped being a percentage:

1. **Fins on kick-only work, except breaststroke kick.** "90% of the time" was
   "almost always", and the exception is a rule he stated, not a probability. So
   nothing is rolled: the generator reads his classification and the style.
2. **Paddles on arm-only work**, not fins — his "lo mismo" was the same pattern
   with its own implement.
3. **Nothing automatic in the central block.** Fins, paddles, small paddles, pull
   buoy and snorkel belong there — fins included even in full stroke — and he
   places them himself.

No exception was stated for arm-only work, so none is applied, and FR-015b leaves
room for one without a code change. One small reading is taken rather than asked:
where a kick-only exercise's catalogue style is General, the style that decides
the breaststroke exception is the one the series is swum in. It is the only
reading under which his rule means what he said.

**Three findings were not what the roadmap said they were**, and the spec states
what the code does instead:

- **Finding 3** is not a filter. Both screens run the same query; the HUB keeps
  destinations alive and each reads its list once in `initState`, so a
  destination visited before the change holds the old list.
- **Finding 5** is circular, not merely mistaken. The gate refuses her entry to
  the screen whose own first two questions fill the field it waits for.
- **Finding 1**'s shape is confirmed as one defect and not two: nothing persists
  the generated plan, and the delete control is absent because it is only ever
  offered to a saved plan.

**Content-quality note.** Named files and symbols appear in several findings
(`ordenDeZonas`, `generador.dart`, `initState`). They are kept because each
finding *is* a statement about a specific place in the code, recorded by the
coach's own walk, and a reader who cannot find the place cannot verify the
finding. They say where the defect lives, not how to fix it.
