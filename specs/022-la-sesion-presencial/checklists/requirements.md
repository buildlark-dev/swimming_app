# Specification Quality Checklist: The In-Person Session (022)

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-24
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

**Sixteen of sixteen, after the clarification of 2026-12-24.** The item that was
unchecked was D1 — whether this feature should produce code at all — and it is
answered: **a booking screen, like a doctor's, with a calendar and the free
hours.**

### What each answer settled, and the one it did not

- **D1** named the screen. It did **not** say where the charge is issued, from
  inside the app or by a link the coach sends himself. That is left to the plan
  and recorded as an assumption rather than guessed, because it decides whether
  this feature carries the project's first real charge and the separate check that
  comes with it.
- **D2** gave the rules and, importantly, does **not** make the coach an arbiter:
  the only fault ever judged is his own. A family that misses has used its one
  move or lost the money; no one rules on whether its excuse was good enough.
- **D3** split the privacy question in two and defused most of it. The default
  place is **a public pool**, his workplace, the same for everyone — **not
  personal data**. Only the opt-in home address is, and FR-019 keeps the default
  safe until the plan names a scope for it.

### What is recorded against this feature rather than hidden

**The roadmap's sizing of 022 is now wrong.** It says 022 *«needs less code than
anything else on this list»*; a calendar with free hours is not that. The
correction belongs in its own commit, like the principle VIII attribution, because
a stale "needs the least code" is how a later reader under-plans this.

### Re-validated against the rewritten spec

- *Requirements are testable* — thirty FRs, each naming something observable. The
  "once" in FR-021 is testable because the entity carries whether it has already
  moved.
- *Edge cases identified* — nine, including the two D2 created (a session already
  moved, and a missed reschedule) and the one D3 created (a home address not
  carrying to the next booking).
- *Scope bounded* — the three pendings stay out with their reason, and so does
  turning this into a scheduling product.
- *Dependencies identified* — **021 merged as `b52164e` during this
  clarification**, so its slot machinery is available and reused rather than
  rebuilt. The baseline is now 4057 + 1, Firestore 352, Storage 17, functions 191.

### The fourth answer, and what asking for it turned up

The coach settled the one thing D1 had left open: **the charge is issued from
inside the app**, in the subscription payment screen's shape, in four steps —
enter, arrange, pay, be confirmed.

**Writing that order down produced a real defect before any code existed.**
Between arranging and paying, the hour must be held, or two families pay for the
same one. The obvious reuse is 020's payment request, which expires by itself —
and measuring it showed the expiry is `DIAS_DE_VIGENCIA`, **seven days**, borrowed
from the consent link. Seven days costs nothing on a subscription, which holds
nothing scarce. **An appointment request holds an hour**, so a family that
arranges one and never pays would block it for a week and the coach would never
learn why nobody could book it.

FR-028 now requires the hold window to be its own short figure from the single
source of truth, and says explicitly that it must not be `DIAS_DE_VIGENCIA`.

**And it explains why 021 never had this problem**: there, choosing a slot books
it outright. Putting money between choosing and holding is what creates the
window, and a window needs a figure.

This also settles the walkthrough: **the separate first-real-charge check is
needed**, not conditional.
