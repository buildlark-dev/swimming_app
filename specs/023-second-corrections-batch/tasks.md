---

description: "Task list for the second corrections batch"
---

# Tasks: The second corrections batch

**Input**: Design documents from `/specs/023-second-corrections-batch/`

**Tests**: Required. Principle III is non-negotiable and every behaviour here
reaches the swimmer.

**Organization**: By user story, in his priority order.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependencies)
- **[Story]**: US1–US7, matching spec.md

## Two standing rules for this batch

1. **Every control is measured.** Remove the behaviour, run the suite, name
   which test fell. A control that cannot be made to fire is reported as NOT
   MEASURED with its reason — never as passing.
2. **Every UI check asserts first that what it is about to inspect exists.**
   Feature 017 ended with a constitutional control that passed over a screen
   holding zero text fields, which is indistinguishable from passing because
   the code is right.

---

## Phase 1: Setup

- [X] T001 Record the baseline before touching anything: `flutter test`, `flutter analyze`, and `cd firebase; npm test`. Expected at the start of this batch: 3479 Dart tests passing with 1 skipped, analyze clean, 279 rules tests passing. A final count nobody can account for is tests that measure nothing.
- [X] T002 Read `docs/recorridos/2026-12-15-los-nueve-hallazgos-del-entrenador.md` and confirm each of the eight findings still reproduces on the current branch. Any that no longer does is struck from this batch **with the reason written down**, not silently dropped.

---

## Phase 2: Foundational (blocking)

**Purpose**: the walk cases this batch needs do not exist in the seed today, and
without them V1 and V3 cannot be walked at all.

- [X] T003 [P] Seed a swimmer whose category is **Iniciación** in `firebase/functions/tools/sembrar-emulador.js`. Precompetitivo survives the category bug by a coincidence of spelling, so every existing seeded swimmer is useless for proving it.
- [X] T004 [P] Seed an account that completed onboarding and **belongs to no community**, for V2. Today every seeded swimmer has a coach.
- [X] T005 [P] Seed an **adult** swimmer enrolled by the coach, with no date of birth, for V3 — that is the state every swimmer he enrols is in today.
- [X] T006 Confirm the seed still produces what feature 018 and 017 depended on. Adding cases must not move the counts those walks quote.

**Checkpoint**: the emulators can show every case this batch is about.

---

## Phase 3: User Story 1 — What he signs stays signed (Priority: P1) 🎯 MVP

**Goal**: approving a plan results in a stored approved state, from every screen
that offers approval, and a refusal says what refused it.

**Independent Test**: approve from «Ver Plan», leave, come back.

- [X] T007 [US1] Write the test that approval **lands in storage**, not on screen: approve, then read the plan back from the repository and assert its state. Reading the screen is what made this invisible for weeks.
- [X] T008 [US1] **CONTROL for T007**: keep the snackbar and remove the write. The storage test must fail while every screen-reading test keeps passing. **This is the sharpest control in the batch** — it reproduces exactly the condition that hid the bug.
- [X] T009 [US1] Persist the approval in `lib/ui/planes/pantalla_plan.dart`. The screen has no persistence callback at all today; it needs one, in the shape `cola_del_entrenador.dart:740` already uses, including the audit snapshot that feature 001 stores alongside.
- [X] T010 [US1] Pass that callback from **both** call sites: `lib/ui/hub/hub.dart:814` and `lib/ui/hub/planes_del_entrenador.dart:361`. Both build the same screen with `alEntregar` and no approval callback, which is why it failed from two places.
- [X] T011 [P] [US1] Write the test that the **generator queue path still works**. It persists today; fixing the other screen must not break it. Without this, a refactor that unified the two could take the working one down with it.
- [X] T012 [US1] Write the test that a refused approval **says what refused it** (FR-009), and that the plan stays in draft.
- [X] T013 [US1] **CONTROL for T012**: swallow the refusal and show nothing. The test fails. A button that does nothing and does not explain why is a defect whatever the cause.
- [X] T014 [US1] Fix the message. Today a successful local approval claims the plan is «aprobado … Queda bloqueado contra edición» while nothing was written — **it says the opposite of the truth**, which is worse than silence. The message must follow the write, not the intention.
- [X] T015 [US1] Record in `specs/023-second-corrections-batch/research.md` that FR-010 is **discharged**: the composite-repetition hypothesis was measured and refuted, and the real cause was found by refuting it. The spec required measuring, not believing, and the measurement is what paid.
- [X] T016 [US1] Run the full suite and confirm nothing else approved in memory. If another screen does the same, it belongs here, not in a later batch.

