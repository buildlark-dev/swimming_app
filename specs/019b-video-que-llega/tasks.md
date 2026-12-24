---

description: "Task list for 019b — Video That Actually Arrives"
---

# Tasks: Video That Actually Arrives (019b)

**Input**: Design documents from `specs/019b-video-que-llega/`

**Prerequisites**: spec.md, plan.md, research.md, data-model.md,
contracts/puertos.md, contracts/ui.md, quickstart.md. Checklist 16 of 16.

**Branch**: `019b-video`, cut from main at `e7775b0`, with two documentation
commits on top: `78678f4` and `0c7ef10`. Note that the Spec Kit scripts report
`BRANCH` as `019b-video-que-llega`, derived from `.specify/feature.json` rather
than from git. Do not rely on that field for anything.

---

## What no task may do

This list is first because it is cheaper to read than to undo. Every item was
settled in the spec, the plan or merged code, and reopening one is a defect, not
a judgement call.

1. **Add a third dependency.** Two were justified by naming their concrete
   problems. A task that believes it needs another names its problem as
   concretely or does not add it.
2. **Give the quota count a second home.** `contarMesesGastados` in
   `lib/datos/suscripcion/meses_gastados.dart` is its only one, and
   `VideoEnStorage.cuantosGastoEn` delegates to it.
3. **Read the bucket to count anything.** Feature 019's rule.
4. **Touch retention, the `Video` entity, the destruction path, or the rules
   already in place.** They are merged and they work.
5. **Create a server function.** None is needed; `vistoEn` is a client write and
   admin credentials would bypass the rule that protects it. Functions stay at
   191.
6. **Store the guardian's address.** Feature 004 decided the channel travels
   with each request.
7. **Pre-tick a consent box, or present as sent a request that was not sent.**
8. **Let a rule permit a client to grant itself a tier, or to read another
   swimmer's video.**
9. **Change what membership means or how it is granted.**
10. **Reopen feature 019's D1.** There is no written reply channel; he answers at
    the pool. Marking seen is his whole in-app answer.
11. **Model the virtual meeting (021) or the in-person session (022).**
12. **Put a figure in pesos in the constitution**, or a name, mark, video or
    swimmer identifier into a log or analytics.
13. **Fix the missing enrollment door.** No coach screen enrolls a swimmer. It is
    recorded in `docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md`
    section 1 and in three features' research. **Still out of scope.**
14. **Fix the consent link not reading its token from the URL fragment.**
    Reported, and merged code.

### Three test traps, named in advance

- **A test that fails because a file is missing measures nothing.** It is a
  compile error dressed as a test, and feature 027 paid for it. The gate asserts
  something about code that already exists.
- **A test that moves one axis of a two-axis table measures nothing.** It
  hollowed out 025's T038, 026's first gate and 027's control 10.
- **An assertion conditioned on the same thing it guards passes in a vacuum.**

### Helpers that already exist — reuse, do not rebuild

| What | Where |
|---|---|
| The `GuardarUnVideo` port and a working double | `lib/dominio/video/guardar_un_video.dart`, `test/dominio/video/el_orden_de_guardar_test.dart:28` (`_Apuntador`) |
| The exact precedent for the scope control | `lib/ui/suscripcion/pedir_el_pago.dart` + `test/ui/suscripcion/pedirle_el_pago_a_una_familia_test.dart` |
| The sealed result for asking a scope | `lib/ui/nadador/resultado_de_pedir_el_alcance.dart` — **it already exists** |
| The single membership predicate | `firebase/firestore.rules:83` (`esDeMiComunidad`) — no seventh way of asking |
| Server-timestamp normalisation and its lock | `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` |
| UI helpers | `test/ui/analisis/ayuda_analisis.dart`, `test/ui/nadador/ayuda_demostracion_ui.dart` (`sincronizadorQuieto()`) |
| The screen bank | `test/ui/tema/ayuda_pantallas.dart` — found a 68px overflow in 020 |

**What has bitten before**: `mesociclo` needs `id` **and** `sesiones`; `Plan`
needs `categoria` and `estiloObjetivo`, so use the double; the default 800×600
window does not build what is below the fold; `expect` outside a test throws
`OutsideTestException`, so read files **inside** each test; and **`Categoria` has
no `infantil`** — its values are `iniciacion`, `tecnificacion`, `precompetitivo`
and the rest. Look before writing a fixture.

---

## Phase 1: Setup

