---

description: "Task list for feature 024 — The plan can be read before it is signed"
---

# Tasks: The plan can be read before it is signed

**Input**: Design documents from `/specs/024-read-the-plan-before-signing/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md) (including its «Amended after planning» section), [research.md](research.md), [data-model.md](data-model.md), [contracts/ui.md](contracts/ui.md), [quickstart.md](quickstart.md)

**Tests**: Included and **not optional**. This project measures every control by
removing the behaviour and watching a named test fall; a feature whose controls
are not measured is not finished here. Phase 7 is that measurement and it is a
phase of its own, not polish.

**Organization**: Tasks are grouped by user story so each can be implemented and
tested independently.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story the task belongs to
- Exact file paths are in every task

## Path Conventions

Flutter project. Code in `lib/` (dominio / datos / ui), tests in `test/`
mirroring `lib/`, Firestore rules in `firebase/`. Visible vocabulary is Spanish;
what is published to GitHub is English; walks go in `docs/recorridos/` in
Spanish.

## What no task in this list may do

Read this before starting. Each of these was closed or reserved by an earlier
feature, and re-opening one is the most likely way this feature does damage:

- **Do not touch reading a plan by identifier.** Feature 023 closed it as tasks
  A1 and A3. Every count on these screens is already true.
- **Do not let an answered request be answered again.** Feature 023 closed it as
  task A4.
- **Do not loosen the macrocycle gate** (FR-014). It refuses because the fields
  are genuinely absent, which 023 measured.
- **Do not offer to delete a mesocycle of a macrocycle.** `sePuedeBorrar` is
  false there, and test T049 of feature 017 is waiting for the day that changes.
- **Do not offer to edit a signed plan** (FR-007). The server refuses it.
- **Do not absorb the derivation's missing week.** It belongs to feature 009.
- **Do not write a second session renderer.** See Phase 2.

---

## Phase 1: Setup

**Purpose**: Know what the numbers were, so the end can be compared to something.

- [X] T001 Record the branch-point baseline in `specs/024-read-the-plan-before-signing/research.md` under a new «Baseline measured» heading: run `flutter analyze`, `flutter test` and `cd firebase; npm test`, and write the three results verbatim. Expected: analyze clean, 3566 passing / 1 skipped, rules 284 / 284.
- [X] T002 [P] Read `lib/ui/nadador/sesion_en_lectura.dart` end to end, including its header, before writing any code. It is the file Phase 2 changes and its header already states FR-007's rule; the header is also the record of a duplication this project already refused once.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Make the existing session view openable by the coach. Every user
story opens a session, so nothing else can start until this is done.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

**⚠️ AND**: a task here that creates a new session widget is wrong. The whole
point of this phase is that `SesionEnLectura` already renders a session
read-only — parts, series through the coach's notation renderer, metres,
objective, zone explanations — and a second renderer would be the one place
where the coach's notation could start reading differently from the swimmer's.

- [X] T003 In `lib/ui/nadador/sesion_en_lectura.dart`, give `SesionEnLectura` a way to say whose session it is, so the coach is not told «Tu sesión del …». Add a parameter for the title (default unchanged, so the swimmer's screens keep their exact wording and no existing test moves). Do not touch the body, the parts, or `ParteDeSesion`.
- [X] T004 In `lib/ui/nadador/sesion_en_lectura.dart`, add a second way to open it, superimposed over what is underneath rather than pushed as a page, alongside the existing `static abrir`. Keep `abrir` exactly as it is: the swimmer's screens use it and this feature does not change her journey. **Note for whoever runs this**: research.md decision 2 records that a pushed route would also have preserved the caller's scroll position; the overlay is here because he asked for «un widget superpuesto», not because pushing is broken. Do not write a comment claiming otherwise.
- [X] T005 [P] In `test/ui/nadador/`, add a test that the swimmer's existing opening is unchanged — her title still reads «Tu sesión …» and `sesion-en-lectura` still holds her session's contents. This is the guard that Phase 2 did not alter her journey while generalising it for him.

**Checkpoint**: the session view can be opened by either reader, and the
swimmer's screens are provably untouched.

---

## Phase 3: User Story 1 — He sees the sessions before he signs (Priority: P1) 🎯 MVP

**Goal**: From a generated macrocycle awaiting signature, and from a single plan,
he can open any session and read what the generator wrote, before signing.

**Independent Test**: Ask for a macrocycle, reach the review, open a session from
the structure, confirm the generator's content is on screen, dismiss it, and land
back on the same mesocycle still expanded. Testable without US2, US3 and US4.

### Tests for User Story 1 ⚠️

> Write these first and watch them fail before implementing.

- [X] T006 [P] [US1] In `test/ui/macrociclo/revisar_macrociclo_test.dart`, add tests for the hierarchy on a mesocycle card: `sesiones-mesociclo-$i` exists and starts collapsed; expanding it lists `microciclo-$i-$j` for every microcycle and `sesion-$i-$j-$k` under each; tapping a session opens it. **Assert the session's contents with `find.descendant` inside the `sesion-en-lectura` key, never against the whole screen** — `'N sesiones'` is already printed by `resumen-mesociclo-$i`, so matching that text proves nothing about the hierarchy. Assert first that what the test is about to look at exists (the 017 rule).
- [X] T007 [P] [US1] In `test/ui/macrociclo/revisar_macrociclo_test.dart`, add a test that the sessions the expansion lists equal the count `resumen-mesociclo-$i` already prints. Assert the equality; do not trust it.
- [X] T008 [P] [US1] In a new `test/ui/planes/las_sesiones_se_pueden_abrir_test.dart`, add tests for the hierarchy on a single plan: each microcycle lists `sesion-de-microciclo-$id-$k` for its sessions, and a microcycle with none shows `microciclo-sin-sesiones-$id`. Use `test/ui/hub/ayuda_hub.dart`'s `planDePrueba` and `sesionDePrueba`.
- [X] T009 [P] [US1] In `test/ui/planes/las_sesiones_se_pueden_abrir_test.dart`, add a test for FR-009: with no session opened, `no-ha-visto-las-sesiones` is present **and signing still works**; once a session has been opened, the notice is gone. **Find the signing control by type, never by the text «Aprobar»** — while signing the label reads «Firmando…», and a test that searched for «Aprobar» passed with 023's lock removed.

### Implementation for User Story 1

- [X] T010 [US1] In `lib/ui/macrociclo/revisar_macrociclo.dart`, give `_Mesociclo` a second `ExpansionTile` keyed `sesiones-mesociclo-$indice`, beside the existing `auditoria-mesociclo-$indice`. Inside it, list the plan's microcycles keyed `microciclo-$indice-$j`, each naming the microcycle (`Microciclo.nombre`) and how many sessions it holds, and under each microcycle its sessions keyed `sesion-$indice-$j-$k`. **Take the sessions from `plan.sesionesDe(microciclo.id)`** — the existing single mapping. Never filter `plan.sesiones` by hand.
- [X] T011 [US1] In `lib/ui/macrociclo/revisar_macrociclo.dart`, make each `sesion-$indice-$j-$k` open the session superimposed, passing the plan's `faseAtr` so each part can explain itself, and a title that names the session rather than calling it «tuya».
- [X] T012 [US1] In `lib/ui/planes/pantalla_plan.dart`, make `_Microciclos` list each microcycle's sessions keyed `sesion-de-microciclo-$id-$k` from `plan.sesionesDe(microciclo.id)`, each opening the session superimposed. Where a microcycle holds none, show `microciclo-sin-sesiones-$id`. Keep the existing per-microcycle count line.
- [X] T013 [US1] In `lib/ui/planes/pantalla_plan.dart`, track whether he has opened any session of this plan and show `no-ha-visto-las-sesiones` while he has not, beside the signing control. **It must not disable signing** (FR-009): the decision stays his and the notice is the whole intervention.
- [X] T014 [US1] In `lib/ui/macrociclo/revisar_macrociclo.dart`, show the same `no-ha-visto-las-sesiones` notice beside the macrocycle's signing control, on the same terms. Use the same key and the same wording as T013 — two wordings for one statement is the defect this project keeps closing.

**Checkpoint**: he can read any session of a macrocycle or of a plan before
signing it, and the screen has told him when he has read none.

---

## Phase 4: User Story 2 — The sessions are still there after delivery (Priority: P1)

**Goal**: A delivered macrocycle is still readable down to the session from the
swimmer's record, and a read that fails says so instead of looking like an answer.

**Independent Test**: Seed a delivered macrocycle, open the swimmer's record,
reach a session. Then make one mesocycle fail to read and confirm the screen says
so rather than listing one fewer. Testable without US1's own tests passing,
though it shares US1's screen.

**Note**: there is **no new navigation in this story.**
`lib/ui/nadadores/pantalla_perfiles.dart` already has «Ver su macrociclo» and
`hub._verSuMacrociclo` already reads the macrocycle and each mesocycle by
identifier, so US1's work surfaces here by itself. What this story adds is FR-008,
and both halves are live defects found in Phase 0.

### Tests for User Story 2 ⚠️

- [X] T015 [P] [US2] In a new `test/ui/hub/lo_entregado_se_sigue_leyendo_test.dart`, add tests for reading a delivered macrocycle: a swimmer with one reaches a session from her record, and the session offers no way to alter it (FR-007). Assert first that «Ver su macrociclo» exists before tapping it.
- [X] T016 [P] [US2] In `test/ui/hub/lo_entregado_se_sigue_leyendo_test.dart`, add a test for the dropped mesocycle: with a macrocycle of four mesocycles where the second fails to read, the screen shows `no-se-pudo-leer-mesociclo-1` and **does not** show three mesocycles numbered one to three. This is the sharper of the two defects — it does not hide a failure, it produces a plausible wrong answer.
- [X] T017 [P] [US2] In `test/ui/hub/lo_entregado_se_sigue_leyendo_test.dart`, add a test for the macrocycle that fails to read: the button says what happened rather than doing nothing. Today a tap on it is indistinguishable from a tap that did not register.
- [X] T018 [P] [US2] In `test/ui/hub/lo_entregado_se_sigue_leyendo_test.dart`, add a test that a swimmer with no macrocycle is told she has none, and that this message is distinct from «could not be read» (FR-008, and the spec's scenario 2).

> **Nota de ejecución.** T015–T018 no están en
> `test/ui/hub/lo_entregado_se_sigue_leyendo_test.dart`: ese archivo se
> escribió y se borró. `montarHub` nunca pone `firestore`, y `hub.dart`
> deja `alVerSuMacrociclo` en null sin él, así que el botón «Ver su
> macrociclo» no se puede construir en una prueba del HUB y la ruta no se
> puede conducir. Lo que miden esas cuatro tareas está medido donde cada
> defecto vive: `test/dominio/macrociclo/leer_los_mesociclos_test.dart` y
> `test/ui/macrociclo/las_sesiones_del_macrociclo_test.dart`. Las tres
> líneas nuevas del HUB quedan SIN MEDIR, y la razón es el banco de
> pruebas, no una elección. Está escrito en research.md, hallazgo 10.

### Implementation for User Story 2

- [X] T019 [US2] In `lib/ui/hub/hub.dart`, fix `_verSuMacrociclo`: stop dropping a mesocycle that fails to read (`if (plan != null) mesociclos.add(plan)`) and stop returning silently when the macrocycle itself does not load (`if (macrociclo == null) return;`). Carry which mesocycles failed through to the screen so it can say so. **Do not change how the reading is done** — that is 023's task A1 and it is correct; change only what happens when it fails.
- [X] T020 [US2] In `lib/ui/macrociclo/revisar_macrociclo.dart`, render the two states FR-008 distinguishes: `sin-sesiones-mesociclo-$indice` when the mesocycle was read and holds none, and `no-se-pudo-leer-mesociclo-$indice` when it failed. **These two must never be interchangeable** — that interchangeability is the defect FR-008 was written for.

**Checkpoint**: a delivered macrocycle reads down to the session, and no failure
wears the face of an answer.

---

## Phase 5: User Story 3 — A requested plan is detailed before he answers (Priority: P2)

**Goal**: The queue lays the drafted plan out so he can read it before approving
or rejecting.

**Independent Test**: Seed a waiting request, open it, reach a session from the
listing. Testable without US1, US2 and US4.

**Note on the levels**: the draft is rendered as **phase → microcycles →
sessions**, with **no mesocycle level**. A plan drafted from a request has
`macrocicloId == null` — the entity's own comment says it «va por su cuenta» — so
a mesocycle level there would be the screen asserting a level of the methodology
that does not exist. This narrows US3's scenario 1 and is recorded at the end of
spec.md and in research.md decision 4. Do not re-decide it.

### Tests for User Story 3 ⚠️

- [X] T021 [P] [US3] In `test/ui/hub/cola_del_entrenador_test.dart`, add a test that a waiting request lays the draft out as its phase, its microcycles and their sessions, and that tapping a session opens it. Assert the session's contents inside `sesion-en-lectura` with `find.descendant`, not against the whole screen — the card already prints `'N sesiones'`.
- [X] T022 [P] [US3] In `test/ui/hub/cola_del_entrenador_test.dart`, add a test that **an already-answered request still shows its draft and still cannot be answered again**. Feature 023 closed re-answering as task A4 and this story must not reopen it: assert both that the draft is readable and that `peticion-ya-respondida` is shown with the answering controls off.
- [X] T023 [P] [US3] In `test/ui/hub/cola_del_entrenador_test.dart`, add a test that a request the generator could not fulfil still shows `no-se-puede-generar` with its summary and no hierarchy — there is no plan to detail.

### Implementation for User Story 3

- [X] T024 [US3] In `lib/ui/hub/cola_del_entrenador.dart`, extend the draft card under `borrador-de-la-peticion` to render the plan's phase, its microcycles and their sessions, reusing whatever T012 produced for `pantalla_plan.dart` rather than writing a second layout. The screen's own comment already states the principle — that showing a reduced version here would make approving from the queue mean approving with less information than approving from the editor — and that principle was applied to the audit table and never to the plan's contents.
- [X] T025 [US3] In `lib/ui/hub/cola_del_entrenador.dart`, keep the existing `auditoria-del-borrador` table exactly where it is and exactly as it is. The hierarchy is added beside it, not in place of it.

**Checkpoint**: he can read what he is approving, and an answered request is still
read-only.

---

## Phase 6: User Story 4 — The refusal to start a macrocycle leads somewhere (Priority: P2)

**Goal**: Starting a macrocycle for a swimmer whose record lacks the event and the
target style asks for them there, and on saving, continues the macrocycle he was
starting.

**Independent Test**: With a swimmer missing both fields, start a macrocycle,
supply them, confirm the macrocycle proceeds. Testable on its own.

**This story is last because it carries the feature's only structural
obstacle**: `_fichaDelMacrociclo` derives from `widget.ficha`, which the screen
cannot change. To continue after the fields are filled, `PantallaEstructura` must
hold the updated record in its own state.

**And a path already exists to follow rather than invent.** When he arrives from
the generator, `desdeElGenerador` supplies the two fields as a fallback and
`_fichaDelMacrociclo` merges them, which is why the refusal never fires on that
route. Extend that merge's shape; do not add a second mechanism. Note its
existing limit, which a test guards: nothing else of the request may reach those
two fields.

### Tests for User Story 4 ⚠️

- [ ] T026 [P] [US4] In a new `test/ui/macrociclo/la_negativa_lleva_a_alguna_parte_test.dart`, add tests for the refusal's exit: with a record missing both fields, `estructura-faltas` is shown **and** `completar-la-ficha` is offered; supplying the fields and confirming with `guardar-y-seguir` leaves the screen showing the structure rather than the notice.
- [ ] T027 [P] [US4] In `test/ui/macrociclo/la_negativa_lleva_a_alguna_parte_test.dart`, add a test that the fields were actually saved to the record — **read the record back from the repository; do not infer it from the screen**.
- [ ] T028 [P] [US4] In `test/ui/macrociclo/la_negativa_lleva_a_alguna_parte_test.dart`, add a test that declining leaves the record unchanged and starts nothing (FR-012), again by reading the record back.
- [ ] T029 [P] [US4] In `test/ui/macrociclo/la_negativa_lleva_a_alguna_parte_test.dart`, add a test that a complete record is asked for nothing: `estructura-faltas` and `completar-la-ficha` are both absent, and the structure is shown straight away.
- [ ] T030 [P] [US4] In `test/ui/macrociclo/la_negativa_lleva_a_alguna_parte_test.dart`, add a test that a record missing something **else** has that named too — the answer comes from `faltasParaElMacrociclo` and not from a list written for this screen (FR-013, and the spec's scenario 5).

### Implementation for User Story 4

- [ ] T031 [US4] In `lib/ui/macrociclo/estructura.dart`, let `_PantallaEstructuraState` hold the record it is working with, seeded from `widget.ficha`, so filling the fields can change what `_fichaDelMacrociclo` derives from. This is the structural change the whole story rests on; everything else in this phase is wiring on top of it.
- [ ] T032 [US4] In `lib/ui/macrociclo/estructura.dart`, add to the existing `estructura-faltas` notice an action keyed `completar-la-ficha` that collects the missing fields and a confirmation keyed `guardar-y-seguir` that saves them to the record and lets the screen continue into the structure. **Keep `_faltas` reading from `faltasParaElMacrociclo`** (FR-013 — it already does, and must still) and **do not loosen the gate** (FR-014): the fields are genuinely absent, which 023 measured, and a macrocycle over a missing target would be a skeleton built on a hole with his signature on it. Reuse the fields as `lib/ui/nadadores/pantalla_perfiles.dart` collects them, rather than writing new inputs with their own validation.

**Checkpoint**: all four stories work, each independently.

---

## Phase 7: Measurement — every control removed, and what fell written down

**Purpose**: Prove each control is doing something. **This is not polish and it
does not get skipped.** Each task below removes a behaviour, runs the named test,
and records which test fell in
`specs/024-read-the-plan-before-signing/research.md`.

**A control whose removal breaks nothing is reported as NOT MEASURED, with the
reason.** It is not quietly marked done. Feature 023 found two of its own tests
measuring a label instead of a behaviour, and this phase is why.

- [ ] T033 Measure the hierarchy on a mesocycle: remove the `sesiones-mesociclo-$i` expansion from `lib/ui/macrociclo/revisar_macrociclo.dart` and confirm a US1 test falls. Record the test's name.
- [ ] T034 Measure FR-003's overlay: in `lib/ui/nadador/sesion_en_lectura.dart`, replace the superimposed opening with a pushed route and run the FR-003 test. **Expected result: nothing falls.** A pushed route also preserves the caller's position, as research.md decision 2 records. **Report this control NOT MEASURED with that reason — do not invent a failure and do not weaken the test until it fails.** If something does fall, write down what, because that would contradict the research.
- [ ] T035 Measure FR-008 on the review screen: in `lib/ui/macrociclo/revisar_macrociclo.dart`, make `sin-sesiones-mesociclo-$i` and `no-se-pudo-leer-mesociclo-$i` render the same message and confirm a US2 test falls. If none falls, the distinction is decorative and the test is wrong, not the code.
- [ ] T036 Measure the dropped mesocycle: restore `if (plan != null) mesociclos.add(plan)` in `lib/ui/hub/hub.dart` and confirm T016's test falls.
- [ ] T037 Measure the silent macrocycle: restore `if (macrociclo == null) return;` in `lib/ui/hub/hub.dart` and confirm T017's test falls.
- [ ] T038 Measure the FR-009 notice: remove `no-ha-visto-las-sesiones` from `lib/ui/planes/pantalla_plan.dart` and `lib/ui/macrociclo/revisar_macrociclo.dart`, and confirm T009's test falls. **Check while doing this that the test finds the signing control by type and not by the text «Aprobar»**; if it matches the label, fix the test — that exact mistake passed with 023's lock removed.
- [ ] T039 Measure that signing stays possible: in `lib/ui/planes/pantalla_plan.dart`, disable the signing control while no session has been opened, and confirm a test falls saying he can still sign. FR-009's two halves pull in opposite directions on purpose; both need measuring.
- [ ] T040 Measure read-only on a signed plan: in `lib/ui/nadador/sesion_en_lectura.dart`, add any edit affordance to a session opened from a signed or delivered plan and confirm a test falls (FR-007).
- [ ] T041 Measure that the gate reads the single rule: in `lib/ui/macrociclo/estructura.dart`, replace `faltasParaElMacrociclo(_fichaDelMacrociclo)` with a list written inline and confirm T030's test falls. **Note for whoever runs this: this control passed before the feature started.** The measurement proves the property is *preserved*, not that it was built. Record it that way.
- [ ] T042 Measure that the gate was not loosened: let the macrocycle start with the two fields absent and confirm a test falls (FR-014). Then restore it, and verify `test/dominio/macrociclo/por_que_se_niega_el_macrociclo_test.dart` from 023 still passes untouched.

**Checkpoint**: every control has either a test that falls or a written reason why
it does not.

---

## Phase 8: Closing

- [ ] T043 Run the full suite and compare against T001's baseline: `flutter analyze` clean, `flutter test` **above 3566**, and `cd firebase; npm test` at **284 or above with no prohibition inverted**. This feature touches no rule, so a rules count that moved means something nobody asked for happened — stop and find out what rather than recording the new number.
- [ ] T044 Walk his own route on the device: **Generar → El Macrociclo → Pedir el Macrociclo → Aprobar** with every session read first, then **Ver Plan → Nadadores → Ver su macrociclo**, then **Ver Plan → Nadadores → Empezar un macrociclo** with an incomplete record. Write it up in `docs/recorridos/`, in Spanish, as every walk is.
- [ ] T045 [P] Write the measurement results into `specs/024-read-the-plan-before-signing/research.md` under a «What measuring produced» heading: every control, what fell, and the reason for anything reported NOT MEASURED.
- [ ] T046 [P] Update the 024 row in `docs/ROADMAP.md` with what was delivered and the final test counts. The row currently reads «Spec written».
- [ ] T047 Write `specs/024-read-the-plan-before-signing/pr.md` for the pull request body, in English. **Do not open the PR**: he says when.

---

## Dependencies & Execution Order

### Phase dependencies

- **Phase 1 (Setup)**: no dependencies.
- **Phase 2 (Foundational)**: depends on Phase 1. **BLOCKS every user story** —
  all four open a session.
- **Phase 3–6 (user stories)**: all depend on Phase 2.
- **Phase 7 (Measurement)**: depends on the stories whose controls it removes.
  T033–T035 and T038–T040 need Phase 3; T036–T037 need Phase 4; T041–T042 need
  Phase 6.
- **Phase 8 (Closing)**: depends on everything.

### User story dependencies

- **US1 (P1)**: after Phase 2. No dependency on another story.
- **US2 (P1)**: after Phase 2. **Shares a screen with US1** —
  `revisar_macrociclo.dart` — so the two are not safely parallel in one working
  copy even though each is independently testable. US1 first.
- **US3 (P2)**: after Phase 2. T024 reuses what T012 produced, so it wants US1
  done first; it is otherwise independent.
- **US4 (P2)**: after Phase 2. Fully independent of the other three — a different
  screen, a different concern. It is last only because of its structural
  obstacle, not because anything blocks it.

### Within each story

- Tests first, and watched failing, before the implementation they describe.
- On the review screen: the hierarchy (T010) before the opening (T011).
- In US4: the state change (T031) before the action (T032).

### Parallel opportunities

- T002 runs beside T001.
- Within each story, every test task marked [P] can be written together: they are
  separate expectations, mostly in separate files.
- **Across stories, the honest answer is mostly no.** US1 and US2 share
  `revisar_macrociclo.dart`; US1 and US3 share the microcycle layout. **US4 is
  the real parallel opportunity** — `estructura.dart` and
  `pantalla_perfiles.dart` are touched by nothing else in this feature.
- T045 and T046 run together at the end.

---

## Parallel Example: User Story 1's tests

```bash
# Write these four together, then watch all four fail:
Task: "T006 hierarchy on a mesocycle card in test/ui/macrociclo/revisar_macrociclo_test.dart"
Task: "T007 the listed sessions equal the printed count, same file"
Task: "T008 hierarchy on a single plan in test/ui/planes/las_sesiones_se_pueden_abrir_test.dart"
Task: "T009 the FR-009 notice, and signing still possible, same file"
```

---

## Implementation Strategy

### MVP (User Story 1 only)

1. Phase 1 — baseline.
2. Phase 2 — the session opens for him. **Blocks everything.**
3. Phase 3 — US1.
4. **Stop and validate**: he can read a session before signing it. That is the
   finding with no recovery, and it is closed at this point.

### Incremental delivery

1. Setup + Foundational → the session view serves both readers.
2. + US1 → **the signature is no longer blind** (MVP).
3. + US2 → and it stays readable after delivery, with no failure disguised as an
   answer.
4. + US3 → and a requested plan is readable before it is answered.
5. + US4 → and the refusal to start leads somewhere.

Each step is a complete journey of his, and none breaks the one before.

### If the work is split

US4 is the only piece safely worked in parallel with the rest, and only after
Phase 2. Everything else converges on two files.

---

## Notes

- `[P]` means a different file and no dependency on unfinished work.
- Commit after each task or logical group. One PR for this feature, opened when
  he says, and it stays open until the feature is complete.
- Every UI test asserts that what it is about to look at exists, before looking
  at it. That is the 017 rule and it is not optional.
- Assertions about a session's contents go inside the `sesion-en-lectura` key
  with `find.descendant`. The summary line already carries the same numbers.
- The signing control is found by type. Never by the text «Aprobar».