**Checkpoint**: he can sign, and what he signs is still signed tomorrow.

---

## Phase 4: User Story 2 — Whoever signs up can ask, whoever has no coach is told (Priority: P2)

**Goal**: a swimmer with a community and a complete record can ask; one without
a community is told plainly and cannot send.

**Independent Test**: two accounts, one in a community and one not.

- [X] T017 [P] [US2] Write the round-trip test over **all five** categories in `test/datos/`. It is already written and failing — it lives at `C:\Users\PC\AppData\Local\Temp\claude\s\374149065179\scratchpad\la_categoria_se_pierde.dart` and was kept out of the repo to leave the suite green. Move it in.
- [X] T018 [US2] **CONTROL for T017**: write the same test using **only Precompetitivo**. It passes against the broken code. That is the proof FR-003 needed: two of the five survive by a coincidence of spelling, so a one-category test measures nothing.
- [X] T019 [US2] Make reading accept both spellings in `lib/datos/serializacion.dart`, and document it **as a migration path with an end**, not as a permanent tolerance. Writing two spellings is what caused this; reading two forever would keep it alive.
- [X] T020 [US2] Settle which spelling is written, and check **every** writer agrees — the onboarding path, the coach's form, and the demo month. One fact, one spelling, is the whole point.
- [X] T021 [P] [US2] Write the test that an existing record stored in the old spelling **recovers its category without anyone re-entering it** (FR-002). This is what makes the fix cost him nothing.
- [X] T022 [US2] **CONTROL for T019**: read only the display spelling again. The five-category test fails, and it must fail on **three** categories, not one.
- [X] T023 [P] [US2] Write the test that a swimmer belonging to no community **cannot send** a request and is told no coach is reading yet.
- [X] T024 [US2] Write the second half: a swimmer **who does belong** can send. Without it, closing the door on everybody would pass.
- [X] T025 [US2] Change the gate in `lib/ui/peticion/peticion_del_nadador.dart:194` from `ficha == null` to the membership question. `lib/dominio/comunidad/membresia.dart` already has the vocabulary — `Pertenece`, `Esperando`, `NoHaPedido`, `LeDijeronQueNo` — and `Nadador` carries `comunidadId` and `pertenenciaTerminadaEn`.
- [X] T026 [US2] **The constitutional constraint, as a test**: the gate asks about **belonging, never about paying**. Principle VI says a lapsed subscription does not end a membership. Assert that a swimmer whose subscription has lapsed can still ask.
- [X] T027 [US2] **CONTROL for T025**: put `ficha == null` back. The no-community half fails and the with-community half keeps passing.
- [X] T028 [US2] Distinguish the states the sealed class already names. «No has pedido entrar» and «Te dijeron que no» are not the same message, and a swimmer who was refused should not be told to wait.
- [X] T029 [US2] Check what else reads `ficha == null` as «has a coach». This is the eleventh appearance of one fact with two homes; the cheapest moment to find the twelfth is now, while looking at it.
- [X] T030 [US2] Run the suite.

**Checkpoint**: nobody shouts into the void, and nobody with a coach is turned away.

---

## Phase 5: User Story 3 — An adult he enrols is not treated as a minor (Priority: P3)

**Goal**: the coach can record a swimmer's age, and an adult's plan is delivered.

**Independent Test**: enrol an adult, deliver a plan.

