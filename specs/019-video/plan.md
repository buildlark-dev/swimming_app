# Implementation Plan: Video

**Branch**: `019-video` | **Date**: 2026-12-22 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/019-video/spec.md`

## Summary

A swimmer attaches a video to the feedback request she can already make, her
coach watches it, and it stops existing on a declared schedule. Three refusals
written in earlier features are lifted deliberately, and the consent scope that
feature 004 modelled is finally requested from the families — which, measured,
nobody had ever been asked for.

The feature is larger than it looks for one reason the spec could not size: **the
project has no file storage at all**. No bucket, no rules file, no client
dependency, no emulator. Everything else here is reuse.

## Technical Context

**Language/Version**: Dart 3 / Flutter (app), TypeScript on Node 22 (functions),
Firebase security rules (two dialects: Firestore and Storage)

**Primary Dependencies**: existing Firebase set, **plus one addition** —
`firebase_storage` in `pubspec.yaml`. This is the first dependency added in many
features and it is deliberate: a storage client cannot be hand-written and there
is no alternative in the tree. No other dependency is added alongside it.

**Storage**: Firestore for what a video *is*; a Cloud Storage bucket for the
bytes. The split is forced — Firestore does not hold files — and managing the
seam between the two is the main design work below.

**Testing**: `flutter test` for domain and UI; `npm test` in `firebase/` against
the emulators for rules. **A second rules suite appears**, for Storage, which has
never existed here. Principle III already requires it: *"Las reglas de seguridad
de Firestore y Storage DEBEN probarse automáticamente contra el emulador,
incluyendo casos negativos: un nadador no puede leer los datos ni los videos de
otro."* That sentence was written before any video existed, like `Alcance.video`
was. This plan is cashing a second cheque the project wrote itself.

**Target Platform**: Android and web PWA, as today

**Project Type**: mobile/web app with Firebase back end

**Constraints**: uploads happen on phone connections and must survive a drop or
say plainly that they did not; a minor's video is in practice a biometric
identifier; the bucket is billed by what it holds, so what it holds must be
bounded in size and in time

**Scale/Scope**: one coach, tens of swimmers, at most a few videos per swimmer
per month. Nothing here needs to scale; everything here needs to be provably
closed.

## Constitution Check

| Principle | Bearing on this feature | Verdict |
|---|---|---|
| I. Coach's methodology is the norm | Video carries no methodology. It is evidence he looks at | PASS |
| II. Pure, verifiable Dart domain | What a video *is*, and when it ends, stay in the domain with no Firebase import. The client dependency lives in `lib/datos/` | PASS |
| III. Rules tests, non-negotiable | Requires Storage rules tested against the emulator with negative cases, **by name**. This plan creates that suite because the constitution already demanded it | PASS, and it closes a standing gap |
| IV. The coach's judgement is not delegated | Nothing is judged automatically. He watches and answers | PASS |
| V. Swimmer data minimal, protected, portable | The whole feature. Private by default, three readers only, declared retention, destruction on request, export that does not lie | PASS — and it is the reason several decisions below go the expensive way |
| VI. Honest freemium | **Deliberately untouched.** No counting, no price, no tier. The seam is named so 020 can count without undoing anything | PASS by abstention |
| VII. Vertical slices and simplicity | One slice: she uploads, he watches, it expires. The new dependency is justified above and nothing else is added | PASS with the dependency noted |
| VIII. Internal load control | A video is not load. It sits with the feedback request it belongs to and does not enter any load calculation | PASS |

No gate is violated. The one thing that would have violated principle VII — a
second "who may read this swimmer" predicate — is handled by D2 below, which
admits the duplication it cannot avoid rather than pretending it away.

## The decisions this plan takes

Full reasoning, alternatives and what was measured are in
[research.md](./research.md). Summarised:

### D1 — Expiry closes in rules; destruction is the bucket's own lifecycle. No scheduled job.

The project has **zero** scheduled work today: every function is `onCall` plus
two triggers. Feature 013 avoided depending on one on purpose. This plan does
not introduce the first.

- **Closing** happens in the Storage rule, which compares the video's declared
  end against the request time. It is true the instant the end passes, it cannot
  be missed, and it needs nothing to run.
- **Destroying** happens through the bucket's own object lifecycle rule — delete
  objects older than the retention period. The bucket does it; no code of ours
  runs. This is only possible because D2 of the spec made the period **one fixed
  number for everyone**; a per-family period could not be expressed this way, and
  that is worth recording as a place where the coach's answer bought simplicity.
- **Deletion on request** — hers, a revocation, or `suprimirMisDatos` — is an
  `onCall` function that deletes immediately. That is the project's existing
  shape, not a new one.

**What is honestly kept and what is not**: if the lifecycle rule never ran, an
expired video would still be unreachable by every reader, because closing does
not depend on it. What would remain is bytes we are paying for and storing past
what we promised. That is a cost and a tidiness failure, not a privacy breach —
and this plan says so rather than claiming both promises are kept by one
mechanism.

**The seam this creates, named so it is not discovered later**: the lifecycle
rule lives in bucket configuration, outside this repository, while the period
lives in code. They can drift. The plan's answer is a test that reads the code
constant and fails if it is changed without the documented bucket step also being
recorded — it cannot reach the bucket, and it says so rather than pretending to
verify it.

### D2 — The same question, two rule dialects: one source of data, two expressions, and a lock

`esDeMiComunidad(nadadorId)` lives in `firestore.rules` and is used by six
collections. Storage rules are a different engine with a different file, so the
predicate **cannot** be shared as code.

What *can* be shared is the data it reads: Storage rules can read Firestore
documents, so the Storage rule asks the **same** `nadadores/{id}` document and the
same coach claim. There is no second copy of membership anywhere; there is a
second copy of the *expression*.

This plan states that plainly rather than claiming reuse it does not have, and
pays for it with a lock that reads both rule files and fails if the two
expressions stop asking the same thing — modelled on
`test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart`, which
feature 026 had to write for exactly this class of problem. That lock is
expected to need a second pass, as 026's did.

### D3 — A video exists when Firestore says it does

Bytes land in the bucket first; the Firestore document that says "this is a
video, it ends on this date" is written only after. Every listing, every export
and every count reads Firestore, never the bucket.

That single rule settles three requirements at once: an upload that does not
finish leaves an object with no document, so it is in no listing (FR-012), is
never reported as succeeded (FR-013), and consumes no retention as a video —
the lifecycle rule sweeps it on age like anything else.

### D4 — Obscure paths are not a security mechanism, and this plan does not pretend otherwise

The path is `videos/{nadadorId}/{videoId}`: legible, and deliberately so. FR-014
says holding the location must not be enough to reach the file, and that is
satisfied by the rule checking the reader every time, not by the path being hard
to guess. A guessable path behind a correct rule is safe; an unguessable path
behind a missing rule is not.

### D5 — A cap, with a sentence she can read

Size is capped in the Storage rule, which is the only place a client cannot talk
its way past. Duration is capped in the app, before the upload starts, so she
learns at once rather than after a long wait on a phone connection.

Exceeding it is **not** an error: she is told the video is longer than what can
be sent and what the limit is. Numbers live with the other limits in code, in one
place, and are not repeated here or in the constitution.

### D6 — The seam with feature 020

The video document carries **when the coach watched it**. That is the countable
event, because D1 of the spec settled that what Basic sells is "he watches one of
your videos a month" — there is no reply of his to count.

019 records that moment and never counts it. 020 counts it and never writes it.
Nothing 019 builds has to be undone for 020 to do its half.

## The gate, for a feature that adds instead of repairs

Features 025, 026 and 027 each opened with a test that reproduced a defect. There
is no defect here: nothing is wrong with video, there simply is none. A gate that
fails because a file does not exist measures nothing — that is a compile error
wearing a test's clothes, and this project has already learned that lesson once
this month.

So the gate asserts two things **about the system as it stands today**, each of
which fails on its own assertion:

1. **A feedback request accepts a video reference.** Today the constructor throws
   `VideoTodaviaNo`. The test fails on the throw, inside existing code, with no
   new infrastructure involved.
2. **Asking for consent can carry the video scope, and the server records it.**
   Today the only caller passes no scopes, so the grant comes back covering
   training data alone. The test fails on the recorded scope — again in existing
   code, against the existing emulator.

Both predictions go into the test file as comments before either is run. If
either passes before the change, the defect is not where this plan says it is,
and the plan stops and writes where it actually is in `research.md` before any
production line is touched.

## Measurement is a phase of its own

Not polish. Each control removes a behaviour, runs the named test, and records
what fell. A control that does not fire is reported **NOT MEASURED with its
reason**, never quietly marked done.

Two things from feature 027 are expected to repeat and are budgeted for:

- **A control can compile where it was predicted not to.** 027's control 2 did.
  What caught it was the lock that reads source. Here, D2's cross-dialect lock is
  the equivalent, and it is budgeted as work, not as an explanation.
- **A control can break something real while the test stays blind.** 027's
  control 10 did, because Flutter truncates text silently. Any assertion here
  about what she is shown when a video is gone must be written so that a silently
  swallowed difference still fails it.

**And this time measurement carries more weight than usual.** Up to feature 027
each feature closed with its own walk, and three in a row found something the
tests did not see. The coach decided on 2026-12-22 to build 019 through 022 and
walk them together once. So what a walk would normally have caught has to be
caught here or not at all, and the plan says that out loud rather than leaving it
to be discovered at the end.

## What moves, stated in advance

| Suite | Today | Expected | Why |
|---|---|---|---|
| `flutter test` | 3734 pass, 1 skipped | grows | new domain, data and UI tests |
| Firestore rules | 284 | **moves up, on purpose** | the refusal at `firestore.rules:754` is lifted and the video document's own rules are added |
| Storage rules | **does not exist** | a new suite | principle III requires it by name |

A rules count that moves for any other reason is a stop-and-find-out, not a
number to write down.

## Project Structure

### Documentation (this feature)

```
specs/019-video/
├── spec.md
├── plan.md              # this file
├── research.md          # the measurements and the rejected alternatives
├── data-model.md        # what a video is, and its states
├── contracts/
│   ├── almacenamiento.md  # paths, caps, and who may touch what
│   └── ui.md              # the keys, which are contract
├── quickstart.md        # how each requirement is demonstrated
└── checklists/requirements.md
```

### Source code (repository root)

```
lib/
├── dominio/analisis/peticion_de_feedback.dart   # refusal lifted; ReferenciaDeVideo grows an end date
├── dominio/video/                               # NEW: what a video is, when it ends. Pure Dart
├── datos/video/                                 # NEW: the storage client lives here, not in dominio
├── datos/firestore/                             # the video document, read and written
└── ui/analisis/                                 # attach, watch, and what is shown when it is gone

