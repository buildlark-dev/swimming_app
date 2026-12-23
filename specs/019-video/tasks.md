---

description: "Task list for feature 019 — Video"
---

# Tasks: Video

**Input**: Design documents from `/specs/019-video/`

**Branch**: `019-video`, cut from `main` at `606aaf7`, with `f067e59`, `244f676`
and `77e56d4` on top.

**Baseline to beat, measured on main**: `flutter analyze` clean, `flutter test`
**3734 passing and 1 skipped**, Firestore rules **284 of 284**, Storage rules
suite **does not exist**.

---

## What no task may do

Read this before T001. Ten things, each of which has cost this project or
another feature already.

1. **Build a reply channel for the coach.** Spec D1 closed it and feature 010
   closed it before that, with its reason written: a promised, unattended channel
   is worse than none.
2. **Count videos per month, price them, or model tiers.** That is feature 020.
   No figure in pesos goes anywhere, least of all the constitution.
3. **Create a scheduled function.** There are none in this project and feature
   013 avoided depending on one deliberately. Closing must never depend on
   something running.
4. **Copy `comunidadId` onto the video document.** That creates the second home
   for membership that feature 012 exists to prevent, and revocation would then
   need a sweep.
5. **Make a third `firestore.get()` call from a Storage rule.** The budget is two
   and the design uses both. A third is a permission denied, not a warning — and
   needing one is a design change to be written in `research.md`, not worked
   around.
6. **List the bucket directly.** Firestore is the only authority on whether a
   video exists (D3). Listing the bucket makes a half-written object
   indistinguishable from a video.
7. **Offer path obscurity as a mechanism**, in code or in a comment. The rule is
   the gate (D4).
8. **Store a thumbnail or a frame "for the record".** A still of a minor is the
   same data in a smaller file.
9. **Create a second deletion path that `suprimirMisDatos` does not know about.**
   This is the project's recurring defect in its most expensive form: a family
   asks for everything to be deleted and the videos stay.
10. **Add any dependency beyond the storage client**, let a reader extend an
    expiry, let an identifier reach a log, change what membership means, or fix
    the missing coach-side enrolment door — out of scope, as it was in 027.

### Three test traps this feature must name

- **Controls are found by key or by type, never by their text.** Feature 023's
  phase 10 caught two tests that measured a label; one looked for a FAB by
  "Aprobar" and passed with the guard removed, because while signing it says
  "Firmando…".
- **Every UI test asserts first that what it is about to look at exists.** The
  lesson of feature 017.
- **An assertion conditioned on the very thing it guards passes in a vacuum.** It
  hollowed out 025's T038, 026's gate on its first attempt, and 027's control 10.

### Helpers that already exist — reuse them

`test/ui/analisis/ayuda_analisis.dart`: `montarAnalisis`, `montarLectura`,
`hoyDePrueba`, `ana()`, `conMolestia(...)`, `conPantallaAlta` (also in
`test/ui/macrociclo/ayuda_macrociclo.dart`).
`test/dominio/analisis/dobles_de_analisis.dart`: `mesociclo(...)`,
`sesionDe(id:, fecha:)`. `test/dominio/notacion/ayuda_pruebas.dart`:
`cargarBibliotecaReal()`.

Things that have bitten before: `Asignacion` requires `asignadaEn` as well as
`planId` and `nadadorId`; `RegistroDeSesion` lives in `registro_sesion.dart`; and
flutter_test's default 800×600 window does not build what falls below the fold,
so whatever can be asserted on the domain is asserted on the domain.

---

## Phase 1: Setup — the storage that was never there

**Purpose**: most of this feature's cost. None of it exists today.

