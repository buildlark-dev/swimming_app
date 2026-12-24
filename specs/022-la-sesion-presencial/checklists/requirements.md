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

## Notes

**Fifteen of sixteen. The one unchecked item is unchecked on purpose, and it is
the point of this spec rather than a gap in it.**

Three decisions are open — D1, D2 and D3 — and **D1 is whether this feature
should produce code at all.** The roadmap says in its own words that 022 *«can
run outside the app entirely until there is demand»* and is recorded *«not
because it is next»*. A spec that silently assumed the full build would be
overruling that; a spec that refused to be written would ignore the coach's
instruction of 2026-12-24. So it is written with the scope question first.

**What is already decided and does NOT need clarifying**, because it was measured
rather than assumed:

- **The quoted amount is written server-side and the payer cannot influence it.**
  This follows from how the existing payment path works: it derives the charge
  from the tier instead of trusting its input. An amount that arrives from the
  client is an amount that can be edited. FR-003 states it and no clarification
  reopens it.
- **The amount cannot live in the single source of truth as a constant**, because
  it differs per trip. The spec separates the *floor* (same for everyone, belongs
  there) from the *quote* (per booking, never below the floor).
- **The existing payment call cannot issue this link as it stands** — it refuses
  anything with a zero tier price and carries a monthly or annual cycle, and an
  in-person session has neither.
- **The walkthrough**, which stays inside the bounded 019–022 exception. The one
  exception depends on D1: if real money is charged from inside the app, that is
  the project's first real charge and gets its own check alongside Resend.

**The items that would normally be weakest here were checked deliberately**:

- *Scope is clearly bounded* — checked because the three measured pendings (the
  missing enrolment gate, the consent link that ignores its fragment token, the
  derivation that loses a week) are named as out of scope with the reason, and
  the coach has said he kills them after this spec.
- *Requirements are testable* — checked because each one names what can be
  observed. FR-001 is testable as a gate: nothing below it may be built until D1
  is answered.
- *Dependencies identified* — checked because the one real dependency is stated:
  **021 is in open PR 41 and not merged**, so if this feature reuses its booking
  shape, implementation waits for that merge, and the baseline shifts.

This item is expected to flip to checked once D1–D3 are answered. **It should not
be checked before then**, and in particular D2 — what becomes of money already
paid — must not be defaulted: it involves money and the honest answers differ in
who carries the loss.
