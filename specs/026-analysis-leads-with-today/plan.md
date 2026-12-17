# Implementation Plan: Análisis leads with today

**Branch**: `026-analysis-leads-with-today` | **Date**: 2026-12-17 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/026-analysis-leads-with-today/spec.md`

## Summary

Análisis sorts a swimmer's sessions descending by date, so the top of the screen
is training that has not happened yet and the session the coach came for is near
the bottom — measured at **42 of 42 on the first day of a macrocycle, 36 of 42 two
weeks in**. The fix is to lead with today's session, or the next one, followed by
what has already passed, most recent first, with the remaining upcoming sessions
behind one collapsed line that states how many it holds.

The order moves to the existing «which session is now» rule rather than a new one,
by widening that rule to accept the set of sessions it was already working on. The
groups the screen presents become derived getters on the reading, so the collapsed
line's count cannot disagree with what it opens to.

**The feature was found by measuring and its premise was corrected by measuring**:
the spec said Análisis leads with the oldest session, and the truth is the
opposite. See [research.md](research.md).

## Technical Context

**Language/Version**: Dart 3 / Flutter (stable), as the repo is pinned

**Primary Dependencies**: none added. Flutter's own `ExpansionTile` for the
collapsing control, following `lib/ui/macrociclo/revisar_macrociclo.dart`

**Storage**: none touched. This feature reads; nothing about a session or a plan
is written

**Testing**: `flutter_test` for domain and widget tests; `firebase/` rules suite
untouched (`npm test`, 284 of 284)

**Target Platform**: Flutter app and PWA — the finding came from the deployed PWA
on a phone

**Project Type**: mobile/web app with a pure-Dart domain (principle II)

**Performance Goals**: the list stays lazily built. The collapsed group is what
keeps 42 rows from being spread across the screen, and no part of this feature
requires building every row — which is exactly the cost the swimmer's screen pays
for scrolling to today (research.md, Decision 1)

**Constraints**: domain stays free of Flutter and Firebase; collapsing controls
are measured at 200% text and for touch area, per the feature 005 lock; no second
rule for «which session is now»

**Scale/Scope**: one domain file, one ordering rule widened, one screen, one new
control, one shared test helper whose blind spot is part of the work. Measured:
42 sessions across 3 mesocycles in a real derived macrocycle

## Constitution Check

*GATE: checked before Phase 0, re-checked after Phase 1. Constitution v2.1.0.*

| Principle | Verdict | Why |
|-----------|---------|-----|
| **I. Metodología del Entrenador como Norma** | PASS | Nothing methodological is decided here. The order in which sessions are read is not methodology, and no content of a session is produced or changed. |
| **II. Dominio en Dart Puro y Verificable** | PASS | The ordering and the grouping stay in `lib/dominio/`, pure Dart. The widened rule stays in `lib/dominio/calculo/`. The UI gains a control and no decisions. |
| **III. Pruebas de las Reglas que Llegan al Nadador** | PASS, untouched | No rule changes. `firestore.rules` is not touched and the suite stays at 284 of 284. If that count moves, stop and find out why. |
| **IV. El Criterio del Entrenador no se Delega** | PASS, **and it bites twice** | The app must not call a future session «hoy» (FR-005), and must not assume a day for an undated one (FR-006). Both are the app declining to state what it does not know. |
| **V. Datos de Deportistas: Mínimos, Protegidos y Portables** | PASS | Nothing is stored, logged or sent. No name or identifier enters a log. |
| **VI. Freemium Honesto** | N/A | No limit, price or tier is involved. |
| **VII. Rebanadas Verticales y Simplicidad** | PASS | No dependency added. No new shared component for a single use site — the existing `ExpansionTile` precedent is reused. |
| **VIII. Control de Carga Interna** | PASS, **and FR-011 is its guard** | A pain report and an answer that cannot be placed already have their own sections above this list. The collapsed group holds only sessions still ahead, which by construction have nothing reported about them. External and internal load stay apart (decision D8). |

**Quality gates before closing**, in the constitution's order: `flutter analyze`
clean → `flutter test` green → rules suite in the emulator → manual walk on at
least one platform.

**Deviations**: none. The Complexity Tracking table is therefore omitted.

## Project Structure

### Documentation (this feature)

```text
specs/026-analysis-leads-with-today/
├── spec.md              # Re-validated 2026-12-17; premise corrected
├── plan.md              # This file
├── research.md          # Phase 0: the two measurements and five decisions
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1: the controls, with what to remove
├── contracts/
│   └── ui.md            # Phase 1: the widget keys, as contract
├── checklists/
│   └── requirements.md  # 16 of 16, re-validated
└── tasks.md             # NOT created here — /speckit-tasks
```

### Source code touched

```text
lib/
├── dominio/
│   ├── calculo/
│   │   └── sesion_del_dia.dart          # the rule, widened to a session set
│   └── analisis/
│       └── lectura_del_nadador.dart     # the order, and the four groups as getters
└── ui/
    └── analisis/
        ├── lectura_de_un_nadador.dart   # the collapsed line; still presents what it receives
        └── sesion_y_respuesta.dart      # the «hoy» / «la próxima» marking

