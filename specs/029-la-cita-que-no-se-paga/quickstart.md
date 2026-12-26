# Quickstart: validating 029

**Feature**: 029 · **Branch**: `029-la-cita` · **Date**: 2026-12-26

---

## Prerequisites

- Node and Flutter as the project already uses them. **No dependency is added**
  and `pubspec.yaml` is not touched.
- **`npm test` starts its own emulators.** If any are already running it fails
  with "port taken". To stop them (there is no `pkill`):

```powershell
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'firebase' -and $_.CommandLine -match 'emulators' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

- **`firebase deploy --dry-run` cannot be used** — the firebase-tools credentials
  are expired. Rules are validated with `npm --prefix firebase test`.
- `cloud_firestore`, `firebase_storage`, `image_picker` and `video_player` need
  platform channels and **do not run under `flutter test`**. The project's
  precedent is **to read the source** instead of executing.

## Running it

```powershell
flutter analyze
```

```powershell
flutter test
```

```powershell
npm --prefix firebase test
```

```powershell
npm --prefix firebase/functions test
```

**The two JS suites print TAP, not mocha.** Counts are read with
`grep -aE "^# (pass|fail|tests)"` — **`grep passing` finds nothing**.

**After `flutter test`**, discard the five plugin files it always regenerates;
they **block a rebase** and go in no commit:

```powershell
git checkout -- linux/ macos/ windows/
```

## Baseline, confirmed by running it on this branch

| Suite | Result |
|---|---|
| `flutter analyze` | **No issues found!** |
| `flutter test` | **4323 passing, 1 skipped** |
| Firestore rules | **433 / 433 / 0 fail** |
| Functions | **232 / 232 / 0 fail** |
| Storage rules | **17**, and they do not move |

---

## The controls

Each control **removes the behaviour and runs the named assertion**. A control is
never reasoned about. **One that does not fire is reported NOT MEASURED, with its
reason** — never ticked quietly.

**Before accepting any "did not fire", confirm with `git diff --stat` that the
mutation actually went in.** 028 reported a control as not firing when its anchor
had failed to match because of **line wrapping**, so the mutation never happened
and `433/433` was not a result.

**Copies with `cp` to the scratchpad, restores with `cp`. Never `git checkout
--`**, which takes everything uncommitted.

**In `firebase/functions`, `noUnusedLocals` is on**: deleting a control leaves
unread symbols and the build fails, and **a build failure measures nothing**.
Make it inert with `if (false && …)` instead, as 028 had to.

| # | Remove this | This must fall |
|---|---|---|
| 1 | the decode of what was bought — read `partes[1]` as the tier again | the appointment branch's tests, **and the unrecognised-purchase test** |
| 2 | the appointment branch's hour-free check | Table 1's bottom-right cell: a subscription must not touch an hour |
| 3 | the hold gate on the new callable | Table 2's whole bottom row — paying for an hour she never held |
| 4 | the hold's liveness check | Table 2's top-right cell |
| 5 | **restore** the client-side create of `citasPresenciales` | the free-door test: a client creating her own appointment must be **refused** |
| 6 | **restore** the client-side confirm of an hour | the test that only the server marks an hour reserved |
| 7 | the hour-reserved refusal before the payment form | `espacio-ya-tomado-$horaId`, and that the second payer is not charged |
| 8 | the rule on reading her own appointment | **both cells**: she reads hers, another family does not |
| 9 | the writer of `miCita` | the appointment surviving a reload |
| 10 | the single-source check on the two surfaces | the divergence test (FR-011) |
| 11 | the carried transaction on "book another time" | the no-double-charge test (FR-015b) |
| 12 | **add** a second place that creates an appointment | the source walk that counts where appointments are created |

### Predicted not to fire, with the test that defeats each

- **Control 5 and 6 are inversions, not removals.** They restore a door this
  feature closes. **Today an assertion says the open door is correct** —
  `reglas_presencial_firestore.test.js:386` asserts a client may create her own
  appointment — so that assertion **flips in this feature**. A flipped assertion
  is normally the smell of a test bent to fit; here it is the product being
  wrong, and the plan says so explicitly so the diff is not mistaken for
  FR-020's prohibition. **FR-020 covers the subscription suites; this is the
  appointment suite.**
- **Control 10 is predicted not to fire** against two surfaces that happen to
  agree. Two readers of the same field agree by luck as easily as by design, so
  only a **source walk** catches a second reader appearing. Defeated by making
  the assertion count readers, not compare outputs.
- **Control 12 is an addition, not a removal** — a second creation site does the
  same thing correctly and passes every behaviour test. Only a source walk sees
  it. Same shape as 019b's second upload route, 021's no-recording lock, and
  028's duplicate grant.
- **Control 1 is predicted to fire loudly and might fire for the wrong reason.**
  Reading `partes[1]` as the tier again makes the grant **throw**, which could
  look like the appointment branch failing when it is really the old defect
  returning. The assertion must name the appointment that was not created, not
  just that something failed.
- **Control 9 risks measuring nothing.** `EstadoNadador.miCita` has had no writer
  since 022; removing a writer this feature adds is a genuine measurement, but
  only if the assertion reloads. An assertion that reads the value in the same
  frame it was set passes with no persistence at all.

---

## What the gate must reproduce before any production change

**Five mechanisms with one end each**, which is what 019b invented the gate for.

- **The prediction goes in the file as a comment before the run.**
- **Anti-emptiness guard of more than 100 files**: a test that fails because a
  file is missing **measures nothing** — a compile error dressed as a test, which
  027 paid for.
- **If the gate passes before the change: STOP.** Find where the end actually
  lives and write it in `research.md` before touching production. **In this
  project no screen calls a port** — the calls live in `hub.dart` — which is the
  wrong-file mistake 028 made. And a gate must assert against **the app**, never
  against `ayuda_pantallas.dart`, the **test bench**.
- Whole-filename comparison, never `endsWith`. Strip `//`, `///` and `*` lines
  **before** walking source. Pair a class **declaration** with its
  **construction**, never a type annotation. Read files **inside** each test —
  `expect` outside one throws `OutsideTestException`.

