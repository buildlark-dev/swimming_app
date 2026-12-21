# Quickstart — Validating «The demo does not mix with the real thing»

**Baseline**: `flutter analyze` clean · `flutter test` **3696 passing, 1 skipped**
· rules **284 of 284**. This feature does not touch `firestore.rules`: **if that
count moves, stop and find out what did it** rather than writing down the new
number.

## The gate, before any production line

```powershell
flutter test test/dominio/hub/
```

**Assertion 1 — it must FAIL.** A published plan assigned to a swimmer whose only
answers are to her trial month must not be counted under «En uso».

**Predicted in advance, measured end to end on 2026-12-20**: it *is* counted
today. With one published plan, one assignment, and zero answers to any of its
sessions, `idsEnUso` contains it.

> **If it passes before the change, the defect is not where the measurement
> says.** Stop. Find out where. Write it in `research.md` before continuing.
> Feature 026's gate caught its own hollow assertion this way: two of its three
> cases passed because the seeded sessions carried no identifiers, so the test
> was comparing a token with itself.

**Assertion 2 — derived, not yet measured.** A molestia from the trial month
marks her in his Análisis list (`quienesReportaron`, no plan filter) while her
reading shows none (`obtenerDePlan`, per mesocycle). **Confirm or refute it
against the emulator before building anything on it.** Only Firestore implements
`LectorDeMolestias`, which is why this is derived and says so.

> If it does not reproduce, say so and drop what depends on it. **Do not invent
> a failure.**

## The controls, each measured by removing a behaviour

Each one: take the behaviour out, run the named test, record what fell. **A
control that does not fire is reported NOT MEASURED with its reason** — never
marked done quietly, never forced, and never "fixed" by weakening the test.

| # | Remove | Expected to fall |
|---|---|---|
| 1 | The plan filter in «en use» — count any answer again | The gate's assertion 1 |
| 2 | `planId` from the query's answer | Everything in phase 2; it should not compile, which is the point |
| 3 | The local implementation's pairing, keeping the remote's | The local-and-remote-agree test |
| 4 | Her label while the trial month runs | Her label test |
| 5 | Her label's condition — show it over the coach's plan too | The «never over his plan» test |
| 6 | His molestia label | His label test |
| 7 | The molestia's arrival (if the gate confirmed D5) | The reaching test |
| 8 | One of feature 013's three guarantees | Its own existing test, unchanged |
| 9 | The export's demo month | SC-004's test |
| 10 | The 48 px / 200% reach of a label | The reach test |

### Two controls that will not fire by running anything

**FR-005** («the rule is not duplicated») and **FR-011** («the demo plan does not
enter `planes/`») are **structural**. A faithful copy of a rule behaves
identically, so no behavioural test can tell it from the original.

Feature 026 learned this three days ago: its control 2 replaced the shared rule
with a locally written copy and **2328 tests passed**. The honest answer was not
to weaken the control — it was to write the source-reading lock that was missing,
`test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart`, modelled on
the domain boundary of feature 001 and the theme lock of feature 005.

**Expect the same here. Budget for writing the lock, not for explaining the
control away.** And expect the lock itself to need correcting: feature 026's took
two passes, because a text search for a constructor also matched `switch`
patterns, and because one file legitimately returned the "no sessions ahead" case
when there was simply no plan.

## Traps this feature's tests must avoid

- **Never find a control by its text.** By key or by type. Feature 023's phase 10
  caught two that measured the label — one looked for the FAB by «Aprobar» and
  passed with the lock removed, because while signing it says «Firmando…».
- **Assert the thing exists before looking at it** (feature 017).
- **An assertion conditioned on what it watches passes on nothing.** This project
  has paid for it three times: feature 025's T038, feature 026's gate on its
  first attempt, and the marking that called a month-old session «La próxima»
  because the test for it only measured past sessions that did not lead. **If a
  test seeds no case where the assertion could fail, it is testing nothing.**
- **The 800×600 window hides what is below the fold.** Assert on the domain where
  possible; `conPantallaAlta` exists in **both** `test/ui/macrociclo/ayuda_macrociclo.dart`
  **and** `test/ui/analisis/ayuda_analisis.dart` — feature 026's plan said only
  the first and was wrong.

## Helpers to reuse rather than rebuild

| Helper | Where |
|---|---|
| `estructuraDePrueba()`, `diasDePrueba()` | `test/dominio/demostracion/ayuda_demostracion.dart` |
| `armarElMes(...)` → `MesArmado.mes` | `lib/dominio/demostracion/armar_el_mes.dart` |
| `cargarBibliotecaReal()` | `test/dominio/notacion/ayuda_pruebas.dart` |
| `montarAnalisis`, `montarLectura`, `hoyDePrueba`, `ana()`, `conMolestia(...)` | `test/ui/analisis/ayuda_analisis.dart` |
| `mesociclo(...)`, `sesionDe(id:, fecha:)` | `test/dominio/analisis/dobles_de_analisis.dart` |
| Her demo screens | `test/ui/nadador/ayuda_demostracion_ui.dart` |

**`Asignacion` requires `asignadaEn`** besides `planId` and `nadadorId`. It bit
the phase 0 measurement; it is written here so it does not bite again.

## Closing

```powershell
flutter analyze
```

```powershell
flutter test
```

Compare against **3696 passing, 1 skipped**, and account for the difference: new
tests added, and any inherited expectation that moved — each of the latter named
in `research.md` with what it asserted and why it was wrong, never adjusted
quietly.

```powershell
cd firebase; npm test
```

**284 of 284, unmoved.** Stop any emulator holding the ports first.

## The walk

Against seeded emulators, written in Spanish to `docs/recorridos/`.

**Membership is seeded as the server writes it** — `comunidadId` and
`miembroDesde` on her profile — because **no screen in the coach's app enrols a
swimmer**. Feature 026's walk found that: the save omits `comunidadId` by design
and the list filters on it. Fixing that door is not in this feature's scope, and
**SC-007 allows the walk to name the step it cannot take** instead of pretending
otherwise.

The walk must cover, at minimum:

1. A swimmer training her trial month, with the label visible, before any coach.
2. Her joining, and his plan taking over — with no label over his plan.
3. **His HUB**, before and after: the plan not counted until she answers *his*
   session, and counted once she does.
4. A molestia from the trial month, and what he sees of it in both places.
5. Everything of her month still reachable afterwards.

Feature 025's walk found three things 3649 tests did not, and feature 026's found
a defect of its own feature that 3694 did not. **Look for the same shape**: built,
tested, green, and reaching only one of its two sides.