- [ ] T001 Record the baseline by running it, not from memory: `flutter analyze`, `flutter test`, and `cd firebase && npm test`. Write the three numbers into `specs/019-video/research.md` under a new "Baseline" heading. Expected: clean, 3734 passing and 1 skipped, 284 of 284.
- [ ] T002 Add the `storage` section to `firebase.json`, pointing at `firebase/storage.rules`.
- [ ] T003 Add the storage emulator to the `emulators` block of `firebase.json`.
- [ ] T004 Create `firebase/storage.rules` with a deny-everything default and nothing else yet. A rules file that starts permissive and is tightened later is a rules file that ships permissive.
- [ ] T005 Add `firebase_storage` to `pubspec.yaml` and run `flutter pub get`. **This is the only dependency this feature adds**, justified in `plan.md`. Do not add another alongside it, and do not bump unrelated versions in the same task.
- [ ] T006 Stand up the Storage rules test suite skeleton in `firebase/`, beside the existing Firestore one, with one failing placeholder so the runner is proved to pick it up. Principle III requires this suite by name, naming videos.
- [ ] T007 Confirm the emulators start with storage included: `firebase emulators:start --project demo-natacion --only auth,firestore,functions,storage`. Without `--project` it fails with "No currently active project". Stop them before running `npm test` — they hold its ports.

**Checkpoint**: there is somewhere for a video to live and somewhere for its rules to be tested.

---

## Phase 2: The gate ⚠️ — and it is a different shape from 025, 026 and 027

**This feature adds; it does not repair.** There is no defect to reproduce. A
test that fails because a file does not exist **measures nothing** — it is a
compile error wearing a test's clothes, and this project paid that lesson once
already this month when 027's gate was first seeded with a shape that did not
compile.

So both gate assertions are about **the system as it stands**, inside code that
already exists, and each fails **on its own assertion**.

- [ ] T008 Write `test/dominio/analisis/el_video_ya_se_puede_adjuntar_test.dart`: a feedback request constructed with a `ReferenciaDeVideo` is accepted and carries it. **Write the prediction as a comment in the file before running it**: it fails because the constructor throws `VideoTodaviaNo` at `lib/dominio/analisis/peticion_de_feedback.dart:81`.
- [ ] T009 Run T008 and record the exact failure in `research.md`. **If it passes, stop**: the defect is not where the plan says. Find where it is and write that down before touching a production line.
- [ ] T010 Write the consent half in `firebase/` — asking for consent carrying the `video` scope records a grant covering video. **Prediction in the file first**: it fails because the only caller passes no scopes and the grant comes back covering `datosDeEntrenamiento` alone.
- [ ] T011 Run T010 against the emulators and record the exact result in `research.md`. Same stop rule as T009.

**Checkpoint**: two failures, both on their assertions, both predicted in writing.

---

## Phase 3: User Story 1 — the family is asked for the video scope (P1) 🎯 MVP

**Goal**: a guardian who already authorised training data is asked, separately,
about video — and can refuse without losing anything she has.

**Independent test**: request the scope for a swimmer whose training-data consent
is already live; granting leaves the earlier grant's date untouched, refusing
leaves training data working exactly as before.

- [ ] T012 [US1] Make the video scope requestable from the app: pass `alcances` through from the caller instead of relying on the server default. The server side needs no new function — `ALCANCES` and `emitirSolicitud` already validate it (`firebase/functions/src/consentimiento.ts`).
- [ ] T013 [US1] Decide and implement **who asks and when** in `lib/ui/`, with the key `pedir-alcance-video`. It is not the sign-up flow: a family deciding about video at sign-up is deciding about something that does not exist yet.
- [ ] T014 [P] [US1] Assert each scope carries its own grant date (FR-004), so "when was video authorised" is answerable separately from training data.
- [ ] T015 [US1] Assert that granting video leaves the training-data grant's **original date** unchanged — not merely present. A test that only checks presence passes over a silently re-issued consent.
- [ ] T016 [P] [US1] Assert that refusing or ignoring the video request leaves every training-data capability working. This is the case that stops T015's assertion from passing in a vacuum.
- [ ] T017 [P] [US1] Assert an adult swimmer grants the scope herself, with no guardian and nothing blocking while it waits for one.
- [ ] T018 [US1] Assert revoking the video scope stops the next upload attempt, with no sweep required (FR-005).
- [ ] T019 [US1] Run the gate test from T010 again. It must now **pass**, and `research.md` records that it went from failing on its assertion to passing.