- [X] T031 [P] [US3] Write the test that an adult with a date of birth **is not held** by the consent gate.
- [X] T032 [US3] Write **the half that matters more**: a minor is still held. If this ever fails, nothing in this batch ships until it passes — it is Ley 1581 and principle V, not a nicety.
- [X] T033 [US3] Add the date of birth and the declaration of adulthood to `lib/ui/nadadores/pantalla_perfiles.dart`. Both fields already exist on `Nadador` and are already read by `lib/datos/firestore/consentimientos.dart`; only the form is missing.
- [X] T034 [US3] **CONTROL for T033**: remove the fields. An adult is held again, which is the exact state he reported.
- [X] T035 [US3] **CONTROL for T032**: make `edad.dart` lenient — answer «adult» when it knows nothing. A minor's plan is delivered and the test fails loudly. **The age rule is not what this batch fixes**; this control exists to prove nobody fixed it by weakening it.
- [X] T036 [US3] **Principle V**: make the erase and export paths carry `fechaNacimiento`. A new personal datum that the Ley 1581 rights do not reach makes those rights partial, and the plan flagged this rather than waving it through.
- [X] T037 [P] [US3] Write the test that erasing a swimmer erases her date of birth, and that exporting her data includes it.
- [X] T038 [US3] Check the server's own writes. `corregirPerfil` merges name and birth date on purpose so that correcting a name never wipes the coach's category; adding a field to the coach's form must not give it a second writer that disagrees.
- [X] T039 [US3] Run the suite.

**Checkpoint**: an adult trains without waiting for a guardian who does not exist, and a minor still waits.

---

## Phase 6: User Story 4 — A plan has somebody, or it can be removed (Priority: P4)

**Goal**: delivery requires a swimmer; any plan can be deleted with its cost shown.

**Independent Test**: deliver an unassigned plan; delete a delivered one.

- [X] T040 [P] [US4] Write the test that delivering a plan with no swimmer assigned **is refused**.
- [X] T041 [US4] Add the precondition in `lib/dominio/entidades/ciclo_vida_plan.dart`. Assignment is a separate entity written afterwards and nothing obliges it to exist; `lib/dominio/cuentas/permisos.dart:51` already knows this state exists and merely makes it invisible.
- [X] T042 [US4] **CONTROL for T041**: let delivery proceed with nobody. The test fails.
- [X] T043 [US4] Find the plans already published to nobody and decide, with him, what happens to them. They exist in his data today; T044 makes them removable.
- [X] T044 [US4] Change `sePuedeBorrar` in `lib/dominio/entidades/plan.dart` from a state question to a permission question.
- [X] T045 [US4] **The Firestore rule, which is the only part of this batch that touches security.** `firebase/firestore.rules:249` denies `delete` for approved and published plans, so the client cannot satisfy FR-012 alone. **Deleting is not editing**: the rule must allow removing a signed plan while continuing to forbid modifying one.
- [X] T046 [US4] **CONTROL for T045, and the one that protects feature 001**: loosen the rule so a signed plan can be *edited*, not only deleted. A rules test must fail. Without this, FR-012's change could repeal FR-025 of feature 001 unnoticed — and that FR is not ours to repeal.
- [X] T047 [P] [US4] Write the rules tests in `firebase/test/`: the coach can delete a signed plan; the coach cannot edit one; a swimmer can delete neither.
- [X] T048 [US4] Run the rules suite. **279 passing at the start of this batch, and none of them may turn red.**
- [X] T049 [US4] Write the deletion confirmation: how many sessions, whether it is delivered, whether she has recorded anything against it (FR-013).
- [X] T050 [US4] **CONTROL for T049**: remove the confirmation. Something is deleted with nothing shown.
- [X] T051 [P] [US4] Write the test that declining leaves everything untouched, **checked in the repository and not on the screen**.
- [X] T052 [US4] **Feature 017's sentence expires here.** `test/ui/macrociclo/lo_que_cuesta_se_dice_antes_test.dart` asserts both that the structure screen says mesocycles cannot be deleted one by one **and** that every plan of a macrocycle has `sePuedeBorrar` false. The second half is now false, the test fails, and its own message says to remove the sentence. **Do what the message says**; it is the design working.
- [X] T053 [US4] Check nothing else in the app still promises that plans cannot be deleted. A warning that outlives its truth is a lie the app tells.
- [X] T054 [US4] He chose this knowing it can leave a swimmer without the plan she was following, after being told so. **Record that in the code**, next to the deletion, so the next person does not read it as an oversight.
- [X] T055 [US4] Run the suite.

