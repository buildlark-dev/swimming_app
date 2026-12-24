---
description: "Task list for 021 — The Virtual Meeting"
---

# Tasks: The Virtual Meeting (021)

**Input**: `specs/021-el-encuentro-virtual/` — spec.md, plan.md, research.md, data-model.md, contracts/puertos.md, contracts/ui.md, quickstart.md
**Branch**: `021-encuentro` (the scripts report `021-el-encuentro-virtual`, derived from `.specify/feature.json`, not from git)
**Baseline**: `main` at `1a94daa` — analyze clean, 3989 Dart passing + 1 skipped, rules 345 (Firestore 328, Storage 17), functions 191
**Tests**: requested, and they are most of this feature. The controls are the deliverable, not the decoration.

## Format: `[ID] [P?] [Story] Description`

---

## What no task may do

Read this before T001. Each line is a decision already made, with its reason; a task that reaches for one of these has gone wrong.

1. **No dependency is added.** D1 made the integration unnecessary, so principle VII's box is explicitly empty in plan.md. If a task believes it needs one, it names the concrete problem or it is not added.
2. **No API key reaches the client**, ever.
3. **No card data** in the repository or in Firestore.
4. **No server function is created for the booking.** It would arrive with admin credentials that do **not** pass through rules, so it would remove the protection rather than add to it. **The 191 do not move.**
5. **No `runTransaction` from the client.** Measured: zero occurrences in `lib/`. It does not start here. The rule enforces the invariant whether or not the client reads first.
6. **The cap transaction in `suscripcion.ts` is not touched, and the cap is not rebuilt.** It already works: it reads `cupos/{nivel}.ocupadas` inside a transaction (lines 180–197), refuses with `cupoLleno`, and skips the check on renewal per FR-015 of 020. **This feature only discloses it.**
7. **The video quota count is not rebuilt and gets no second home.** `contarMesesGastados` stays its only house.
8. **The `mesesGastados` collection is not shared.** The meeting count reuses its *shape*, in its own collection.
9. **The bucket is never read to count anything** (I9).
10. **Video retention, the `Video` entity, the destruction path and the deployed rules are not touched.**
11. **The guardian's channel is not stored.** 004 decided it travels with each request.
12. **No pre-ticked box**, and nothing is ever reported as sent that was not sent.
13. **No rule may let a client grant itself a tier, book for another swimmer, or read another's booking.**
14. **The coach is never made an arbiter of absences.** Principle IV does not ask for it, and D2 was chosen precisely so he never has to judge whose fault an absence was.
15. **No figures in pesos in the constitution.**
16. **No names, marks, videos, meeting contents or identifiers in logs or analytics.**
17. **What membership means, and how it is granted, do not change.**
18. **D1 of 019 and D1–D3 of 019b are not reopened.**
19. **The in-person session (022) is not modelled.**
20. **The roadmap's principle VIII attribution is not corrected here** — it is measured and written in the spec, and goes in a commit of its own.
21. **The missing enrolment gate stays out of scope**, and so does the consent link that does not read the fragment token.

### Three test traps that have already cost this project features

- **A test that fails because a file is missing measures nothing.** It is a compile error dressed as a test; the 027 paid for that. Every gate and lock asserts something about code that **already exists**.
- **An assertion conditioned on the very thing it watches passes vacuously.** If the lock is `if (found) expect(...)`, it is not a lock.
- **A test that moves one axis of a two-axis table measures nothing.** It hollowed out 025's T038, 026's gate on its first pass, and 027's control 10.

### Helpers that already exist — reuse them instead of building doubles

| Need | Already in the repo |
|---|---|
| The count's shape | `lib/datos/suscripcion/meses_gastados.dart` |
| "Is this swimmer mine?" in a rule | `esDeMiComunidad(nadadorId)`, `firebase/firestore.rules:83` — six collections use it; do **not** invent a seventh way to ask |
| Server timestamps | `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` |
| An allowlist guard **with a dead-entry check** | `test/ui/analisis/el_video_solo_donde_el_contrato_dice_test.dart` — the mould for the no-recording lock |
| A reachability lock | `test/ui/video/pedirle_el_alcance_a_una_familia_test.dart` |
| **Seeding eight concurrent attempts** | `firebase/functions/test/suscripcion*.js` — the mould for the race test |
| UI helpers | `test/ui/analisis/ayuda_analisis.dart`, `test/ui/nadador/ayuda_demostracion_ui.dart` (`sincronizadorQuieto()`) |
| The screen bank | `test/ui/tema/ayuda_pantallas.dart` |

