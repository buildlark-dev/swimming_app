---

description: "Tasks for feature 026 — Análisis leads with today"
---

# Tasks: Análisis leads with today

**Input**: Design documents from `/specs/026-analysis-leads-with-today/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/ui.md](contracts/ui.md), [quickstart.md](quickstart.md)

**Tests**: Required. This project measures; it does not reason. Every guard is
proven by removing the behaviour and watching a named test fall.

**Branch**: `026-analysis-leads-with-today`, cut from `main` with feature 024 merged.

## Checklist status

| Checklist | Total | Checked | Unchecked | Status |
|-----------|-------|---------|-----------|--------|
| requirements.md | 16 | 16 | 0 | ✓ PASS |

Re-validated 2026-12-17. Nothing to ask; proceed.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependencies)
- **[Story]**: US1, US2, US3 — user story phases only

---

## What no task may do

Read this before starting. Each line is a decision already taken, in the spec,
the plan or research.md, and re-opening one is rework, not work.

- **No second «which session is now» rule.** The existing one is widened, not
  duplicated (FR-003, research.md Measurement B).
- **No scoping that rule to the current mesocycle.** Rejected by looking at it: in
  a gap between blocks the nearest upcoming session lives in a *different*
  mesocycle, so a rule scoped to one answers «none ahead» over a swimmer with
  twenty ahead — the feature 009 defect FR-003 exists to prevent.
- **No stored count.** The collapsed line's figure is a getter over `respuestas`
  (FR-009, invariant I3). A written figure is how feature 025's defect survived
  two features.
- **No scroll-to-today in Análisis.** Measured and rejected (research.md,
  Decision 1): it needs all 42 rows built, and you cannot scroll to a row that is
  collapsed.
- **No ordering in the UI.** The screen presents what it receives, in the order it
  receives it (research.md, Decision 2). The asymmetry with feature 025 is
  deliberate: there `lineasDe` stays in `lib/ui/` because an architecture test
  from 001 forbids moving it; here the thing is already in the domain. The rule is
  «one house», not «always the UI».
- **No new component in `lib/ui/componentes/`** for one use site, and **no new
  dependency** in `pubspec.yaml` (principle VII).
- **No change to what is stored** about a session or a plan. This feature reads.
- **No recalculated adherence** — lock:
  `test/dominio/analisis/la_adherencia_no_se_recalcula_test.dart`.
- **No joining external and internal load** (principle VIII, decision D8).
- **No turning a failed read into an empty reading.** Opposite sentences; shipped
  confused twice already (FR-007, invariant I5).
- **No moving `conMolestia` or `sinSesion`** out of their own sections above the
  list (FR-011).
- **No change to `firestore.rules`.** The count stays at 284.
- **No sizing the undated-session edge as common.** Measurement A: a real derived
  macrocycle gives all 42 sessions a date, none without. FR-006 is a guard.

### The three test traps this feature must not fall into

1. **Controls are found by key or by type, never by their text.** Feature 023's
   phase 10 caught two that measured the label — one looked for a FAB by
   «Aprobar» and passed with the lock removed, because mid-signature it says
   «Firmando…». Feature 025 needed it again for a `SelectableText` painted with «×».
2. **Every UI test asserts first that the thing exists**, then asserts about it
   (the feature 017 rule).
3. **An assertion gated on the thing it is guarding passes over nothing.** That is
   what left feature 025's T038 hollow: `if (serie.esCompuesta) { expect(...) }`.
   Assert that the case *is there*, then assert about it.

---

## Phase 1: Setup

**Purpose**: write down what we are comparing against at the end.

- [X] T001 Record the starting baseline in `specs/026-analysis-leads-with-today/research.md` under a new «What implementation measured» section: `flutter analyze` clean, `flutter test` 3649 passing and 1 skipped, Firestore rules 284 of 284. Note that this feature does not touch `firebase/firestore.rules`, so a moved rules count means stopping to find out why rather than writing down the new number.

---

## Phase 2: The gate (Blocking — must FAIL before any production code changes)

**Purpose**: prove the defect is where the measurement says it is, in the numbers
predicted in advance.

**⚠️ T003 is a stop condition, not a formality.**

- [X] T002 Write the gate test in `test/dominio/analisis/la_primera_es_la_de_hoy_test.dart`: assert that the first entry of `LecturaDelNadador.respuestas` is the session dated today, over two seeded cases — (a) the small case of seven sessions built with `mesociclo(...)` and `sesionDe(id:, fecha:)` from `test/dominio/analisis/dobles_de_analisis.dart`, spanning two weeks back, today, three days / one month / three months ahead, and one undated; and (b) a real macrocycle derived through `esqueletoParaMacrociclo` + `EstructuraConfirmada` + `derivarMacrociclo` following `test/dominio/macrociclo/derivacion_determinista_test.dart` — Precompetitivo, competition 98 days out, days `[1, 3, 5]`, 90 minutes, 25 m pool — read on day one and two weeks in. Assert on the **sequence of session ids**, never on what is painted.
- [X] T003 Run `flutter test test/dominio/analisis/la_primera_es_la_de_hoy_test.dart` and confirm it **FAILS** in the predicted numbers: today's session at **4 of 7** in the small case, **42 of 42** on day one of the derived macrocycle, **36 of 42** two weeks in. Record the actual output in `research.md`. **If it passes, STOP**: the defect is not where the measurement says it is. Find out where it actually is and write that in `research.md` before any further task. Do not adjust the gate to make it fail — the gate is right and the code is wrong.

**Checkpoint**: the defect reproduces, in writing, before anything is fixed.

---

## Phase 3: Foundational (Blocking prerequisites for all stories)

**Purpose**: the shared rule gains its second door, and the blind spot that kept
this green gets opened.

### The rule, widened

- [X] T004 Widen the rule in `lib/dominio/calculo/sesion_del_dia.dart`: add `QueTocaHoy queTocaDeEstas(List<Sesion> sesiones, DateTime hoy)` holding the body that exists today, and make `queTocaHoy(Plan plan, DateTime hoy)` delegate to it with `plan.sesiones`. Carry forward unchanged, and say so in the doc comment: comparison **by whole date and not by instant**, undated sessions **do not enter** because assuming a day would be inventing (rule R3), and the three answers stay `SesionDeHoy`, `SinSesionHoy(siguiente, cuando)` and `SinSesionesPorDelante`. Add a line recording that this is one rule with two doors, and why a second rule for Análisis was forbidden.
- [X] T005 [P] Write tests for the widened entry point in `test/dominio/calculo/la_regla_contesta_sobre_un_conjunto_test.dart`: over a bare `List<Sesion>` spanning past, today and future, assert each of the three answers; assert that an undated session never comes back as today's or as next; and assert that `queTocaDeEstas(plan.sesiones, hoy)` and `queTocaHoy(plan, hoy)` give the same answer for the same input, which is what «two doors, one rule» means.
- [X] T006 Validate that the widening changed nothing: run the existing tests of this rule and the suite covering its only call site, `lib/ui/nadador/estado_nadador.dart`, **without editing either**. If any needs editing to pass, the widening changed behaviour: that is a defect, not a step — stop and fix the widening. Record the result in `research.md`.

### The blind spot (both halves of it)

- [X] T007 Open the blind spot in `test/ui/analisis/ayuda_analisis.dart`: the helper seeds three sessions dated 2, 4 and 6 November against `hoyDePrueba = DateTime(2026, 11, 20)`, all in the past, and thirteen UI tests hang off it. Add at least one session dated today and one dated ahead of `hoyDePrueba`, so the shared seed describes a swimmer mid-plan rather than one whose plan is over. Keep `hoyDePrueba` and the three existing dates as they are, so what moves is only what depended on everything being in the past.
- [X] T008 Run the whole of `test/ui/analisis/` and **name every inherited expectation that moved**, in `research.md`: what it asserted, and why that was wrong rather than merely different. **Do not quietly adjust one.** In feature 025 the two inherited assertions that had to change *were* the finding, and one of them had the contradiction written down as if it were the rule.
- [X] T009 [P] Add the same blind spot's other half in `test/dominio/analisis/lectura_del_nadador_test.dart`: the inherited test «las sesiones vienen de la más reciente a la más antigua» seeds 2, 4 and 6 November against `hoy` = 10 November, which is the one case where descending and correct agree. Add a sibling test that seeds a future session and states what the order must be, so this file can never again pass only because everything is in the past.

**Checkpoint**: the shared rule answers over a session set with nothing else
changed, and no Análisis suite can be green on an all-past seed any more.

---

## Phase 4: User Story 1 — The session he wants is the first one he sees (Priority: P1) 🎯 MVP

**Goal**: Análisis leads with today's session, or the next one, then what has
already passed, most recent first.

**Independent Test**: seed a plan with past, present and future sessions, read it,
and confirm which session is first — scenario by scenario from spec.md US1.

### Tests for User Story 1

- [X] T010 [P] [US1] Write `test/dominio/analisis/el_orden_de_la_lectura_test.dart` covering US1's five scenarios over `LecturaDelNadador`: today's session leads when there is one; the **nearest** upcoming leads when there is none today — **not the furthest, which is what it does today**; the most recent past leads when nothing is ahead; with sessions on both sides and none today, the nearest upcoming leads and the ones whose date has passed follow most recent first. Assert on the sequence of session ids.
- [X] T011 [P] [US1] Write `test/dominio/analisis/reordenar_no_pierde_ninguna_test.dart` for FR-004 and invariant I1: compare the **set** of session ids in `respuestas` before and after the reordering over both seeded cases, including the 42-session derived macrocycle. Compare sets, not counts, so a duplicate cannot pass as a replacement.
- [X] T012 [P] [US1] Write `test/dominio/analisis/la_que_encabeza_aparece_una_vez_test.dart` for invariant I2: the leading session is not also inside `lasQueVienen` or `lasQueYaPasaron`, and appears exactly once across the four groups.
- [X] T013 [P] [US1] Write `test/dominio/analisis/una_sesion_saltada_no_es_futura_test.dart` for FR-002: a session dated last Tuesday that she never answered sits with the ones whose date has passed, **not** with what is ahead. Assert the unanswered past session **is present** first, then assert where it sits — an assertion gated on finding it would pass over nothing.

### Implementation for User Story 1

- [X] T014 [US1] Add the four derived groups to `lib/dominio/analisis/lectura_del_nadador.dart` as **getters over `respuestas`, never stored fields**, following the pattern the file already states twice about `conMolestia` and `esperandoQueLasMire` («Es un getter y no un campo a propósito: así no puede discrepar de `respuestas`»): `laQueEncabeza` (today's if there is one, else the nearest upcoming, else the most recent whose date has passed, decided by `queTocaDeEstas` and never by a comparison written here), `lasQueYaPasaron` (date before today, most recent first, **answered or not**), `lasQueVienen` (upcoming **other than** the leading one, nearest first) and `lasSinFecha` (input order, stable, **outside** `lasQueVienen`).
- [X] T015 [US1] Replace `_deLaMasRecienteALaMasAntigua` in `lib/dominio/analisis/lectura_del_nadador.dart` with the order US1 requires — leading session, then the ones whose date has passed most recent first, then the remaining upcoming ones, then the undated ones — keeping the hand-stable tie-breaking that is already there, because `List.sort` promises nothing about equal keys and the domain is pure Dart. Replace the old doc comment with what the order now is and why: «lo que acaba de nadar es lo primero que el entrenador quiere leer» was true only while every session was in the past.
- [X] T016 [US1] Feed the groups from the macrocycle's whole session set, not one mesocycle: `LecturaDelNadador` already holds a `progreso`, whose `todasLasSesiones` flattens every mesocycle (`lib/dominio/macrociclo/progreso_en_el_macrociclo.dart`). Use that, or `respuestas`' own sessions, and **do not** scope the decision to `mesocicloActual` — research.md records why that fails in a gap between blocks.
- [X] T017 [US1] Run the gate from T002 and confirm it now **passes**, with today's session first in all four seeded readings. Record the before-and-after numbers in `research.md`.

**Checkpoint**: the finding is fixed in the domain. The screen still presents what
it receives, and already shows the right thing first.

---

## Phase 5: User Story 2 — Which one is today's is visible (Priority: P2)

**Goal**: the leading session says why it is leading, so he does not read a date to
find out.

**Independent Test**: with a plan containing today's session, confirm it carries a
marking the others do not; with a plan whose sessions are all ahead, confirm the
leader is marked as the next one and **not** as today's.

### Tests for User Story 2

- [X] T018 [P] [US2] Write `test/ui/analisis/la_de_hoy_se_ve_que_es_la_de_hoy_test.dart` using `montarLectura` from `test/ui/analisis/ayuda_analisis.dart`: assert first that the row exists by `sesion-y-respuesta-$id`, then that it carries `es-la-de-hoy-$id`. Find both **by key**, never by text.
- [X] T019 [P] [US2] Write `test/ui/analisis/una_futura_no_se_llama_hoy_test.dart`: with no session today, the leading upcoming session carries `es-la-proxima-$id` and **does not** carry `es-la-de-hoy-$id`. Calling a future session «hoy» would be the app stating something false (FR-005, principle IV).
- [X] T020 [P] [US2] Write `test/ui/analisis/una_pasada_no_lleva_marca_test.dart`: a session whose date has passed carries neither key, and the two keys are mutually exclusive — at most one session in the whole list carries either.

### Implementation for User Story 2

- [X] T021 [US2] Add the two markings to `lib/ui/analisis/sesion_y_respuesta.dart` with the contract keys `es-la-de-hoy-$id` and `es-la-proxima-$id`, in Spanish, naming what is known and no more. The widget reads **which state the reading reported**, not a date comparison of its own: the sealed `QueTocaHoy` already distinguishes today's from the next one, and re-deriving it here would be the second rule FR-003 forbids.
- [X] T022 [US2] Pass the leading session's state from `lib/ui/analisis/lectura_de_un_nadador.dart` down to the row, without the screen deciding anything. Confirm the screen still neither reorders nor counts.

**Checkpoint**: the order is legible, and the app says «hoy» only when it is.

---

## Phase 6: User Story 3 — The rest of what is scheduled is counted, not spread (Priority: P3)

**Goal**: the upcoming sessions other than the leader sit behind one collapsed
line that states how many it holds and opens to show them.

**Independent Test**: seed a plan with one session today and several ahead, confirm
one collapsed line with the real count, open it, confirm the sessions it named are
there, and confirm nothing was lost.

### Tests for User Story 3

- [X] T023 [P] [US3] Write `test/ui/analisis/las_que_vienen_van_plegadas_test.dart`: assert `otras-sesiones-programadas` exists, then that the remaining upcoming rows are not present until it is opened, then open it and assert they are. Use `conPantallaAlta` from `test/ui/macrociclo/ayuda_macrociclo.dart`, because the default 800×600 window does not build what falls below the fold and this feature is about what is above it.
- [X] T024 [P] [US3] Write `test/ui/analisis/el_conteo_es_el_grupo_test.dart` for FR-009, SC-005 and invariant I3: **derive both sides from the same seeded plan** — count the `sesion-y-respuesta-$id` rows the line opens to, and compare with what the reading reports in `lasQueVienen`. **Never compare the figure with a hand-written string.** Assert `cuantas-otras-sesiones` exists before reading anything from it.
- [X] T025 [P] [US3] Write `test/ui/analisis/sin_nada_por_delante_no_hay_linea_test.dart` for FR-010 and invariant I4: with no upcoming session beyond the leader, `otras-sesiones-programadas` is **absent**, asserted by key — not present-and-empty, and not a line that says zero.
- [X] T026 [P] [US3] Write `test/ui/analisis/plegar_esconde_y_no_tira_test.dart` for US3 scenario 5: count the sessions reachable with the group closed and with it open, and confirm the set matches `respuestas`. Collapsing hides; it does not drop.
- [X] T027 [P] [US3] Write `test/ui/analisis/la_molestia_sigue_arriba_con_el_grupo_cerrado_test.dart` for FR-011: with a pain report seeded through `conMolestia(...)` and the group closed, the pain report is still presented in its own section above the list. Assert the section exists, then assert the report is in it.
- [X] T028 [P] [US3] Write `test/ui/analisis/una_sin_fecha_no_entra_en_el_grupo_test.dart` for FR-006: an undated session stays visible at the end, outside `otras-sesiones-programadas`, and carries neither marking. **Size this as a guard**: measurement A found a real derived macrocycle gives all 42 sessions a date.

### Implementation for User Story 3

- [X] T029 [US3] Add the collapsed line to `lib/ui/analisis/lectura_de_un_nadador.dart` using Flutter's `ExpansionTile`, following the precedent in `lib/ui/macrociclo/revisar_macrociclo.dart`, with the contract keys `otras-sesiones-programadas` and `cuantas-otras-sesiones`. The count comes from `lasQueVienen` on the reading — the screen does not count. Omit the line entirely when the group is empty.
- [X] T030 [US3] Keep the undated sessions outside the group in `lib/ui/analisis/lectura_de_un_nadador.dart`, at the end, unmarked, and write down why in a comment: an undated session is not known to be ahead, and putting it in a group labelled as upcoming would be the app saying it is.
- [X] T031 [US3] Measure the collapsing control for reach, not appearance: at 200% text and for touch area, the lock feature 005 set and `lib/ui/nadador/mi_macrociclo.dart` states for collapsing controls — «un control que un niño de nueve años no puede tocar hace el contenido alcanzable en teoría y no en la práctica». Record the measurement in `research.md`.

**Checkpoint**: all three stories work. The screen leads with today, says why, and
holds the rest without spreading it.

---

## Phase 7: Measurement (its own phase, not polish)

**Purpose**: prove every guard guards. Each task removes a behaviour, runs the
named test, and records **what actually fell** in
`specs/026-analysis-leads-with-today/research.md`.

**A control that does not fire is reported NOT MEASURED with its reason.** It is
never marked done quietly, and a failure is never invented to make one look alive.

Restore the removed behaviour after each measurement. Use a copy of the file
rather than `git checkout --`, which takes every uncommitted change in that file
with it — the lesson feature 025 paid for.

- [X] T032 Control 1 — restore descending-by-date in `lib/dominio/analisis/lectura_del_nadador.dart` and run the gate `test/dominio/analisis/la_primera_es_la_de_hoy_test.dart`. Record which tests fell.
- [X] T033 Control 2 — **the one SC-004 is about**: replace the call to `queTocaDeEstas` with a local date comparison written inside `lib/dominio/analisis/lectura_del_nadador.dart` and run `test/dominio/analisis/`. If nothing falls, the rule is not actually shared and the feature has not been built. Record the result either way.
- [X] T034 Control 3 — let `laQueEncabeza` also appear inside `lasQueVienen` and run `test/dominio/analisis/la_que_encabeza_aparece_una_vez_test.dart` plus the count test. Invariant I2 and the collapsed count should both complain.
- [X] T035 Control 4 — drop unanswered past sessions from `lasQueYaPasaron` and run `test/dominio/analisis/una_sesion_saltada_no_es_futura_test.dart`.
- [X] T036 Control 5 — let an undated session into `lasQueVienen` and run `test/ui/analisis/una_sin_fecha_no_entra_en_el_grupo_test.dart`.
- [X] T037 Control 6 — mark a future leading session as today's in `lib/ui/analisis/sesion_y_respuesta.dart` and run `test/ui/analisis/una_futura_no_se_llama_hoy_test.dart`.
- [X] T038 Control 7 — show the collapsed line when the group is empty and run `test/ui/analisis/sin_nada_por_delante_no_hay_linea_test.dart`.
- [X] T039 Control 8 — **its expected answer is written in advance, so that whoever runs it does not force one.** Hard-code the count on the collapsed line in `lib/ui/analisis/lectura_de_un_nadador.dart` and run `test/ui/analisis/el_conteo_es_el_grupo_test.dart`. **It is expected to FIRE only because T024 derives both sides from the same seeded plan.** If it does **not** fire, the test is comparing against a hand-written figure — which is the fixture-shaped test that carried feature 025's defect through two features — and **the test is what gets fixed**, not the control, and not by inventing a failure.
- [X] T040 Control 9 — drop one session from `respuestas` entirely and run `test/dominio/analisis/reordenar_no_pierde_ninguna_test.dart`. FR-004 and SC-003.
- [X] T041 Control 10 — remove the marking widget from `lib/ui/analisis/sesion_y_respuesta.dart` and run `test/ui/analisis/la_de_hoy_se_ve_que_es_la_de_hoy_test.dart`. **The test must fall because the key is gone, not because a label changed** — if it was finding the marking by its text, it is the test that is wrong, as feature 023's phase 10 found twice.
- [X] T042 Control 11 — shrink the collapsing control in `lib/ui/analisis/lectura_de_un_nadador.dart` below the touch minimum, or break it at 200% text, and run the reach measurement T031 wrote. The feature 005 lock: a control that cannot be touched makes the content reachable in theory and not in practice.
- [X] T043 Write the whole measurement table into `specs/026-analysis-leads-with-today/research.md`: eleven controls, what was removed, what fell, and every NOT MEASURED with its reason. State plainly whether control 2 fired, because it is the one that says whether FR-003 was actually honoured.

**Checkpoint**: every guard has been proven to guard, or reported as not proven.

---

## Phase 8: Closing

**Purpose**: the constitution's four quality gates, the walk, and the record.

- [ ] T044 Run `flutter analyze` and leave it clean.
- [ ] T045 Run `flutter test` and compare against the T001 baseline of 3649 passing and 1 skipped. Account for the difference: new tests added, and any inherited test whose expectation moved — each of the latter already named in `research.md` by T008 and T009.
- [ ] T046 Run the rules suite with `cd firebase && npm test` and confirm **284 of 284, unmoved**. This feature does not touch `firebase/firestore.rules`; if the count moved, stop and find out what did it rather than writing down the new number. Stop any emulator holding the ports first.
- [ ] T047 Walk it by hand against seeded emulators, following `quickstart.md`'s eight steps, and write the walk to `docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md` **in Spanish**. It **must** include the empty-group case — a swimmer with nothing ahead — because that is the state that would otherwise ship showing a line that says zero. Feature 025's walk found three things 3649 tests did not, all of them «built, tested, green, and unreachable», so look for the same shape here.
- [ ] T048 Update the feature 026 row in `docs/ROADMAP.md` with what was built and what was measured, including the two numbers worth carrying: today's session was row 42 of 42 on day one of a macrocycle, and the app already opened at today for the swimmer since M19 while the coach's screen did not.
- [ ] T049 Write the PR body in English to `specs/026-analysis-leads-with-today/pr.md`, leading with what measuring changed — the spec said Análisis leads with the oldest session and the truth was the opposite — and naming each inherited assertion that moved. **Do not open the PR.** The coach says when.

---

## Dependencies & Execution Order

### Phase dependencies

- **Phase 1 (Setup)**: no dependencies.
- **Phase 2 (The gate)**: after T001. **Blocks every production change.** T003 is a
  stop condition.
- **Phase 3 (Foundational)**: after the gate has failed. **Blocks all three
  stories** — T004 is what US1 orders with, and T007 to T009 are what keep any
  story from being green on an all-past seed.
- **Phase 4 (US1)**: after Phase 3.
- **Phase 5 (US2)**: after US1, because the marking reads the state the reading
  now reports.
- **Phase 6 (US3)**: after US1 for `lasQueVienen`; independent of US2.
- **Phase 7 (Measurement)**: after the stories it measures. Not polish.
- **Phase 8 (Closing)**: last.

### Story dependencies

- **US1 (P1)**: the whole finding. Delivers value alone — the right session leads
  even before it says why.
- **US2 (P2)**: needs US1's groups. Independently testable once they exist.
- **US3 (P3)**: needs US1's `lasQueVienen`. Does not need US2.

### Parallel opportunities

- T005 and T009 are in different files and can run alongside T004's review.
- **US1 tests** T010 to T013: four separate files, all parallel.
- **US2 tests** T018 to T020: three separate files, all parallel.
- **US3 tests** T023 to T028: six separate files, all parallel.
- US2 and US3 implementation can proceed in parallel once US1 is done, except that
  both touch `lib/ui/analisis/lectura_de_un_nadador.dart` — T022 and T029/T030
  **must be sequential**.
- Measurement tasks are strictly sequential: each removes a behaviour from a file
  the next one also reads.

---

## Parallel Example: User Story 1 tests

```bash
# Four files, no shared state — write and run them together:
Task: "el_orden_de_la_lectura_test.dart — US1's five scenarios"
Task: "reordenar_no_pierde_ninguna_test.dart — FR-004, sets before and after"
Task: "la_que_encabeza_aparece_una_vez_test.dart — invariant I2"
Task: "una_sesion_saltada_no_es_futura_test.dart — FR-002, the silence he reads"
```

---

## Implementation Strategy

### MVP: the gate plus User Story 1

1. Phase 1, then Phase 2 — **and the gate must fail.**
2. Phase 3 — the rule gains its second door, and the blind spot is opened.
3. Phase 4 — the order.
4. **STOP and VALIDATE**: the gate passes, the inherited suites are accounted for,
   and today's session leads in all four seeded readings.

That alone fixes the finding. He opens Análisis and finds what he came for.

### Incremental delivery

- US1 → the right session is first.
- US2 → it says why it is first, and never calls a future session «hoy».
- US3 → the rest is counted rather than spread, and the count cannot lie.

### Notes

- Mark each task `[X]` in this file as it is completed.
- Commit by logical group, in English, ending with the project's attribution line.
- **Do not open the PR.** The coach says when.
