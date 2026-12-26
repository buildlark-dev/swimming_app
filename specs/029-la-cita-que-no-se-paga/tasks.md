# Tasks: The appointment that cannot be paid for

**Feature**: 029 · **Branch**: `029-la-cita` · **Date**: 2026-12-26

**Input**: [spec.md](spec.md) · [plan.md](plan.md) · [research.md](research.md) ·
[data-model.md](data-model.md) · [contracts/puertos.md](contracts/puertos.md) ·
[contracts/ui.md](contracts/ui.md) · [quickstart.md](quickstart.md) ·
[checklists/requirements.md](checklists/requirements.md) — **15 of 16**, the
unchecked item being one a specification cannot tick; **the final accounting
(T067) ticks it**.

**Tests are requested.** This project's constitution makes them non-negotiable
(principle III), and every control is **measured**, never reasoned about.

---

## What no task may do

**This list goes first because every item on it has cost this project time.**

1. Add a dependency, or touch `pubspec.yaml`. **No task in this feature does.**
2. Put an API key in the client.
3. Store card data, bank account data, **or any payout destination**, in the
   repository or in Firestore.
4. **Design or build collection of payment details of any kind** (D5). The
   transaction already names its own method, which is the only destination this
   feature recognises.
5. Take or make **cash** payments (FR-003a).
6. Accept an **amount from the caller**, in any form (FR-003). The quote is the
   hour's own.
7. **Add a second scheduled job.** There is exactly one, and the lock at
   `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` asserts `hasLength(1)`
   over every `onSchedule(` in the server with comment lines stripped. **It must
   stay green without being edited** (T066).
8. Touch the instance ceiling in `firebase/functions/src/index.ts`. A 020 deploy
   failed with "Quota exceeded for total allowable CPU per project per region"
   and took **eight** functions down, **the payment webhook among them**, and the
   symptom looked nothing like its cause.
9. **Alter the idempotency guard** `vistos.includes(estado)`. It is what gives
   "one duplicate report, one appointment".
10. Touch `iniciarElPago`. It is already correct.
11. Touch `emitirSolicitudDePago` **or its suites**.
12. **Edit the existing subscription path's suites.** FR-020 requires they pass
    untouched, **verified mechanically** (T065).
13. Touch anything from 028 — the invitation, the code, the redemption, the
    sweep, her caller gate, the repaired `nadadores` create.
14. Touch the quota transaction of `otorgarLaSuscripcion`, or rebuild the quota.
15. Rebuild the video quota count.
16. Touch video retention, the `Video` entity, or the destruction path.
17. Touch 021's no-recording lock.
18. Change the shape of `HoraAbierta`, `PlazaDeEncuentro` or `CitaPresencial`.
    **The plan already settled that no field is added to any of the three.**
19. **Write an appointment that has not been confirmed** (FR-012).
20. **Create a phantom appointment to hang a refund on.** In the race no
    appointment ever existed, and a document claiming a session was bought for a
    session that never happened is a lie in the database.
21. Let a rule permit a client to grant themselves a tier, join a community on
    their own, **book in another's name, or read another's appointment**.
22. Put figures in pesos in the constitution or in any artifact.
23. Put names, addresses, places or identifiers in logs or analytics.
24. Preselect a checkbox.
25. **Pretend something was paid that was not charged.**
26. Reopen 019's D1, 019b's D1–D3, 021's D1–D4, **022's D0–D3**, or 028's D1–D4.

### The one exception, stated so the diff is not misread

