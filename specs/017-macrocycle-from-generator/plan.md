# Implementation Plan: The macrocycle from the generator

**Branch**: `017-macrocycle-from-generator` | **Date**: 2026-12-14 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/017-macrocycle-from-generator/spec.md`

## Summary

Open from the generator the capability feature 009 already has, without building
a second engine, and settle the two edges of the competition date.

Phase 0 measured the ground rather than assuming it, and it moved the work:
**two of the five areas are smaller than the spec implies and one is larger.**
His Q1 answer — leftover weeks go to accumulation — is already what the code
does, so that requirement becomes a sentence and a lock, not an algorithm. His
Q2 posture already half exists in the per-block warnings; what is missing is the
total shortfall and the ways out. And FR-018 cannot be built at all on the
repository as it stands, because a macrocycle the coach has not delivered is
invisible to every method that exists.

The approach throughout is to **reach the existing door from a new place**:
`PantallaEstructura` is entered with values pre-filled, `derivarMacrociclo` is
called exactly as the other door calls it, and nothing derives sessions by a new
route.

## Technical Context

**Language/Version**: Dart 3.x / Flutter (stable channel, as the repository pins it)

**Primary Dependencies**: Flutter for the UI; `cloud_firestore` and
`firebase_auth` at the edges only. The domain stays pure Dart with no Flutter
import, as principle II requires.

**Storage**: Firestore, reached only through `RepositorioPlanes` and
`RepositorioMacrociclos`. **This feature needs a repository method that does not
exist** (see Constitution Check), and therefore a Firestore rule and a rules test.

**Testing**: `flutter test` for domain and widget tests; `firebase emulators` with
the Node rules suite for the security rule. Each new rule gets a **measured**
negative control, per principle III.

**Target Platform**: Android (Pixel 7 is the reference device) and the web PWA.
Both are walked by hand before the feature closes.

**Project Type**: Single Flutter application with a pure-Dart domain.

**Performance Goals**: Deriving a macrocycle is already a synchronous domain
operation; this feature adds no work to it. The only new read is the in-flight
check, which must be **one query**, not one per swimmer — the rule
`macrocicloPorNadador` already set.

**Constraints**: Offline-capable, as the deterministic route already is. No
language model touches any field (principle IV, M9). No new confirmation step
(FR-007).

**Scale/Scope**: One coach, tens of swimmers. A macrocycle is up to ~24 weeks of
derived sessions, which is the largest single write the app performs.

## Constitution Check

*GATE: must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Principle | Gate | Verdict |
|---|---|---|
| **I. Methodology is normative** | No second source of a methodological fact; R3, ask when data is missing | **PASS, and it is the design.** No second engine (FR-003). Q2's answer is R3 applied: when the run-up is short the app asks instead of choosing (FR-011, FR-011b). |
| **II. Pure-Dart domain** | Nothing Flutter in `lib/dominio` | **PASS.** The shortfall and the in-flight check are domain facts; only their presentation is UI. |
| **III. Tests, non-negotiable, with a measured control each** | Every rule locked, every control observed failing | **PASS, with work.** Controls listed below; the Firestore rule needs its own. |
| **IV. The coach's judgement is not delegated** | One confirmation, his edits stand, nothing reaches a swimmer unsigned | **PASS, and it is the hard limit.** FR-006, FR-007, FR-012. Output born `borrador` (FR-005). |
| **V. Minors' data** | Minimal, protected | **PASS.** No new personal field is stored. |
| **VI. Honest freemium** | No invented scarcity | **Not touched.** No tier, quota or price is read or written. |
| **VII. Vertical slices, `flutter analyze` clean** | Each story shippable alone | **PASS.** US1 ships without US2 or US3. |
| **VIII. Internal load control** | — | **Not touched.** |

### The one place this feature pushes on the rules

FR-018 asks whether a macrocycle is already in flight. Research §3 found that
**no existing method can answer that**: `deNadador` returns delivered macrocycles
only, and its own documentation forbids widening it — «dejar que esta los
devuelva volvería a romper la pantalla de la nadadora». So this feature either:

- **(chosen)** adds a coach-side method that reads the coach's own community's
  macrocycles including drafts, with a Firestore rule that permits exactly that
  and denies a swimmer the same read, plus a rules test and its measured negative
  control; or
- scopes FR-018 to delivered macrocycles only, which would make it miss the
  commonest case — a draft started an hour ago.

The first is chosen because the second would ship a check that does not check.
**This is the only part of the feature that touches security rules, and it is
called out here so it cannot arrive unnoticed.**

### Negative controls this feature owes

Each must be **observed failing**, never argued:

1. Make the leftover weeks go somewhere other than accumulation → the FR-010 lock
   fails, and only it.
2. Remove the shortfall statement → the FR-011 test fails while the per-block
   Issurin warnings still pass, proving the two are not the same assertion.
3. Make the app choose a way out instead of offering them → FR-011b's test fails.
4. Remove the in-flight check → FR-018's test fails.
5. Let a swimmer read the new coach-side query → the rules control fails.
6. Derive before confirmation → FR-006's test fails.
7. Add a second confirmation step → FR-007's test fails.
8. Add a fifth segment to the `Generar` strip → the four-segment lock fails.

## Project Structure

### Documentation (this feature)

```text
specs/017-macrocycle-from-generator/
├── plan.md              # This file
├── research.md          # Phase 0 — what the code already does, measured
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1
├── contracts/           # Phase 1
├── checklists/
│   └── requirements.md
├── spec.md
└── tasks.md             # /speckit-tasks, not created here
```

### Source code

```text
lib/
├── dominio/
│   ├── macrociclo/
│   │   ├── esqueleto_propuesto.dart   # the shortfall is computed here
│   │   ├── derivar_macrociclo.dart    # unchanged: one engine
│   │   └── guardar_macrociclo.dart    # unchanged
│   ├── generacion/
│   │   └── peticion.dart              # the span asked for
│   └── repositorios/
│       └── repositorios.dart          # the new coach-side read
└── ui/
    ├── generacion/
    │   └── pantalla_peticion.dart     # the span control, inside the tab
    ├── macrociclo/
    │   └── estructura.dart            # entered pre-filled; not forked
    └── hub/
        └── contenidos.dart            # NOT a fifth segment

