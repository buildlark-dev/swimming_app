# Quickstart: validating feature 019

How each promise is demonstrated. Every line here is something that runs, not
something that is reasoned about.

## Prerequisites

```bash
npm --prefix firebase/functions ci
```

Emulators, now including storage — the `emulators` block of `firebase.json`
gains it as part of this feature:

```bash
firebase emulators:start --project demo-natacion --only auth,firestore,functions,storage
```

Without `--project` it fails with "No currently active project". The emulators
hold the ports `npm test` needs in `firebase/`, so stop them before running the
rules suites.

## The gate, before any production line is touched

Two assertions, each over the system **as it stands**, each failing on its own
assertion rather than on something missing. Predictions go into the files as
comments before either is run.

```bash
flutter test test/dominio/analisis/el_video_ya_se_puede_adjuntar_test.dart
```

Expected: **fails**, because the constructor throws `VideoTodaviaNo`.

```bash
cd firebase && npm test -- --grep "alcance de video"
```

Expected: **fails**, because the only caller passes no scopes and the recorded
grant covers training data alone.

**If either passes before the change**, the defect is not where the plan says.
Stop, find where it is, and write it in `research.md` before continuing.

## Each requirement, and what demonstrates it

| Promise | How it is shown |
|---|---|
| No video without the scope (FR-002) | attempt the upload for a swimmer whose consent lacks `video`; refused by the rule, not by the app being polite |
| Granting video leaves training data alone (FR-001, FR-004) | grant video for a swimmer who has training data; her earlier grant keeps its original date |
| Another coach cannot reach it (FR-006–FR-009) | by direct path **and** by listing, both refused |
| Membership loss ends access (FR-009) | remove her from the community, read again, refused — with no sweep having run |
| The two gates compose (FR-010) | the four-cell table in `data-model.md`, each cell demonstrated. **Both axes must vary**, or the test passes in a vacuum |
| Half-finished uploads are not videos (FR-012, FR-013) | kill the upload mid-way; no document, no listing, no claim of success |
| Expiry closes (FR-016) | move the clock past `terminaEn`; every reader refused, including her |
| An expiry cannot be extended (I2) | attempt to write a later `terminaEn`; refused by the rule |
| Deleting destroys (FR-017a) | delete, then fetch by the stored path — gone, not merely unlisted |
| Revoking destroys (FR-017b) | revoke the scope; the stored videos go the same way |
| `suprimirMisDatos` takes videos too (M3) | run it; no video of hers survives anywhere |
| The request outlives the video (FR-017) | after destruction the question, its date and its state are all still there |
| Export does not lie (FR-019) | export after a destruction; it lists what exists and claims nothing that does not |

## Measurement

A phase of its own, not polish. Each control removes a behaviour, runs the named
test, and records what fell in `research.md`. **A control that does not fire is
reported NOT MEASURED with its reason** — never quietly marked done.

Expected controls, each with what to remove and what must fall:

| # | Remove | Must fall |
|---|---|---|
| 1 | the consent check on upload | the FR-002 test |
| 2 | the community check in the Storage rule | the other-coach read test |
| 3 | the listing's swimmer filter | the other-coach listing test |
| 4 | the `terminaEn` comparison in the rule | the expiry test |
| 5 | the immutability of `terminaEn` | the extend-expiry test |
| 6 | the destruction in the delete function | the fetch-after-delete test |
| 7 | video from `suprimirMisDatos` | the delete-everything test |
| 8 | the write-after-bytes ordering | the half-upload test |
| 9 | the size cap from the rule | the oversize write test |
| 10 | the duration check in the app | the "demasiado largo" test |
| 11 | the preserved `in` vs `== null` distinction at `firestore.rules:754` | the test that a document carrying `video: null` is still refused where it must be |
| 12 | one side of the cross-dialect predicate | the D2 lock that reads both rule files |

**Two things are expected to go wrong, from feature 027's experience**:

- A control may **compile where it was predicted not to**. 027's control 2 did,
  and only the source-reading lock caught it. Control 12 is the equivalent here
  and is budgeted as work.
- A control may **break something real while the test stays blind**. 027's
  control 10 did, because Flutter truncates text silently. Anything asserting
  what she is shown when a video is gone must fail on a silently swallowed
  difference, not pass through it.

Before trusting the D2 lock, its list of flagged files must be **empty for the
right reason**. 026's equivalent needed two passes.

## What is deferred, and said rather than hidden

Two things cannot be shown by any test here:

- **The bucket's lifecycle rule** actually destroying on age. It lives outside
  the repository. The guard asserts the code constant and the documented step and
  **says it cannot reach the bucket**.
- **Whether the storage emulator evaluates `firestore.get()` as production
  does.** To be measured during implementation. If it does not, that is a finding
  to record and work around — not a reason to leave rules untested.

**There is no walk for this feature.** The coach decided on 2026-12-22 to build
019 through 022 and walk them together once all four are ready. Up to feature 027
each feature closed with its own walk and three in a row found something the
tests did not. What a walk would have caught has to be caught by the measurement
above, or not at all.
