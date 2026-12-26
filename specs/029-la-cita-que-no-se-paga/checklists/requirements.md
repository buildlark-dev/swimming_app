# Specification Quality Checklist: The appointment that cannot be paid for

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-26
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
- [ ] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

**Fifteen of sixteen, and the unchecked one is unchecked on purpose.**

"Feature meets measurable outcomes" cannot be ticked by a specification. SC-001
through SC-006 are written to be measurable and each names what is true today —
zero reloads survived, every approved appointment payment attempting a
subscription grant — so the comparison is available the moment the feature is
built. Ticking it now would be claiming an outcome before anything exists to
produce it, which is the same failure this feature was created to repair: 022's
tests reported a delivered mechanism that had one end.

It is ticked by the implementation's final accounting, not here.

**All four decisions are now answered** (session 2026-12-26), and a fifth was
raised in the process. The spec records each with the reasoning it was chosen
on:

- **D1 — answered.** Tell her the payment is on its way; confirm the moment it
  lands, with no action by the coach. **020 turned out not to have settled this**
  — the spec first assumed it had, and measuring showed 020 built only the
  warning *before* paying and gave `Suscripcion` no in-flight state at all.
- **D2 — answered, then revised by the coach.** Block the hour the instant a
  payment is approved; for the race that blocking cannot prevent, **no automatic
  refund** — the app tells both sides, offers the family another time or their
  money back, and he refunds by hand.
- **D3 — answered.** A new member on the appointments port, not a passenger on
  something already fetched.
- **D4 — answered, after the question was corrected.** Measuring showed the first
  premise was wrong: the day's session screen reads `miCita` only to hand it to
  the calendar, the single place it renders, so 021's two-layers defect was never
  here. Restated and answered: **also a notice where she lands**, because D1 and
  D2 gave her things she must be told and a buried notice is not a notice. The
  second surface is accepted with FR-011 widened to require one source and a
  check that fails on divergence.
- **D5 — new, and raised rather than answered.** D2's manual refund needs a
  destination for the money, and holding a family's bank details collides with
  this project's standing refusal to store such data. The spec names three
  routes with their costs and answers none, because answering it wrong breaks a
  rule the coach himself set.

**022's own D0–D3 are cited and not reopened**, and the spec says so.

**On "no implementation details", which is ticked with a stated scope rather
than generously.** The requirements, the user stories and the success criteria
carry none. "What was measured on `main`" does: it names files, symbols and
figures. That is deliberate and is the form 022 and 028 both used — a
measurement record exists so no later phase re-discovers it, and a measurement
that will not name what it measured is not a measurement. The tick covers the
normative parts of the spec; the measured table is evidence, and it is marked as
such by its own heading.