test/
├── dominio/macrociclo/                # shortfall, leftover, in-flight
├── ui/generacion/                     # the span control and what it carries
└── ui/macrociclo/                     # one confirmation, edits stand

firebase/
├── firestore.rules                    # the coach-side read
└── test/                              # its rules test and control
```

**Structure Decision**: the existing layout, unchanged. This feature adds no
directory and no layer. The only structural statement it makes is a negative one:
the span control lives inside the Generador tab in `pantalla_peticion.dart`, and
**not** as a fifth `ButtonSegment` in `contenidos.dart`, because that strip's
arithmetic is already over the Pixel 7's width (research §5).

## Complexity Tracking

| Violation | Why needed | Simpler alternative rejected because |
|---|---|---|
| A new repository method and Firestore rule for the in-flight read | FR-018 asks about drafts, and every existing method is scoped to delivered macrocycles by a rule that rejects any query not saying «entregado» | Widening `deNadador` is forbidden in writing by its own documentation — it would break the swimmer's screen. Scoping FR-018 to delivered macrocycles would ship a check that misses the commonest case. |
| Pre-filling the structure screen rather than passing the request through | The two doors want different objects: derivation needs a `Nadador`, the generator has a `PeticionGeneracion` with no swimmer | Synthesising a throwaway `Nadador` from the request would put a swimmer-shaped object with nobody behind it through `faltasParaElMacrociclo`, which exists to stop exactly that, and would create a second source of "who this plan is for". |

## Constitution Check, re-evaluated after Phase 1 design

Phase 1 produced `data-model.md`, `contracts/` and `quickstart.md`. Three things
the design surfaced, and what they do to the gates:

1. **`EstructuraConfirmada` has seven fields, and exactly two of them are the
   coach's** — `modeloDeLaPrueba` and `modeloDelNadador`, steps 2 and 3 of section
   4. Three come from the generator's request and two from the skeleton and the
   clock. This **strengthens** principle IV's gate rather than straining it: the
   design can now state which fields the generator must never supply, and the
   quickstart's V1 step 5 checks it by hand.

2. **The shortfall is derived, not stored.** Keeping it out of the data model is
   what keeps principle I's gate green: two values already determine it, and a
   stored third would be the eleventh instance of this project's recurring defect.

3. **The Firestore rule denies a swimmer her own undelivered macrocycle.** Written
   into the contracts deliberately. A draft is work the coach has not signed, and
   principle IV says nothing reaches a swimmer unsigned — so this is the rule
   obeying the principle, not an oversight to be relaxed later.

**No gate moved from PASS.** The one entry in Complexity Tracking — the new
repository method and its rule — is unchanged by the design and is still the only
place this feature pushes on anything.

**One thing the design makes smaller.** SC-007, the phone strip, needs no work at
all: the structural decision not to add a fifth segment satisfies it, and the lock
is a test counting four. It is recorded here so `/speckit-tasks` does not generate
layout work for a criterion that is met by abstention.