- [X] T001 Run and record the baseline in `specs/019b-video-que-llega/research.md`: `flutter analyze`, `flutter test`, `npm test` in `firebase/`, `npm test` in `firebase/functions/`. Expected from main (e7775b0): analyze clean, 3935 passing and 1 skipped, rules 343 (Firestore 326, Storage 17), functions 191. **Confirm by running it.** A figure that differs is a stop-and-find-out before any code is written.

- [X] T002 Add `image_picker: ^1.2.4` and `video_player: ^2.14.1` to `pubspec.yaml`, run `flutter pub get`, and confirm the resolved set matches research Finding 1 — **22 packages**, with `cross_file` at **0.3.5+5** and not 0.4.1. Write the two concrete problems as a comment beside them: nothing can choose a video file from a device, and nothing can measure a duration or play one back.

- [X] T003 Add `<uses-permission android:name="android.permission.INTERNET"/>` to `android/app/src/main/AndroidManifest.xml` for `video_player`, and verify `launchMode` is **not** `singleInstance` — the documentation states that mode always returns `RESULT_CANCELED` from the picker (research Finding 9).

---

## Phase 2: The gate — principle VII becomes measurable

**This feature ADDS, like 019 and 020.** There is no defect to reproduce, so the
gate asserts something about the system as it stands, inside code that already
exists, and fails on its own assertion.

- [X] T004 Write `test/arquitectura/la_rebanada_llega_entera_test.dart`: walk every `.dart` file under `lib/` and assert that each mechanism a feature built has **both ends** — something that calls it and something it reaches. **Write the prediction as a comment in the file before running it**: today it finds four with one end (the upload use case with no caller, `VideoEnStorage` never constructed, `pedirElAlcanceDeVideo` never called, and no read path at all). Include an anti-vacuum guard asserting it read more than 100 files — feature 020's equivalent lock needed exactly that guard on 2026-12-24, when the body it inspected changed shape and it found zero fields.

- [X] T005 Run T004 and record the result in `research.md`. **It must fail, and on its own assertion rather than on a missing import.** If it PASSES: stop, find out where the four loose ends actually are, and write that in `research.md` before touching any production code.

---

## Phase 3: User Story 1 — A family is asked whether their daughter may be recorded (P1)

**Goal**: a guardian can authorise video for her daughter, which no family has
been able to do since the scope was modelled in feature 004.

**Independent test**: request the video scope for a swimmer whose training-data
consent is live; confirm the guardian receives a request naming video, that
granting it leaves the earlier grant's date untouched, and that refusing it
leaves training data working exactly as before.

**Why it can ship alone**: it is the legal obligation, it unblocks nothing else
in this feature technically, and it is the only story that does not depend on the
two new dependencies at all.

- [X] T006 [US1] Add `pedirElAlcanceDeVideo` to the server operations interface and its implementation in `lib/datos/servidor/operaciones.dart`, calling the existing `emitirSolicitud` callable with `alcances: ['video']` **and that scope alone** (D3). Add the method to every test double the analyzer names, throwing rather than faking.

- [X] T007 [P] [US1] Build the control in `lib/ui/video/pedir_el_alcance_de_video.dart`, following `lib/ui/suscripcion/pedir_el_pago.dart` exactly. Keys from `contracts/ui.md`, literally: `correo-para-el-alcance-$nadadorId`, `pedir-alcance-de-video-$nadadorId`, `alcance-de-video-pedido-$nadadorId`, `alcance-de-video-no-se-pidio-$nadadorId`. Reuse the sealed result in `lib/ui/nadador/resultado_de_pedir_el_alcance.dart`, which already exists.

- [X] T008 [US1] Wire it into the swimmer's card in `lib/ui/nadadores/pantalla_perfiles.dart`, beside the payment control, threading the callback through `lib/ui/hub/planes_del_entrenador.dart`, `lib/ui/hub/contenidos.dart` and `lib/ui/hub/hub.dart`. Null when there is no server, and then the card offers nothing (H12).

- [X] T009 [P] [US1] Write `test/ui/video/pedirle_el_alcance_a_una_familia_test.dart`: the control exists and is off until there is an address; the address is **trimmed**; in flight it does not send twice; both outcomes are reported. Assert first that what is looked at exists (017), find controls by key or type and **never by text**.

- [X] T010 [US1] Write the reachability lock in the same file: walk `lib/` and demand both ends — the callable called from exactly one place, the control built by a screen, and the wire between them. **Six behavioural tests would pass with the control built and unplugged, which is exactly what happened in 019.**

