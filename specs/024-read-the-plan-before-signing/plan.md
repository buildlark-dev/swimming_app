# Implementation Plan: The plan can be read before it is signed

**Branch**: `024-read-the-plan-before-signing` | **Date**: 2026-12-16 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/024-read-the-plan-before-signing/spec.md`

## Summary

The coach signs a macrocycle, answers a request, or is refused a start, in all
three cases without the sessions in front of him. The sessions exist, are read
correctly since feature 023, and are already rendered correctly — **for the
swimmer**. This feature is therefore overwhelmingly wiring, not building: it
carries the existing read-only session view to the coach's three screens, grows
the macrocycle review from counts to a navigable hierarchy, and gives the
macrocycle gate's refusal somewhere to go.

**The single most important finding of Phase 0**: `SesionEnLectura`
(`lib/ui/nadador/sesion_en_lectura.dart`) already renders a session read-only —
parts, series with the coach's own notation, metres, objective, zone
explanations — with no way to alter anything. It was built for the swimmer's
Análisis history. FR-002 and FR-007 describe it exactly. **Building a second
session renderer for the coach would be the defect this project has closed
twelve times**, and would be the one place where the coach's notation could
start reading differently from the swimmer's. That file's own header already
says so, about an earlier duplication it refused.

## Technical Context

**Language/Version**: Dart 3 / Flutter (stable), as the repository pins it

**Primary Dependencies**: Flutter material widgets; Firebase (Firestore,
Functions) for storage and server rules. No new dependency is added by this
feature.

**Storage**: Firestore. `macrociclos/{id}` holds `mesociclos` as an **ordered
list of plan identifiers**, not nested documents; each `planes/{id}` holds its
own `microciclos` and `sesiones`. This shape dictates the whole reading design
below.

**Testing**: `flutter test` (widget + domain), `flutter analyze`, and the
Firestore rules suite under `firebase/` via `npm test`. Baseline at branch
point: analyze clean, **3566 passing / 1 skipped**, rules **284 / 284**.

**Target Platform**: Android (his Pixel 7) and the deployed PWA. Both are the
same Flutter codebase.

**Project Type**: Mobile + PWA client over Firebase. Domain in pure Dart
(principle II), UI on top, rules on the server.

**Performance Goals**: Opening a macrocycle's structure must not read every
mesocycle's sessions up front. A macrocycle of four mesocycles is four document
reads today; the hierarchy must not turn that into a read per microcycle.

**Constraints**: Readable with no connection, as everything the swimmer reads
poolside already is. No names, brands or identifiers in logs or analytics. No
new server function and no change to `firestore.rules` — a signed plan stays
immutable, which the rules already enforce.

**Scale/Scope**: Four screens touched, one widget generalised, one gate given an
exit. No new collection, no new document field, no migration.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Principle | Bearing on this feature | Verdict |
|---|---|---|
| **I. The coach's methodology is the norm** | The hierarchy shown is the methodology's own order — phase, mesocycle, microcycle, session — read from the domain, not invented for a screen. | **Pass** |
| **II. Domain in pure, verifiable Dart** | No domain type is added. The hierarchy already exists in `macrociclo.dart` and `plan.dart`; this feature reads it. | **Pass** |
| **III. Rules that reach the swimmer (NON-NEGOTIABLE)** | `firestore.rules` is not touched. The rules suite must stay at 284 and none of its prohibitions may be replaced by its opposite (SC-006). | **Pass** |
| **IV. The coach's judgement is not delegated** | The hardest gate here. Nothing this feature renders may invent session content, and **the macrocycle gate must not be loosened** (FR-014): it refuses because the fields are genuinely absent, which 023 measured. The feature gives the refusal an exit; it does not remove the refusal. | **Pass, and watched** |
| **V. Athlete data: minimal, protected, portable** | Reading only, except User Story 4, which writes two fields the coach himself types into a record he already administers. No new data is collected. | **Pass** |
| **VI. Honest freemium** | Untouched. This feature neither gates nor ungates anything. | **N/A** |
| **VII. Vertical slices and simplicity** | Four user stories, each independently testable and each a complete journey. The feature reuses `SesionEnLectura` rather than adding a parallel renderer. | **Pass** |
| **VIII. Internal load control** | Untouched: no zone, no volume, no intensity is computed or changed here. | **N/A** |

**No gate requires justification.** Nothing in this feature needs an exception,
which is itself the signal that it is the right shape: it adds no rule, relaxes
no rule, and stores nothing new.

## Project Structure

### Documentation (this feature)

```text
specs/024-read-the-plan-before-signing/
├── plan.md              # This file
├── research.md          # Phase 0 output — what the code actually does today
├── data-model.md        # Phase 1 output — the hierarchy as it already exists
├── quickstart.md        # Phase 1 output — how to prove it, including the measurements
├── checklists/
│   └── requirements.md  # From /speckit-specify
├── contracts/
│   └── ui.md            # Phase 1 output — the UI contracts this feature owes
└── tasks.md             # NOT created by /speckit-plan
```

### Source Code (repository root)

```text
lib/
├── dominio/
│   ├── macrociclo/
│   │   ├── macrociclo.dart              # READ ONLY — the hierarchy (009)
│   │   └── esqueleto_propuesto.dart     # READ ONLY — faltasParaElMacrociclo, the single gate
│   └── entidades/
│       ├── plan.dart                    # READ ONLY — microciclos, sesiones, sesionesDe()
│       └── nadador.dart                 # READ ONLY — FaltaEnPerfil
└── ui/
    ├── nadador/
    │   └── sesion_en_lectura.dart        # GENERALISED — gains a coach-side opening
    ├── macrociclo/
    │   ├── revisar_macrociclo.dart       # US1 + US2 — counts become a navigable hierarchy
    │   └── estructura.dart               # US4 — the refusal gains an exit
    ├── planes/
    │   └── pantalla_plan.dart            # US1 — microcycles become openable; FR-009 notice
    ├── hub/
    │   ├── cola_del_entrenador.dart      # US3 — the queue details the draft
    │   └── hub.dart                      # US2 — the read path stops swallowing failures
    └── nadadores/
        └── pantalla_perfiles.dart        # US4 — the two fields, reached from the refusal