firebase/
├── firestore.rules                              # refusal lifted, video document rules added
├── storage.rules                                # NEW
└── test/                                        # NEW Storage suite beside the existing Firestore one

test/
├── dominio/video/
├── datos/video/
└── ui/analisis/
```

**Structure Decision**: the existing three-layer split is kept exactly. The one
judgement call is that the storage client lives in `lib/datos/video/` and never
in `lib/dominio/`, so principle II's rule — the domain imports neither Flutter nor
Firebase — survives a feature whose whole point is a Firebase product.

## Complexity Tracking

Three things here are more complex than the ideal, each with its reason:

| What | Why it is not simpler | What pays for it |
|---|---|---|
| A second rules dialect | Storage rules are a separate engine; there is no way to have files without them | Principle III demanded this suite before this feature existed |
| The membership predicate written twice | The two engines share no code. Only the data is shared | The cross-dialect lock in D2, and saying it plainly instead of claiming reuse |
| Two stores for one thing | Firestore holds no files; a bucket holds no queries | D3 makes Firestore the only authority on existence, so there is never a question of which one is right |

## What this plan will not do

Build a reply channel for the coach (D1 of the spec closed it, and feature 010
closed it before that); count videos per month, price them, or model tiers;
put a figure in pesos anywhere; use a video for promotion or model training;
let an identifier reach a log or analytics; let holding a path be enough to
reach a file; let a reader extend an expiry by keeping a session open; add any
dependency beyond the storage client; change what membership means or how it is
granted; or fix the missing coach-side enrolment door, which is out of scope here
as it was in 027.
