# Quickstart: validating 028

**Phase 1.** How to run this feature's suites, the twelve controls with what to
remove and what must fall, and the two walkthroughs no suite reaches.

---

## Running the suites

```
flutter analyze
flutter test
npm --prefix firebase test
npm --prefix firebase/functions test
```

**Reading the last two**: they print **TAP, not mocha**. The counts come from

```
grep -aE "^# (pass|fail|tests)"
```

`grep passing` finds nothing. The output is long enough that it is worth writing
to the scratchpad and grepping the file.

**`npm test` starts its own emulators**, so any already running make it fail with
a port conflict. There is no `pkill` on this machine: stop them with
`Get-CimInstance Win32_Process` and `Stop-Process -Id`.

**`firebase deploy --dry-run` cannot be used** — the firebase-tools credentials
are expired. Rules are validated by `npm --prefix firebase test`.

After `flutter test`, the five generated plugin files under `linux/`, `macos/`
and `windows/` are regenerated and **block a rebase**. Discard them with
`git checkout -- linux/ macos/ windows/`; they go in no commit.

### Baseline, measured on this branch

| | |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 4188 passing, 1 skipped |
| Firestore rules | 410 |
| Storage rules | 17 — **must not move** |
| Functions | 200 |
| `onSchedule(` | 1 — **must stay 1** |

---

## The gate (Phase 2) — and this one is different

The five features before this one were **additive**: no defect existed, so their
gates asserted something about the system as it stood. **This one reproduces a
real defect**: a profile the coach creates does not enter his list.

- The prediction is written **as a comment in the file before it is run**.
- The gate must fail **for that reason and no other**.
- Anti-emptiness guard of **more than 100 files**. *A test that fails because a
  file is missing measures nothing* — a compile error dressed as a test, which
  027 already paid for.
- Path comparisons match the **whole filename**, never `endsWith`: 021's gate
  said `endsWith('niveles.dart')`, `pantalla_niveles.dart` ends that way too, and
  it blamed the wrong file.
- Source scans strip `//`, `///` and `*` lines **first**: 021's "does not use
  runTransaction" assertion failed on its own prose explaining why it does not.
- **If the gate passes before the change**: stop, find where the end really is,
  and write it in `research.md` before touching production code.

---

## The twelve controls

Each removes the behaviour and names what must fall. **A control that does not
fire is reported NOT MEASURED with its reason**, never marked done quietly.

Copy to the scratchpad with `cp` and restore with `cp`. **Never
`git checkout --`** after a measurement: it takes everything uncommitted with it.

| # | Remove | What must fall |
|---|---|---|
| 1 | The repaired `create` predicate — put `!('comunidadId' in request.resource.data)` back | The client-path membership test (FR-005) and the gate |
| 2 | The origin check in the grant | Table 2's two refusal cells |
| 3 | `origen` from the invitation document | Telling "he invited" from "she asked" after the fact (SC-004a) |
| 4 | Her caller gate on `aceptarInvitacion` | Somebody other than the invited swimmer accepting |
| 5 | The uniqueness of the code | Two outstanding invitations sharing one |
| 6 | The removal of `correo` on close | **Control 11's assertion** — see below |
| 7 | The expiry window's use, so nothing expires | The sweep test and the expired-not-invalid message |
| 8 | The refusal when she is in another community | FR-012's test |
| 9 | The distinct fixture values, making profile id equal account id | Every identity test (FR-020) |
| 10 | The two separate refusals, collapsing them into one message | FR-015's pair |
| 11 | *Additive control* — add a **second** place that writes `comunidadId` with `miembroDesde` | The single-grant source scan (FR-008a) |
| 12 | The screen-bank entries for the two new screens | Their overflow / dark-mode / 200% coverage |

### Three are predicted not to fire, and the test to defeat each is named now

022 fired all twelve — the first since 019 — because each of its four failure
predictions was used to **build the test that defeated it**. The same is done
here.

- **Control 11 (the single grant).** Predicted green: a second grant passes every
  behavioural test, because it does the same thing correctly. Only a **source
  scan** counting where `comunidadId` is written together with `miembroDesde`
  catches it. This is why it is an *additive* control — measured by adding the
  duplicate, not by removing anything, the same movement 019b used for its second
  upload path and 021 for its no-recording lock.
- **Control 9 (identifiers).** Predicted green against fixtures that use one
  value for both — which is exactly how 4175 Dart tests and 410 rules tests
  stayed green over two dead features. Defeated by fixtures where the profile id
  and the account id hold **visibly different** values.
- **Control 6 (the address is deleted).** Predicted green if the assertion reads
  the document **through rules**, because a rule can hide a field that is still
  there. Defeated by reading it **as admin** after expiry and asserting the field
  is **absent**. This is the difference from 022, which accepted that its stale
  field survives: a stale hold is harmless, a stale address is the data still
  being there.

**And one warning from 022 about the measurements themselves**: its control 11's
first run reported "did not fire" because the script pointed at a path that does
not exist, so the mutation never happened. That was recorded as a **failed
measurement, not a result**. Before accepting any "did not fire", confirm the
mutation actually landed — `git diff` the file.

---

## What is expected to move

| Suite | Expected | Reasons |
|---|---|---|
| Firestore rules | up | **Two and only two**: the repaired `nadadores` create; the origin/code/address fields |
| Storage rules | **unmoved at 17** | The bucket is not touched |
| Functions | up | **Three**: the origin check, `aceptarInvitacion` + `emitirInvitacion`, the sweep |
| Dart | up | The repair's lock, the domain, two screens, the identity lock, the gate |
| `onSchedule(` | **1** | No new scheduled job |

**A movement for a reason not predicted here is a STOP-AND-FIND-OUT, not a number
to record.** A Storage movement especially, or a functions movement for a fourth
reason. The instance cap in `firebase/functions/src/index.ts` is not touched: a
020 deploy once failed with «Quota exceeded for total allowable CPU per project
per region» and took **eight functions with it, the payment webhook among
them** — the symptom looks nothing like its cause.

---

## The two walkthroughs

**This feature inherits no exception.** The bounded one for 019–022 is spent: it
was walked twice on 2026-12-24, found ten defects, and merged as PR 45.

Two walks, because the channels fail in ways with nothing in common.

### The code

Issue one, read it out, have it typed on another device. Then, deliberately:
mistype it; type one that was already redeemed; type one that has expired — and
check it says **expired** and not *invalid*. Hand a code to the wrong person and
confirm it does enrol them, because a bearer code works for whoever holds it:
that is an accepted property, and the walk is where it gets seen rather than
assumed.

### The email

Issue one to a real address. Confirm it **arrives**, is legible, is not in spam,
and that the link survives the recipient's mail client — 019b's consent link was
broken by exactly that and the symptom was indistinguishable from an expired
link. Then let one expire and confirm, **as admin**, that the stored address is
gone.

### And the one thing both walks share

After acceptance, confirm the person is **one** swimmer and not two: one profile,
one account, bound. That is FR-019, and it is the thing the identity defect of
2026-12-24 would produce here if it recurred.
