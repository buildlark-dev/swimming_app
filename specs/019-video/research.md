# Research: Video (feature 019)

## Baseline, run rather than remembered (T001, 2026-12-22)

| Suite | Result |
|---|---|
| `flutter analyze` | clean, no issues |
| `flutter test` | **3734 passing, 1 skipped** |
| Firestore rules (`npm test` in `firebase/`) | **tests 284, pass 284, fail 0** |
| Storage rules | **suite does not exist** |

These are the numbers the closing tasks compare against. They were produced on
this branch before any line of lib/, test/ or firebase/ was touched.

Everything here was either measured against this repository on 2026-12-22 or
read in Firebase's own documentation and is cited. Nothing is assumed.

---

## Measured in this repository

### M1 — There is no storage of any kind

| Checked | Result |
|---|---|
| `storage` section in `firebase.json` | absent |
| `firebase/storage.rules` | does not exist |
| `firebase_storage` in `pubspec.yaml` | absent |
| storage emulator in the `emulators` block | absent |

This is the single largest cost in the feature and everything in the plan's
sizing follows from it.

**And the constitution already knew.** Principle III says, by name: *"Las reglas
de seguridad de Firestore **y Storage** DEBEN probarse automáticamente contra el
emulador, incluyendo casos negativos: un nadador no puede leer los datos **ni los
videos** de otro."* That sentence has been unenforceable since it was written,
because there were no Storage rules to test. This feature does not invent that
suite; it discharges an obligation the project took on in advance — the same
pattern as `Alcance.video`, which feature 004 modelled for a day that had not
come.

### M2 — There is no scheduled work anywhere in the project

Searched `firebase/functions/src` for `onSchedule`, `pubsub`, `scheduler` and
`cron`: **nothing**. Every function is `onCall`, plus one auth trigger
(`alCrearseUnaCuenta`) and one Firestore trigger (`alLlegarUnaPeticion`).

Feature 013 avoided depending on scheduled work deliberately, and wrote its
reason down: *"No hay trabajo programado que se pueda quedar sin..."*. Decision
D1 below honours that rather than becoming the first exception.

### M3 — The deletion path already exists and must not be forked

`suprimirMisDatos` is an existing `onCall`: the "delete everything of mine"
route. Video has to join it.

This matters more than it looks. The recurring defect of this project is **two
writers that did not know about each other**, or something built that reaches
only one of its two readers — it cost feature 023 the profile, and feature 027
the plan counter. Two deletion paths that do not know about each other would be
that defect in its most expensive form: a family asks for everything to be
deleted and the videos stay.

### M4 — The server already knows the scope; only the caller is missing

`ALCANCES = ['datosDeEntrenamiento', 'video']` is exported from
`firebase/functions/src/consentimiento.ts`, and `emitirSolicitud` validates
against it and refuses an unknown scope without resolving it to the nearest
match. `revocar` and `canjear` exist.

So asking for the video scope needs **no new function**. It needs a caller that
passes the scope, because the only consent request the app makes
(`lib/ui/alta/estado_alta.dart:394`) passes none and falls to the server's
training-data default. This is a screen decision, not a server one.

---

## Read in Firebase's documentation

### M5 — Storage rules CAN read Firestore, with a hard limit that shapes the design

Cross-service Rules were added in September 2022: Storage rules can call
`firestore.get()` and `firestore.exists()` against the default Firestore
database.

Three constraints come with it, and the third changes the design:

1. **Enabling it is a project-configuration step**, prompted in the console or
   CLI, backed by an IAM role granted to a service agent. It is not in this
   repository.
2. **Reads count against Firestore quota and billing** like any other read.
3. **At most two `firestore.get()` / `firestore.exists()` calls per request.**
   Exceeding it is a permission denied, not a warning.

**The design fits in two, exactly, with nothing spare:**

| Reader | Call 1 | Call 2 |
|---|---|---|
| Her coach | the video's own document — whose it is, when it ends | the swimmer's document — her `comunidadId` |
| Her | the video's own document | *(none — the path already carries her id, and her own uid is in the request)* |

His community comes from his auth claim, which costs no call. **A third lookup
is impossible**, so any future requirement needing one cannot be answered in the
Storage rule and would have to move. That is written here so the limit is found
now rather than by a permission-denied in a walk.

**Open risk, to be measured in implementation, not assumed**: whether the Storage
emulator evaluates `firestore.get()` the same way production does. Principle III
requires these rules to be tested against the emulator by name. If the emulator
cannot evaluate cross-service calls, that is a finding to record and work around
— not a reason to leave the rules untested, and not something to discover at
deployment.

