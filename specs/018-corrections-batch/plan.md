# Implementation Plan: The corrections batch

**Branch**: `018-corrections-batch` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/018-corrections-batch/spec.md`

## Summary

Ten findings, all his, closed where each one lives. Phase 0 measured every one
before anything was decided, and the measurement changed the plan three times:
finding 3 is not a filter but a wake-up token spent on one of two cached lists,
findings 7 and 8 are one cause rather than two, and the 90% of finding 10 needs
no probability at all once his breaststroke exception is read as the rule it is.

The approach is the narrowest change per finding that also removes the trap
behind it: reuse `guardarBorrador` rather than add a save button; spend the
existing community token everywhere and **lock it by reading `lib/`** instead of
by a hand-written list of screens; collapse two definitions of a complete profile
into one; declare synonyms rather than deduce them; make the accented component
change what is swum so that three proposals really are three; derive the zones'
tie-break order from the enum and delete its copy; and let the coach's own
classification of the seventy exercises drive the implements.

## Technical Context

**Language/Version**: Dart 3.x / Flutter stable, as the repository already uses.

**Primary Dependencies**: `flutter`, `cloud_firestore`, `firebase_auth`,
`firebase_functions`. **No new dependency is added by this feature** — principle
VII forbids an unjustified one, and nothing here needs one.

**Storage**: Firestore for plans, swimmers, requests and macrocycles; the
device's own store for the swimmer's records; `assets/biblioteca/ejercicios.json`
for the packaged Library, which is where the new per-exercise classification
lives.

**Testing**: `flutter test` (3301 passing, 1 skipped on `main` today), plus the
Firestore rules suite under `firebase/test/`.

**Target Platform**: Android and the PWA, from one Flutter codebase.

**Project Type**: Flutter application with a pure-Dart domain under `lib/dominio`.

**Performance Goals**: no new per-frame work; the HUB's reload after accepting
must not grow beyond one extra list read.

**Constraints**: the generator stays deterministic — same request, same session,
implements included; the domain stays free of Flutter imports; no colour literal
outside `paleta.dart`; Firestore rules deny by default.

**Scale/Scope**: 70 Library exercises to classify; 21 screens, of which this
feature touches 6; 10 findings across 8 user stories.

## Constitution Check

*GATE: checked before Phase 0 research and re-checked after the Phase 1 design.*

The table below is the **post-design** verdict: it was written after
`data-model.md` and `contracts/las-diez.md` existed, so it judges what the
feature will actually build rather than what it intended to. The pre-Phase-0
check raised one question and the design answered it — whether making the
accented component change what is swum would be the software deciding
methodology (principle IV). It is not: the component and its objectives are
already his, declared in `FaseAtr.objetivos`, and what changes is that the
sessions follow the component the proposal already names.

| Principle | Verdict | Why |
|---|---|---|
| **I. The coach's methodology is normative** | **Pass** | Nothing here invents methodology. The implements rule, the breaststroke exception, the diagnosis source and the completeness rule are all his words of 2026-12-09, quoted in the spec. R3's rule «ante datos faltantes el sistema pregunta» is what finding 5 restores: the gate stops guessing who should fill a field and the request asks. |
| **II. Pure, verifiable Dart domain** | **Pass** | The new pieces — the synonym table, the exercise classification, the implements rule, the single completeness rule, the zones' one order — are all domain. None imports Flutter. The UI changes (the Home count, the swimmer lists, the diagnosis list) read the domain and decide nothing. |
| **III. Tests of the rules that reach the swimmer (NON-NEGOTIABLE)** | **Pass, and it is the gate that shapes the work** | Every requirement gets a test with a **measured** negative control: the control removes the behaviour and the test must fail. Two controls are the point of the feature rather than a formality — the one on R2's lock, which must fail when a screen's token is taken away, and the one on the demo proposals, which must fail when the accented component stops changing what is swum. The control that compared labels is exactly how finding 7 hid. |
| **IV. The coach's judgement is not delegated** | **Pass** | The classification of the seventy is his and is not inferred from a name — Phase 0 measured that names would both invent and miss. The diagnosis list offers his declared terms and never deduces one. Nothing auto-resolves a discomfort report. The target event and style move to a request he still signs. |
| **V. Athletes' data: minimal, protected, portable** | **Pass** | No new personal field. Nothing new is logged. Guardian consent still gates a minor's data; a draft written by `guardarBorrador` is the coach's plan and carries no swimmer data beyond what a draft already carries. |
| **VI. Honest freemium** | **Pass, and US5 is here because of it** | Three demo proposals that train the same month are the invented scarcity this principle forbids, and closing finding 7 is what makes the choice real. No price, quota or tier figure enters the repository. |
| **VII. Vertical slices and simplicity** | **Pass** | Each user story is a slice that can be built, tested and shown on its own. No new dependency. `flutter analyze` must stay clean. The roadmap declares the reorder that put 018 before 017. |
| **VIII. Internal load control** | **Pass, untouched** | Nothing here changes what the swimmer records, how it reaches him, or that external and internal load stay apart. The Home's new request count is a count of requests, not a load indicator, and it is read apart from the rest so its failure cannot blank the screen. |

**No violations. The Complexity Tracking table below stays empty on purpose.**

One thing worth stating rather than hiding: **US8 cannot close without data from
him.** That is not a violation of principle IV but an application of it, and the
plan sequences the work so the other seven stories never wait on it.

## Project Structure

### Documentation (this feature)

```text
specs/018-corrections-batch/
├── plan.md              # This file
├── research.md          # Phase 0 — the eight measurements
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1
├── contracts/
│   └── las-diez.md      # Phase 1 — the contract of each finding
├── checklists/
│   └── requirements.md
├── spec.md
└── tasks.md             # /speckit-tasks, not this command
```

### Source Code (repository root)

```text
lib/
├── dominio/                        # pure Dart, no Flutter
│   ├── biblioteca/
│   │   ├── ejercicio.dart          # US8: gains the kick/arm classification
│   │   ├── biblioteca.dart         # US4: consults the synonym table
│   │   ├── sinonimos.dart          # US4: NEW — his inflections, declared
│   │   └── indice_terminos.dart    # US6: feeds the diagnosis list
│   ├── entidades/
│   │   └── nadador.dart            # US3: `faltas` becomes the one rule
│   ├── generacion/
│   │   ├── generador.dart          # US8: writes fins / paddles
│   │   ├── implementos.dart        # US8: NEW — the rule, in one place
│   │   └── reparto.dart            # US7: `ordenDeZonas` deleted
│   ├── metodologia/
│   │   └── zonas.dart              # US7: the one declaration of the order
│   ├── notacion/
│   │   └── analizador.dart         # US4: the silence at line 1016
│   └── demostracion/
│       ├── tres_propuestas.dart    # US5: three that differ
│       └── armar_el_mes.dart       # US5: the accent changes what is swum
├── datos/
│   └── recursos/
│       └── biblioteca_empaquetada.dart   # US8: the classified seventy
└── ui/
    ├── hub/
    │   ├── hub.dart                # US1: persist on review; US2: the token
    │   ├── contenidos.dart         # US2: spend the token everywhere
    │   ├── home_del_entrenador.dart# US2: the waiting-request count
    │   └── cola_del_entrenador.dart# US2: where the count is read apart
    ├── nadadores/
    │   └── pantalla_perfiles.dart  # US2/US3: woken; `faltas` only
    ├── peticion/
    │   └── peticion_del_nadador.dart  # US3: the gate uses the one rule
    └── generacion/
        └── pantalla_peticion.dart  # US6: the diagnosis list

assets/biblioteca/ejercicios.json   # US8: his classification of the seventy

test/
├── dominio/            # the domain rules, one file per behaviour
├── ui/                 # widget tests, including the lock that reads lib/
└── integracion/        # the journeys of US1, US2 and US3 end to end
```

**Structure Decision**: the existing layout is kept exactly. Two new domain
files — `sinonimos.dart` and `implementos.dart` — because each is one rule that
several readers need, and putting either inside its caller is how the duplicated
zone order happened. Nothing moves between layers.

## Phase sequencing

The order is the spec's priorities, and it is also a dependency order:

1. **US1, US2** (P1) — his own journey. Independent of each other.
2. **US3** (P2) — the one completeness rule. Touches `Nadador.faltas`, which US2's
   screens read, so it lands after US2 to keep one set of test fixtures stable.
3. **US4** (P2) — synonyms and the silence. Independent of 1–3.
4. **US5** (P2) — the three proposals. Independent.
5. **US6, US7** (P3) — the diagnosis list and the zones' order. Independent.
6. **US8** (P3) — implements. **Starts with his classification of the seventy**,
   which is why it is last: the other seven close without waiting on data.

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

No violations. No new dependency, no new layer, no new project.
