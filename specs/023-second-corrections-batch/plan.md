# Implementation Plan: The second corrections batch

**Branch**: `023-second-corrections-batch` | **Date**: 2026-12-15 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/023-second-corrections-batch/spec.md`

## Summary

Eight findings from the coach's own walk of 2026-12-15. **Phase 0 refuted the
hypothesis this plan was going to be built on**, and refuting it found the real
cause of the worst of the eight: approving from «Ver Plan» has never been
persisted, and it tells him the plan is approved and locked while writing
nothing. Both screens he named reach that one screen.

Three of the eight are the same defect the project keeps meeting — one fact
with two homes or two spellings. One requires a Firestore rule change, read
directly from the rule rather than inferred.

## Technical Context

**Language/Version**: Dart 3 / Flutter (stable), Node 22 for Cloud Functions
**Primary Dependencies**: no new ones
**Storage**: Firestore, with rules as the enforcing boundary
**Testing**: `flutter test`, plus `firebase/test` against the emulators
**Target Platform**: PWA and Android (Pixel 7 for the walk)
**Project Type**: mobile + web + serverless, existing
**Performance Goals**: unchanged
**Constraints**: visible vocabulary in Spanish, everything published in English;
walks in `docs/recorridos` in Spanish; no peso figures in the constitution
**Scale/Scope**: eight findings, seven user stories, 26 functional requirements

## Constitution Check

| Principle | Verdict | Why |
|---|---|---|
| **I. Methodology as norm** (R3: ask when data is missing) | **PASS** | Two findings are the rule asking correctly for data nobody gave it. The fix supplies the data; the rules are untouched. FR-007 says so explicitly. |
| **II. Pure Dart domain** | **PASS** | The pace table, the category spelling and the volume warning are domain changes testable with no Flutter. |
| **III. Tests that reach the swimmer (NON-NEGOTIABLE)** | **PASS, and this is the one that bites** | Delivery, consent and deletion all reach her. The rule change for FR-012 needs its own rules tests on the emulators, and the 279 existing ones stay green. |
| **IV. The coach's judgement is not delegated** | **PASS** | Nothing here decides for him. FR-015 moves a decision *back* to him: what was a refusal becomes a warning he answers. |
| **V. Athlete data: minimal, protected, portable** | **WATCH** | FR-006 adds a date of birth to the record the coach fills. That is personal data about a minor, and it is the datum the consent gate already depends on — so it is minimal and justified, but it is new personal data and the deletion and export paths must carry it. |
| **VI. Honest freemium** | **PASS** | The gate in FR-004 asks about belonging, never about paying: a lapsed subscription does not end a membership. |
| **VII. Vertical slices and simplicity** | **PASS** | Seven stories, each shippable alone. |
| **VIII. Internal load control** | **PASS** | FR-015 makes the volume check advisory; the audit's own criteria are untouched. |

**Gate: PASS**, with principle V flagged rather than waved through.

### The one place this plan could violate principle IV, and does not

FR-012 lets him delete an approved plan, and approved plans are immutable
because they carry his signature. **Deleting is not editing**: the fix must
keep a signed plan unmodifiable while allowing it to be removed entirely, and
the rule has to say the difference. Dropping the immutability condition to make
deletion work would quietly make signed plans editable, which is feature 001's
FR-025 and not ours to repeal.

## Project Structure

### Documentation

```
specs/023-second-corrections-batch/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
└── checklists/requirements.md
```

### Source (existing paths this batch touches)

```
lib/datos/serializacion.dart            — the category round trip
lib/ui/peticion/peticion_del_nadador.dart — the gate, and the exact date
lib/ui/nadadores/pantalla_perfiles.dart — the age fields
lib/ui/planes/pantalla_plan.dart        — approval that never landed
lib/dominio/entidades/plan.dart         — sePuedeBorrar
lib/dominio/entidades/ciclo_vida_plan.dart — delivery needs a swimmer
lib/dominio/generacion/ritmos.dart      — his five paces, and the pool
lib/dominio/generacion/validacion_peticion.dart — refusal becomes warning
lib/ui/alta/pantalla_alta.dart          — the hidden continue button
firebase/firestore.rules                — deletion of signed plans
firebase/test/                          — its rules tests
```

## Declared negative controls

Each is **measured** by removing the behaviour and naming which test falls.
Feature 017 closed at seven of eleven and named the four that did not fire;
this batch reports the same way.

1. Read only the display spelling → the five-category round trip fails, **and
   not only on one category**.
2. Let the gate ask `ficha == null` again → the no-community half fails while
   the with-community half keeps passing.
3. Remove the age fields → an adult is held by the consent gate again.
4. Make the age rule lenient instead of feeding it → a minor's plan is
   delivered. **This control must fail loudly**; it is the one that protects
   Ley 1581.
5. Drop the persistence from the approve path → the state read back is draft.
6. Keep the snackbar but lose the write → the test that reads storage fails
   while any test that reads the screen keeps passing. **This is the control
   that proves the bug was invisible**, and it is the sharpest one here.
7. Let delivery proceed with no swimmer → the assignment precondition fails.
8. Remove the deletion cost dialog → something is deleted with nothing shown.
9. Loosen the rule to allow editing a signed plan, not only deleting it → a
   rules test fails. Without this, FR-012's rule change could repeal FR-025 of
   feature 001 unnoticed.
10. Turn the volume warning back into a refusal → the 60-minute test fails.
11. Revert one pace to its old value → the minutes a warning quotes change.
12. Remove the exact-date control → the six-week request has nowhere to go.

**Twelve declared.** Any that cannot be made to fire is reported as NOT
MEASURED with its reason, never as passing.

## Standing rule for this batch

Every UI check asserts **first that what it is about to inspect exists**.
Feature 017 ended with a constitutional control that passed over a screen with
zero text fields, which is indistinguishable from passing because the code is
right. That is now a rule here, not a lesson.

## Complexity Tracking

No constitutional violation requires justification. The one risk —
principle V's new personal datum — is tracked in the Constitution Check rather
than deferred.