**What has bitten before**: `mesociclo` requires `id` **and** `sesiones`; `Plan` requires `categoria` and `estiloObjetivo`; **`Categoria` has no `infantil`** — look at its values before writing a fixture; `expect` outside a test throws `OutsideTestException`, so read files **inside** each test; and the bank's 800×600 window does not build what falls below the fold — in 019b that left the sending control **NOT MEASURED with its reason**, so check where these two screens land before claiming the bank covers them.

---

## Phase 1: Setup

- [ ] T001 Run and record the baseline in `specs/021-el-encuentro-virtual/research.md`: `flutter analyze`, `flutter test`, `cd firebase && npm test`, `cd firebase/functions && npm test`. Expected: clean, 3989 + 1 skipped, 345 (328 + 17), 191. **Confirm by running, not from memory.** `npm test` starts its own emulators — if a set is already running it fails with «port taken»; stop ones you started with `Get-CimInstance Win32_Process` + `Stop-Process -Id`.

---

## Phase 2: Foundational — the gate

**⚠️ This phase must fail before any user story begins.**

This is an **adding** feature, like 019, 020 and 019b. There is no defect to reproduce, so the gate asserts something about the system **as it stands**, inside code that already exists.

- [ ] T002 Write the gate in `test/arquitectura/el_encuentro_llega_entero_test.dart`: every mechanism this feature completes has **both of its ends**. **Write the prediction as a comment in the file BEFORE running it**: it fails naming `encuentrosAlMes` as declared in `lib/dominio/suscripcion/niveles.dart:66` and displayed at `lib/ui/suscripcion/pantalla_niveles.dart:219` with nothing delivering it. Each entry pairs a **class declaration** with **its construction** (`declara: 'class X'` / `usa: 'X('`), the shape `VideoEnStorage` already had — **a gate that matches a type name cannot tell a wiring from a signature**, which 019b's gate proved twice by not firing. Include the >100-file anti-emptiness guard: 020's equivalent lock failed exactly that way when the body it inspected changed shape, found zero fields, and said so instead of passing quietly.
- [ ] T003 Run T002 and record in `research.md` that it fails, naming which end is loose. **If it PASSES: stop.** Find out where those ends actually are and write it in `research.md` before touching production.

**Checkpoint**: the gate fails on its own claim, inside merged code.

---

## Phase 3: User Story 1 — A Premium family books the month's meeting (P1) 🎯 MVP

**Goal**: a swimmer whose tier includes a meeting can take a free slot, see it, open its link, and release it.

**Independent Test**: with slots seeded, a Premium swimmer books one and a Basic swimmer is told about the **tier**; booking twice in one month is refused the second time.

### Domain

