# Quickstart: validating feature 020

How to run what this feature builds, and the controls that measure it. This is
a run guide — implementation belongs in `tasks.md`.

## Prerequisites

```
firebase emulators:start --project demo-natacion --only auth,firestore,functions,storage
```

Without `--project` it fails with "No currently active project". The emulators
hold the ports `npm test` needs, so stop them before running the suites.

Wompi Sandbox keys (`pub_test_`, `prv_test_`, `test_events_`) are **not in this
repository** and never will be. They come from the dashboard and reach the
functions through configuration.

## The suites

| What | Where |
|---|---|
| Domain, data, UI | `flutter test` |
| Rules, against the emulator | `npm test` in `firebase/` |
| Functions, against the emulator | `npm test` in `firebase/functions/` |

Baseline to compare against: analyze clean, 3793 passing and 1 skipped,
Firestore rules 287, Storage rules 17, functions 125.

## Wompi Sandbox test data

| Card | Result |
|---|---|
| 4242 4242 4242 4242 | APPROVED |
| 4111 1111 1111 1111 | DECLINED |
| anything else | ERROR |

Any future expiry, any three-digit CVC. These are Wompi's published test cards
and they are test values for the project's own sandbox integration — never a
real card, never anyone's real details.

**No card-on-file test flow is published**, so charging a stored payment source
again cannot be proved against the sandbox. Named here, not pretended away.

---

## The controls

Each removes the behaviour, runs the named assertion, and records in
`research.md` **what fell**. A control that does not fire is reported **NOT
MEASURED with its reason** — never marked done quietly.

**Three of feature 019's twelve did not fire, and all three were blind tests
rather than wrong code.** Expect the same here, especially for 5, 6, 7 and 12.

| # | Remove this | This must fall |
|---|---|---|
| 1 | The single source: delete a price | every screen showing it |
| 2 | Re-declare a free-tier limit beside feature 013 | the one-place lock |
| 3 | Let a client write `suscripciones` | the rules negative case |
| 4 | The cap check before granting Premium | the cap-full assertion |
| 5 | The transaction around cap-and-subscription | the two-at-once assertion |
| 6 | Signature verification on the webhook | the forged-event assertion |
| 7 | Idempotency on transaction-and-status | the repeated-event assertion |
| 8 | Order protection on status | the out-of-order assertion |
| 9 | The spent-month record (derive instead) | the destroyed-video assertion |
| 10 | The transaction around video-and-spent-month | the half-write assertion |
| 11 | `comunidadId` left alone on lapse | the membership assertion |
| 12 | Read-only on lapse (block instead) | the still-readable assertion |

### The ones predicted to misbehave, with what to do

- **Control 5 and 10 (transactions).** Feature 013 wrote it down: a
  non-atomic transaction behaves exactly like an atomic one until the day it
  fails halfway. Removing the transaction may leave every test green. If it
  does, the test cannot see concurrency — **seed the race**, the way 019's
  control 6 needed real bytes seeded before destroying could be told from
  unlinking. Fix the test, not the control.
- **Control 6 and 7 (signature, idempotency).** These are exactly the shape of
  019's control 11: a correct mechanism nothing ever exercises. A forged event
  and a repeated event have to be *constructed* and posted, or removing the
  check changes nothing observable. If a control does not fire, the missing
  thing is a test that sends the shape being guarded against.
- **Control 12 (read-only).** Flutter truncates in silence, which is why 027's
  control 10 did not fire. Any assertion about what she sees on lapse compares
  text character by character.

## What cannot be measured here

Two things, named rather than implied:

1. **That a stored payment source can be charged again.** No published
   card-on-file test flow.
2. **That the scheduled job runs on time.** Nothing in this repository can
   assert that production ran something.

Both are deferred to the shared walkthrough of features 019–022 — the coach's
decision of 2026-12-22, and a bounded exception to those four rather than the
new method. Until feature 027 each feature closed with its own walkthrough and
three in a row found something the tests did not, so the controls above are
carrying weight a walkthrough used to carry.
