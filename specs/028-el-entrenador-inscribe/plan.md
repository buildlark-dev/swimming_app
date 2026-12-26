# Implementation Plan: The Coach Enrols a Swimmer (028)

**Branch**: `028-inscribir` | **Date**: 2026-12-24 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/028-el-entrenador-inscribe/spec.md`

> **Note on the scripts**: `setup-plan.ps1` reports `BRANCH` derived from
> `.specify/feature.json`, so it says `028-el-entrenador-inscribe`. **That is not
> the git branch**, which is `028-inscribir`. `FEATURE_DIR` resolves correctly;
> nothing else should be read from that field.

## Summary

Two halves, and only the second is new.

**The repair.** Feature 012's FR-013 is merged and the access rules make it
impossible: a coach may create a swimmer profile only when it carries no
`comunidadId`, membership *is* `comunidadId`, and his list queries that field —
so a profile he creates is guaranteed invisible to him. One rule predicate
changes, and a test that attaches membership through a client path (there has
never been one) locks it.

**The invitation.** An invitation is a document in the collection that already
exists, marked with its origin. The grant it ends in is the one that already
exists. What moves is **who may trigger it**, and the architecture already
supports that cleanly: `aceptarIngresoDe` is a domain function taking
`{entrenadorId, nadadorId}` as data, and the caller gate lives outside it in a
thin wrapper. A second wrapper with a different gate is therefore the whole
mechanism — **the grant itself needs one new check and nothing else.**

The approach in one line: **add a second door to a room that already has one,
reusing the room.**

## Technical Context

**Language/Version**: Dart 3 (Flutter), TypeScript (Cloud Functions, Node), and
Firestore security rules.

**Primary Dependencies**: None added. `pubspec.yaml` is not touched by this
feature — see the Constitution Check, where principle VII's box is explicitly
empty rather than blank.

**Storage**: Firestore. Collections touched: `nadadores` (rule repair),
`solicitudesDeIngreso` (origin, code, address, expiry), `usuarios` (the
account→profile binding that already exists and has never been written).
**Storage buckets are not touched**, so the 17 Storage rule tests must not move.

**Testing**: `flutter test` for Dart; `npm --prefix firebase test` for Firestore
rules; `npm --prefix firebase/functions test` for functions. **Both Node suites
print TAP, not mocha** — counts come from `grep -aE "^# (pass|fail|tests)"`, and
`grep passing` finds nothing.

**Target Platform**: Flutter web (PWA) and Android, against Firebase.

**Project Type**: Mobile/web app with a Firebase backend; existing layered
structure (`lib/dominio`, `lib/datos`, `lib/ui`) mirrored under `test/`.

**Constraints**: Rules deny by default. Exactly **one** scheduled job exists and
a lock fails on a second. The instance cap in `firebase/functions/src/index.ts`
is not touched. Visible vocabulary in Spanish; everything published to GitHub,
these artifacts included, in English.

**Scale/Scope**: One coach, tens of swimmers. One invitation at a time,
deliberately — not team management.

### Starting state, confirmed by running it on this branch

| | |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | **4188 passing, 1 skipped** |
| Firestore rules | **410 passing, 0 failing** |
| Functions | **200 passing, 0 failing** |
| Storage rules | 17, and they must not move |

## Constitution Check

*GATE: passed before Phase 0, re-checked after Phase 1 design. Both times below.*

| Principle | Status | How |
|---|---|---|
| **I. The coach's methodology is the norm** | Pass | Nothing here touches planning, the audit or the generator. |
| **II. Pure, verifiable Dart domain** | Pass | The invitation's rules live in `lib/dominio/comunidad/`, free of Firebase types, and are tested under `flutter test`. |
| **III. Rule tests that reach the swimmer (NON-NEGOTIABLE)** | Pass, and this is where the feature earns its keep | Every new permission gets a positive *and* a negative in `firebase/test/`. **The repair exists because this principle was satisfied in form and not in fact**: the one test covering it never attempted what FR-013 requires. |
| **IV. The coach's judgment is not delegated** | Pass | The product never suggests, ranks or imports who to invite. He names one person at a time. |
| **V. Athlete data: minimal, protected, portable** | Pass, with the feature's sharpest requirement | The default channel stores **no** contact detail at all. The email channel's address is bounded by the expiry window and **removed**, not merely disregarded. No identifier reaches logs or analytics. |
| **VI. Honest freemium** | Not applicable | Nothing is charged, offered or limited here. |
| **VII. Vertical slices and simplicity** | Pass. **No dependency is added, and this box is deliberately empty rather than blank.** | One slice, data → rule → screen, in the community area the roadmap put next. No new architecture layer, no state manager. |
| **VIII. Internal load control** | Not applicable | No training record changes. |

**Re-check after Phase 1**: unchanged. The design adds one callable, one rule
predicate change, one field set on an existing document and one figure in the
single source of truth. Nothing in it required a gate to be loosened, and the
one place that looked like it would — a second place where membership is granted
— was designed out rather than justified. The Complexity Tracking table below is
therefore empty, which is the honest outcome and not an omission.

## Project Structure

### Documentation (this feature)

```text
specs/028-el-entrenador-inscribe/
├── plan.md              # This file
├── research.md          # Phase 0: nine findings
├── data-model.md        # Phase 1: entities, the two tables of four cells
├── quickstart.md        # Phase 1: the twelve controls and how to measure each
├── contracts/
│   ├── puertos.md       # Phase 1: the Dart port and the callables
│   └── ui.md            # Phase 1: the literal widget keys
├── checklists/
│   └── requirements.md  # 16 of 16
└── tasks.md             # Phase 2 — NOT created by /speckit-plan
```

### Source code

```text
lib/
├── dominio/comunidad/
│   ├── invitacion.dart              # NEW: the entity, its origin and its states
│   ├── invitar_a_una_nadadora.dart  # NEW: the use case and its gates, in order
│   └── codigo_de_invitacion.dart    # NEW: shape and validation of the code
├── dominio/suscripcion/niveles.dart # CHANGED: the expiry window + its reason
├── datos/servidor/operaciones.dart  # CHANGED: port members and their calls
├── datos/firestore/
│   ├── invitaciones_firestore.dart  # NEW: the adapter
│   └── mis_nadadores.dart           # UNCHANGED, and that is the point: the
│                                    # repair makes the query it already makes work
└── ui/comunidad/
    ├── pantalla_inscribir.dart      # NEW: create a profile, invite
    └── invitaciones_pendientes.dart # NEW: his list, with dates, and withdraw

