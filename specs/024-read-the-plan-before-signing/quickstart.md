# Quickstart — how this feature is proved

Two halves, and the second is not optional. The first says the feature works;
the second says the tests would notice if it stopped working. A project that
only runs the first has a suite that passes for unknown reasons.

## Prerequisites

```powershell
flutter --version
```

Baseline at this branch's point, to compare against:

- `flutter analyze` — clean
- `flutter test` — 3566 passing, 1 skipped
- `cd firebase; npm test` — 284 passing, 0 failing

## Run it

```powershell
flutter analyze
```

```powershell
flutter test
```

```powershell
cd firebase; npm test
```

Expected: analyze clean, the Dart count **above 3566** by the tests this feature
adds, and the rules count **at 284 or above with nothing inverted** — this
feature touches no rule, so a rules count that moved means something unintended
happened.

## Prove each story

### US1 — the sessions are visible before signing

```powershell
flutter test test/ui/macrociclo/revisar_macrociclo_test.dart test/ui/planes/
```

- A macrocycle under review expands a mesocycle, lists its microcycles, lists
  their sessions, and opens one.
- The sessions listed equal the count the summary line already prints.
- Dismissing the session returns to the same mesocycle, still expanded.
- Signing with no session opened is still possible, **and** the notice was there.

### US2 — the sessions survive delivery

```powershell
flutter test test/ui/hub/
```

- A swimmer with a delivered macrocycle: «Ver su macrociclo» reaches a session.
- A mesocycle that fails to read **says so** instead of vanishing from the list.
- A macrocycle that fails to read **says so** instead of the button doing
  nothing.
- A session of a delivered macrocycle offers no way to change it.

### US3 — a requested plan is detailed before it is answered

```powershell
flutter test test/ui/hub/cola_del_entrenador_test.dart
```

- A waiting request lays the draft out as phase, microcycles and sessions, and
  opens one.
- An already-answered request still shows its draft and **still cannot be
  answered again** — 023's task A4, which this story must not reopen.

### US4 — the refusal leads somewhere

```powershell
flutter test test/ui/macrociclo/ test/dominio/macrociclo/
```

- A record missing both fields: starting a macrocycle offers to fill them, and
  on saving, the macrocycle continues.
- Declining leaves the record unchanged — **read the record back; do not trust
  the screen**.
- A complete record is asked for nothing.
- A record missing something else has that named too: the answer comes from
  `faltasParaElMacrociclo`, not from a list written for the screen.

## Measure the controls

**Each line below is a control this feature adds. Remove the behaviour, run the
named test, and record which test fell.** A control whose removal breaks nothing
is reported as **NOT MEASURED, with the reason** — not quietly marked done. This
is the method, and the reason is that 023 found two of its own tests measuring a
label instead of a behaviour.

| Control | Remove | A test must fall |
|---|---|---|
| Sessions reachable on a mesocycle | The `sesiones-mesociclo-$i` expansion | US1 |
| Dismissal returns to position | The overlay, pushing a screen instead | FR-003's test — **and if none falls, that is the honest result**: a pushed route also preserves position, as research.md decision 2 records. Report NOT MEASURED with that reason rather than inventing a failure |
| «none» vs «could not be read» | Make both messages identical | FR-008 on both screens |
| A failed mesocycle read is reported | Restore `if (plan != null) add(plan)` | US2 |
| The signing notice | The `no-ha-visto-las-sesiones` notice | FR-009 — the test must find the signing control **by type**, never by the text «Aprobar» |
| Signing stays possible | Disable signing while nothing is opened | FR-009's other half; the decision is his and the notice is the whole intervention |
| Read-only on a signed plan | Any edit affordance on an opened session | FR-007 |
| The gate reads the single rule | Replace `faltasParaElMacrociclo(...)` with a local list | FR-013. **This passes before the feature starts** — it is a property to preserve, not work to do, and the measurement is what proves it is still preserved |
| The gate is not loosened | Let the macrocycle start with the fields absent | FR-014 — the gate refuses because they are genuinely absent, measured in 023 |
| Declining changes nothing | Save the fields on cancel | FR-012 |

### Two traps this feature's tests must not fall into

1. **`'N sesiones'` is already on the card.** Asserting that text proves nothing
   about the hierarchy. Assert inside `sesion-en-lectura` with `find.descendant`.
2. **Every UI test first asserts that what it is about to look at exists.** The
   lesson of 017, and the reason two of 023's phase-10 tests were caught.

## Walk it on the device

The walk is the last gate and it is written up in `docs/recorridos/`, in Spanish,
as every walk is.

```powershell
flutter run -d chrome
```

His own route, end to end, with every session read first:

**Generar → El Macrociclo → Pedir el Macrociclo → Aprobar**, then
**Ver Plan → Nadadores → Ver su macrociclo**, and separately
**Ver Plan → Nadadores → Empezar un macrociclo** with an incomplete record.

What the walk must show, and what no test can: that he can tell, from the
screen, what he is about to sign.
