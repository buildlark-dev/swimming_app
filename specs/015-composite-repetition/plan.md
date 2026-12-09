# Implementation Plan: The composite repetition

**Branch**: `015-composite-repetition` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/015-composite-repetition/spec.md`

## Summary

A repetition stops being one thing. `Serie` gains an ordered list of stretches,
empty by default, so every series written since feature 001 keeps behaving
exactly as it does. Each stretch carries its own distance and, optionally, its
own zone and its own exercise, which is what lets `6x50 L (25 ROZAR SUPERFICIE +
25N)` be one repetition rather than two lines — the transfer works **because**
there is no pause.

The approach follows from one measured fact. `agregacion_plan.dart:44` charges
every metre of a series to one zone, and `sesion.todasLasSeries` flattens the
parts away, so no counter knows which part a series came from. So the metres are
told the truth in **one** place: a derived breakdown on `Serie` that splits its
metres by zone and by technical work, which the aggregation, the technical
percentage and the unassigned-metres count all read instead of reading `.zona`
directly. The twelve readers that merely *label* a series keep reading `.zona`
and stay correct.

The generator writes composites in two places and nowhere else, as he decided:
the drill-to-swim transfer, and the stronger ending of a warm-up when the central
block is demanding.

## Technical Context

**Language/Version**: Dart 3 / Flutter stable, as the repository already pins

**Primary Dependencies**: none new. This feature adds no package, no
architecture layer and no state manager, so principle VII's justification
requirement does not arise.

**Storage**: Firestore for published plans, local store for the swimmer's own
records. One additive key, `tramos`; absent means no stretches, so nothing
stored is rewritten.

**Testing**: `flutter test`, the real Library from
`assets/biblioteca/ejercicios.json` via `cargarBibliotecaReal()`

**Target Platform**: Android, and the PWA at `swimming-app-ab45f.web.app`

**Project Type**: single Flutter application with a pure-Dart domain

**Performance Goals**: a composite is a short list inside an existing object; a
generated month is composed in well under a second today and must stay there.

**Constraints**: the domain stays pure Dart with no Flutter imports (principle
II). The notation round trip is a contract, not a nicety (FR-009). Plans composed
before this feature must render byte-identically (FR-028).

**Scale/Scope**: one new entity, one field on `Serie`, three readers that must
change, nine that must not, and the generator's two new behaviours.

## Constitution Check

*GATE: passed before Phase 0; re-checked after Phase 1 — see below.*

| Principle | Verdict | How |
|---|---|---|
| **I. The coach's methodology is the norm** | Pass | The notation being implemented is his, read off his own lines. The one place his chat spelling and the Library disagree — *"Rozando superficie"* versus `ROZAR SUPERFICIE` — is raised with him rather than resolved by guessing (research Decision 6). |
| **II. Pure, verifiable Dart domain** | Pass | `Tramo`, the `Serie` field and the breakdown are all pure domain. No Flutter import crosses into `lib/dominio/`. |
| **III. Tests of the rules that reach the swimmer (NON-NEGOTIABLE)** | Pass, and it is the heart of the feature | Every behaviour gets a typical case and a boundary case, and every one gets a **measured negative control**. The three that matter are named in `quickstart.md`. The audit criteria keep their own failing tests. Generated plans must still satisfy the audit **by construction** across five categories, three phases and both pool lengths (FR-026, SC-005). |
| **IV. The coach's judgement is not delegated** | Pass | The engine writes composites in two places he chose, and nowhere else (FR-023). He can type one anywhere. The feature invents no exercise, no intention and no notation he has not written — explicitly including implements on a single stretch, which is left unmodelled because none of his lines has one. |
| **V. Minors' data** | Not touched | No new field about a person, no new collection, no change to consent or to what leaves the device. |
| **VI. Honest freemium** | Not touched | No limit, price or tier is involved. |
| **VII. Vertical slices and simplicity** | Pass | The slice runs data → rule → screen: the coach types it, the audit counts it, the swimmer reads it. No dependency, layer or state manager is added, so nothing needs justifying here. `flutter analyze` must stay clean with no new warning. |
| **VIII. Internal load control** | Pass, and this is the principle most at risk | The feature exists because the current app mis-reports load: `4x50 (35N + 15A3)` is stored as 200 m of A3, so 140 m of easy swimming count as threshold work and a phase distribution over-reports hard volume. FR-012 and SC-002 require the distribution to equal a by-hand stretch count with zero discrepancy. |

**Re-check after Phase 1 design**: no verdict changed. The design adds one
entity, one field and one derived accessor; it removes nothing and it loosens no
existing invariant. The only new risk the design itself introduces is the stale
`N` zone described in research Decision 4, which is recorded with its window and
needs a test rather than an assumption.

**Complexity Tracking**: not applicable — no violation to justify.

## Project Structure

### Documentation (this feature)

```text
specs/015-composite-repetition/
├── plan.md                        # This file
├── spec.md                        # What and why
├── research.md                    # Phase 0: six decisions, measured
├── data-model.md                  # Phase 1: Tramo, Serie, who reads what
├── quickstart.md                  # Phase 1: five checks and three controls
├── contracts/
│   └── notacion-tramos.md         # Phase 1: the grammar, reads, refusals, round trip
├── checklists/
│   └── requirements.md            # Spec quality, 16 of 16
└── tasks.md                       # Phase 2 — NOT created by /speckit-plan
```

### Source Code

```text
lib/dominio/
├── entidades/
│   ├── tramo.dart                 # NEW — the stretch, with T1–T3
│   └── serie.dart                 # tramos, S1–S4, repartoPorZona
├── notacion/
│   ├── analizador.dart            # reads a stretch list; reports its own failures
│   └── renderizador.dart          # writes it back in his format
├── calculo/
│   ├── agregacion_plan.dart       # metrosPorZona and metrosSinZona per stretch
│   └── calculo_sesion.dart        # technical percentage per stretch
├── auditoria/criterios.dart       # inherits the fix; C11 must stay quiet
└── generacion/
    ├── como_se_escribe_una_serie.dart   # technique by pool length
    ├── generador.dart                   # the transfer and the stronger ending
    └── compositor_sesion.dart           # resolves N against the part

lib/datos/serializacion.dart       # additive `tramos` key
lib/ui/nadador/sesion_en_lectura.dart  # the stretches, in order, effort in words

test/dominio/
├── entidades/el_tramo_test.dart              # NEW
├── notacion/los_tramos_se_leen_test.dart     # NEW — the contract's tables
├── calculo/los_metros_por_tramo_test.dart    # NEW — FR-012, SC-002
└── generacion/la_transferencia_test.dart     # NEW — FR-022, FR-023a
```

**Structure Decision**: the existing layout, unchanged. The domain stays pure
Dart under `lib/dominio/`, storage under `lib/datos/`, screens under `lib/ui/`,
and tests mirror that tree. One new entity file and four new test files; no new
directory, no new layer.

## What this plan deliberately leaves alone

Nine of the twelve readers of `serie.zona` **do not change**, and that is a
decision rather than an oversight: the zone chip, the editor's notice panel, the
analysis screens, the plan screens and `ritmos_competencia.dart` all label or
filter by the series' own band, which stays correct for a composite. They are
listed in `data-model.md` §3 so that the day one of them turns out to need the
breakdown, the list says it was considered.

Two defects found on the way are **not** this feature's to fix, and are recorded
in research Decision 6 rather than silently inherited: a mixed-case exercise
absent from the Library is dropped in silence by feature 002's parser, and his
chat spelling of one exercise differs from the Library's. The first is the reason
the stretch parser reports its own failures instead of trusting the existing
path.