---

## What is expected to move

| Suite | Prediction |
|---|---|
| rules **433** | **rises, three reasons only**: her appointment readable with its negative; the client create **closing**; the client confirm **closing** |
| functions **232** | **rises, four reasons only**: deciding what was bought; creating the appointment on approval; the new callable with its hold gate; idempotency |
| Storage **17** | **does not move** |
| `onSchedule(` | **stays 1** |

**A move for a reason not predicted here is a stop-and-find-out, not a number to
write down.**

---

## The walkthrough

**This feature carries its own.** Walk it in Spanish, in `docs/recorridos/`.

**Walkable on the sandbox, charging nobody**: the hold lapsing; the refusal
before paying; the appointment surviving a reload; the two surfaces agreeing; a
duplicate report producing **one** appointment; and the two ways out, including
that booking another time charges nothing further.

**Not walkable here**: that real money moves, once, for the right amount. That
joins `docs/recorridos/2026-12-24-el-primer-cobro-real.md`.

**And what no suite can reach, because it is now a person's job**: that he
actually settles a refund he was asked for. D2 put a human in that path on
purpose, so the walk covers that the request reaches him and **stays in front of
him** — never that the money came back.

---

## What the walkthrough cannot reach (T072)

The three walkthroughs under `docs/recorridos/` cover what can be walked
**without charging anybody**, on the gateway's sandbox. Three things stay
outside them, and none of the three is an oversight.

### 1. That real money moves, once, for the right amount

The sandbox proves the branch runs; it proves nothing about pesos leaving an
account. This joins
[`docs/recorridos/2026-12-24-el-primer-cobro-real.md`](../../docs/recorridos/2026-12-24-el-primer-cobro-real.md),
which is reviewed separately and deliberately once.

Worth stating plainly: until that review happens, **every count in this feature
is a count of code behaving, not of money behaving.** Nothing here should be read
as evidence that the first real charge will be correct.

### 2. That he actually settles a refund he was asked for

**This is the one the D2 made a person responsible for on purpose.** The app can
make the request reach him and keep it in front of him until he closes it —
`devoluciones-pendientes`, with `resueltaEn` absent as the mechanism (SC-005b) —
and that is the whole of what software can guarantee here. The money moves in
the gateway's console, outside the app, and **the «mark settled» button records
that he says he did it, not that the gateway did anything.**

No suite reaches this and no walkthrough step claims to. Reading step 7 of
[the race walkthrough](../../docs/recorridos/2026-12-26-la-carrera-y-la-devolucion.md)
as «the refund was made» would be the single easiest way to mistake this
feature's guarantees for more than they are.

### 3. That the refund landed on the same method that paid

D5 chose the gateway-to-same-method route precisely because the transaction
already names its own method and the app therefore stores **no destination of
any kind** (FR-015e, FR-017a). The consequence is that the app has nothing to
show and nothing to check: confirming it means looking at the gateway's console.

### And one instrument limit, not a scope one

The screen bench renders at **800×600 and does not build what falls below the
fold**. The five screens this feature added are at the **end** of
`pantallasDeLaApp()` for a reason recorded in F16 — `area_pulsable_test.dart`
measures `.first` — so anything of theirs below the fold is looked at by hand in
the walkthroughs rather than assumed covered.
