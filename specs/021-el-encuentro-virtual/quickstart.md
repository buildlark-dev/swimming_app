# Quickstart: validating The Virtual Meeting (021)

## Baseline, to compare against

Measured on `main` at `1a94daa` on 2026-12-24, by running it:

```
flutter analyze          → clean
flutter test             → 3989 passing, 1 skipped
cd firebase && npm test  → 345 (Firestore 328, Storage 17)
cd firebase/functions && npm test → 191
```

**`npm test` starts its own emulators.** If a set is already running it fails with
«port taken». To stop ones you started: `Get-CimInstance Win32_Process` then
`Stop-Process -Id` — there is no `pkill` here.

## The gate (Phase 2), before any production code

```
flutter test test/arquitectura/el_encuentro_llega_entero_test.dart
```

**Expected: FAILS**, naming `encuentrosAlMes` as declared and displayed with
nothing delivering it. The prediction is written in the file as a comment before
the first run.

If it **passes** before the change: stop. Find out where those ends actually are
and write it in research.md before touching production.

## The twelve controls

Each one removes the behaviour, runs the named assertion, and records in
research.md what fell. **A control that does not fire is reported NOT MEASURED
with its reason.**

| # | Remove this | This must fall |
|---|---|---|
| 1 | The hub's wiring of the booking screen | the reachability lock: nobody can book |
| 2 | The tier check in the use case | table 1's bottom-right cell: a Basic swimmer hears about the **tier** |
| 3 | The month-spent check | booking twice in one month succeeds |
| 4 | `!('reservadaPor' in resource.data)` → `== null` | the rules test that sends a **`null`-keyed** slot |
| 5 | Serialise the race instead of overlapping it | nothing — **predicted not to fire**, see below |
| 6 | The 12-hour window | releasing at 1 h keeps the entitlement |
| 7 | The link requirement on a slot | a slot with no link is offered |
| 8 | `ver-el-enlace` from his screen | the lock on FR-020 |
| 9 | The query's `nadadorId` filter | table 2's crossed cell |
| 10 | The month-of-the-slot rule | a November booking spends November for a December meeting |
| 11 | **Add** a recording | the no-recording lock (I19) |
| 12 | Shorten a refusal text | the character-by-character comparison |

### The four predicted to misbehave, and what to do about each

- **Control 5 — the race.** Predicted **not to fire** from sequential attempts:
  two `await`s in one process serialise. 020's control 5 stayed green until
  **eight concurrent payments** were seeded against a nearly-full cap; its own
  comment records that the test was fixed rather than the control. Build the
  overlap.
- **Control 4 — the `null`-keyed slot.** Predicted **not to fire** against a suite
  that never sends that document. 019b measured with grep that no test had ever
  sent `vistoEn: null`, and collapsing `in` to `== null` left fourteen green.
  Construct and send it on day one, not nine features later.
- **Control 11 — the no-recording lock.** Cannot fire against a codebase with no
  recording; it would pass vacuously. Measure it by **adding** one, the way 019b
  measured its second-route lock by adding a route rather than removing a gate.
- **Control 12 — the refusal texts.** Can pass over a silent truncation, like
  027's control 10. Compare character by character.

### And the gate's own blind spot, carried forward

019b's gate did not fire twice when its reader was unplugged: a type annotation
counted as use, and then the adapter's file counted as a use of itself. **Measure
the gate by unplugging each end**, and check the entry pairs a class declaration
with its construction — not a port's name with an adapter's.

## The two four-cell tables

```
flutter test test/dominio/encuentro/las_tres_puertas_test.dart
flutter test test/datos/encuentro/quien_pregunta_por_la_reserva_de_quien_test.dart
```

**Both axes must move in every cell.** One axis moving is the trap that hollowed
out 025's T038, 026's gate on its first pass and 027's control 10.

## The screen bank

```
flutter test test/ui/tema/
```

Both new screens are measured there, in light and dark, at 200% system font. It
found a 68-pixel overflow in 020 that nothing else saw.

**Known limit, to report rather than discover**: the bank's window is 800×600, so
anything below the fold is not built. In 019b that left the sending control
unmeasured and it was reported NOT MEASURED with its reason. Check where these two
land before claiming the bank covers them.

## The final tally

| | Before | Expected after |
|---|---|---|
| `flutter analyze` | clean | clean |
| `flutter test` | 3989 + 1 | up |
| Firestore rules | 328 | **up** — new collections |
| Storage rules | 17 | **17** |
| Functions | 191 | **191** |

Storage or functions moving is a **stop and find out**, not a number to record.

## The walkthrough

This feature goes to the shared walkthrough for 019–022; D1 removed the condition
that would have given it its own. **One thing that walkthrough must carry**: that
a pasted link actually opens a room both parties can reach. No test here can check
it, and it is the one failure the chosen option accepts by design.