test/
├── dominio/macrociclo/                   # existing measurement of the gate (023)
└── ui/
    ├── macrociclo/                       # revisar_macrociclo_test.dart, estructura_*_test.dart
    ├── planes/                           # la_firma_aterriza_test.dart, puerta_de_publicacion_test.dart
    └── hub/                              # cola_del_entrenador_test.dart and the 023 batch
```

**No new directory.** Every file this feature touches already exists, which is
the plan's main claim: this is a wiring feature.

## How each user story is built

### US1 — the sessions are visible before signing (P1)

Two screens, because "before signing" has two shapes.

**A macrocycle under review** (`revisar_macrociclo.dart`). `_Mesociclo` is a
`StatelessWidget` that today prints `'N microciclos · N sesiones · N m · N%
técnico'` and holds one `ExpansionTile` for the section-16 audit. It gains a
second expansion: microcycles, and under each its sessions, each session a tap
that opens `SesionEnLectura`. **The expansion pattern is already there**, so
this is the cheapest correct shape and it keeps the audit where it is.

**A single plan** (`pantalla_plan.dart`). `_Microciclos` prints each microcycle
with `'${plan.sesionesDe(microciclo.id).length} sesiones'`. `sesionesDe` is
already the single rule mapping a microcycle to its sessions, so each session
becomes a tap on the same list. FR-009's notice — that he has not opened any
session — also lives here and on the review screen, beside the signing control.

### US2 — the sessions survive delivery (P1)

The entry point already exists: `pantalla_perfiles.dart` has a «Ver su
macrociclo» button, and `hub._verSuMacrociclo` already reads the macrocycle and
each mesocycle plan by identifier. So US2 needs **no new navigation** — US1's
work on `_Mesociclo` surfaces there automatically, because it is the same
screen.

What US2 does need is FR-008, and it is a real defect, not a hypothetical:
`_verSuMacrociclo` collects mesocycles with `if (plan != null) mesociclos.add(plan)`
and returns early on `if (macrociclo == null) return;`. **A mesocycle that fails
to read silently disappears from a macrocycle, and a macrocycle that fails to
read makes the button do nothing at all.** Both must say what happened.

### US3 — a requested plan is detailed before it is answered (P2)

`cola_del_entrenador.dart` shows the draft as name, `'N sesiones · estado'`, and
the full audit table. The code's own comment already states this feature's
principle — that showing a reduced version here would make approving from the
queue mean approving with less information than approving from the editor — and
then shows a reduced version of the plan's *contents*. The fix is to render the
draft's microcycles and sessions the same way `pantalla_plan.dart` does.

**One correction to the spec's wording.** US3 scenario 1 asks for «phase,
mesocycle, microcycle, session». A plan drafted from a swimmer's request is a
*microcycle* plan: it has a `faseAtr` but no mesocycle list, because it is not
part of a macrocycle. Rendering a mesocycle level there would be inventing a
level that does not exist. **The levels that exist are shown and no more**,
which is the same restraint the spec applies to the derivation's missing week.