Sources: [Firebase Security Rules release
notes](https://firebase.google.com/support/release-notes/security-rules),
[Security Rules for Cloud Storage
API](https://firebase.google.com/docs/reference/security/storage), [Use
conditions in Cloud Storage Security
Rules](https://firebase.google.com/docs/storage/security/rules-conditions).

---

## The gate, run (T008–T011, 2026-12-22)

Both halves failed **on their own assertions**, inside code that already exists.
Neither failed because something was missing to compile, which is the trap this
feature was most at risk of and which 027 paid once already.

### Half 1 — a feedback request accepts a video

```
Esta versión no adjunta vídeo: el campo existe para que la puerta del
servidor esté escrita y probada, no para usarse todavía
  package:natacion_app/dominio/analisis/peticion_de_feedback.dart 81:24
```

Exactly as predicted: the throw at line 81, in existing code. The second test in
the file — a request with no video is still valid — **passed**, which is what
stops the first from passing in a vacuum if the constructor ever started
demanding a video.

### Half 2 — it was not where the task put it, and that is the finding

The task placed this half in `firebase/`, against the server. **Measuring moved
it**, and the move is recorded here so nobody returns it thinking they are
tidying up.

Read in `firebase/functions/src/consentimiento.ts`: `emitirSolicitud` does
`const pedidos = alcances ?? ['datosDeEntrenamiento']`, validates against
`ALCANCES = ['datosDeEntrenamiento', 'video']`, refuses an unknown scope
without resolving it to the nearest match, and writes `alcances: pedidos` onto
the request. **The server already knows how to record `video`.** A server-side
test would have asked for the scope, seen it recorded, and passed green over an
app where nobody ever asks.

The whole gap is client-side, so the assertion moved to `lib/`:

```
Expected: non-empty
  Actual: []
Ningún archivo de lib/ pide Alcance.video, así que el único sitio que pide
consentimiento cae al valor por omisión y ninguna familia ha consentido
nunca el vídeo (FR-001)
```

It reads source rather than mounting a screen, because what has to be asserted
is an **absence across the whole app**, and mounting proves only what the thing
mounted does. Same method as 026's duplication lock and 001's domain boundary.

It carries its own anti-vacuum guard: it first asserts it read more than a
hundred files. A sweep that reads nothing and concludes nothing is missing is
the shape that hollowed out 025's T038 and 026's first gate.

**This is premise 1 of the spec, now measured rather than reasoned**: no family
has ever consented to video, and the reason is a default value nobody overrode.

## Decisions

### D1 — Expiry closes in rules; destruction is the bucket's lifecycle; no scheduled job

**Decision**: two mechanisms, neither of which is code we run.

- *Closing*: the Storage rule compares the video's declared end against the
  request time. True the instant it passes; nothing can fail to run.
- *Destroying*: a bucket object-lifecycle rule deletes objects past the retention
  age. The bucket does it.
- *Deletion on request* (hers, a revocation, `suprimirMisDatos`): an `onCall`
  function, immediately — the project's existing shape.

**Rationale**: M2 says the project has no scheduled work and feature 013 avoided
it on purpose. A lifecycle rule gets destruction without becoming the first
exception. It is only expressible because the coach's D2 answer made the
retention period **one fixed number for everyone** — a per-family period could
not be written as an age rule on a bucket. That is a place where his answer
bought real simplicity, and it is worth recording because it will look arbitrary
later otherwise.

**Alternatives rejected**:

- *A scheduled function sweeping expired videos.* Would be the project's first
  scheduled job, with its own failure mode (a job that silently stops leaves
  videos forever). Rejected because the bucket does it natively.
- *Destroy lazily, on the next read or the next upload.* Rejected outright: an
  expired video is by definition never opened again, so the sweep never fires.
  Worse, a swimmer who stops using the app keeps her videos forever — and she is
  exactly the person whose data most needs to go.
- *Expiry destroys synchronously, with no closing rule.* Rejected because it
  makes the privacy promise depend on something running on time. Closing in the
  rule makes the promise true without anything running at all.

**What is kept honestly, and what is not.** If the lifecycle rule never ran, every
reader would still be refused, because closing does not depend on it. What would
remain is bytes stored past what was promised, and paid for. That is a cost and
tidiness failure, not a leak. Both promises are **not** kept by one mechanism and
this plan does not claim they are.

**The seam, named now**: the lifecycle rule lives in bucket configuration outside
this repository; the period lives in code. They can drift silently. The answer is
a test that reads the code constant and fails if it changes without the
documented bucket step being recorded alongside it. That test **cannot reach the
bucket** and will say so — a guard that admits its own blind spot is worth more
than one that implies coverage it has not got.

### D2 — One source of data, two rule expressions, and a lock over both

**Decision**: the Storage rule reads the **same** `nadadores/{id}` document that
`esDeMiComunidad` reads in `firestore.rules`, so membership has exactly one home.
The predicate *expression* is written twice, because the two engines share no
code. A lock reads both files and fails if the two stop asking the same thing.

**Rationale**: six collections already route "who may read this swimmer" through
one predicate, and video must not become a seventh way of asking. Sharing the
data achieves that; sharing the code is impossible across dialects. Claiming
otherwise would be the more comfortable sentence and the false one.

**Alternatives rejected**:

- *Copy `comunidadId` onto the video document so the Storage rule needs no
  cross-service read.* Rejected: it creates a second home for membership, and
  revoking would then require a sweep over every video — the exact thing feature
  012 was built to avoid.
- *Route every video read through a Cloud Function that checks and signs a URL.*
  Honest and centralised, but it puts a function in the path of every frame, costs
  per view, and replaces a rule the emulator can test with code that has to be
  trusted. Rejected on principle III grounds: the rule is the testable artefact.

**Expected to need a second pass.** Feature 026's source-reading lock needed two:
the first matched `switch` patterns as if they were constructors, and flagged a
file that was legitimately returning the case it looked for. A lock that reads
two different rule dialects has more ways to be wrong than that one did. Before
trusting it, its list of flagged files must be **empty** for the right reason.

### D3 — Firestore is the only authority on whether a video exists

**Decision**: bytes land first; the Firestore document is written after. Listings,
exports and counts read Firestore and never the bucket.

**Rationale**: one rule settles three requirements. An upload that dies halfway
leaves an object with no document: absent from listings (FR-012), never reported
as succeeded (FR-013), and not a video for retention purposes — the lifecycle
rule removes it on age like anything else.

**Alternative rejected**: *listing the bucket directly.* It would make a
half-written object indistinguishable from a video, which is precisely the
distinction FR-012 exists to draw.

### D4 — The path is legible, and the rule is the gate

**Decision**: `videos/{nadadorId}/{videoId}`.

**Rationale**: FR-014 requires that holding the location is not enough to reach
the file. That is satisfied by checking the reader on every request. A guessable
path behind a correct rule is safe; an unguessable path behind a missing rule is
not, and the second is the failure that actually happens. Obscurity is not
claimed as a mechanism here.

### D5 — Capped, in two places, for two different reasons

**Decision**: size capped in the Storage rule; duration capped in the app before
the upload begins. Both numbers in one place in code, with the project's other
limits.

**Rationale**: the rule is the only place a client cannot talk its way past, so
the cost ceiling belongs there. But a rule rejects *after* the bytes have been
sent, which on a phone connection means a long wait ending in a refusal — so the
app checks duration first and tells her before anything is sent.

Exceeding a cap is **not** an error message. She is told the video is longer than
can be sent and what the limit is. A technical failure where a plain sentence
belongs is the defect this project has fixed more than once.

### D6 — The seam with feature 020 is the moment he watched

**Decision**: the video document records when the coach watched it. 019 writes
that moment and never counts it; 020 counts it and never writes it.

**Rationale**: spec D1 settled that what the Basic tier sells is "he watches one
of your videos a month" — there is no reply of his to count, because this feature
builds none. Recording the event now means 020 has nothing to undo. Naming the
seam is the whole point: feature 027 was caused by two halves that each looked
right alone.

---

## What this feature does not decide

- **How many videos a month, and what they cost.** Feature 020. No count, no
  price, no tier here, and no figure in pesos anywhere.
- **The retention length in days.** The coach's to set. The spec proposes 90 days
  as a working default and no requirement depends on the number.
- **The missing coach-side enrolment door.** Out of scope, as in feature 027.
  Recorded again only so it is not mistaken for something this feature broke.

---

## Measurement phase: the twelve controls (2026-12-22)

Each control removes the behaviour, runs the named test, and records what fell.
Nothing here was reasoned about. Three did not fire on the first attempt, and
all three turned out to be the **test** being blind rather than the control
being wrong — which is the outcome the plan predicted from 027's control 10,
though it predicted it for a different control.

| # | What was removed | Fell | Note |
|---|---|---|---|
| 1 | The consent check before upload | 2 Dart tests | |
| 2 | The community check in the Storage rule | 3 rules tests | T029 among them |
| 3 | The swimmer filter on the video query | 2 function tests | Both deletion paths |
| 4 | The `terminaEn` comparison | 1 rules test | All three readers |
| 5 | `terminaEn` recomputed on watch | 2 Dart tests | |
| 6 | Destroy → unlink | **nothing, then 1** | see below |
| 7 | Video dropped from `suprimirMisDatos` | 1 function test | |
| 8 | Document written before bytes | 4 Dart tests | |
| 9 | The size cap in the rule | **nothing, then 1** | see below |
| 10 | The duration check in the app | 1 Dart test | fired first time |
| 11 | `in` collapsed to `== null` | **nothing, then 1** | see below |
| 12 | One side of the cross-dialect predicate | 2 Dart tests | fired first time |

Controls on invariants I3 and I4 were measured alongside 5 and both fired.

### Control 10 fired, and that is worth saying

027's control 10 did not fire, because Flutter truncates text in silence and
the test was blind to the truncation. Here the equivalent fired first time —
the duration check is in the domain, so the assertion is on a returned type
rather than on rendered text, and there is nothing to truncate. The UI
assertions that *do* read text compare it character by character for the same
reason.

### Control 9 did not fire: the suite never approaches the cap

Removing `request.resource.size < 200MB` changed nothing, because the rules
suite uploads four bytes and never comes near the limit. Uploading 200 MB to
the emulator on every run is not a test, it is a punishment.

Worked around with a lock that reads `firebase/storage.rules` and asserts the
cap is written, next to the cross-dialect lock. It measures **less** than the
emulator does and says so: it asserts the cap is present, not that it works.
Re-measured with the lock in place and it fires.

### Control 11 did not fire: the FR-025 distinction had no test

`firestore.rules` asks `!('video' in request.resource.data)` rather than
`video == null`, and its comment has explained since feature 010 that a
document carrying `video: null` **carries the key**. Collapsing it to
`== null` left all 301 rules tests green.

The reason: no test ever sent a document with the key explicitly set to null.
Serialisation only writes the key when there is a video, so the branch was
never exercised. The distinction was written, commented, carried forward
through a refusal being lifted — and never measured once.

Two tests were added: one sending `video: null` with only the training-data
scope, which must be refused, and its counterpart without the key at all,
which must be accepted. Re-measured and control 11 fires on the first of them.

This is the clearest case this feature produced of a control catching a gap in
the tests rather than in the code: the rule was right the whole time.

### Control 6 did not fire: the test could not tell destroy from unlink

Replacing `.delete()` with a call that deletes nothing left the function suite
green, because it seeded only Firestore documents. A deletion path that only
unlinks would have passed every assertion while leaving a minor's recording in
the bucket — which is exactly what D3 was decided to prevent.

Fixed by seeding real bytes into the storage emulator and asserting they are
gone. That took a second correction of its own: the first version initialised
only a *named* admin app, while `destruirLosBytesDelVideo` resolves the
default app — correct for production, where the function runs with it. The
bytes survived and it looked like a deletion bug; it was the test looking at a
different bucket. Re-measured with the default app initialised and control 6
fires.

The test skips **loudly** when the storage emulator is absent, reporting NOT
MEASURED rather than passing green over a bucket that is not there.

### What the measurement did not cover

The two configurations outside this repository: the bucket lifecycle rule and
the IAM grant. No test in this repository can reach either, which
`test/datos/lo_de_fuera_del_repo_test.dart` says in its own failure message.
They are deferred to the shared walkthrough of features 019–022.

---

## Closing counts (2026-12-22), and why each moved

Measured, not remembered.

| | Before | After | Why |
|---|---|---|---|
| `flutter analyze` | clean | clean | |
| `flutter test` | 3734 + 1 skipped | 3793 + 1 skipped | +59 |
| Firestore rules | 284 | 287 | +3, on purpose |
| Storage rules | **did not exist** | 17 | new suite |
| Functions | 122 | 125 | +3 |
| Rules total (`npm test` in `firebase/`) | 284 | 304 | 287 + 17 |

**The Firestore count moved for exactly the two reasons the plan predicted,
and one it did not.** The refusal at line 754 was lifted, so its test inverted
rather than disappearing — that is a changed test, not a new one. Two tests
were added around the new scope requirement, one refusing and one accepting.
And a third was added that the plan did not foresee: the FR-025 pair, which
control 11 proved was missing. No count moved for any other reason.

**The Storage suite starts from zero because there was none.** Principle III
has required it by name — naming videos — since before any video existed, and
that sentence had been unmeetable since it was written.

### The inherited assertions that moved, and why each had to

Four, all of them deliberate, none weakened to pass:

1. `peticion_de_feedback_test.dart` — "a video is refused" became "a video is
   accepted and kept". The 010 refusal was lifted.
2. `la_peticion_se_guarda_igual_test.dart` — "refused on both sides" became
   "stored the same on both sides", keeping what it actually guarded: that the
   two sides behave alike.
3. `reglas_peticiones_feedback.test.js` — "a request with video is refused"
   became "a request with video needs the video scope", with an acceptance
   case beside it so the refusal cannot pass in a vacuum.
4. `el_video_no_se_asoma_test.dart` → `el_video_solo_donde_el_contrato_dice_test.dart`
   — from "nowhere" to "only where the contract says", with an explicit
   allowlist. It fired twice on this feature's own changes, which is its job.

Nothing else inherited moved.