- [ ] T004 [P] [US1] Create `PlazaDeEncuentro` in `lib/dominio/encuentro/encuentro.dart`: `id` **non-empty** ("a slot without one has no path to live at"), `empiezaEn` (the half hour's start — **this is what decides the month the meeting spends**, FR-011/I20), `enlace` **required** ("a slot without one is never offered", FR-019), `reservadaPor` **absent while free, a swimmer's identifier once held — absent, not null**, `reservadaEn` and `soltadaEn` server stamps. **Duration is NOT a field**: half an hour is a product-wide constant in the single source of truth, because 020's capacity arithmetic rests on it and two slots disagreeing would quietly invalidate the cap.
- [ ] T005 [P] [US1] Add the release window to the single source of truth in `lib/dominio/suscripcion/niveles.dart`: **12 hours**, with the comment recording that the coach chose 12 over the recommended 24 and accepted the cost in writing — a slot freed late at night is unlikely to be retaken, so the half hour is lost to him though not charged to her. **Nothing else may hardcode it.**
- [ ] T006 [P] [US1] Declare the ports from `contracts/puertos.md` in `lib/dominio/encuentro/plazas_de_encuentro.dart` (`PlazasDeEncuentro`) and `lib/dominio/encuentro/encuentros_gastados.dart` (`EncuentrosGastados`). `reservar` **returns whether it was held** — false means somebody else got there first, which is not an error and **is not retried silently**: a silent retry turns "somebody else took it" into "you have a slot" for whoever wins a second round, which is not what she asked.
- [ ] T007 [US1] Implement the use case in `lib/dominio/encuentro/reservar_un_encuentro.dart` with **three gates in order**, first refusal winning, the discipline `guardarElVideo` already uses: (1) the tier includes a meeting (`encuentrosAlMes > 0`), (2) the month's entitlement is unspent (counted, not assumed), (3) the slot is still free — **and this third one the RULE decides, not the client**.

### Data

- [ ] T008 [P] [US1] Implement `EncuentrosEnFirestore` in `lib/datos/encuentro/encuentros_en_firestore.dart`. Booking writes `reservadaPor` + `reservadaEn: FieldValue.serverTimestamp()` as an update that **only succeeds while the key is absent** — the rule enforces it. Write in the adapter **why there is no function here**: one would arrive with admin credentials that do not pass through rules, so it would remove the protection rather than add to it (the 019b precedent, verbatim in spirit).
- [ ] T009 [P] [US1] Implement the count in `lib/datos/encuentro/encuentros_gastados.dart`, reusing the **shape** of `contarMesesGastados` (identifier + server-stamped window) in **its own collection**. The server stamp is the only time the count reads.

### Rules

- [ ] T010 [US1] Add the slot rules to `firebase/firestore.rules`, denying by default, using the existing `esDeMiComunidad(nadadorId)`. **The hold is `!('reservadaPor' in resource.data)` and NEVER `== null`** — a document carrying the key with a null value *has* the key, so asking for null would let a second booking through; this is the distinction 019b measured and closed on 2026-12-24 after it sat unexercised for nine features.
- [ ] T011 [US1] Write the rules suite in `firebase/test/reglas_reglas_encuentro_firestore.test.js` covering: a swimmer cannot book for another, cannot read another's booking, cannot grant herself a slot, cannot forge `reservadaEn`. **Include a test that sends a slot document with `reservadaPor: null`** — see T026 for why it must exist from day one.

### UI

- [ ] T012 [US1] Build her screen in `lib/ui/encuentro/reservar_un_encuentro.dart` with the keys from `contracts/ui.md` **literally**: `plazas-de-encuentro`, `reservar-la-plaza-$plazaId`, `mi-encuentro-$plazaId`, `abrir-el-encuentro-$plazaId`, `soltar-la-plaza-$plazaId`, `sin-plazas-este-mes`, `sin-encuentros-todavia`. **The booking button is REMOVED, not disabled**, once she has this month's meeting — a disabled decoy has been banned since 007 (H12).
- [ ] T013 [US1] Add `aviso-de-no-grabacion` and `aviso-de-ausencia` **where she books and before she books**, in `lib/ui/encuentro/reservar_un_encuentro.dart`. A rule a family meets only once it has cost them something is the pattern principle VI bans. **Neither carries a number in the widget**: the twelve comes from the single source of truth.
- [ ] T014 [US1] Wire the screen into the hub in `lib/ui/hub/hub.dart` and `lib/ui/hub/contenidos.dart`, and supply the ports from `lib/datos/recursos/recursos_iniciales.dart` and `lib/main.dart`.

### Tests

- [ ] T015 [P] [US1] **Table 1** in `test/dominio/encuentro/las_tres_puertas_test.dart`: tier includes a meeting / not × month spent / not. **The bottom-right cell is the one that measures something** — a swimmer with neither hears about the **TIER**, because the gates run in order and telling a Basic swimmer her month is spent would imply she had one to spend. **Both axes move in every cell.**
- [ ] T016 [P] [US1] The five refusals in `test/ui/encuentro/las_cinco_negativas_test.dart`: `encuentro-no-incluido`, `encuentro-ya-gastado`, `sin-plaza-libre`, `encuentro-suscripcion-vencida`, `encuentro-no-se-pudo-reservar`. **Mutually exclusive and asserted TOGETHER** — one present, the other four absent. `sin-plaza-libre` and `encuentro-ya-gastado` are the pair most easily confused, and confusing them lies in both directions: one says she has nothing left, the other that he has nothing left. Assert first that what you are about to look at exists (017); find by key or type, **never by text**; compare text **character by character**.
- [ ] T017 [P] [US1] The release window in `test/dominio/encuentro/soltar_la_plaza_test.dart`: releasing ≥12 h before keeps the entitlement, later spends it, and the number is **read from the single source of truth**, not repeated.
- [ ] T018 [US1] A reachability lock in `test/ui/encuentro/reservar_se_puede_alcanzar_test.dart` that walks `lib/` and asserts the booking screen is **constructed** from the hub, not merely imported.

**Checkpoint**: a Premium family can book, see, open and release the month's meeting.

---

## Phase 4: User Story 2 — The coach holds the hour, and only the hours he has (P1)

**Goal**: he offers half-hour slots with his own pasted link, sees what he pasted, and withdraws a slot.

**Independent Test**: he offers a slot with a link and it appears to her; a slot with no link is refused.

- [ ] T019 [P] [US2] Add `ofrecer` and `retirar` to the adapter in `lib/datos/encuentro/encuentros_en_firestore.dart`. If a withdrawn slot was held, she is told (FR-009).
- [ ] T020 [US2] Build his screen in `lib/ui/encuentro/plazas_del_entrenador.dart` with `ofrecer-una-plaza`, `enlace-de-la-plaza`, `plaza-sin-enlace`, `ver-el-enlace-$plazaId`, `retirar-la-plaza-$plazaId`, `plaza-reservada-por-$plazaId`.
- [ ] T021 [US2] Validate that the link is present and link-shaped in `lib/dominio/encuentro/encuentro.dart`, and **write in the code that the app cannot know the room exists** — D1 accepted that cost, and FR-020 is what it owes him in exchange.
- [ ] T022 [US2] Wire his screen into `lib/ui/nadadores/pantalla_perfiles.dart` or the coach's hub entry, and supply its port.
- [ ] T023 [P] [US2] Test `plaza-sin-enlace` in `test/ui/encuentro/una_plaza_sin_enlace_test.dart`: a slot with no link is never offered.
- [ ] T024 [P] [US2] Test FR-020 in `test/ui/encuentro/ver_el_enlace_pegado_test.dart`: he can see the link he pasted **before anyone books it**. The validation that cannot be done is compensated by the look that can.
- [ ] T025 [P] [US2] **Table 2** in `test/datos/encuentro/quien_pregunta_por_la_reserva_de_quien_test.dart`: who asks × whose booking. **The crossed cells prove the query's filter and the rule's predicate do different jobs** — the filter decides what is asked for, the rule decides whether it may be had; **a rule does not filter, it refuses**. Both axes move.

**Checkpoint**: both halves of the slot exist — he offers, she books.

---

## Phase 5: User Story 3 — The meeting happens, and the product knows it did (P2)

**Goal**: the month's entitlement is spent exactly once, by the right month, and the product records nothing of the meeting itself.

**Independent Test**: a booked slot spends the month of the **slot's** time; a second booking in that month is refused; no recording exists anywhere.

- [ ] T026 [US3] Add the `reservadaPor: null` case to `firebase/test/reglas_reglas_encuentro_firestore.test.js` — **a slot document that carries the key set to null must be refused**. 019b measured with grep that no test had ever sent `vistoEn: null`, and collapsing `in` to `== null` left fourteen green. Build and send it **now**, not nine features later.
- [ ] T027 [US3] Implement spending the month in `lib/dominio/encuentro/reservar_un_encuentro.dart` + `lib/datos/encuentro/encuentros_gastados.dart`: one `EncuentroGastado` per slot per swimmer, carrying `plazaId`, **which is what makes the same meeting unable to spend two months** (I18).
- [ ] T028 [US3] Implement **I20** — the month is the **slot's**, not the booking's. Booking in November for the 2nd of December spends **December**. Write the reason in the code: I8 takes the video period from the upload because uploading is hers while watching is his, and **that reason does not transfer** when both ends are hers.
- [ ] T029 [US3] Write the no-recording lock in `test/arquitectura/ninguna_grabacion_del_encuentro_test.dart`, in the shape of `el_video_solo_donde_el_contrato_dice_test.dart` **including its dead-entry check**: an empty allowlist, walking `lib/` and `firebase/`, failing if any file introduces a recording, a stored stream, or a control that produces one (I19, FR-024). **The lock's own failure message states where its reach ends**: D1 put the room in the coach's own tool, which has a record button the app cannot see — the product guarantees what *it* does, not what he does, the same honesty 019's guard used for the two things outside its repository.
- [ ] T030 [P] [US3] Test FR-025 in `test/ui/encuentro/lo_que_el_producto_puede_afirmar_test.dart`: the notice says the product keeps no recording, and does **not** claim anything about what happens inside his Meet or Zoom.
- [ ] T031 [P] [US3] Test **I18** in `test/dominio/encuentro/el_mes_se_gasta_una_vez_test.dart`, and **I20** in `test/dominio/encuentro/a_que_mes_pertenece_test.dart`.
- [ ] T032 [P] [US3] Assert the inherited invariants are untouched in `test/arquitectura/lo_que_la_021_no_toca_test.dart`: **I4** (`vistoEn` absent → a time, once), **I8** (the video period comes from the upload), **I9** (the count never reads the bucket), and **FR-015 of 020** (reaching a cap never affects anyone already subscribed, including at renewal — the `!renueva` branch in `suscripcion.ts`).

**Checkpoint**: the entitlement is spent once, by the right month, and nothing is recorded.

---

## Phase 6: The cap, disclosed (D4)

**This is disclosure, not enforcement.** The cap is already real: `suscripcion.ts:180–197` reads `cupos/{nivel}.ocupadas` inside a transaction and refuses with `cupoLleno`. **That transaction is not touched.** What is missing is that nobody reads `cupos/` from the client — zero references in `lib/` — so no screen says how many places remain, and a family learns Premium is full only at the payment page.

- [ ] T033 [P] Declare `LasPlazasQueQuedan` in `lib/dominio/suscripcion/las_plazas_que_quedan.dart` and implement it in `lib/datos/suscripcion/las_plazas_en_firestore.dart`, reading the count the server already keeps. Null for an uncapped tier, **and null is also what a failed read returns** — a null still closes no sale, because `_lleno` returns false on null and its written reason stands: «cerrar la venta por un dato que no se tiene sería tan inventado como abrirla».
- [ ] T034 Supply it into `plazasOcupadas`, which has threaded through four interface layers since 020 with nobody ever supplying it — `lib/ui/suscripcion/pantalla_ajustes.dart:84`, `pagina_de_pago.dart:37`, `pantalla_niveles.dart:63` and the card — from `lib/datos/recursos/recursos_iniciales.dart` and `lib/main.dart`.
- [ ] T035 [P] Show `plazas-que-quedan-$nivel` **before any payment detail is asked for** (FR-013), in `lib/ui/suscripcion/pantalla_niveles.dart`. **No false countdown, no invented scarcity**: it shows the real count or it shows nothing.
- [ ] T036 [P] Test the disclosure in `test/ui/suscripcion/las_plazas_que_quedan_test.dart`, including that a **null** count shows no claim at all and still closes no sale.

---

## Phase 7: Measurement — its own phase, not polish

Each control **removes the behaviour**, runs the named assertion, and records in `research.md` what fell. **A control that does not fire is reported NOT MEASURED with its reason**, never marked done quietly. Use `cp` to a scratchpad `.bak` and restore with `cp` — `git checkout -- <file>` after a measurement takes everything uncommitted with it.

The accumulated lessons, so the predictions are not a surprise: 019 found three of twelve controls did not fire and **all three were blind tests, not wrong code**; 020 found six behavioural tests pass with a control built and unplugged; 019b found the gate itself can be blind.

- [ ] T037 Control 1 — unplug the booking screen from the hub. **Must fall**: T018's reachability lock.
- [ ] T038 Control 2 — remove the tier check from the use case. **Must fall**: T015's bottom-right cell.
- [ ] T039 Control 3 — remove the month-spent check. **Must fall**: booking twice in one month succeeds.
- [ ] T040 Control 4 — change `!('reservadaPor' in resource.data)` to `== null`. **Must fall**: T026's `null`-keyed slot test, **and no other**. ⚠️ **PREDICTED NOT TO FIRE** against a suite that does not send that document — which is exactly why T026 builds and sends it. If T026 is the only test that falls, that is the control working.
- [ ] T041 Control 5 — the race. ⚠️ **PREDICTED NOT TO FIRE from sequential attempts**: two `await`s in one process **serialise**. 020's control 5 stayed green until **eight concurrent payments** were seeded against a nearly-full cap, and its own comment records that *the test was fixed, not the control*. **Build the overlap** in `firebase/test/`, then measure. Record whether it fired only after real concurrency was seeded.
- [ ] T042 Control 6 — remove the 12-hour window. **Must fall**: T017, releasing at 1 h keeps the entitlement.
- [ ] T043 Control 7 — drop the link requirement on a slot. **Must fall**: T023.
- [ ] T044 Control 8 — remove `ver-el-enlace` from his screen. **Must fall**: T024.
- [ ] T045 Control 9 — remove the query's `nadadorId` filter. **Must fall**: T025's crossed cell.
- [ ] T046 Control 10 — make the month come from the booking instead of the slot. **Must fall**: T031's I20 test.
- [ ] T047 Control 11 — **ADD a recording** (a stored stream, or a control that produces one). ⚠️ **CANNOT fire against a codebase that has none** — it would pass vacuously, so it is measured by **adding**, the way 019b measured its second-upload-route lock by adding a route rather than removing a gate. **Must fall**: T029's lock.
- [ ] T048 Control 12 — shorten a refusal text by one character. ⚠️ **Can pass over a silent Flutter truncation**, like 027's control 10. **Must fall**: T016's character-by-character comparison. If it does not, the assertion is using `findsOneWidget` where it should compare.
- [ ] T049 **Measure the gate itself** by unplugging **each** end in turn, not one. 019b's gate did not fire twice: a type annotation counted as use, then the adapter's file counted as a use of itself. Confirm each entry pairs a class declaration with **its construction**.
- [ ] T050 Run the screen bank over both new screens (`test/ui/tema/`), light and dark, 200% font. **Check where each control lands first**: the bank's window is 800×600 and does not build below the fold — in 019b that left the sending control NOT MEASURED with its reason. Report any control the bank cannot reach, with its reason.

---

## Phase 8: The tally and the walkthrough note

- [ ] T051 Run everything and record the final tally in `research.md` beside the baseline: analyze clean, Dart tests up, **Firestore rules UP — and say by how many reasons and which**, Storage **17 unchanged**, functions **191 unchanged**. A movement in Storage or functions is a **stop and find out**, not a number to record.
- [ ] T052 Add to `docs/recorridos/` (in Spanish) the one thing the **shared** walkthrough for 019–022 must carry because of D1: that a pasted link actually opens a room both parties can reach. **No test in this repository reaches it**, and it is the one failure the chosen option accepts by design. This feature gets **no walkthrough of its own** — the spec settled that, and the coach confirmed it today.

---

## Dependencies & Execution Order

- **T001** first. **T002–T003** (the gate) block everything: the gate must be red before production is touched.
- **US1 (Phase 3)** is the MVP and comes first; **US2 (Phase 4)** needs T004–T008 for the slot and adapter, so it follows US1's domain and data tasks but its UI is independent.
- **US3 (Phase 5)** needs US1's booking path.
- **Phase 6** is independent of US1–US3 and can run any time after T001.
- **Phase 7** needs everything it measures.
- **T051** last.

### Parallel opportunities

- T004, T005, T006 together (different files).
- T008 and T009 together.
- T015, T016, T017 together.
- T023, T024, T025 together.
- T030, T031, T032 together.
- T033, T035, T036 largely parallel with Phases 3–5.
- Measurement is **sequential**: each control restores the source before the next.

---

## Implementation Strategy

**MVP** = Phase 1 + Phase 2 + Phase 3 (US1). At that point a Premium family can book the month's meeting, which is the half of Premium that has been charged for and never delivered.

Then US2 (he offers the hours), then US3 (the month is spent correctly and nothing is recorded), then the disclosure, then measurement.

---

## Notes

- Mark each task `[X]` as it completes.
- Commits by logical group, in English, ending with `Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>`.
- Visible vocabulary in Spanish; everything published on GitHub in English, this file included; `docs/recorridos/` in Spanish.
- **Scratchpad script names must be unique**, prefix `t021-`.
- `git add -A` has slipped files into commits twice — **add concrete paths**.
- No python here: use `node` with a `<<'MARCA'` heredoc, pass paths **as arguments**, and `.split('\r\n').join('\n')` first because the repo stores LF and git checks out CRLF. Backticks inside a JS template end it.
- Before an anchor substitution, check it appears **exactly once** and check its **indentation** — a six-space anchor does not match a four-space line.
- `cloud_firestore` and `firebase_storage` need platform channels and do **not** run under `flutter test`: the project's precedent is to **read the source** rather than execute.
- **Do NOT open the PR** — the coach says when.