**Checkpoint**: the scope exists as something a family has actually been asked for.

---

## Phase 4: User Story 2 — she records a session and asks him to look (P2)

**Goal**: she attaches a video to a feedback request; her coach watches it; no
one else can reach it by any route.

**Independent test**: with the scope granted, attach a video, confirm her coach
can watch and a coach of another community cannot — neither by listing nor by
direct path.

### Lifting the three refusals

- [ ] T020 [US2] Lift the refusal at `lib/dominio/analisis/peticion_de_feedback.dart:81` and **change the meaning of the test that guarded it**, with the reason written in the test file. Do not delete it and do not weaken it to pass.
- [ ] T021 [US2] Lift the refusal at `firebase/firestore.rules:754` and add the video document's own rules. **FR-025: keep the `in` versus `== null` distinction.** Its comment explains that a document carrying `video: null` *carries the key*, and that distinction survives this feature.
- [ ] T022 [US2] Change the meaning of `test/ui/analisis/el_video_no_se_asoma_test.dart`, which walks `lib/ui` asserting that no screen mentions video. It becomes the assertion that video appears **only** where the contract says. Reason written in the file.

### The domain and the data

- [ ] T023 [P] [US2] Create the `Video` entity in `lib/dominio/video/`, pure Dart, no Flutter and no Firebase import (principle II). Fields exactly as `data-model.md` lists them.
- [ ] T024 [US2] Grow `ReferenciaDeVideo` in `lib/dominio/analisis/peticion_de_feedback.dart` to link the video and its end, so a request can say a video was there and is no longer kept.
- [ ] T025 [US2] Put the storage client in `lib/datos/video/` and **nowhere else**. The domain must keep importing neither Flutter nor Firebase through a feature whose whole point is a Firebase product.
- [ ] T026 [US2] Implement upload as: **bytes first, Firestore document after** (D3). The document is what makes a video exist.

### The rules, with their negative cases

- [ ] T027 [US2] Write the Storage rule for reading, using exactly two `firestore.get()` calls for the coach — the video document and the swimmer document — with his community from his auth claim, which costs no call. Record in a comment that the budget is full.
- [ ] T028 [US2] Write the Storage rule for writing: her own path only, consent present, within the size cap.
- [ ] T029 [P] [US2] Negative test: a coach of another community reading the file **by its direct path**.
- [ ] T030 [P] [US2] Negative test: the same coach **listing** her videos.
- [ ] T031 [P] [US2] Negative test: a swimmer reading another swimmer's video.
- [ ] T032 [P] [US2] Negative test: a write by a swimmer whose live consent lacks `video`.
- [ ] T033 [P] [US2] Negative test: a write over the size cap.
- [ ] T034 [P] [US2] Negative test: a write to another swimmer's path.
- [ ] T035 [US2] Assert membership loss ends a former coach's access **at the next read**, with no cleanup having run (FR-009).

### What she and he see

- [ ] T036 [US2] Add the attach control with key `adjuntar-video`, and the player with key `video-de-$peticionId`.
- [ ] T037 [US2] Where her family has not granted the scope, show `video-no-autorizado` **instead of** the attach control — and say recording has not been authorised. Not an error, and with no way to proceed without the grant (FR-003).
- [ ] T038 [US2] Check duration in the app before any bytes are sent and show `video-demasiado-largo` with what the limit is. The rule rejects after the bytes have travelled; on a phone connection that is a long wait ending in a refusal.
- [ ] T039 [US2] Record `vistoEn` when the coach watches — **once**, never rewritten (I4). This is the seam feature 020 counts; if it could be written twice, 020 would count the same video twice.
- [ ] T040 [US2] Run the gate test from T008 again. It must now **pass**, recorded in `research.md`.

