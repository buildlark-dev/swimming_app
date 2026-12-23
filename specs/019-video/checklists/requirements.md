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

## Answered 2026-12-22, and nothing was reversed

All three questions were put to the coach and answered the same day. **None of
the answers disturbs a decision already taken**, which is worth recording,
because one of Q1's options would have.

- **D1 — she uploads, he answers at the pool.** Feature 010's "no written reply"
  stands. The consequence is now written into the spec rather than left to 020 to
  discover: the tier's "video de retroalimentación" names *her* video, so what
  020 counts is an upload of hers that he watched. There is no reply of his to
  count, because this feature does not build one.
- **D2 — one fixed retention period for everyone, in one place in code.** Each
  video still carries its own end date, computed from that one period, so a
  video's end is answerable from the video. The length itself is still his to
  set; the spec proposes 90 days as a working default and makes no requirement
  depend on the number.
- **D3 — deleting destroys.** Not setting aside. Feature 027's choice to set the
  demo month aside is untouched and distinct: a month of training is hers to
  keep; a video of a minor whose family withdrew consent is not the same thing.

**One reading drawn rather than given, flagged for correction**: he answered
about deletion, not about revocation. The spec takes revocation to destroy stored
videos too (FR-017b), because the grant was the basis on which they were kept. It
is written as a reading so he can overturn it without hunting for it.

## Notes

- The checklist now passes all sixteen items. It did not before the answers, and
  it said so rather than passing on a promise.
- Everything outside the three questions took a documented default, per the
  three-marker limit. Who may watch was never asked: principle V settles it —
  the swimmer, her guardian and her coach, nobody else.
- The retention **length** remains unset by design. It is a value, not a
  decision about shape, and no requirement in the spec depends on which number
  it is.