firebase/
├── firestore.rules                  # CHANGED: nadadores create; solicitudes origin
├── functions/src/comunidad.ts       # CHANGED: one gate in the grant, new callables
├── functions/src/suscripcion.ts     # CHANGED: the daily job sweeps invitations too
└── test/reglas_comunidad_*.test.js  # NEW + CHANGED suites

test/
├── dominio/comunidad/               # mirrors lib/dominio/comunidad/
├── datos/comunidad/
├── ui/comunidad/
└── arquitectura/                    # the gate, and the identity lock
```

**Structure Decision**: the existing layered structure is kept exactly. The
community area gains a `comunidad/` folder in each of the three layers, mirrored
under `test/`, which is the shape every feature since 012 has used. Rules tests
go in `firebase/test/` beside their siblings.

## The ordering constraint, and why it is not negotiable

**The identity question is settled before anything else is designed**, because
it decides the shape of everything downstream. The walk of 2026-12-24 found a
defect spanning two whole features — the app wrote the profile id where the rule
compares `request.auth.uid` — and 4175 Dart tests plus 410 rules tests were green
over it, because every test passed the account id in the slot where the app
passes the profile id.

This feature lives in that zone and the collision is structural, not
hypothetical:

- A swimmer who signs herself up: **profile id = her account uid**.
- A profile the coach creates: exists **before** any account, so its id **cannot**
  be her uid.
- The binding: `usuarios/{uid}.nadadorId`, which already has a branch for a
  profile that predates the account (`yaExiste ?? uid`) and **has never been
  written by anything**.

Research finding 3 settles which identifier each write uses, and every artifact
downstream carries it. The tests use **different values** for the two, so passing
one where the other belongs breaks them — that is FR-020, and it is the single
most important line in this plan.

## The four decisions, and what each one forced

| Decision | Answer | What the plan had to design because of it |
|---|---|---|
| **D1** | One record with an origin, one grant, the trigger moves | A second callable with a different caller gate, and **one** new check inside the shared grant. Research finding 2. |
| **D2** | Both channels, handed-over code by default | A code that identifies nobody until redeemed, and an address whose whole life is one invitation. Findings 4 and 5. |
| **D3** | Expires, own figure, own reason | The figure is a **retention bound**, not a scarcity bound — and expiry must **delete**, which 022's read-time expiry does not do. Findings 6 and 7. |
| **D4** | Lapses silently, profile stays | The sweep removes the invitation and the address and leaves the profile alone. Finding 7. |

## Phase 0 — research

Nine findings in [research.md](./research.md). The four that change what gets
built:

1. **The repair is one predicate, and the test is the hard part.** Changing the
   rule is small. Writing a test that attaches membership *through a client path*
   is what has never existed, because every test that needs a swimmer to belong
   to him seeds the field through the admin SDK, which does not pass through
   rules at all.

2. **The grant needs one new check, not a rewrite.** `aceptarIngresoDe` already
   takes its two identifiers as data, and the "only the coach" gate lives outside
   it in `soloElEntrenador`. A second wrapper with her gate reuses the grant
   untouched — **every existing gate inside it already passes for an invitation**
   (the document exists, its state is `esperando`, the profile exists, she is not
   in another community). The one thing missing is a check that the caller matches
   the origin, so the coach cannot accept an invitation on her behalf and she
   cannot accept a request on his.

3. **The public `canjear` shape is deliberately NOT reused**, and that is a reuse
   rejected with its reason. An invitation may precede her account; **redeeming
   it does not have to**. She signs up first and redeems second, which keeps the
   grant behind an authenticated caller and avoids a second public endpoint
   writing memberships.

4. **022's refusal of a sweep does not transfer, and this was checked rather
   than inherited.** A hold measured in hours cannot wait for a job that runs once
   a day; a window measured in days can. `renovacionDiaria` already runs at 07:00
   America/Bogota. Giving it existing work is **not a second job**, so the lock
   asserting `hasLength(1)` over every `onSchedule(` is not threatened.

## Phase 1 — design

- [data-model.md](./data-model.md) — the entities, the state machine, and **two
  tables of four cells** whose purpose is to stop everything else passing
  vacuously. Both axes vary in every cell; that is the trap that left 025's T038,
  026's gate and 027's control 10 hollow.
- [contracts/puertos.md](./contracts/puertos.md) — the Dart port, the callables,
  and for every member **which identifier it carries**.
- [contracts/ui.md](./contracts/ui.md) — the literal widget keys. Controls are
  found by key or by type, never by their text.
- [quickstart.md](./quickstart.md) — the twelve controls, each with what to
  remove and what must fall, **including the three predicted not to fire and the
  test built to defeat each prediction**.

### The gate is Phase 2, and this feature's gate is different from the last five

019, 020, 019b, 021 and 022 were all *additive*: no defect existed to reproduce,
so their gates asserted something about the system as it stood.

**This one has a real defect to reproduce**: a profile the coach creates does not
enter his list. The gate reproduces exactly that, and it must fail **for that
reason and no other**. Carried forward, each with its concrete consequence:

- The prediction is written **as a comment in the file before it is run**.
- An anti-emptiness guard of more than 100 files. *A test that fails because a
  file is missing measures nothing* — a compile error dressed as a test, which
  027 already paid for.
- Every path comparison matches the **whole filename**. 021's gate said
  `endsWith('niveles.dart')` and `pantalla_niveles.dart` ends that way too, so it
  failed for the right reason and **blamed the wrong file**.
- Every source scan strips `//`, `///` and `*` lines first. 021's "does not use
  runTransaction" assertion failed on its own prose explaining why it does not.
- If the gate **passes** before the change: stop, find where the end really is,
  and write it in research.md before touching production code.

### Measurement is its own phase, not polish

Twelve controls. History the plan is budgeting against: 019 had three that did
not fire and all three were blind tests; 020 showed six behavioural tests pass
with a control built and unplugged; 021 measured eleven of twelve and reported
one NOT MEASURED with its reason; **022 fired all twelve — the first time since
019 — because each of its four failure predictions was used to build the test
that defeated it.** 022 also recorded that a control's first run can be a
**failed measurement rather than a result**: it reported nothing firing because
the script pointed at a path that does not exist.

Three are predicted not to fire, each with the test built to defeat it:

| Predicted | Why it would stay green | The test that defeats it |
|---|---|---|
| The grant stays single | A second grant passes every behavioural test | A source scan counting where `comunidadId` is written with `miembroDesde` |
| Identifiers are not interchangeable | Every test using one value for both | Fixtures where the two hold **different** values |
| The address is deleted, not disregarded | Read-time expiry hides it from readers | Read the document **as admin** after expiry and assert the field is gone |

Copies to the scratchpad with `cp` and restoration with `cp`, never
`git checkout --`.

## What is expected to move, declared in advance

| Suite | Now | Expected | Reasons, counted |
|---|---|---|---|
| Firestore rules | 410 | **up** | **Two reasons and only two**: the repaired `nadadores` create, and the origin/code/address fields on `solicitudesDeIngreso`. |
| Storage rules | 17 | **unmoved** | This feature does not touch the bucket. |
| Functions | 200 | **up** | **Three reasons**: the origin check inside the grant, the new acceptance callable, and the daily job's sweep. |
| Dart | 4188 + 1 | **up** | The repair's lock, the invitation's domain, the two screens, the identity lock and the gate. |
| `onSchedule(` | 1 | **1** | No new scheduled job. The lock asserting `hasLength(1)` must stay green untouched. |

**A movement for a reason this plan did not predict is a STOP-AND-FIND-OUT, not a
number to record.** In particular a Storage movement, or a functions movement for
any fourth reason. And the instance cap is not touched: a 020 deploy once failed
with «Quota exceeded for total allowable CPU per project per region» and took
**eight functions with it, the payment webhook among them** — the symptom looks
nothing like its cause.

## The walkthrough

**This feature carries its own and inherits no exception.** The bounded exception
for 019–022 is spent: that shared walk ran on 2026-12-24, was walked twice, found
ten defects and merged as PR 45.

**And it is two walks, not one**, because the channels fail in ways with nothing
in common:

- **The code**: misread at the pool, mistyped, or handed to the wrong person. A
  code that identifies nobody until redeemed is redeemed by whoever holds it.
- **The email**: does not arrive, lands in spam, or arrives with a link the
  recipient's mail client has mangled.

Both are budgeted, plus one check no suite reaches: that the person who accepts
ends up as **one** swimmer and not two.

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

**Empty, and that is a result rather than an omission.** The one place this
feature looked like it would need a justified violation — a second place where a
membership is granted — was designed out instead of justified. 026 measured what
that duplicate costs: a locally rewritten copy of a shared rule left every test
passing, and the finding was recorded as «a duplicate that is right today is
still a duplicate».