- [X] T011 [P] [US1] Assert in `test/dominio/consentimiento/` that the request carries `video` and **no other scope** (D3), and that an existing grant keeps its original date. One request can carry several scopes; this one must not.

---

## Phase 4: User Story 2 — She records a session and sends it (P2)

**Goal**: a Premium subscriber can spend her three monthly videos and a Basic
subscriber her one — the quotas the product is sold on, deliverable for the first
time.

**Independent test**: with the scope granted and quota available, send a video
and confirm it is stored privately with the month-spent record written in the
same transaction; then confirm each gate refuses **before any upload begins**.

- [X] T012 [P] [US2] Write the `ElegirUnVideo` port in `lib/dominio/video/elegir_un_video.dart` per `contracts/puertos.md`. `VideoElegido` carries bytes, a content type and a platform-opaque reference, and **no duration** — the picker has none (Finding 2). Returning null means she cancelled, which is **not an error**.

- [X] T013 [P] [US2] Write the `MedirUnVideo` port in `lib/dominio/video/medir_un_video.dart`. `Future<Duration?> cuantoDura(VideoElegido)`, where **null means unmeasurable** and the caller must treat it as a refusal, never as zero (I14).

- [X] T014 [US2] Write the adapter `lib/datos/video/elegir_con_image_picker.dart` over `ImagePicker().pickVideo(source: ImageSource.gallery)`. **Do not pass `maxDuration`**: `image_picker_for_web` documents it as unsupported on the web, so a cap enforced through it would hold on the phone and silently not in the browser. Write that reason in the code.

- [X] T015 [US2] Write the adapter `lib/datos/video/medir_con_video_player.dart`. On the phone, `VideoPlayerController.file`; **on the web, `VideoPlayerController.networkUrl` with the blob URL**, because `.file` throws `UnimplementedError` there. Read the duration after `initialize()`, which loads metadata without playing. **Write in the code that the web path is inference from `video_player_web`'s source and not a documented guarantee** (research Findings 4 and 5), so whoever reads it in six months knows why the walkthrough exists.

- [X] T016 [US2] In that same adapter, reject the three values per `contracts/puertos.md`: a positive finite duration is returned; `null` (the source reported NaN) and `Duration(milliseconds: -9007199254740990)` (the source reported Infinity, the `jsCompatibleTimeUnset` sentinel) both return **null — unmeasurable**. **Any non-positive duration is unmeasurable.** Write why: a negative number **passes** `duracionEnSegundos > segundosQuePuedeDurarUnVideo`, so letting it through would mean a video of unknown length sailing past the gate that exists to stop long uploads. No documentation page mentions this (Finding 6).

- [X] T017 [P] [US2] Write `test/datos/video/medir_con_video_player_test.dart` feeding the sentinel and the null **deliberately** — a double returning a tidy duration can never produce them — and asserting both become unmeasurable. Verify the platform branching by **reading the source**, the project's precedent for platform-channel code.

- [X] T018 [US2] Build the sending screen in `lib/ui/video/mandar_un_video.dart`. Keys literally: `elegir-un-video`, `mandar-el-video`, and the five refusals `video-sin-consentimiento`, `video-sin-cuota-del-nivel`, `video-sin-cuota-este-mes`, `video-demasiado-largo`, `video-sin-duracion-legible`. **`video-sin-duracion-legible` is its own message, never a reuse of `video-demasiado-largo`**: telling her a video is long when its length could not be read is a false refusal. **Cancelling the picker shows nothing** — where there is nothing to say there is no marker.

- [X] T019 [US2] Wire the screen to `guardarElVideo` with `VideoEnStorage` constructed for the first time, passing the measured duration. The three gates keep their existing order and **all three refuse before a byte is sent**. Thread it from the hub.

