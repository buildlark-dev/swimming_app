# Quickstart: validating 022

## Prerequisites

Branch `022-presencial`, rebased onto `main` at `b52164e` (PR 41 merged, so 021's
slot machinery is present).

```
flutter analyze                        # must end clean
flutter test                           # 4057 + 1 skipped before this feature
npm --prefix firebase test             # 369 = Firestore 352 + Storage 17
npm --prefix firebase/functions test   # 191
```

`npm test` starts its **own** emulators; if some are already running it fails with
"port taken". `firebase deploy --dry-run` **cannot be used** — the firebase-tools
credentials are expired, so rules are validated by `npm --prefix firebase test`.

## The gate, phase 2

```
flutter test test/arquitectura/la_cita_llega_entera_test.dart
```

**Must FAIL before production is touched, on its own claim, inside code that
already exists.** The prediction goes in the file as a comment **before it is
run**. If it passes: stop, find where the ends really are, and write it in
research.md first.

Each entry pairs a class declaration with **its construction** — never a type
annotation. Every path comparison matches the **whole** file name, and every
source scan strips `//`, `///` and `*` lines first. Anti-empty guard over 100
files.

---

## The twelve controls — phase 8, its own phase

Each removes a behaviour, runs the named assertion, and the result is written in
research.md. **A control that does not fire is reported NOT MEASURED with its
reason.** Restore with `cp` from the scratchpad, never `git checkout --`.

| # | Remove | Must fall |
|---|---|---|
| 1 | the calendar's construction from the hub | the reachability lock, naming the screen |
| 2 | the past-hour gate | table 1's bottom-right cell |
| 3 | the hold on arranging | two families reach payment for one hour |
| 4 | **the comparison of `sostenidaHasta` against now**, leaving presence alone | the I21 test ⚠️ **predicted not to fire** unless the test moves the clock |
| 5 | the booking predicate, against 8 concurrent attempts | the race ⚠️ **predicted not to fire** sequentially — reuse 021's merged eight-way test |
| 6 | the `yaSeTraslado` check | the I23 test ⚠️ **predicted not to fire** unless a test moves an appointment **twice** |
| 7 | the floor check on a quote | `cotizacion-bajo-el-suelo` |
| 8 | `reglas-antes-de-pagar` from the quote screen | the FR-014 lock |
| 9 | the server-side read of the amount, accepting it from input | ⚠️ **predicted not to fire** unless a test **sends a tampered amount** |
| 10 | the write-once on `centavosPagados` | the I24 test |
| 11 | **ADD a second place field** | the I25 lock — measured by adding, not removing, because against code with one place it would pass in vacuum |
| 12 | one character from a refusal text | the character-by-character comparison |

### Why four are predicted to misbehave

- **Control 5** — two `await`s in one process serialise. 020's stayed green until
  eight concurrent payments were seeded, and its own comment says *the test was
  fixed, not the control*. **021 already wrote and merged that test**: copy it.
- **Control 4** — a suite that never advances the clock past the hold window
  cannot tell "present" from "still valid". The test **moves time**; it does not
  wait.
- **Control 6** — a suite that only ever moves an appointment once never reaches
  the second attempt. It must move one twice.
- **Control 9** — a suite that never sends a tampered amount cannot notice that
  input is being trusted. It must send one.

This is the 019 lesson generalised: **three of its twelve controls did not fire
and all three were blind tests rather than wrong code.** The 019b lesson too: its
`in`-versus-`== null` collapse left fourteen green because no test had ever sent
the document that distinguishes them.

---

## The screen bank

```
flutter test test/ui/tema/
```

**021 reported this NOT MEASURED** because `ayuda_pantallas.dart` supplies neither
of its screens' callbacks. Measured today: the bank supplies thirteen, including
`alPedirElPago` and `alSuscribirse`, so the payment shape is reachable; a
calendar's are not.

**This feature adds the calendar's callbacks to the bank.** Then check overflow,
dark mode and 200% font. If a screen still cannot be reached, report it NOT
MEASURED with its reason — but fix the instrument first.

---

## The tally, at the end

| | Expected |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | up from 4057 + 1 |
| Firestore rules | **up** from 352 — say by how many reasons and which |
| Storage rules | **17, unchanged** |
| Functions | **up** from 191, **for one reason only**: the paying function learns a quoted amount |

**A Storage movement, or a functions movement for any other reason, is a
stop-and-find-out.** In particular: **no second scheduled job** — a lock asserts
`hasLength(1)` — and **no new function**, so the instance ceiling is untouched.

---

## What no suite here can prove

**That real money moves, once, for the right amount.** The charge is issued inside
the app, so this feature carries the project's **first real charge**, and the
coach already said the first real charge is reviewed separately alongside Resend.
That check is needed, not conditional.

**And that a family and the coach actually meet** at the place and hour the app
agreed on.
