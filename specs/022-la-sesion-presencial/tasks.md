# Tasks: The In-Person Session (022)

**Branch**: `022-presencial`, rebased onto `main` at `b52164e` (PR 41 merged, so
021's slot machinery is present)
**Artifacts read**: spec.md, checklists/requirements.md (**16/16**), plan.md,
research.md (**9 findings**), data-model.md, contracts/puertos.md,
contracts/ui.md, quickstart.md

---

## What no task may do

Read this before T001. Each line cost a feature or a deploy to learn.

1. **No dependency is added.** `pubspec.yaml` is not touched. Principle VII's box
   is explicitly empty. If a task believes one is needed, it names the concrete
   problem or it is not added.
2. **No API key reaches the client.** Ever.
3. **The amount is never accepted from the client.** No task adds `centavos` as a
   parameter. FR-008 is not defended by a signature; it is defended by never
   reading an amount the payer can set.
4. **No new server function is created.** Functions move for one reason only.
5. **No second scheduled job and no sweep.**
   `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` asserts `hasLength(1)`
   over every `onSchedule(` in the server sources. A second breaks it.
6. **`DIAS_DE_VIGENCIA` is not the hold window.** It is 7, borrowed from the
   consent link, and it holds nothing scarce. The hold window is its own short
   figure in the single source of truth.
7. **No cap, quota, price, floor, window or duration is a literal in a widget.**
8. **The instance ceiling is not touched.** A 020 deploy failed with "Quota
   exceeded for total allowable CPU per project per region" and took out eight
   functions including the payment webhook. It lives in `index.ts` and nowhere
   else.
9. **No card data or credential** in the repository or in Firestore.
10. **No rule may let a client** grant itself a tier, book for another, edit a
    quote, or read another's appointment.
11. **The cap transaction in `otorgarLaSuscripcion` is not touched** and the cap
    is not rebuilt.
12. **The video-quota count is not rebuilt** and gets no second house.
13. **`PlazaDeEncuentro`, its rule, its count and its no-recording lock are not
    touched**, and no field of this feature is hung on it.
14. **Video retention, the `Video` entity, the destruction path and the rules
    already in place are not touched.**
15. **A home address is never accumulated and never reused** for another booking.
16. **`datosDeEntrenamiento` is not stretched to cover a location**, and no third
    `Alcance` value is added.
17. **No figure in pesos** in the constitution or in any artifact.
18. **No name, brand, address, place or identifier** in logs or analytics.
19. **No pre-ticked box** and no pretending something was requested that was not.
20. **No refund control on her side.** D2 gives her no path to one, so a dead one
    would be a false promise.
21. **The coach is never made an arbiter of someone else's absence.**
22. **No quoting formula is invented and his travel judgement is not automated.**
    Principle IV reserves it; at most he is given somewhere to write it.
23. **This does not become a scheduling product.** One booking at a time.
24. **No decision is reopened**: 019's D1, 019b's D1–D3, 021's D1–D4, or this
    feature's D0–D3.
25. **The roadmap is not corrected here** — neither its 021 row nor its claim that
    022 "needs less code than anything else on this list". Both are measured,
    written in the plan, and wait in their own commit on `docs-roadmap-021`.
26. **The three pendings stay out**: the missing enrolment gate (zero `inscribir`
    in `lib/ui/`), the consent link that ignores its fragment token, and the
    derivation that loses a week. The coach kills them after this feature;
    folding them in would hide them inside it.

### Three test traps this feature is built to avoid

- **A test that fails because a file is missing measures nothing.** It is a
  compile error dressed as a test, and 027 paid for that.
- **A source assertion that does not exclude comments measures the comments.**
  021's "does not use runTransaction" failed on its own prose explaining why it
  does not. **Every source scan strips `//`, `///` and `*` lines first.**
- **A path comparison that uses `endsWith` names the wrong file.** 021's gate said
  `endsWith('niveles.dart')`, which `pantalla_niveles.dart` also satisfies.
  **Every path comparison matches the whole file name.**

### Helpers that already exist — reuse, do not rebuild

| Need | Where |
|---|---|
| eight-way concurrency test | `firebase/test/reglas_encuentro_firestore.test.js` — **copy it** |
| the `in` predicate, never `== null` | `firebase/firestore.rules`, the `plazasDeEncuentro` block |
| community membership | `esDeMiComunidad(nadadorId)`, `firebase/firestore.rules:83` — seven collections use it; do not invent an eighth way to ask |
| server timestamps + their lock | `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` |
| **how an expiry is computed, not swept** | `Suscripcion.estaActiva(ahora)`, `lib/dominio/suscripcion/suscripcion.dart:58` — **the mould for the hold** |
| explicit-list guard + dead-entry guard | `test/ui/analisis/el_video_solo_donde_el_contrato_dice_test.dart` |
| reachability lock | `test/ui/video/pedirle_el_alcance_a_una_familia_test.dart` |
| a source lock with a bounded scope message | `test/arquitectura/ninguna_grabacion_del_encuentro_test.dart` — the mould for I25 |
| the whole gateway | `COL_SOLICITUDES_DE_PAGO`, the webhook, `TERMINALES` |
| the tokenised link a guardian uses | 004's `canjear` |
| quiet UI pumping | `sincronizadorQuieto()` in `test/ui/nadador/ayuda_demostracion_ui.dart` |
| the screen bank | `test/ui/tema/ayuda_pantallas.dart` |

**Fixtures that bit before**: `mesociclo` requires `id` AND `sesiones`; `Plan`
requires `categoria` and `estiloObjetivo`; **`Categoria` has no `infantil`** — look
at its real values before writing one; `expect` outside a test throws
`OutsideTestException`, so read files INSIDE each test; the bank's 800×600 window
does not build what falls below the fold; `PantallaNiveles` requires
`ciclo: CicloDeCobro.mensual`.

---

## Phase 1 — Baseline

- [X] T001 Run and record the baseline in `specs/022-la-sesion-presencial/research.md`: `flutter analyze`, `flutter test`, `npm --prefix firebase test`, `npm --prefix firebase/functions test`. Expected on this branch: clean, **4057 passing and 1 skipped**, **369 rules (Firestore 352, Storage 17)**, **191 functions**. **Run it; do not trust the figures.** `npm test` starts its own emulators and fails with "port taken" if some are already running.

---

## Phase 2 — The gate (blocking)

**This feature ADDS rather than fixes**, like 019, 020, 019b and 021. There is no
defect to reproduce, so the gate asserts something about the system **as it
stands**, inside code that already exists, and fails on its own claim.

- [X] T002 Write the prediction as a comment at the top of `test/arquitectura/la_cita_llega_entera_test.dart` **before running it**: which entry is expected to fail and why. A gate whose prediction is written after the run proves nothing.
- [X] T003 Build the gate in `test/arquitectura/la_cita_llega_entera_test.dart`. Each entry pairs **a class declaration with its construction** (`declara: 'class X'` / `usa: 'X('`), never a type annotation — 019b's failed twice on that. Every path comparison matches the **whole** file name, not `endsWith`. Strip `//`, `///` and `*` lines before scanning. Anti-empty guard: more than 100 files read.
- [X] T004 Run the gate. **It MUST FAIL before production is touched.** If it passes: **stop**, find where the ends really are, and write it in `research.md` before touching `lib/`.

---

## Phase 3 — US1: a family books an appointment (P1)

**Goal**: a calendar of free hours, a hold while payment is pending, and a booking.
**Independent test**: the calendar shows free hours, one is chosen, and the
appointment exists for exactly that hour.

### The figures, first

- [X] T005 Add to `lib/dominio/suscripcion/niveles.dart`, beside the existing quotas and caps: the **floor** for an in-person session, the **fixed pool** as the default place, and the **hold window**. Write beside the window why it is **not** `DIAS_DE_VIGENCIA`: that is 7, borrowed from the consent link, and it holds nothing scarce — an appointment request holds an hour of his week.

### The entities

- [X] T006 [P] [US1] Create `HoraAbierta` in `lib/dominio/presencial/cita.dart` with the fields and constraints data-model.md states verbatim: `id` **non-empty** (`assert(id != '')`); `empiezaEn`; `lugar` **never blank, defaulting to the fixed pool**; `centavosCotizados` **never below the floor**; `sostenidaHasta` **absent while free**; `sostenidaPor`; `reservadaPor` **absent until paid**; `reservadaEn`. Write beside `lugar` that it sits where 021's `enlace` sat, and that this is a **sibling** of `PlazaDeEncuentro` rather than a reuse, because the lifecycle differs.
- [X] T007 [US1] Add `CitaPresencial` to `lib/dominio/presencial/cita.dart` with `id`, `horaId`, `nadadorId`, `centavosPagados`, `lugar`, **`yaSeTraslado` (`false` at purchase)**, `pagadaEn`, `devueltaEn`. Write beside `yaSeTraslado` that **a "once" stored nowhere is a promise with no mechanism**, which is why it is a field and not a derivation.
- [X] T008 [US1] Add `sigueSostenida(ahora)` to `HoraAbierta`, modelled on `Suscripcion.estaActiva(ahora)`. **It compares `sostenidaHasta` against `ahora` and never tests presence alone.** Write the reason in the code: the hold is never swept, so a stale field survives until something overwrites it (I21, research Finding 1).
- [X] T009 [US1] Add `estaLibre(ahora)` and `yaPaso(ahora)` to `HoraAbierta`. `estaLibre` is true only when `reservadaPor` is absent **and** the hold has passed. **The three layers — domain, query and rule — must agree on what "still held" means**; 021 found a real defect exactly where two layers disagreed on a field's meaning.

### The port and its adapter

- [X] T010 [P] [US1] Create the port `CitasPresenciales` in `lib/dominio/presencial/citas_presenciales.dart` with the eight members of contracts/puertos.md. **`sostenerLaHora` returns `bool`; false means somebody arranged it first and is NOT retried** — the same shape as 021's `reservar`.
- [X] T011 [US1] Create `CitasEnFirestore` in `lib/datos/presencial/citas_en_firestore.dart` with `const coleccionDeHoras` and `const coleccionDeCitas`. `sostenerLaHora` does an `update` and catches `FirebaseException` with `e.code == 'permission-denied'` → returns false. **`abrirUnaHora` does NOT write `reservadaPor` or `sostenidaPor`** — a free hour has those keys ABSENT. Write in the file why there is no server function and no `runTransaction`: the rule enforces the invariant, and a function would arrive with admin credentials that do not pass through rules.
- [X] T012 [US1] Make `horasAbiertas(desde, hasta)` exclude hours in the past (FR-005) and build each `HoraAbierta` from the document, treating an **absent** `reservadaPor` as free.

### The use case

- [X] T013 [US1] Create `pedirUnaCita` in `lib/dominio/presencial/pedir_una_cita.dart` with a sealed `ResultadoDePedirCita`: `SeSostuvoLaHora`, `LaHoraYaEstaReservada`, `LaHoraYaPaso`, `NoHayHorasAbiertas`, `NoSePudoSostener`. The gates run **in order** and the message names the **first** reason.
- [X] T014 [US1] Make the hold the last gate and **let the rule decide it**, not the client: `sostenerLaHora` is attempted and its false answer is the refusal. A client that reads first and writes second has a race; the rule has none.

### The rules

- [X] T015 [US1] Add `match /horasAbiertas/{horaId}` and `match /citasPresenciales/{citaId}` to `firebase/firestore.rules`, **before** the final `match /{document=**}`. Use the existing `autenticado()` and `esDeMiComunidad(nadadorId)` helpers — **seven collections already use the latter; do not invent an eighth way to ask**.
- [X] T016 [US1] Write the hold predicate as **`!('reservadaPor' in resource.data)`** and **never `== null`**. A document carrying the key set to null **has** the key. This is the distinction 019b closed after nine features without a single test exercising it.

### Her screen

- [X] T017 [US1] Create `CalendarioDeCitas` in `lib/ui/presencial/calendario_de_citas.dart` with the keys of contracts/ui.md used **literally**: `calendario-de-citas`, `hora-libre-$horaId`, `hora-ya-reservada`, `hora-pasada`, `sin-horas-abiertas`, `lugar-de-la-cita`, `pedir-en-mi-casa`, `direccion-de-la-cita`.
- [X] T018 [US1] Make `sin-horas-abiertas` say so in words rather than render an empty grid (FR-004), and make `lugar-de-la-cita` always state the place — the fixed pool by default — rather than leave it blank (FR-016).
- [X] T019 [US1] Reach the screen from the hub in `lib/ui/hub/hub.dart` and `lib/ui/hub/contenidos.dart`, building `CitasEnFirestore` and wiring the callbacks. **Both ends, or the gate stays red.**

### Its tests

- [X] T020 [P] [US1] Create `test/dominio/presencial/ayuda_presencial.dart` with `CitasDeMentira` (recording `loQueSePidio`, with a `dejaSostener` switch) and builders `unaHora()` / `unaCita()`.
- [X] T021 [US1] Write **table 1, all four cells**, in `test/dominio/presencial/la_tabla_de_la_hora_test.dart`: free/taken × future/past. **Both axes vary in every cell.** The bottom-right cell is the one that measures anything: an hour both past and taken must say it **passed**, because telling a family it was taken implies she could otherwise have had it, which is false.
- [X] T022 [US1] Write the I21 test in `test/dominio/presencial/la_retencion_caduca_al_leerse_test.dart`. **It MOVES the clock past the window; it does not wait.** Assert that an hour whose `sostenidaHasta` has passed reads as free **while the field is still present** — that is the whole point of Finding 1.
- [X] T023 [US1] Write the rules suite `firebase/test/reglas_presencial_firestore.test.js`, seeding `h-libre`, **`h-con-nulo` (carrying `reservadaPor: null`)** and `h-de-ana`. Import `{ serverTimestamp, deleteField } from 'firebase/firestore'` — the rule requires `request.time`, and sending `new Date()` fails.
- [X] T024 [US1] **Copy** 021's eight-way concurrency test from `firebase/test/reglas_encuentro_firestore.test.js` into the new suite, adapted to an hour. It uses `Promise.allSettled` over eight. **Do not rewrite it**; 020 learned that two `await`s in one process serialise and its own comment says the test was fixed, not the control.
- [X] T025 [US1] Write **table 2, all four cells**, in `test/datos/presencial/quien_hace_que_con_una_hora_test.dart`: who asks × what they do. The crossed cells prove **the filter decides what is asked for and the rule decides whether it is allowed — a rule does not filter, it denies.**
- [X] T026 [P] [US1] Write the reachability lock in `test/ui/presencial/el_calendario_se_puede_alcanzar_test.dart`, modelled on `pedirle_el_alcance_a_una_familia_test.dart`. **Assert first that what it is about to look at exists** (017).

---

## Phase 4 — US2: the whole price, and the rules, before paying (P1)

**Goal**: the complete amount and D2's rules, before any payment field.
**Independent test**: a quote is shown in full with its rules, before payment.

- [X] T027 [US2] Add `cotizacion-de-la-cita` and `reglas-antes-de-pagar` to `lib/ui/presencial/calendario_de_citas.dart`, **together and BEFORE `pagar-la-cita`**. A rule a family meets only once it has cost them something is the pattern principle VI forbids.
- [X] T028 [US2] Write the three rules into `reglas-antes-de-pagar` in Spanish: **one move; missing the moved one means paying again; money back only if the coach himself cannot attend and no new date works** (FR-014).
- [X] T029 [US2] Enforce the floor on a quote in `lib/dominio/presencial/cita.dart` and refuse below it with `cotizacion-bajo-el-suelo` (FR-009). **The floor comes from the single source of truth** and is never a literal.
- [X] T030 [US2] Make sure the floor is **never rendered where it could read as the price** (FR-010). Add the assertion rather than the comment.
- [X] T031 [P] [US2] Write `test/ui/presencial/lo_que_se_dice_antes_de_pagar_test.dart`: `cotizacion-de-la-cita` and `reglas-antes-de-pagar` both present, and both **before** `pagar-la-cita` in the tree. Compare every text **character by character** — Flutter truncates silently.
- [X] T032 [P] [US2] Write `test/ui/presencial/las_cinco_negativas_test.dart`: `hora-ya-reservada`, `hora-pasada`, `sin-horas-abiertas`, `ya-se-traslado-una-vez` and `cotizacion-bajo-el-suelo` are **mutually exclusive**, asserted together — the presence of one with the absence of the other four. **The pair most easily confused is `hora-ya-reservada` and `hora-pasada`**, and confusing them lies in both directions.

---

## Phase 5 — US3: one reschedule, and a refund only for his own absence (P1)

**Goal**: an appointment moves once; missing the moved one costs a new purchase;
money returns only when he cannot attend and no date works.
**Independent test**: an appointment moves once and a second attempt is refused.

- [X] T033 [US3] Create `trasladarLaCita` in `lib/dominio/presencial/trasladar_la_cita.dart` with a sealed result: `SeTraslado`, `YaSeTrasladoUnaVez`, `NoSePudoTrasladar`. **It reads `yaSeTraslado` and refuses when true** (FR-021, FR-022, I23).
- [X] T034 [US3] Make a reschedule free the old hour and hold the new one, with no money moving (FR-021, FR-025).
- [X] T035 [US3] Add `no-pude-asistir-$citaId` to `lib/ui/presencial/horas_del_entrenador.dart` as **the only route to a refund** (FR-024). Write in the file why **no refund control exists on her side**: D2 gives her no path, so a dead one would be a false promise — and why this does not make him an arbiter, since **the only fault judged is his own** (research Finding 8).
- [X] T036 [US3] Add `trasladar-la-cita-$citaId` to her appointment view and **REMOVE it once `yaSeTraslado`** — removed, not disabled. A dead decoy has been forbidden since 007 (H12).
- [X] T037 [US3] Make `centavosPagados` write-once in the rules and in the adapter (FR-012, I24).
- [X] T038 [P] [US3] Write `test/dominio/presencial/un_solo_traslado_test.dart`. **It moves an appointment TWICE** — a suite that only ever moves one once never reaches the second attempt, which is why control 6 is predicted not to fire otherwise.
- [X] T039 [P] [US3] Write `test/ui/presencial/el_boton_de_trasladar_se_quita_test.dart`, asserting absence by **key**, never by text.
- [X] T040 [P] [US3] Add to the rules suite: a family cannot reach the refund field; the coach can; `yaSeTraslado` cannot go back to false; and `centavosPagados` cannot be edited.

---

## Phase 6 — US4: the coach opens the hours he has (P2)

**Goal**: he opens hours, quotes them, and sees what the family will see.
**Independent test**: he opens an hour and sees its place and quote as she will.

- [X] T041 [US4] Create `HorasDelEntrenador` in `lib/ui/presencial/horas_del_entrenador.dart` as a `StatefulWidget`, with `abrir-una-hora`, `lugar-de-la-hora`, `cotizacion-de-la-hora`, `cotizacion-bajo-el-suelo`, `ver-la-hora-$horaId` and `retirar-la-hora-$horaId`.
- [X] T042 [US4] Make `ver-la-hora-$horaId` show **exactly what the family will see, character for character** (FR-011) — the place and the quote. The validation the app cannot do is compensated by the look it can.
- [X] T043 [US4] Make `retirar-la-hora-$horaId` **absent once the hour is paid for** (FR-006): a paid appointment is not his to delete.
- [X] T044 [US4] Reach his screen from `lib/ui/hub/home_del_entrenador.dart` and thread its parameters through `lib/ui/hub/contenidos.dart`. **Both ends.**
- [X] T045 [P] [US4] Write `test/ui/presencial/una_hora_sin_lugar_ni_cotizacion_test.dart`: an hour cannot be opened without a place or with a quote below the floor.

---

## Phase 7 — The charge, from inside the app

- [X] T046 Teach `iniciarElPago` in `firebase/functions/src/suscripcion.ts` one more source for the amount: when the request names an appointment rather than a tier, **read `centavosCotizados` from the hour's own document, by the request's token**. **Do NOT add `centavos` as a parameter** — FR-008 is defended by never reading an amount the payer can set, not by a signature. The refusal «Ese nivel no se cobra» still applies to tier requests.
- [X] T047 Add `cita-confirmada-$citaId` after settlement, showing the hour, the place and the amount paid (FR-031), reached from the existing webhook path and its `TERMINALES`.
- [X] T048 Make an abandoned or failed payment leave no appointment and free the hour when the hold expires (FR-032). **No sweep**: the hour frees by being read, per T008.
- [X] T049 [P] Write `firebase/functions/test/cita_presencial.test.js`: the amount comes from the hour's document; **a request carrying its own `centavos` does not change what is charged**; and a tier request still works unchanged.
- [X] T050 [P] Assert in `test/arquitectura/lo_que_la_022_no_toca_test.dart`: **no new `onSchedule(`** (the existing lock asserts `hasLength(1)`), **no new function in `index.ts`**, the instance ceiling still declared, I17–I20 untouched, 020's FR-015 (`!renueva`) intact, the video count still with one house, and **no new dependency in `pubspec.yaml`**. Strip comment lines before scanning.
- [X] T051 [P] Write the I25 lock in `test/arquitectura/ningun_lugar_de_mas_test.dart`, modelled on 021's no-recording lock: an explicit allowlist, **deliberately holding only the fixed pool and the per-booking address**, with a dead-entry guard. **Its failure message states where its reach ends**: the product keeps no place beyond a booking, and what a family writes down elsewhere is theirs.

---

## Phase 8 — Measurement (its own phase, not polish)

Each control removes the behaviour, runs the named assertion, and the result goes
in `research.md`. **A control that does not fire is reported NOT MEASURED with its
reason.** Copy to the scratchpad with `cp` and restore with `cp` —
**`git checkout --` after a measurement takes everything uncommitted with it.**

- [ ] T052 Control 1 — remove the calendar's construction from the hub. **Must fall**: T026's reachability lock, naming the screen. **Remove the whole construction block**: leaving the type name behind makes a source-matching lock find it and stay green, which is how 021's control 1 failed to fire on its first attempt.
- [ ] T053 Control 2 — remove the past-hour gate. **Must fall**: table 1's bottom-right cell (T021).
- [ ] T054 Control 3 — remove the hold on arranging. **Must fall**: two families reach payment for one hour.
- [ ] T055 Control 4 — make `sigueSostenida` test presence instead of comparing against now. **Must fall**: T022. ⚠️ **PREDICTED NOT TO FIRE** against a suite that never advances the clock past the window — which is exactly why T022 moves time rather than waiting. If T022 is the only test that falls, that is the control working.
- [ ] T056 Control 5 — remove the hold predicate, against eight concurrent attempts. **Must fall**: T024. ⚠️ **PREDICTED NOT TO FIRE** sequentially: two `await`s in one process serialise.
- [ ] T057 Control 6 — remove the `yaSeTraslado` check. **Must fall**: T038. ⚠️ **PREDICTED NOT TO FIRE** against a suite that only moves an appointment once.
- [ ] T058 Control 7 — remove the floor check. **Must fall**: `cotizacion-bajo-el-suelo` (T045).
- [ ] T059 Control 8 — remove `reglas-antes-de-pagar`. **Must fall**: T031.
- [ ] T060 Control 9 — make the function read `centavos` from input. **Must fall**: T049. ⚠️ **PREDICTED NOT TO FIRE** unless a test actually **sends a tampered amount** — which is why T049 sends one.
- [ ] T061 Control 10 — remove the write-once on `centavosPagados`. **Must fall**: T040.
- [ ] T062 Control 11 — **ADD a second place field**. **Must fall**: T051. Measured by adding, not removing: against code with one place the lock would pass **in vacuum**. Same move 019b used for its second upload route and 021 for its no-recording lock.
- [ ] T063 Control 12 — shorten one refusal text by a single character. **Must fall**: a character-by-character comparison. Flutter truncates silently, so `findsOneWidget` would pass over it — the trap 027's control 10 fell into.
- [ ] T064 Measure the gate itself by unplugging **each** end separately, not one. 019b's gate failed to fire twice; 021's fired on all three of its ends because each pairs a declaration with its construction. Record every end's result.
- [X] T065 **Add the calendar's callbacks to `test/ui/tema/ayuda_pantallas.dart`** and run the screen bank over both new screens. 021 reported its coverage NOT MEASURED because the bank supplies neither of its screens' callbacks; measured, the bank supplies thirteen including `alPedirElPago`. **Fix the instrument rather than excusing it.** Then check overflow, dark mode and 200% font, and check where each screen falls against the 800×600 fold. If a screen still cannot be reached, report it NOT MEASURED with its reason.

---

## Phase 9 — The tally and what no suite reaches

- [ ] T066 Write the final tally in `research.md`, **run rather than recalled**: `flutter analyze` clean; `flutter test` up from 4057 + 1; **Firestore rules up from 352, saying by how many reasons and which**; **Storage 17 unchanged**; **functions up from 191 for ONE reason only** — the paying function learning a quoted amount. **A Storage movement, or a functions movement for any other reason, is a stop-and-find-out, not a number to record.**
- [ ] T067 [P] Write `docs/recorridos/2026-12-24-el-primer-cobro-real.md` **in Spanish**: this feature carries **the project's first real charge**, because the charge is issued inside the app. The coach already said the first real charge is reviewed separately alongside Resend, so **this is not conditional**. What no suite can prove: that real money moves, **once**, for the right amount — and that an abandoned payment leaves no appointment and frees the hour.
- [ ] T068 [P] Write `docs/recorridos/2026-12-24-el-encuentro-en-persona.md` **in Spanish** for the shared 019–022 walkthrough: that a family and the coach actually meet at the place and hour the app agreed on. Include what will look like a defect and is not: **the app cannot know whether the pool is open**, and **a home address does not carry to the next booking — the next one asks again**, which is the 004 precedent and not forgetfulness.

---

## Dependencies

```
T001 → T002–T004 (the gate, blocking)
     → T005 (the figures, blocking everything that reads them)
       → Phase 3 (US1) → Phase 4 (US2) → Phase 5 (US3)
                       → Phase 6 (US4), independent of US2/US3
       → Phase 7 (the charge), needs US1's entities
         → Phase 8 (measurement), needs everything built
           → Phase 9
```

**US1 is the MVP.** A calendar with free hours and a held booking is the feature;
US2 makes it honest, US3 makes it survivable, US4 fills it with hours.

## Parallel opportunities

- **Phase 3**: T006 and T010 and T020 and T026 (different files).
- **Phase 4**: T031 and T032.
- **Phase 5**: T038, T039 and T040.
- **Phase 7**: T049, T050 and T051.
- **Phase 9**: T067 and T068.

Measurement tasks (T052–T065) are **strictly sequential**: each edits production
and restores it.