**Checkpoint**: a video exists, exactly three parties can watch it, and nobody else can by any route.

---

## Phase 5: User Story 3 — a video does not live forever (P3)

**Goal**: every video carries a declared end; past it, nobody reaches it; and
what carried it survives and says so.

- [ ] T041 [P] [US3] Hold the retention period in **one** place in code with the project's other limits, and compute `terminaEn` from it at upload (I1, D2). A video with no declared end must not be constructible.
- [ ] T042 [US3] Write the closing comparison into the Storage read rule: past `terminaEn`, every reader is refused **including her**. Nothing runs; the clock does it.
- [ ] T043 [P] [US3] Negative test: any read past `terminaEn`, by her coach, by her, and by her guardian.
- [ ] T044 [US3] Enforce I2 in both places — no setter, no `copyWith` that accepts it, and a rule that refuses a write moving `terminaEn` later. A reader must not be able to extend an expiry by holding a session open.
- [ ] T045 [US3] Implement deletion on request as an `onCall` that **destroys** (D3, FR-017a). Setting aside and calling it deleted does not satisfy this.
- [ ] T046 [US3] Make revocation of the `video` scope destroy the videos already stored, by the same route (FR-017b). **This is the reading the spec drew rather than the coach giving it** — if he overturns it, this is the task that changes.
- [ ] T047 [US3] Wire video into the existing `suprimirMisDatos`. **Do not build a parallel path.** Assert that after it runs, no video of hers survives anywhere.
- [ ] T048 [P] [US3] Show `video-ya-no-se-guarda-$peticionId` where a video has been closed or destroyed, and assert it is **mutually exclusive** with `video-de-$peticionId` — a request never shows both.
- [ ] T049 [US3] Assert the request outlives the video (FR-017): after destruction the question, its date and its state are all still there. **Write this so a silently swallowed difference fails it** — 027's control 10 did not fire because Flutter truncates text in silence and the test was blind to it.
- [ ] T050 [P] [US3] Assert the export lists what exists and claims nothing expired or destroyed (FR-019).

**Checkpoint**: the constitution's "plazo de retención declarado" is true of every stored video.

---

## Phase 6: The invariants, and the trap of the single axis

- [ ] T051 [P] Invariant I3: `nadadorId` never empty — it is both the owner and half of the path.
- [ ] T052 Demonstrate **all four cells** of `data-model.md`'s table: consent absent/present × is-her-coach/is-not. **Both axes must vary.** A test that only ever moves one passes in a vacuum, which is what hollowed out 025's T038, 026's first gate and 027's control 10.
- [ ] T053 Write the cross-dialect lock: read `firebase/firestore.rules` and `firebase/storage.rules` and fail if the two membership expressions stop asking the same thing. Model it on `test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart`.
- [ ] T054 **Expect T053 to need a second pass.** 026's equivalent needed two — it matched `switch` patterns as if they were constructors and flagged a file that was legitimately returning what it looked for. Before trusting it, confirm its flagged-file list is **empty for the right reason**, not empty because the matcher matches nothing.
- [ ] T055 Write the code-side guard for the two things outside this repository: it asserts the retention constant and that the documented bucket step is recorded. **It must say in its own message that it cannot reach the bucket.** A guard admitting its blind spot is worth more than one implying coverage it has not got.
- [ ] T056 Measure whether the storage emulator evaluates `firestore.get()` as production does, and write the answer in `research.md`. If it does not, that is a **finding to record and work around** — not a reason to leave rules untested, and not something to meet at deployment.

---

## Phase 7: Measurement — a phase of its own, not polish

Each control removes a behaviour, runs the named test, and records in
`research.md` what fell. **A control that does not fire is reported NOT MEASURED
with its reason**, never quietly marked done. Back up with `cp` and restore with
`cp` — `git checkout --` takes everything uncommitted in the file.