**Checkpoint**: no plan belongs to nobody, and nothing is deleted blind.

---

## Phase 7: User Story 5 — The app warns instead of refusing, with his paces (Priority: P5)

**Goal**: a 60-minute precompetitive session generates, and a session that does
not fit is warned about rather than refused.

**Independent Test**: ask for Precompetitivo at 60 minutes.

- [X] T056 [P] [US5] Write the test that a 60-minute precompetitive request **generates**. It is refused today.
- [X] T057 [US5] Put his five confirmed paces into `lib/dominio/generacion/ritmos.dart`: Iniciación 25, Tecnificación 35, Precompetitivo 50, Competitivo 65, Alto Rendimiento 75.
- [X] T058 [US5] Write **his sentence, in his words**, where those numbers live: «Las sesiones llevan ese tiempo de nado efectivo, lo demás es el tiempo de explicación». Without it the next reader will think 36 minutes for a 60-minute session is a bug. Record that he confirmed the table on 2026-12-15 and that the two ends were checked against the pool.
- [X] T059 [US5] **CONTROL for T057**: revert one pace. The minutes a warning quotes change, and a test that asserts the quoted number fails.
- [X] T060 [US5] Turn the volume check in `lib/dominio/generacion/validacion_peticion.dart:202` from a blocking impediment into a warning (FR-015).
- [X] T061 [US5] **CONTROL for T060**: make it block again. The 60-minute test fails. This is the change that actually unblocks him.
- [X] T062 [P] [US5] Write the test that the warning says **how much volume fits** in the declared minutes, not only that the minimum does not (FR-016).
- [X] T063 [US5] Record on the plan that it was generated past the warning (FR-017), in the shape the generator already uses for assumptions.
- [X] T064 [US5] Add the pool length to the estimate at **2% slower for 50 m**, declared as an assumption of ours in the same voice as the pace.
- [X] T065 [US5] Write next to it that this makes a 50 m pool ask for **more** minutes, not fewer, and that it is under a minute on a 36-minute session. He asked for it after being told; the note is so nobody later reads it as a mistake or as the thing that unblocked the 60 minutes.
- [X] T066 [P] [US5] Write the test that the pool changes the estimate, and that the change is small. A factor nobody can feel is a factor nobody will maintain correctly.
- [X] T067 [US5] Run the suite.

**Checkpoint**: the app advises and he decides.

---

## Phase 8: User Story 6 — The swimmer says when she competes (Priority: P6)

**Goal**: an exact competition date, with the shortcuts kept.

**Independent Test**: request a plan for a competition six weeks away.

- [X] T068 [P] [US6] Write the test that a swimmer can give an exact date none of the four shortcuts covers.
- [X] T069 [US6] Add the day picker to `lib/ui/peticion/peticion_del_nadador.dart:462`, beside the four shortcuts. **No model change is needed**: `fechaDeCompetencia` is already a `DateTime?` and already carries any date — which makes this the cheapest of the eight.
- [X] T070 [US6] **CONTROL for T069**: remove the exact-date control. The six-week request has nowhere to go, which is his finding exactly: «deja al nadador sin opciones».
- [X] T071 [P] [US6] Write the test that the four shortcuts still work and «No lo sé» still works. A new control that quietly replaced them would pass a test that only checked the new one.
- [X] T072 [US6] Check what the coach sees when she gives an odd date. His queue reads `respuestas.fechaDeCompetencia` and formats it; a date far out or in the past must not break that screen.
- [X] T073 [US6] Run the suite.