**T012 inverts an existing assertion, on purpose.**
`firebase/test/reglas_presencial_firestore.test.js:386` ("una cita nace sin
trasladar") has Ana create her own appointment **as a plain client** with
`centavosPagados: COTIZADO` and **asserts it succeeds**. That assertion is
green over a door that gives the product away (research F2).

**It flips because the product was wrong, not because the test was
inconvenient.** FR-020's prohibition covers the **subscription** suites; this is
the appointment suite, and it is the **only** place an existing assertion
changes. Any other edit to an existing test file in this feature is a mistake.

### Three test traps that have bitten, each with its consequence

- **A test that fails because a file is missing measures nothing.** It is a
  compile error dressed as a test; 027 paid for it. The gate carries an
  **anti-emptiness guard of more than 100 files** (T004).
- **A test that moves only one axis of a two-axis table measures nothing.** It
  left 025's T038, 026's gate and 027's control 10 hollow. **Both axes vary in
  every cell** of Table 1 (T021) and Table 2 (T030).
- **An assertion conditioned on the very thing it watches passes on empty.** And
  **an assertion watching one spelling is blind** — 028's grant count sought a
  literal and a differently-written duplicate walked past it.

### Helpers that already exist — reuse them, do not build new doubles

| Helper | Where |
|---|---|
| `cuentaDe()`, `fichaDe()`, `laQueSeDioDeAltaSola()`, `laQueElInscribio()` | `test/ayuda/dos_identidades.dart` (028) |
| `esDeMiComunidad(nadadorId)` — **seven collections already use it; do not invent an eighth way to ask** | `firebase/firestore.rules:83` |
| `miComunidad()`, `soyEseNadador()`, `autenticado()` — **`estaDentro()` DOES NOT EXIST** | `firebase/firestore.rules` |
| `soloElEntrenador` as the mould for a caller gate | `firebase/functions/src/comunidad.ts:251` |
| `FieldValue.serverTimestamp()` with its lock | `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` |
| `sincronizadorQuieto()` | `test/ui/nadador/ayuda_demostracion_ui.dart` |
| The screen bench (**count stands at 35**) | `test/ui/tema/ayuda_pantallas.dart` |
| Explicit-list guard **with its dead-entry guard**, the mould for a source walk | `test/ui/analisis/el_video_solo_donde_el_contrato_dice_test.dart` |
| The idempotency guard | `firebase/functions/src/suscripcion.ts` |

**And what has bitten before**: `mesociclo` requires `id` **and** `sesiones`;
`Plan` requires `categoria` and `estiloObjetivo`; **`Categoria` has no
`infantil`** — look before writing a fixture; `PantallaNiveles` requires
`ciclo: CicloDeCobro.mensual`; **`Cuenta` throws if a coach carries a
`nadadorId`**; **imports go AFTER `library;`**; and **Dart does not accept
identifiers with accents**.

---

## Format: `[ID] [P?] [Story] Description`

- **[P]**: different files, no dependency on an incomplete task
- **[US1] / [US2] / [US3]**: the user story from `spec.md`

## Path Conventions

Tests in `test/` mirroring `lib/`; rules suites in `firebase/test/`; functions
suites in `firebase/functions/test/`. **Walkthroughs in `docs/recorridos/` in
Spanish**; everything published to GitHub in English, **tasks.md included**.

**Scratchpad**: `C:\Users\PC\AppData\Local\Temp\claude\s\374149065179\scratchpad`,
script names **unique with the `t029-` prefix** — a stale script reusing a name
once ran and added 85 lines to a test file. `t028-insertar.js`,
`t028-sustituir.js`, `t028-insertar-antes.js` and `t028-tick.js` are reusable.

---

## Phase 1: Setup

- [X] T001 Run and record the baseline in `specs/029-la-cita-que-no-se-paga/research.md` under F11: `flutter analyze`, `flutter test`, `npm --prefix firebase test`, `npm --prefix firebase/functions test`. **Expected: clean · 4323 passing, 1 skipped · 433/433 · 232/232.** Counts from the two JS suites are read with `grep -aE "^# (pass|fail|tests)"` — **`grep passing` finds nothing**. If a number differs, **stop and find out** before any other task.
- [X] T002 Record in `specs/029-la-cita-que-no-se-paga/research.md` the Storage baseline of **17**, which **must not move** at any point in this feature, and the `onSchedule(` count of **1**.

---

## Phase 2: Foundational — the gate (BLOCKING)

**The gate has real work here: five mechanisms with one end each**, which is what
019b invented it for. **It must fail because an appointment cannot be paid for
and cannot be re-read — for that reason and no other.**

- [X] T003 Write `test/arquitectura/la_cita_tiene_dos_extremos_test.dart` with **the prediction written as a comment at the top of the file before it is ever run**: which mechanism, which end is missing, and how many failures are expected. Pair a class **declaration** with its **construction** (`declara: 'class X'` / `usa: 'X('`), **never a type annotation**. Compare **whole filenames, never `endsWith`** — 021's guard said `endsWith('niveles.dart')` and `pantalla_niveles.dart` ends that way too, so it failed for the right reason and **accused the wrong file**. Strip `//`, `///` and `*` lines **before** walking source — 021's "does not use runTransaction" test failed over its own prose explaining it. Read files **inside** each test: `expect` outside one throws `OutsideTestException`.
- [X] T004 Add to `test/arquitectura/la_cita_tiene_dos_extremos_test.dart` an **anti-emptiness guard of more than 100 files**: if the walk finds fewer, the test fails as a broken instrument, not as a finding. **A test that fails because a file is missing measures nothing.**
- [X] T005 Assert in `test/arquitectura/la_cita_tiene_dos_extremos_test.dart` that the gate looks at **`lib/ui/hub/hub.dart`** for port calls, **never at a screen** — in this project **no screen calls a port**, which is the wrong-file mistake 028 made — and **never at `test/ui/tema/ayuda_pantallas.dart`**, the **test bench**, which is the 020 defect written inside the gate meant to catch it.
- [X] T006 Run the gate and confirm it **fails, with the predicted count and for the predicted reason**. **If it PASSES: STOP**, find where the end actually lives, and write it in `specs/029-la-cita-que-no-se-paga/research.md` before touching production.

**Checkpoint**: the gate is red for the right reason. No production file has been
touched.

---

## Phase 3: User Story 1 — A family pays for the hour it arranged (Priority: P1) 🎯 MVP

**Goal**: money leaves once, for that hour, and the app pretends nothing.

**Independent test**: arrange an hour, pay on the gateway's sandbox, and confirm
a single charge bound to that hour with an appointment at the end of it.

### Half 1 — close the free door (prerequisite for everything)

**This goes first.** Adding the paid path while the free door stands would be
**worse than today**, because today the appointment at least cannot be reached.

- [X] T007 [US1] Write in `firebase/test/reglas_cita_pagada.test.js` the failing assertion that a plain client **cannot** create her own `citasPresenciales` document — **before** changing the rule. Use `cuentaDe()` / `fichaDe()` values that are **visibly different**, so passing one where the other belongs **breaks the test**.
- [X] T008 [US1] Write in `firebase/test/reglas_cita_pagada.test.js` the failing assertion that a client holding an hour **cannot** set `reservadaPor` on it in `horasAbiertas` — **before** changing the rule.
- [X] T009 [US1] Close the client-side `create` of `citasPresenciales` in `firebase/firestore.rules` (today at line 1318: only `nadadorId == request.auth.uid`, `yaSeTraslado == false`, `centavosPagados is int`, `pagadaEn == request.time` — **nothing ties it to a payment**). Write beside it **why** it closes and that the server now creates it through the admin SDK, which does not pass through rules.
- [X] T010 [US1] Close branch 2 of the `horasAbiertas` `update` in `firebase/firestore.rules` (today at line 1286, the client-side confirm), with its reason written. **Leave branches 1, 3 and 4 alone** — holding, releasing and the coach's own edit are unchanged.
- [X] T011 [US1] Assert in `firebase/test/reglas_cita_pagada.test.js` that **holding an hour still works** (branch 1) and **releasing still works** (branch 3). A rule change that closes more than it meant to is caught here, not in a walkthrough.
- [X] T012 [US1] **Invert** the assertion at `firebase/test/reglas_presencial_firestore.test.js:386` ("una cita nace sin trasladar") from `assertSucceeds` to `assertFails`, with a comment naming **why**: the product was wrong, not the test. **This is the only existing assertion this feature flips**, and it is not what FR-020 forbids — that covers the subscription suites.
- [X] T013 [US1] Run `npm --prefix firebase test` and record the count in `research.md`. **Expected: 433 plus the new assertions, all passing.**

### Half 2 — the payment path

- [X] T014 [P] [US1] Add `pedirElPagoDeUnaCita({nadadorId, horaId})` to the port in `lib/datos/servidor/operaciones.dart`, **as a separate member**, with a comment stating why it is not a mode of `pedirElPago`: the two gates ask different questions, and **one function whose permission check depends on its payload is how 028's origin-versus-caller defect was born**.
- [X] T015 [P] [US1] Add the four new port members to **every existing `OperacionesDelServidor` test double**. 028 learned this the hard way: `flutter analyze` caught ten issues the suites did not. Search for implementers before assuming the list.
- [X] T016 [US1] Write `firebase/functions/test/quien_puede_pagar_una_cita.test.js` covering **Table 2 of `data-model.md`, all four cells**: holds-it × hold-alive opens a payment form; holds-it × lapsed refuses; **someone-else-holds-it × alive refuses**; neither × lapsed refuses. **Both axes vary in every cell** — the two bottom cells are what stop a family paying for an hour she never held.
- [X] T017 [US1] Implement `emitirSolicitudDePagoDeUnaCita` in `firebase/functions/src/suscripcion.ts`, gated on **the caller holding that hour with the hold still alive**, using `soloElEntrenador` (`comunidad.ts:251`) only as the **mould** for a caller gate. It writes `horaId` into the payment request. **It never accepts an amount** (FR-003). **Do not touch `emitirSolicitudDePago`.**
- [X] T018 [US1] Assert in `firebase/functions/test/quien_puede_pagar_una_cita.test.js` that the hour's **liveness is compared against now and nothing trusts `sostenidaHasta` to be present** (I21) — the hold is not swept, it expires on being read.
- [X] T019 [US1] Refuse an hour that is already reserved **before any payment form opens**, in `firebase/functions/src/suscripcion.ts`, so FR-014b's promise that the second payer is **not charged** is kept by construction rather than by apology.
- [X] T020 [US1] Write `firebase/functions/test/que_se_compro.test.js` asserting the webhook decides **what was bought from `partes[1]` before acting**. **The assertion must name the appointment that was not created**, not merely that something failed — reading `partes[1]` as the tier again makes the grant **throw**, which can look like the new branch failing when it is really the old defect returning.
- [X] T021 [US1] Write in `firebase/functions/test/que_se_compro.test.js` **Table 1 of `data-model.md`, all four cells**: appointment+free creates it; appointment+taken takes the race path; subscription+free grants by the existing path; **subscription+taken grants identically** — an hour's state has nothing to do with a subscription, and **that cell is the one that fails if the new branch reads the reference loosely**.
- [X] T022 [US1] Implement the purchase decision in `firebase/functions/src/suscripcion.ts` (today lines 897–903 read `partes[1]` as the tier and `partes[2]` as the cycle), **before** anything acts.
- [X] T023 [US1] Implement the appointment branch in `firebase/functions/src/suscripcion.ts`: on an approved appointment payment, **create the appointment and mark the hour reserved**, through the admin SDK. The appointment carries `centavosPagados` from **the hour's own quote**, never from any input.
- [X] T024 [US1] Handle an **unrecognised purchase** in `firebase/functions/src/suscripcion.ts` by **recording it and surfacing it, never throwing**. After `APPROVED` is stamped, a throw escapes the unguarded `await` at line 972 and **every retry is dismissed as `repetida`**, which makes the payment unrecoverable forever. **Do not alter the idempotency guard itself.**
- [X] T025 [US1] Write `firebase/functions/test/un_informe_dos_veces.test.js` asserting that an approval reported **twice** produces **one** appointment and **one** charge (FR-007), and that the existing guard is what provides it.
- [X] T026 [US1] Write `firebase/test/reglas_cita_pagada.test.js` assertions that **the floor still holds**: a quote below `SUELO_PRESENCIAL` never reaches a payment form, whatever wrote the document.
- [X] T027 [US1] Give `pagar-la-cita` its payment step in `lib/ui/hub/hub.dart` — **the button labelled «Pagar y reservar esta hora» currently only holds the hour** (`calendario_de_citas.dart:206-212`), so the app shows a family a sentence that is not true of what the button does. **The key stays and is not renamed.** The call goes in `hub.dart`, because **no screen in this project calls a port**.
- [ ] T028 [US1] Write `test/ui/presencial/el_boton_que_paga_test.dart` asserting the button **does both things it says**, found **by key, never by its text**, and asserting first that it exists (017). **A test that only asserts the button exists passes over the whole defect** — the 020 lesson.
- [X] T029 [US1] Add the `pago-en-camino-$horaId` and `espacio-ya-tomado-$horaId` states to `lib/ui/presencial/calendario_de_citas.dart`, reading in-flight **from the payment request** and never from a field on the appointment (FR-012, research F6).
- [ ] T030 [US1] Write `test/ui/presencial/ayuda_estados_de_la_hora.dart` — **one helper** asserting **set A** together: presence of one of `pago-en-camino-$horaId`, `la-hora-se-perdio-$horaId`, `espacio-ya-tomado-$horaId`, `cita-confirmada-$citaId` **with the absence of the other three**. This is 022's shape, the one that caught the duplicate-key defect in the walk.
- [ ] T031 [US1] Assert `espacio-ya-tomado-$horaId`'s wording **character by character** in `test/ui/presencial/el_boton_que_paga_test.dart`: «Este espacio ya fue tomado por otra persona, escoge otro horario». It is the coach's own wording and **Flutter clips silently**.
- [ ] T032 [US1] Run `flutter analyze`, `flutter test` and `npm --prefix firebase/functions test`; record the counts in `research.md`. Then `git checkout -- linux/ macos/ windows/` — **those five plugin files block a rebase and go in no commit**.

**Checkpoint**: an hour can be paid for, once, and the free door is shut. **The
gate's payment half now passes.**

---

## Phase 4: User Story 2 — She sees the appointment she paid for (Priority: P1)

**Goal**: the appointment is visible, and **still there after a reload**.

**Independent test**: with a confirmed appointment in place, reload and confirm
it is still shown, in both places, from one source.

- [X] T033 [P] [US2] Write `test/dominio/presencial/la_cita_que_tengo_test.dart` for the port's **ninth member**, `laCitaDe(nadadorId)`, taking the **profile id** — **not** the account uid; use `test/ayuda/dos_identidades.dart`, do not build another double.
- [X] T034 [US2] Add `laCitaDe(nadadorId)` to `lib/dominio/presencial/citas_presenciales.dart`. It is **the first member that reads rather than writes**. It returns her confirmed appointment or nothing, and **never an unconfirmed one** (FR-012).
- [X] T035 [US2] Implement it in `lib/datos/presencial/citas_en_firestore.dart`. **No Firestore type crosses into `lib/dominio/`** (principle II).
- [X] T036 [US2] Write in `firebase/test/reglas_cita_pagada.test.js` **both cells**: she reads hers **and** another family **cannot** read hers (FR-013). **The negative needs the positive beside it** — against a collection with no rule every denial passes for the wrong reason.
- [X] T037 [US2] Add the rule for reading her own appointment to `firebase/firestore.rules`, using `esDeMiComunidad(nadadorId)` (line 83) for the coach's side — **seven collections already use it; do not invent an eighth way to ask**.
- [X] T038 [US2] Remove the client-side write path of `confirmarLaCita` from `lib/datos/presencial/citas_en_firestore.dart:100`. **It is removed, not left dead-but-alive-looking** — a path written, asserted and never walked is the condition that produced this entire feature. Keep the port declaration.
- [X] T039 [US2] Write the writer of `EstadoNadador.miCita` in `lib/ui/nadador/estado_nadador.dart`, giving `citaPuesta` its first caller — it appears **twice in all of `lib/`** today, its declaration (664) and its use (672).
- [ ] T040 [US2] Write `test/ui/nadador/la_cita_sobrevive_al_recargado_test.dart` asserting the appointment survives a reload. **The assertion must RELOAD** — one that reads the value in the same frame it was set passes with zero persistence.
- [X] T041 [P] [US2] Build the notice where she lands in `lib/ui/hub/hub.dart` with keys `aviso-de-mi-cita`, `aviso-pago-en-camino`, `aviso-hora-perdida`, `sin-avisos-de-citas`. **It reads the same `EstadoNadador` field the calendar reads** (FR-011).
- [ ] T042 [US2] Write `test/ui/hub/ayuda_avisos_de_citas.dart` — **one helper** asserting **set B** together: presence of one with the **absence of the other three**.
- [ ] T043 [US2] Write `test/arquitectura/una_sola_fuente_para_la_cita_test.dart`: a **source walk that COUNTS readers** of the appointment, asserting the notice owns **no second reader**. **It must count, not compare outputs** — two readers of the same field agree by luck as easily as by design. Model it on the explicit-list guard **with its dead-entry guard** in `test/ui/analisis/el_video_solo_donde_el_contrato_dice_test.dart`. **Care is not a mechanism**; 021's defect was two layers agreeing by hand.
- [ ] T044 [US2] Add the notice to the screen bench in `test/ui/tema/ayuda_pantallas.dart` **with its calls** — the bench measures a new screen **only if supplied with them**. **Count rises from 35.** 022 fixed the instrument and found **two** real defects; 028 gave it six screens and found **three** more. This is a record, not a promise.
- [ ] T045 [US2] Check the notice in `test/ui/tema/ayuda_pantallas.dart` for overflow, dark mode, text at 200%, and **where it falls relative to the 800×600 fold** — **the bench does not build what falls below it**. A screen it cannot reach is reported **NOT MEASURED, with its reason**.

**Checkpoint**: the appointment survives a reload and both surfaces agree, from
one source, with a test that fails if a second source appears.

---

## Phase 5: User Story 3 — Nobody pays for an hour they can no longer have (Priority: P2)

**Goal**: the race ends resolved, never silently.

**Independent test**: let a hold lapse between asking to pay and approval, then
confirm what she is told, what he is told, and that the case ends resolved.

- [ ] T046 [P] [US3] Write `firebase/functions/test/la_carrera_de_la_hora.test.js` for the sequence: A pays slowly, **A's own hold lapses**, B takes the hour and is confirmed, then A's money lands. Assert **no conflicting appointment** is created.
- [ ] T047 [US3] Implement the race branch in `firebase/functions/src/suscripcion.ts`: **both** the family and the coach are told (FR-015), and **no appointment** is created.
- [ ] T048 [P] [US3] Add the `PeticionDeDevolucion` record in `lib/dominio/presencial/peticion_de_devolucion.dart` and its adapter in `lib/datos/presencial/devoluciones_en_firestore.dart`. **It is its own record, not a field on an appointment** — in this race no appointment exists, and **a phantom appointment would claim a session was bought for one that never happened**.
- [ ] T049 [US3] Its fields, per `data-model.md`: **which payment** (required — FR-015c, he needs it to find the payment in the gateway's console), which family (the **profile id**), asked-when (**server time, never the client's**), settled-when (**absent until he marks it; its absence is what keeps it in front of him**). **It holds no bank account, no card, and no payout destination of any kind** (FR-015e, FR-017a).
- [ ] T050 [US3] Write `firebase/test/reglas_devolucion.test.js`: she creates her own request, **she cannot create another family's**, he reads his community's, **she cannot read another's**. Both axes, both directions.
- [ ] T051 [US3] Add its rules to `firebase/firestore.rules`, denying by default, with `FieldValue.serverTimestamp()` for asked-when and its lock in `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` kept green.
- [ ] T052 [P] [US3] Build the two ways out in `lib/ui/presencial/calendario_de_citas.dart` with keys `la-hora-se-perdio-$horaId`, `escoger-otro-horario`, `pedir-la-devolucion`, `devolucion-pedida`. **They are offered together and neither is preselected.**
- [ ] T053 [US3] Write `test/ui/presencial/las_dos_salidas_test.dart` asserting both are offered, **neither preselected**, found by key or by type and **never by text**, asserting first that they exist (017).
- [ ] T054 [US3] Assert in `test/ui/presencial/las_dos_salidas_test.dart` that `la-hora-se-perdio-$horaId` and `espacio-ya-tomado-$horaId` are **never collapsed into one message**. One says she paid and lost the hour, the other that she has not paid and should pick another. Confusing them tells a family they lost money when they did not, or that they did not when they did — the same class of error as 022's `hora-ya-reservada` / `hora-pasada` pair, which **lied in both directions**.
- [ ] T055 [US3] Write `firebase/functions/test/no_se_cobra_dos_veces.test.js` asserting that choosing another time carries the **already-approved transaction** to the new hour's appointment and **charges nothing further** (FR-015b).
- [ ] T056 [US3] Implement "book another time" in `firebase/functions/src/suscripcion.ts` so the new appointment cites the existing transaction instead of demanding a second payment.
- [ ] T057 [US3] Tell her plainly that the refund is made **by the coach and is not instant** (FR-015d), in `lib/ui/presencial/calendario_de_citas.dart`, **so nobody waits for something automatic that is not coming**.
- [ ] T058 [P] [US3] Build his list in `lib/ui/hub/hub.dart` with keys `devoluciones-pendientes`, `devolucion-de-$peticionId`, `marcar-devolucion-resuelta-$peticionId`, `sin-devoluciones-pendientes`. Each entry names **which payment**.
- [ ] T059 [US3] Write `test/ui/hub/las_devoluciones_que_debo_test.dart` asserting a request **stays in front of him until he marks it settled** (FR-015c) and that **nothing in the list is a bank detail**.
- [ ] T060 [US3] Give `devolverElDinero` its **first caller** for 022's own D2 case — a refund on an appointment that **does** exist — in `lib/ui/hub/hub.dart`. **It moves no money**: it stamps `devueltaEn` (`citas_en_firestore.dart:164`). **It is not the race's path.**
- [ ] T061 [US3] Add his list to the screen bench in `test/ui/tema/ayuda_pantallas.dart` **with its calls**, and check overflow, dark mode, 200% text and the fold.

**Checkpoint**: the race ends either as a new appointment or as a refund he has
marked settled. **Never unresolved** (SC-005b).

---

## Phase 6: Measurement (its own phase, not final polish)

Each control **removes the behaviour and runs the named assertion**. A control is
**never reasoned about**. **One that does not fire is reported NOT MEASURED,
with its reason** — never ticked quietly.

**Before accepting any "did not fire", confirm with `git diff --stat` that the
mutation actually went in.** 028 reported a control as not firing when its anchor
had failed to match because of **line wrapping**, so the mutation never happened
and `433/433` was not a result.

**Copies with `cp` to the scratchpad, restores with `cp`. NEVER `git checkout
--`**, which takes everything uncommitted.

**In `firebase/functions`, `noUnusedLocals` is on**: deleting a control leaves
unread symbols and the build fails, and **a build failure measures nothing**.
Make it inert with `if (false && …)` instead, as 028 had to with its control 2.

- [ ] T062 Run controls 1–4 of `quickstart.md` and record what fell in `research.md`. **Control 1 is predicted to fire for the WRONG reason** — reading `partes[1]` as the tier again makes the grant throw, which can look like the appointment branch failing when it is the old defect returning. **Its assertion must name the appointment that was not created.**
- [ ] T063 Run controls 5 and 6 of `quickstart.md` and record what fell in `specs/029-la-cita-que-no-se-paga/research.md`. **These two are INVERSIONS, not removals**: they restore the door this feature closes, and **today an assertion says the open door is correct** (T012 flipped it). Confirm the flipped assertion is what fails.
- [ ] T064 Run controls 7–12 of `quickstart.md` and record what fell in `specs/029-la-cita-que-no-se-paga/research.md`. **Control 9 risks measuring nothing** if the assertion does not reload. **Control 10 is predicted not to fire** against two surfaces that happen to agree — only a source walk that **counts readers** catches it. **Control 12 is an ADDITION, not a removal**: a second creation site does the same thing correctly and passes every behaviour test, the same shape as 019b's second upload route, 021's no-recording lock and 028's duplicate grant.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [ ] T065 Verify FR-020 **mechanically**: `git diff --stat` over the existing **subscription** suites must come out **EMPTY**. An exigency nobody checks does not exist. **The appointment-suite flip (T012) is the stated exception and is not part of this check.**
- [ ] T066 Verify the scheduled-job lock at `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` is **still green without being edited**, and that `onSchedule(` in the server still counts **1**.
- [ ] T067 Run all four suites and write the final accounting in `research.md` against the predictions: rules rise **for three reasons only**; functions rise **for four reasons only**; **Storage does not move from 17**; Dart rises. **A Storage move, or a fifth reason in functions, is a STOP-AND-FIND-OUT, not a number to write down.** Then tick the last item of `checklists/requirements.md`.
- [ ] T068 Run `flutter analyze` and confirm **no new errors or warnings**. Suppressing a lint needs a **written** reason. 028 learned that `analyze` caught ten issues its suites did not.
- [ ] T069 [P] Write `docs/recorridos/2026-12-26-pagar-la-hora.md` **in Spanish**: arranging, paying on the sandbox, the hold lapsing, the refusal before paying, the second payer refused and **not charged**, and a duplicate report producing **one** appointment.
- [ ] T070 [P] Write `docs/recorridos/2026-12-26-la-cita-que-sobrevive.md` **in Spanish**: the appointment after a reload, both surfaces agreeing, and what she sees while a payment is in flight.
- [ ] T071 [P] Write `docs/recorridos/2026-12-26-la-carrera-y-la-devolucion.md` **in Spanish**: the race, both ways out, that booking another time **charges nothing further**, and that the refund request **reaches him and stays in front of him**. **It does not cover that the money came back** — D2 put a human in that path on purpose, and that is his to do, outside the app.
- [ ] T072 Record in `specs/029-la-cita-que-no-se-paga/quickstart.md` what the walk **cannot** reach: that real money moves, once, for the right amount, which joins `docs/recorridos/2026-12-24-el-primer-cobro-real.md`; and that **he actually settles a refund he was asked for**.
- [ ] T073 Update the 029 row of `docs/ROADMAP.md`, **in English**, including the sixth end this feature found that the row never recorded: **an appointment was free**.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (T001–T002)** → everything. A baseline that differs is a stop.
- **Phase 2 (T003–T006)** → everything. **The gate must be red for the right
  reason before any production file is touched.**
- **Phase 3 half 1 (T007–T013)** → **all of half 2 and both later stories.**
  Closing the free door is prerequisite: building the paid path first would
  leave both doors open at once.
- **Phase 3 half 2 (T014–T032)** → US2 and US3 (both need a payment that works).
- **Phase 4 (T033–T045)** → nothing blocks it after US1.
- **Phase 5 (T046–T061)** → needs US1; independent of US2.
- **Phase 6 (T062–T064)** → needs everything it measures.
- **Phase 7 (T065–T073)** → last.

### User Story Dependencies

- **US1** is the MVP and stands alone once half 1 is done.
- **US2** needs US1 (there must be an appointment to show).
- **US3** needs US1 (there must be a payment to race). **Independent of US2.**

### Parallel Opportunities

- **T014 and T015** touch different files.
- **T033 and T041** — port member and notice — once US1 is done.
- **T046, T048, T052 and T058** — functions test, domain record, her UI, his UI.
- **T069, T070 and T071** — three walkthroughs, three files.

**Not parallel, however it looks**: anything touching
`firebase/functions/src/suscripcion.ts` (T017, T019, T022, T023, T024, T047,
T056) or `firebase/firestore.rules` (T009, T010, T037, T051) — **same file,
sequential**, and an anchor that fails to match by **indentation or line
wrapping** is how 028 produced a measurement that never happened.

---

## Implementation Strategy

**MVP is User Story 1, and it is not negotiable as a stopping point**: until the
free door is shut and a payment produces an appointment, the feature has made
things worse rather than better.

Then US2 (she can see it), then US3 (the race ends resolved). **US2 before US3**
because an appointment nobody can see is, to a family, indistinguishable from one
that was never made — which is why both are P1 in the spec while the race is P2.

**Commit by logical group, in English**, each ending with
`Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>`. Add **concrete paths**,
never `git add -A` — and **`.specify/feature.json` is IGNORED**, so `git add`ing
it **breaks the commit chain**.

**Do not open the PR. The coach says when.**