**This time measurement carries more than usual.** Up to feature 027 each feature
closed with its own walk and three in a row found something the tests did not
see. These four are being walked together at the end, so what a walk would have
caught has to be caught here or not at all.

- [ ] T057 Control 1: remove the consent check on upload → the FR-002 test must fall.
- [ ] T058 Control 2: remove the community check from the Storage rule → T029 must fall.
- [ ] T059 Control 3: remove the listing's swimmer filter → T030 must fall.
- [ ] T060 Control 4: remove the `terminaEn` comparison → T043 must fall.
- [ ] T061 Control 5: allow `terminaEn` to move later → T044 must fall.
- [ ] T062 Control 6: make deletion unlink instead of destroy → the fetch-after-delete test must fall.
- [ ] T063 Control 7: drop video from `suprimirMisDatos` → T047 must fall.
- [ ] T064 Control 8: write the document before the bytes → the half-upload test must fall.
- [ ] T065 Control 9: remove the size cap from the rule → T033 must fall.
- [ ] T066 Control 10: remove the duration check in the app → T038 must fall. **If it does not fire, the test is blind, not the control** — fix the test, not the control, exactly as 027 had to.
- [ ] T067 Control 11: collapse the `in` versus `== null` distinction at `firestore.rules:754` → the FR-025 test must fall.
- [ ] T068 Control 12: change one side of the cross-dialect predicate → T053's lock must fall. **It may compile where predicted not to**, as 027's control 2 did; the lock is what catches that, which is why it is budgeted as work rather than explanation.

---

## Phase 8: Closing

- [ ] T069 `flutter analyze` — clean.
- [ ] T070 `flutter test` — account for the difference against 3734 passing and 1 skipped. Name every inherited assertion that moved and **why it was wrong**, not merely different. None may be adjusted in silence.
- [ ] T071 Firestore rules: the count **moves up from 284 on purpose** — the refusal at line 754 is lifted and the video document's rules are added. Account for the new number. A move for any other reason is a stop-and-find-out, not a number to write down.
- [ ] T072 Storage rules: record the new suite's count, which starts from zero because the suite did not exist.
- [ ] T073 Write down the two steps that live outside this repository, so whoever deploys does them deliberately: the bucket's object lifecycle rule matching the retention constant, and the IAM permission letting Storage rules read Firestore. **Without the second, every video request fails — and fails in no test.**
- [ ] T074 Update the 019 row in `docs/ROADMAP.md`, and correct its "### 019 — Video" section where it says this feature "does not go back to the families". It does; the spec measured it.

**There is no walk task in this feature.** The coach decided on 2026-12-22 to
build 019 through 022 and walk them together once all four are ready. **This is a
bounded exception, not the new method** — he said so explicitly: if more features
appear in the roadmap afterwards, they go back to a walk per feature, as before
these four.

---

## Dependencies & execution order

- **Phase 1** blocks everything. There is nowhere to put a video until it is done.
- **Phase 2** blocks all production work. Neither gate assertion may be answered before both have been seen to fail.
- **US1 (Phase 3)** blocks **US2 (Phase 4)**: no video may exist before a family has been asked.
- **US2** blocks **US3 (Phase 5)**: there must be a video before it can expire.
- **Phase 6** needs US2 and US3 in place; T053 needs both rule files written.
- **Phase 7** needs everything it measures.
- **Phase 8** last.

### Parallel opportunities

- T014, T016, T017 within US1.
- T029–T034, the six negative rule tests, once T027 and T028 exist.
- T041, T043, T048, T050 within US3.
- T023 and T051 are independent of the rules work.

Everything touching `firebase/storage.rules`, `firebase/firestore.rules` or
`firebase.json` is **sequential** — same file, and a rules file half-edited by
two tasks is a rules file nobody can reason about.

---

## Implementation strategy

**MVP is US1 alone**: the family has been asked. That is deliverable on its own
and is the thing without which nothing else may legally exist.

Then US2 makes a video real, then US3 makes it mortal. Each is independently
testable, and none of them needs feature 020 to exist.