**Checkpoint**: her competition is whatever day it is.

---

## Phase 9: User Story 7 — Onboarding does not hide its own button (Priority: P7)

**Goal**: «Continuar» is reachable after the date picker closes.

**Independent Test**: walk onboarding on the web and on the phone, entering the
date through the edit button.

- [X] T074 [US7] **Reproduce it first.** `lib/ui/alta/pantalla_alta.dart:90` has the shape that should prevent this — `Expanded` with the scroll inside and the button outside — so the cause is not visible by reading. He hit it entering through the **edit button**, which is the detail that narrows where to look.
- [X] T075 [US7] If it does not reproduce, **say so** and close it as not reproduced. Do not change layout that reads correctly on the strength of a description.
- [X] T076 [US7] Fix it once reproduced, and write a test that fails against the broken version.
- [X] T077 [US7] **CONTROL for T076**: restore the broken condition. The test fails. If no condition can be restored because the fix was a guess, this is reported as NOT MEASURED.
- [X] T078 [US7] Walk the whole of onboarding, on web and on the Pixel 7. This is the screen that decides whether somebody ever becomes a user.

**Checkpoint**: a stranger can finish signing up.

---

## Phase 10: Polish and walks

- [X] T079 `flutter analyze`, clean.
- [X] T080 `flutter test`, and **account for the change from the 3479 baseline one group at a time**. A jump nobody can explain is tests that measure nothing.
- [X] T081 `cd firebase; npm test` — 279 plus the new deletion rules tests, none of the 279 red.
- [X] T082 **The audit of every declared control, by name.** Twelve were declared in plan.md. Each is reported as fired, or as **NOT MEASURED with its reason**. Feature 017 closed at seven of eleven and named the four; this batch reports the same way, whatever the number turns out to be.
- [X] T083 Walk the PWA against the emulators: quickstart V1 to V9.
- [X] T084 Walk the Pixel 7: V1, V2, V8 and V9 at minimum — the swimmer's screens and onboarding, which are where a phone differs most.
- [X] T085 Update `docs/ROADMAP.md`: this batch's row, and strike the two items it resolves from the 017 findings list.
- [X] T086 Write the walk in `docs/recorridos/`, in Spanish, with what was found and what was not.
- [X] T087 Write the PR body in `specs/023-second-corrections-batch/pr.md`, in English.
- [ ] T088 **His own walk and findings.** Hand the batch to him to walk and test himself, collect what he reports in **his words first**, and sort each one in the open: what is this batch's goes in this branch, what belongs elsewhere goes to the roadmap with its reason. This is the task that found all nine of these. It closes when he says it closes.

---

## Dependencies & Execution Order

- **Phase 1 (Setup)**: no dependencies.
- **Phase 2 (Foundational)**: blocks the walks for US2 and US3; the unit work of every story can start without it.
- **US1 (P1)**: independent. **It is the MVP** — nothing else he does lands until signing persists.
- **US2 (P2)**: independent of US1.
- **US3 (P3)**: independent.
- **US4 (P4)**: independent, and **it is the one that expires a feature 017 test** (T052). It also carries the only rules change.
- **US5 (P5)**, **US6 (P6)**, **US7 (P7)**: independent of everything above.
- **Phase 10**: after whichever stories ship.

### Parallel opportunities

All tasks marked [P] touch different files. Across stories: US2, US3, US5 and
US6 touch four disjoint areas — serialisation and the swimmer's screen, the
coach's form, the generator's validation, and the swimmer's request — so they
can proceed at once. **US1 and US4 both touch the plan's lifecycle** and should
not.

## Implementation strategy

**US1 first and alone.** It is a two-line fix with a four-task test harness
around it, and until it ships every approval he makes is a lie the app tells
him. Ship it, let him confirm it on his own data, and only then continue.