### US4 — the refusal leads somewhere (P2)

The dead end is precise. `estructura.dart` computes
`_faltas = faltasParaElMacrociclo(_fichaDelMacrociclo)` and its `build` is
`if (faltas.isNotEmpty) → an Aviso and nothing else` / `if (faltas.isEmpty) → the
whole screen`. The notice names what is missing and offers no action.

The notice gains an action that opens the two fields, saves them to the record,
and lets the screen continue. **The gate itself is not touched** (FR-014), and
the list of what is missing keeps coming from `faltasParaElMacrociclo`
(FR-013) — which it already does, so FR-013 is satisfied before this feature
starts and must still be satisfied after.

**The one structural change US4 needs**: `_fichaDelMacrociclo` derives from
`widget.ficha`, which the screen cannot change. To continue after filling the
fields, the screen must hold the updated record in its own state. That is the
whole of US4's risk, and it is why US4 is listed after US1.

**A path already exists and is worth knowing before building another.** When the
coach arrives from the generator, `desdeElGenerador` supplies the event and the
target style as a fallback, and `_fichaDelMacrociclo` merges them — so the
refusal never fires on that route. US4 is the same idea for the route that has
no request to borrow from, and the merge logic is the precedent to follow rather
than a second mechanism to invent.

## How the controls are measured, not reasoned

This is part of the method, not an extra step, and the plan is wrong if it is
skipped.

**Every control this feature adds is measured by removing the behaviour and
watching a named test fall.** A control whose removal breaks nothing is reported
as **NOT MEASURED, with the reason**, exactly as the signing lock was in 023 —
where `if (_firmando) return;` and `onPressed: _firmando ? null : _aprobar`
cover each other, so neither half falls alone and only removing both is a
measurement.

**And the tests must look at behaviour, not at labels.** Phase 10 of 023 caught
two of its own tests this way: one found the signing control by the text
«Aprobar» and passed with the lock removed, because while signing the label says
«Firmando…»; another looked for a community's name anywhere on screen and passed
with the notice removed, because a different card names it too. So for this
feature:

- A session's contents are asserted by a key on the session view and by text
  **inside** it (`find.descendant`), never by text that the summary line also
  carries. `'N sesiones'` appears on the card already; finding it proves nothing.
- Every UI test first asserts that what it is about to look at exists — the
  lesson of 017.
- FR-008's distinction is measured by making the two messages identical and
  watching a test fall. If none falls, the distinction is decorative.

## Complexity Tracking

No constitutional gate required an exception, so this table records the two
costs the design does carry, for the record rather than as violations.

| Cost | Why it is accepted | What was rejected |
|---|---|---|
| `SesionEnLectura` grows a second way to be opened, and its title stops being written only for the swimmer | One renderer, two readers. The alternative is two renderers and two places where the coach's notation can drift apart | A coach-side session widget. Rejected: it is the project's recurring defect, and the file's own header refuses an earlier version of the same duplication |
| Reading a macrocycle's sessions costs one document read per mesocycle | The reads already happen in `_verSuMacrociclo`, so US2 adds none. US1 must not make it worse by reading per microcycle | Eager-loading every session on open. Rejected: it multiplies a cost he pays on a phone |

## Constitution Check, re-evaluated after Phase 1

Nothing in the design changed a verdict. Three things came out of Phase 0 and 1
that the gate table did not anticipate, and each is recorded rather than folded
away:

1. **FR-013 is already satisfied.** `estructura.dart` already reads
   `faltasParaElMacrociclo`, so principle IV's hardest requirement here is a
   property to preserve, not work to do. It is still measured, because a property
   nobody measures is a property nobody notices losing.
2. **Two live defects were found in the read path** that FR-008 names but the
   spec did not know about: a failed mesocycle read disappears from a macrocycle,
   and a failed macrocycle read makes the button do nothing. Neither weakens a
   principle; both make FR-008 concrete work instead of a precaution.
3. **One requirement of the spec is declined as written.** US3 scenario 1 asks
   for a mesocycle level on a plan that has none. Rendering it would be the
   screen asserting a level of the methodology that does not exist, which
   principle IV forbids. The intent is met: he can read the plan before
   answering, in the shape the plan has. See research.md, decision 4.

**Rules suite**: untouched by design. It must finish at 284 or higher with no
prohibition replaced by its opposite (SC-006). A rules count that moved means
something unintended happened and the branch is wrong, not the count.