test/
├── dominio/
│   ├── calculo/
│   │   └── (the widened rule, over a session set)
│   └── analisis/
│       ├── lectura_del_nadador_test.dart   # inherited: seeds only the past
│       └── dobles_de_analisis.dart         # shared doubles, reused
└── ui/
    └── analisis/
        ├── ayuda_analisis.dart             # THE BLIND SPOT: seeds only the past
        └── (new tests for order, marking and collapsing)
```

**Structure Decision**: the existing `dominio` / `datos` / `ui` split is kept, and
this feature deliberately puts nothing new in `datos/` — it reads what is already
read. The order lives in `dominio/analisis/` where the current order lives, and
the «which session is now» decision stays the single one in `dominio/calculo/`.
See research.md, Decisions 2 and 3, and the asymmetry note about feature 025.

## How this plan is built, phase by phase

The order is fixed by one rule: **nothing is believed until a test falls.**

1. **The gate.** Before a line of production code changes: a test asserting that
   the first session Análisis presents is today's. **It must fail**, and the
   prediction is written in advance — today's session sits at position 42 of 42 on
   day one of a derived macrocycle, and 4 of 7 on the smaller seeded case. If it
   passes, the defect is not where the measurement says and the work stops to find
   out where.
2. **The rule, widened** — `queTocaHoy` accepting the set of sessions it already
   works on, with the `Plan` entry point delegating. Its existing call site and
   tests must keep passing untouched; if they need editing, the widening changed
   behaviour and that is a bug, not a step.
3. **US1, the order**, in the domain, using that rule.
4. **US2, the marking**, distinguishing «hoy» from «la próxima» — which the sealed
   result of the rule already distinguishes, so the screen reads a state rather
   than comparing dates.
5. **US3, the collapsed group**, with its count derived from what it opens to.
6. **The measurement phase, which is its own phase and not polish.** Each control
   is measured by removing the behaviour and running the named test. A control
   that does not fire is reported **NOT MEASURED with its reason**, never marked
   done quietly. The controls and what to remove are in
   [quickstart.md](quickstart.md).
7. **The walk**, by hand, against the seeded emulators — because feature 025's
   walk found three things 3649 tests did not, and all three were «built, tested,
   green, and unreachable».

### The inherited tests are part of the work, not collateral

`ayuda_analisis.dart` seeds three sessions, all in the past, and thirteen UI tests
hang off it. Seeding a future session there may move inherited expectations.
**Each one that moves gets named** — what it asserted, and why that was wrong —
rather than quietly adjusted. Feature 025's two inherited assertions were the
finding, not the cost of the finding.

## Risks, and where each one is caught

| Risk | Caught by |
|------|-----------|
| A second «which session is now» rule is written for this screen | SC-004: remove the shared rule, substitute a local one, and a test must fall |
| The collapsed line's count is written rather than derived | SC-005: a test derives both sides from the same seeded plan; and the count is a getter over `respuestas`, so it cannot be stored |
| A test finds a control by its text and passes with the behaviour removed | Keys are contract (`contracts/ui.md`), searched by key or type, never by text — research.md, Decision 5 |
| The 800×600 test window hides what is below the fold, and this feature is about what is above it | Tests assert the **sequence of keys** from the reading, not what is painted on screen; where a widget test must see the list, the tall-screen harness is used |
| The collapsing control is unreachable at large text or small touch area | The feature 005 lock, measured at 200% text and for touch area |
| An undated session is treated as upcoming | FR-006, and measurement A says the derivation never produces one — so this is a guard, sized as a guard |

## Phase 1 output

- [data-model.md](data-model.md) — what the reading gains, and what it must not gain
- [contracts/ui.md](contracts/ui.md) — the widget keys, literal
- [quickstart.md](quickstart.md) — the gate, the controls, and the walk

## Post-design Constitution re-check

Re-checked after Phase 1 with the data model and contracts in hand: **no principle
moves from PASS.** The design adds no dependency, no stored field, no second rule,
and no methodological statement. The one thing it adds to the domain — four
derived getters — exists precisely so that the screen cannot hold a figure that
disagrees with the list, which is principle VIII's concern about what reaches the
coach and principle IV's about what the app asserts.