Then US2, which is the other half of the app being unusable: a swimmer who
cannot ask and a stranger who asks nobody.

US4 last of the substantial ones, because it carries the rules change and the
one control that protects an older feature from being quietly repealed.

---

## Phase 10: What his own walk found (added after the implement)

He walked the deployed batch from his phone on 2026-12-16 and reported twelve
findings, written in his words first in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`. Six are this
batch's own: a finding about what 023 just changed is not new work, it is 023
not being finished. The other six went to features of their own, with their
reason, as T088 requires.

Same rules as the rest of this batch: every control is **measured** by removing
the behaviour and naming which test falls, and every UI test asserts first that
what it is about to look at exists.

- [X] A1 [US1] **A plan is read with its sessions before it is shown** (his finding 8). `listar()` in `lib/datos/firestore/repositorios_firestore.dart` builds each plan from its document and never reads the `sesiones` subcollection, so every plan on the list arrives with none. `obtener(id)` **does** read them. The detail screen is opened from `lib/ui/hub/planes_del_entrenador.dart` with the list's copy, so it says «0 m» and «0 sesiones» of a plan that has twelve. Load the plan by id when the detail is opened, the way `lib/ui/analisis/lectura_de_un_nadador.dart` already does. Do **not** make `listar()` read sessions: the list shows many plans and needs none of them, and that would be one extra read per row.
- [X] A2 [US1] **Control for A1**: open the detail with the list's copy again → the test that counts sessions on screen must fall. Without it, a test that reads «0 sesiones» and a test that reads «12 sesiones» are indistinguishable from each other.
- [X] A3 [US1] **My own fix was half of one.** The deletion confirmation was corrected on 2026-12-15 to stop claiming a count it did not have. That was the symptom; A1 is the cause. Once a plan is loaded with its sessions, revisit `_queSePierde` in `lib/ui/hub/planes_del_entrenador.dart` so it names the real number where it is known, and keep saying «con sus sesiones» where it is not.
- [X] A4 [US1] **Approving twice must not approve twice** (his finding 6). From the coach's queue a request can be approved again after it has been answered, and each press creates another plan. The state moves from «Solicitudes» to «Ya respondidas» and the screen still offers both buttons. Measure first **where** the duplicate is created — the petition's state, or the plan write — then close it there, not on the button.
- [X] A5 [US1] **The screen reads back what it just wrote** (his finding 7). Approving lands in storage and the app shows it only after being closed and reopened. US1 made the write real and left the read stale. Check whether delivering and deleting share the gap.
- [X] A6 [US2] **The gate's own advice has to lead somewhere** (his finding 4). The text this batch added tells a swimmer with no community to look for her group from Ajustes. Asking to join says nothing back, and nothing shows the request is pending. A door that names a path owes the path an answer.
- [X] A7 [US3] **An adult he enrols is still held by the consent gate** (his finding 9). **Measure before changing anything**: the date of birth is written and read in the same shape (`AAAA-MM-DD` → `DateTime.tryParse`) and the age rule lives in one place, so either her record has no date — the record predates US3, and it is data, not code — or it has one and the gate does not look at it, and US3 is half done. Open her record first and say which it is. **A third possibility turned up while measuring A5, and it is the likely one**: nobody passes `conConsentimiento` to `PantallaPlan` — neither the hub's `_revisarPlan` nor the list's `_abrir` — and its default is the empty set, chosen fail-closed on purpose. So the delivery dialog marks *everybody* as lacking consent, adult or child, before the server is ever asked. Her date of birth may be beside the point.
- [X] A8 **Sort his finding 10 by measurement, not by argument.** «Empezar un macrociclo» refuses with «completar ficha (Prueba y Estilo Objetivo)». If her record **has** both and the gate still refuses, it is the reading defect US2 closed for the category coming out through another field, and it belongs in this batch. If it **has neither**, the gate is telling the truth and the flow is what is wrong — «start» should take him to define them — and it belongs with findings 5 and 11, outside this batch. Record the measurement either way.
