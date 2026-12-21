# Specification Quality Checklist: Análisis leads with today

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-16
**Re-validated**: 2026-12-17, after feature 025 and after measuring the live order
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

### Re-validated 2026-12-17, and measuring reversed the premise

**The spec was wrong about which end of the list the defect is at**, and the
correction is the feature. It said Análisis leads with the oldest session.
Measured on the live reading with past, present and future seeded, it leads with
the session **furthest in the future**, and today's sits below every upcoming
one. Análisis has sorted descending by date since feature 010, which is written
into the reading as intent.

So **the plain reversal this checklist previously named as the implementation
trap is the shipped behaviour**. The note it replaces read: «a plain reversal
satisfies the first while failing the second — for a plan still in progress it
buries today's session at the other end.» That is no longer a risk to guard
against in the build; it is the state being fixed. Saying so explicitly is what
stops this feature from being implemented as «invert the list», which is what his
first clause literally asks for and what would change nothing.

The inherited test that guards the current order seeds three dates that are all
in the past — the only case in which descending and correct agree. **That is why
the defect has been green**, and it is the same shape as the fixture assertion
feature 025 found carrying its defect's wrong figure by hand.

### One assumption was promoted to a measured fact

The previous note said «his first clause is read as subordinate to his second» and
flagged that if he meant a literal reversal, scenario 2 of User Story 1 changes.
**It cannot be a literal reversal**, because that is what the app already does and
what he walked into. The assumption is now settled rather than named.

### One question was asked and answered, 2026-12-17

Where the remaining upcoming sessions go was not written anywhere, and measuring
made it structural rather than an edge: a 39-session macrocycle in week two has
most of its sessions ahead, so they occupy the entire top of the screen. He chose
**collapsed, counted and expandable**, over three alternatives. This adds a
control to the screen, so the spec's own note on size was corrected — it is still
the smallest of the four this walk produced, but it is no longer a day's work.

### Two things this re-validation changed in its own wording

- **FR-002 said «already trained» where it meant «whose date has passed».** They
  are not the same: a session she skipped is in the past and unanswered, and the
  reading holds one entry per scheduled session precisely so that the silence is
  readable. Collapsing it with what is ahead would hide the absence he is meant to
  see. Reworded throughout.
- **FR-011 had no acceptance scenario** until one was added to User Story 3. A
  requirement with nothing to check it is the shape that feature 025's measurement
  phase caught twice.

### Where the risk still lives

**FR-003**, as before, and now stated more precisely: the existing «which session
is now» rule answers over one plan, while Análisis holds a whole macrocycle with
its mesocycles flattened. The spec requires reuse and leaves *how it spans
mesocycles* to the plan, explicitly so that nobody writes a second rule for this
screen. That second rule is the defect feature 009's walk paid for.

**FR-009**, which is new: the collapsed line's count must be derived from what it
opens to, not written. SC-005 requires a test that derives both from the same
seeded plan, because a hand-written figure is exactly how the 025 defect survived
two features.