- [X] T020 [P] [US2] Write `test/ui/video/mandar_un_video_test.dart`: the five refusals are **mutually exclusive and asserted together** — presence of one with absence of the other four. Every text assertion compares **character by character**, never `findsOneWidget` (027's control 10).

- [X] T021 [US2] Write **table 1** in `test/dominio/video/las_dos_puertas_test.dart`: consent granted/not × quota available/spent. **Both axes must vary.** The bottom-right cell is the one that matters: a swimmer with **neither** must hear about **consent**, because the gates run in order and saying the month is spent would imply authorisation exists.

- [X] T022 [US2] Write the I15 lock in `test/arquitectura/ninguna_ruta_se_salta_el_consentimiento_test.dart`: walk the source and assert that every path reaching the storage adapter passes through `guardarElVideo`. **This is what FR-002 actually protects** — not that the gate is checked, but that a second path cannot exist. A second route added in six months by someone who does not know why the gate is there must fail a test rather than ship.

- [X] T023 [P] [US2] Assert that an upload which does not complete leaves no video and spends no month (FR-008), and that the month is counted at **stored**, not at **seen** (I8).

- [X] T024 [US2] Call `retrieveLostData()` at startup on Android in `lib/main.dart`. The documentation states the activity can be destroyed while the picker is open, and **without this the video is lost with no error at all** (Finding 9).

---

## Phase 5: User Story 3 — He watches it and marks it seen (P3)

**Goal**: the loop closes, and invariant I4 becomes reachable for the first time
since it was written.

**Independent test**: list a swimmer's videos as her own coach and confirm they
appear; as a coach of another community and confirm they do not, by listing and
by direct reference; mark one seen and confirm the time is written once and a
second attempt changes nothing.

- [ ] T025 [P] [US3] Write the `LosVideosDe` port in `lib/dominio/video/los_videos_de.dart`: `Future<List<Video>> suyos(String nadadorId)` and `Future<void> marcarComoVisto(String videoId)`.

- [ ] T026 [US3] Write the adapter `lib/datos/video/videos_en_firestore.dart`. `suyos` **carries her identifier as a query filter** — feature 019's rule is that a query is proved by its filters, and a listing that fetches broadly and filters in Dart is refused in production while passing a test that seeds one swimmer. `marcarComoVisto` writes **only** `vistoEn`, because the deployed rule's `affectedKeys().hasOnly(['vistoEn'])` refuses anything wider.

- [ ] T027 [US3] Write in that adapter why the client writes `vistoEn` rather than a server function: the rule enforcing I4 is already deployed at `firebase/firestore.rules:973`, and admin credentials **do not pass through rules at all**, so a callable would discard the enforcement instead of adding to it (Finding 7).

- [ ] T028 [US3] Build the listing and player in `lib/ui/video/los_videos_de_ella.dart`. Keys literally: `videos-de-$nadadorId`, `ver-el-video-$videoId`, `marcar-como-visto-$videoId`, `video-ya-visto-$videoId`, `video-vencido-$videoId`, `sin-videos-todavia`. **The player must not start on its own** — browsers prohibit autoplay with sound and throw in JS if attempted (Finding 10).

- [ ] T029 [US3] Make the marking button **removed, not disabled**, once the video is seen. A disabled decoy is forbidden (H12, feature 007), and here it would be worse: it would invite a press the rule will always refuse. `marcar-como-visto-$videoId` and `video-ya-visto-$videoId` are **mutually exclusive and asserted together**.

- [ ] T030 [P] [US3] Write `test/ui/video/los_videos_de_ella_test.dart`: the listing, the empty state, the expired video's message, and the two mutually exclusive markers. Assert existence first (017); find by key or type, **never by text**.

- [ ] T031 [US3] Write **table 2** in `test/datos/video/quien_ve_que_test.dart`: who is asking × whose video. **Both axes must vary.** The crossed cells are what prove the filter and the predicate do separate jobs; a test that varies only the viewer, or only the video, measures nothing.

- [ ] T032 [US3] Write the missing rules test in `firebase/test/reglas_video_firestore.test.js`: **a document carrying `vistoEn: null`**, updated by her coach, must be refused. Measured by grep, **no test sends this shape today**, which is feature 019's control 11 still open on the very predicate its own comment describes. **This is the only reason the Firestore rule count is expected to rise.**

- [ ] T033 [P] [US3] Write the reachability lock for this story: `marcarComoVisto` is called from a screen, the listing port has an adapter, and both are reached from the hub.

---

## Phase 6: Measurement — its own phase, not polish

Each control removes the behaviour, runs the named assertion, and records in
`research.md` what fell. **A control that does not fire is reported NOT MEASURED,
with its reason.** Restore with `cp`, never `git checkout --`, which takes
everything uncommitted with it. Scratchpad script names must be unique: a reused
name once ran an old script and added 85 lines to a test file.

- [ ] T034 Control 1 — remove the consent check in `guardarElVideo`; the upload use-case tests must fall on the consent refusal.

- [ ] T035 Control 2 — **add a second upload path that skips the gate** (do not remove the gate) and run T022's source-walking lock. **Predicted not to fire unless the lock reads the source**: the unit tests only know the path they call, and nothing today would notice a second route appearing.

- [ ] T036 [P] Control 3 — remove the quota check; both quota refusals must fall.

- [ ] T037 [P] Control 4 — remove the duration check; the too-long refusal must fall.

- [ ] T038 Control 5 — move a gate to after the upload; the "no bytes sent" assertion must fall.

- [ ] T039 Control 6 — collapse `!('vistoEn' in resource.data)` to `resource.data.vistoEn == null` in `firebase/firestore.rules` and run `npm test` in `firebase/`. **Predicted NOT to fire against today's suite**: Finding 8 measured all 14 staying green. T032's test is what must fall. If it does not, the shape was not constructed and sent.

- [ ] T040 [P] Control 7 — remove the `affectedKeys().hasOnly` clause; a wider update must stop being refused.

- [ ] T041 [P] Control 8 — remove her id from the listing query; table 2's off-community cells must fall.

- [ ] T042 Control 9 — remove the sentinel rejection in the measuring adapter. **Predicted not to fire from a tidy fake**: `Duration(milliseconds: -9007199254740990)` has to be fed in deliberately, which is what T017 exists for.

- [ ] T043 [P] Control 10 — stop removing the button once seen; the mutual-exclusion assertion must fall.

- [ ] T044 [P] Control 11 — remove the retention check from the listing; the expired video's message must fall.

- [ ] T045 Control 12 — remove a word from each refusal text. **Predicted to pass if any assertion uses `findsOneWidget`** — Flutter truncates silently, which is why 027's control 10 did not fire. Any control that passes here means T020 compares the wrong way.

- [ ] T046 Write up all twelve in `research.md`: what fell, what did not, and for each that did not, **its reason**. The four predicted above are judged against their predictions, not against hope.

---

## Phase 7: Polish and accounting

- [ ] T047 [P] Add every new screen to the bank in `test/ui/tema/ayuda_pantallas.dart` and re-measure the table in `test/ui/tema/el_estado_de_las_pantallas_test.dart`. The bank found a 68-pixel overflow in 020 that no other test saw.

- [ ] T048 [P] Assert that no cap, quota or figure is a literal in any widget, and that no name, mark, video or swimmer identifier reaches a log (FR-017).

- [ ] T049 Run all four suites and account for every movement against T001's baseline. **Expected: Firestore rules up for T032 and nothing else; Storage 17 unmoved; functions 191 unmoved, because this feature adds no function.** Any other movement is a stop-and-find-out, not a number to record.

- [ ] T050 Confirm `flutter analyze` ends with no new errors or warnings. A suppressed lint needs a comment explaining why (principle VII).

- [ ] T051 Write the guard that admits what no test here reaches, **in its own failure message** rather than hinting at it: that a file can actually be picked on a device, that a real video's duration reads back finite, and that a blob URL survives the round trip in a browser. A guard that admits its blind spot is worth more than one implying coverage it lacks — the shape 019's T055 took.

- [ ] T052 Write the walkthrough script in `docs/recorridos/` **in Spanish**, for the Pixel 7, covering the four things research could not verify without a device: a video can be picked from the gallery; its duration reads back **finite and positive**, not the sentinel; it plays; and in the browser a blob URL yields a duration. Include the two documented behaviours that **will look like bugs and are not**: a browser prohibits autoplay with sound and throws in JS, and seeking restarts the video on sources without HTTP range support. Note that the shared 019–022 walkthrough still stands separately.

---

## Dependencies

```
Phase 1 (T001–T003)  →  Phase 2 gate (T004–T005)  →  stories
         ↓
US1 (T006–T011)   needs neither dependency; can ship alone
US2 (T012–T024)   needs T002; T018 needs T012–T017
US3 (T025–T033)   needs T002 for playback only; T032 is independent of everything
         ↓
Phase 6 measurement (T034–T046)  needs the story it measures
         ↓
Phase 7 (T047–T052)
```

**US1 is independent of both dependencies.** US2 and US3 share the read path only
through the hub wiring, so T026 and T019 touch different files.

## Parallel opportunities

- T007, T009, T011 within US1 (different files)
- T012, T013 (two ports), then T017, T020, T023 within US2
- T025, T030, T033 within US3
- T036, T037, T040, T041, T043, T044 in measurement (independent removals)
- T047, T048 in polish

## MVP

**User Story 1 alone.** A family can authorise video for their daughter — the
legal obligation, and something no family has been able to do since feature 004
modelled the scope. It needs neither new dependency and ships without US2 or US3.
