# Quickstart — validating 025

## Before anything

```powershell
flutter analyze; flutter test
```

Baseline to beat: clean, **3602 passing and 1 skipped**. Rules stay at **284 of
284** — this feature touches no rule, so a moved count means something nobody
asked for.

## The one measurement that must be run first

Generate a session and add its lines up against its part. Before the change this
must **fail**, and the failure is the feature's reason to exist:

| Part | States | Its lines add up to |
|---|---|---|
| Iniciación, inicial | 250 m | 150 m |
| Precompetitivo/Acumulación, inicial | 800 m | 500 m |

If it passes before the change, the defect is not where this plan says it is:
stop and find out where, rather than proceed.

## The ten controls to measure

Each is removed, the named test is run, and what falls is recorded. **A control
that does not fire is reported NOT MEASURED with its reason.**

| # | Control | Remove | Expect to fall |
|---|---|---|---|
| 1 | The combined count | put back `primera.repeticiones` | the FR-001b test, and the per-part sum |
| 2 | The count matches its own metres | assert each against a fixture instead of each other | **nothing — and that is the point.** Reported NOT MEASURED, and it shows why the test must pair them |
| 3 | Shares beside each name | join the names with `·` again | the US1 form test |
| 4 | A run of one is untouched | give a single series a names list | the L4 test from the 014/016 |
| 5 | Different distances never group | let `_seJuntan` ignore distance | the grouping test |
| 6 | Non-adjacent runs are not collected | gather same-shape series across the part | the order test |
| 7 | A composite repetition is not flattened | drop the stretch guard | the 015 test |
| 8 | Asking is possible | remove `que-significa-$termino` | the US2 test |
| 9 | An unexplained term is named, not guessed | return a composed sentence | the FR-006 test |
| 10 | The coach can ask too | condition the key on `paraElEntrenador` | the coach-side test |

**Control 2 is deliberately expected not to fire.** Writing it down in advance is
what stops the person running it from inventing a failure — the same discipline
the 024 used on its T034, where the prediction turned out half wrong and the
correction got written down instead of smoothed.

## Walking it by hand

Against the seeded emulators, as the coach and as the swimmer, in Spanish in
`docs/recorridos/`:

1. The initial part of a generated session: its lines now add up to its heading.
2. The same session opened from the macrocycle under review — **before
   signing** — shows the same corrected count.
3. Asking what a word means, as her and as him.
4. A word with nothing written yet says so by name.
5. The coach's list shows exactly the words still waiting.

**With the meanings table empty**, steps 3 to 5 must still be worth doing. If
they are not, the feature cannot be delivered before he writes seventy
definitions, and that is the thing this plan set out to avoid.
