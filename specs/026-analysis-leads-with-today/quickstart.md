# Phase 1 — Validation guide: Análisis leads with today

**Feature**: 026 | **Date**: 2026-12-17

How to prove this feature works, and how to prove each guard actually guards.
**Nothing here is believed until a test falls.**

## Prerequisites

```text
flutter pub get
```

Baseline at the start of this feature, to compare against at the end:

| Check | Baseline |
|-------|----------|
| `flutter analyze` | clean |
| `flutter test` | 3649 passing, 1 skipped |
| `cd firebase && npm test` | 284 of 284 |

**This feature does not touch `firestore.rules`.** If that count moves, something
nobody asked for happened: stop and find out what, rather than writing down the
new number.

## The gate — run this before changing any production code

A test asserting that the first session Análisis presents is today's.

```text
flutter test test/dominio/analisis/   # the gate lives here
```

**It MUST fail**, and here is the prediction, written in advance:

| Seeded case | Today's session lands at | Expected failure |
|-------------|--------------------------|------------------|
| Past, today and future (7 sessions) | **4 of 7** | the first is the session three months out |
| A real derived macrocycle, day 1 (42 sessions) | **42 of 42** | the first is the last session of the macrocycle |
| The same macrocycle, two weeks in | **36 of 42** | 35 upcoming sessions sit above today's |

**If the gate passes before the fix, the defect is not where the measurement says
it is.** Stop. Find out where it actually is and write that down before going on.
Do not adjust the gate until it fails: the gate is right and the code is wrong.

## The controls — each removes a behaviour and names the test that must fall

Measured by removing, never by reasoning. **A control that does not fire is
reported NOT MEASURED with its reason**, not quietly marked done.

| # | Remove this | A test must fall because |
|---|-------------|--------------------------|
| 1 | The new order: restore descending-by-date in the reading | today's session stops leading — the gate |
| 2 | **Replace the shared rule with a local comparison in the reading** | **SC-004**: if nothing falls, the rule is not actually shared and the feature has not been built |
| 3 | Exclude `laQueEncabeza` from being excluded — let it also appear in `lasQueVienen` | invariant I2: the leading session appears twice, and the collapsed count is one too many |
| 4 | Let `lasQueYaPasaron` drop unanswered past sessions | FR-002: a session she skipped disappears, and its silence was the thing to read |
| 5 | Let an undated session into `lasQueVienen` | FR-006: the app states a session is upcoming when it does not know that |
| 6 | Mark a future leading session as today's | FR-005: the app calls a future session «hoy» — principle IV |
| 7 | Show the collapsed line when the group is empty | FR-010: a line that says zero |
| 8 | Hard-code the count on the collapsed line | **expected to fire only if the test derives both sides.** If the count is compared with a written figure, this does NOT fire — and that is the whole argument for SC-005 |
| 9 | Drop a session from the reading entirely | FR-004 / SC-003: the set before and after stops matching |
| 10 | Remove the marking widget | US2's test, found **by key**, not by its text |
| 11 | Shrink the collapsing control below the touch minimum, or break it at 200% text | the feature 005 lock |

### Control 8 has its answer written in advance

**It is expected NOT to fire** if the count test compares against a hand-written
figure, and **to fire** once the test derives both sides from the same seeded
plan. Whichever happens is the measurement: if it does not fire, the test is the
fixture-shaped test that carried feature 025's defect through two features, and
the test is what gets fixed — not the control, and not by inventing a failure.

## The blind spot, and what measuring it costs

Both existing suites seed only past sessions:

| Where | Seeds | Against |
|-------|-------|---------|
| `test/dominio/analisis/lectura_del_nadador_test.dart` | 2, 4, 6 November | `hoy` = 10 November |
| `test/ui/analisis/ayuda_analisis.dart` | 2, 4, 6 November | `hoyDePrueba` = 20 November |

Descending and correct agree only when everything is in the past, and that is the
only case seeded — **which is why this defect has been green since feature 010.**

Seeding a future session into the shared helper may move inherited expectations.
**Name each one that moves**: what it asserted, and why that was wrong. Feature
025's two inherited assertions *were* the finding. Do not quietly adjust one.

## Testing the order without the fold lying to you

`flutter_test`'s default 800×600 window does not build what falls below the fold,
and this feature is precisely about what is above it.

- **Assert the order on the sequence of keys the reading produces**, not on what
  is painted. A domain test sees all 42 whatever the window does.
- Where a widget test must see the list itself, use the tall-screen harness
  (`conPantallaAlta`, in `test/ui/macrociclo/ayuda_macrociclo.dart`).
- **Assert first that the thing exists, then assert about it** — the feature 017
  rule — and find it by key or by type, never by its text.

## The walk, by hand

Feature 025's walk found three things 3649 tests did not, all of them «built,
tested, green, and unreachable». So:

1. Seed the emulators and sign in as the coach.
2. Open **Análisis** for a swimmer who is mid-macrocycle.
3. **The first session on screen is today's**, marked as today's, with no
   scrolling.
4. The sessions already passed follow, most recent first.
5. One line states how many upcoming sessions remain. **Open it and count**: the
   number matches.
6. Open Análisis for a swimmer whose sessions are all ahead: the **nearest** one
   leads and is marked as the next one, **not** as today's.
7. Open Análisis for a swimmer with no plan, and for one whose plan cannot be
   read. **The two still say different things.**
8. Check a swimmer with a pain report: it is still in its own section above, with
   the group closed.

The walk goes in `docs/recorridos/`, in Spanish, and it must include **the case
where the collapsed group is empty** — a plan with nothing ahead — because that is
the state that would otherwise ship showing a line that says zero.

## Closing gates, in the constitution's order

```text
flutter analyze
flutter test
cd firebase && npm test
```

Then the walk, on at least one platform. All four before the feature is called
done.
