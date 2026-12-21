---

description: "Tasks for 027 — The demo does not mix with the real thing"
---

# Tasks: The demo does not mix with the real thing

**Input**: Design documents from `/specs/027-the-demo-does-not-mix/`

**Prerequisites**: spec.md, checklists/requirements.md (16 of 16), plan.md, research.md,
data-model.md, contracts/consultas.md, contracts/ui.md, quickstart.md — all read in full.

**Branch**: `027-the-demo-does-not-mix`, cut from `main` at `cb0185d` (024, 025, 026 merged).

**Baseline**: `flutter analyze` clean · `flutter test` **3696 passing, 1 skipped** · rules
**284 of 284**.

**Tests**: Required. This project's method is test-first at the gate and measured at the end.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: US1, US2, US3 — maps to the user stories in spec.md
- Exact file paths in every description

---

## What no task may do

Read this before T001. Each line is here because the project already paid for it.

1. **No second rule for «which plan is now».** `quePlanToca` in
   `lib/dominio/demostracion/que_toca_hoy.dart` is the only one. If it must distinguish more,
   widen it — as 026 widened `queTocaHoy` into `queTocaDeEstas`. Two rules deciding the same
   thing is the 009 defect.
2. **No deleting demo data or its records**, and **no removing her access to what she trained**.
   His decision of 2026-12-20 was *set aside, not delete*. Principle V makes the record hers.
3. **The demo plan never enters the `planes` collection** (FR-011).
4. **No new field.** `miembroDesde` and `planId` are both already stored.
5. **No read failure turned into an empty reading.** They are opposite sentences and this project
   has shipped the confusion twice. `quienesReportaron`'s `catch` returns empty **deliberately**,
   with its reason written in the file — **it is not touched without saying why**.
6. **No per-swimmer query.** That is N reads and the regression of decision D10, rejected by name
   in `research.md`.
7. **No recalculated adherence.** Its lock is
   `test/dominio/analisis/la_adherencia_no_se_recalcula_test.dart`.
8. **No change to what a session stores.** No dependency added to `pubspec.yaml`.
9. **No `firestore.rules`** unless measuring proves it necessary — then say why, and the 284 move
   on purpose.
10. **Not fixing the missing enrolment door.** Out of scope; see the walk's tasks.

### The three test traps, named so they are not paid for again

- **Controls are found by key or by type, NEVER by their text.** Feature 023's phase 10 caught
  two that measured the label — one looked for the FAB by «Aprobar» and passed with the lock
  removed, because while signing it says «Firmando…».
- **Every UI test asserts first that the thing it is about to look at exists** (feature 017).
- **An assertion conditioned on the same thing it watches passes on nothing.** It hollowed out
  feature 025's T038, feature 026's gate on its first attempt, and it let Analysis call a
  month-old session «La próxima», because the test for «a past one carries no mark» only seeded
  past sessions that do not lead. **If a test seeds no case where the assertion could fail, it
  tests nothing.**

### Helpers that already exist — reuse them

| Helper | Where |
|---|---|
| `estructuraDePrueba()`, `diasDePrueba()` | `test/dominio/demostracion/ayuda_demostracion.dart` |
| `armarElMes(...)` → `MesArmado.mes` | `lib/dominio/demostracion/armar_el_mes.dart` |
| `cargarBibliotecaReal()` | `test/dominio/notacion/ayuda_pruebas.dart` |
| `montarAnalisis`, `montarLectura`, `hoyDePrueba`, `ana()`, `conMolestia(...)` | `test/ui/analisis/ayuda_analisis.dart` |
| `mesociclo(...)`, `sesionDe(id:, fecha:)` | `test/dominio/analisis/dobles_de_analisis.dart` |
| Her demo screens | `test/ui/nadador/ayuda_demostracion_ui.dart` |
| `conPantallaAlta` | **both** `test/ui/macrociclo/ayuda_macrociclo.dart` **and** `test/ui/analisis/ayuda_analisis.dart` |

**`Asignacion` requires `asignadaEn`** besides `planId` and `nadadorId`. It bit the phase 0
measurement.

---

## Phase 1: Setup

**Purpose**: Record the baseline so the last task can account for every moved number.

- [X] T001 Run `flutter analyze` and `flutter test`, and write the exact counts into `specs/027-the-demo-does-not-mix/research.md` under a new «Baseline measured at implementation start» heading — predicted 3696 passing, 1 skipped, analyze clean. Do not take the predicted numbers on trust; run them.
- [X] T002 [P] Run `npm test` in `firebase/` and record the rules count in the same section of `specs/027-the-demo-does-not-mix/research.md` — predicted 284 of 284. Stop any emulator holding the ports first (`Get-CimInstance Win32_Process`, then `Stop-Process -Id`; there is no `pkill`).

**Checkpoint**: The numbers the final task compares against are written down, not remembered.

---

## Phase 2: Foundational — THE GATE (blocking)

**⚠️ CRITICAL**: No production line is touched until T003 has been seen to FAIL and T005 has
been answered either way.

**The gate has two assertions with different standing, and they are not treated alike.**

### Assertion 1 — measured and predicted

- [X] T003 Write the gate test in `test/dominio/hub/el_mes_de_prueba_no_cuenta_como_en_uso_test.dart`: seed one published plan of his, an `Asignacion` of it to her (`planId`, `nadadorId`, **and `asignadaEn`**), and records whose `planId` is **her own id** (the demo month's plan id) and nothing else, then assert `ResumenDelEntrenador.de(...).idsEnUso` does **not** contain his plan id. Write the prediction into the test file as a comment before running it: **this fails today** — measured end to end on 2026-12-20, `idsEnUso` contains it with zero answers to any of his sessions.
- [X] T004 Run `flutter test test/dominio/hub/el_mes_de_prueba_no_cuenta_como_en_uso_test.dart` and confirm it FAILS. **If it passes, STOP.** The defect is not where the measurement says. Find out where it is, write that in `specs/027-the-demo-does-not-mix/research.md`, and do not continue until it is written. This is the rule feature 026's gate followed, which caught its own hollow assertion — two of three cases passed because the derived sessions carried no identifiers and the test compared a token with itself. Do not adjust the gate to make it fail; the gate is right and the code is wrong.

### Assertion 2 — derived, NOT measured

- [X] T005 Confirm or refute decision D5 of `specs/027-the-demo-does-not-mix/research.md` against seeded emulators: that a molestia from her trial month marks her in his Análisis list (`quienesReportaron` in `lib/datos/firestore/molestias_firestore.dart`, no plan filter) while her reading shows none (`registrosDelLinaje` → `obtenerDePlan`, per mesocycle). Only `MolestiasFirestore` implements `LectorDeMolestias`, which is why this needs the emulator and why it is derived rather than measured. Record the outcome in `research.md` with the exact queries run.
- [X] T006 Write the outcome of T005 into `specs/027-the-demo-does-not-mix/research.md` as a decision: **if it reproduces**, FR-004 is larger than a label — the molestia has to *arrive* before it can be labelled, and Phase 5 covers both. **If it does not reproduce, say so plainly and drop what depended on it.** Do not invent a failure, and do not build the arrival of something that already arrives.

**Checkpoint**: One failing test that proves where the defect is, and one honest answer about
whether the second defect exists at all.

---

## Phase 3: User Story 1 — His counters stop crediting a plan he did not write (Priority: P1) 🎯 MVP

**Goal**: A plan of his counts as «En uso» only because a swimmer answered **that plan**, never
because she answered a trial month he did not write.

**Independent Test**: T003's gate turns green, and restoring the unfiltered query turns it red
again (SC-006, measured in Phase 7 control 1).

### The query's shape — all four pieces move together, compiler as the lock (D1, D2)

- [X] T007 [US1] Change the signature of `nadadoresConRegistros()` in `lib/dominio/repositorios/repositorios.dart` so it answers **which plans each swimmer has records for** instead of who answered anything, and rewrite its doc comment: keep the «Una consulta, no una por nadador» sentence and decision D10's reasoning, add that `planId` comes out of the same document already fetched so **the cost does not move**. Expect the build to break in three places — that is the lock working.
- [X] T008 [US1] Update `lib/datos/firestore/registros_firestore.dart` to read `planId` alongside `nadadorId` from each already-fetched document. **The query itself does not change**: one `where('nadadorId', whereIn: lote)` per batch of 30, the per-coach filter stays, and the existing failure behaviour is kept exactly. Invariant: a swimmer with records appears with at least one plan id; a swimmer with none **does not appear** — absent, never mapped to an empty set.
- [X] T009 [P] [US1] Update `lib/datos/local/repositorios_locales.dart` to produce the same pairing from the local store, with the same «absent, not empty» invariant.
- [X] T010 [US1] Update the delegation in `lib/datos/registros_de_las_dos_partes.dart` so it passes the richer answer through unchanged, and keep the comment explaining why this reader delegates to local (depends on T009).

### The semantics the compiler cannot see

- [X] T011 [US1] Write the one test this decision needs in `test/datos/la_local_y_la_remota_cuentan_igual_test.dart`: seed the same records into both implementations and assert they return the **same pairing**, including a swimmer with records for two plans and a swimmer with none (who must be absent from both). This is the half the compiler cannot pin — it fixes the shape, never the meaning, and an implementation returning the right type with the wrong pairing is exactly the «dos escritores que no se conocían» defect feature 023 paid for in the profile.

### The domain asks about the plan

- [X] T012 [US1] Change `enUso` in `lib/dominio/hub/resumen_del_entrenador.dart` to contain a published plan **iff** some swimmer it is assigned to has a record **whose plan is that plan**, replacing `deEste.any(nadadoresConRegistros.contains)`. Derived at construction, never stored — a kept count can disagree with what it counts, which is the 009 defect. `esperando`, `porCorregir` and `sinAsignar` are unchanged.
- [X] T013 [US1] Pass the richer answer through in `lib/ui/hub/hub.dart` where `ResumenDelEntrenador.de(...)` is built, without adding a read or a second call.
- [X] T014 [US1] Run `flutter test test/dominio/hub/el_mes_de_prueba_no_cuenta_como_en_uso_test.dart` and confirm it now PASSES. Then run `flutter test test/dominio/hub/ test/ui/hub/` entire and **name in `specs/027-the-demo-does-not-mix/research.md` every inherited assertion that moved: what it asserted and why it was WRONG**, not merely different. Nothing is adjusted silently. In feature 025 the two inherited assertions that had to change were the finding, and one carried the contradiction written down as if it were the rule.
- [X] T015 [US1] Add the case that proves the fix is not a blanket exclusion, in `test/dominio/hub/el_mes_de_prueba_no_cuenta_como_en_uso_test.dart`: the same swimmer answers **one session of his plan**, and the plan **is** counted under «En uso». Without this, the gate would also pass if «En uso» simply stopped counting anything — the hollow-assertion trap from the other side.

**Checkpoint**: US1 is complete and independently testable. This is the MVP: the mixing his
finding was about stops happening in the place measuring found it.

---

## Phase 4: User Story 2 — What is hers stays hers, and says what it is (Priority: P1)

**Goal**: While her trial month is what she is being shown, the app says so — in the place where
the plan is named, not as another banner.

**Independent Test**: Her screens show the `es-tu-mes-de-prueba` marker while the single rule
answers `ElDeDemostracion` or `ElDeDemostracionVencido`, and never over her coach's plan.

- [X] T016 [US2] Add the marker beside the plan's name on her screens, keyed **`es-tu-mes-de-prueba`** exactly as `specs/027-the-demo-does-not-mix/contracts/ui.md` gives it, reusing the shape feature 026 built for `MarcaDeSesion` in `lib/ui/analisis/sesion_y_respuesta.dart` — a bounded container with an icon and a word, next to what it qualifies. **No new component in `lib/ui/componentes/`** for one use site (principle VII), and no dependency added.
- [X] T017 [US2] Drive the marker from the single rule's answer in `lib/ui/nadador/estado_nadador.dart`: present it when `queLeTocaHoy` is `ElDeDemostracion` or `ElDeDemostracionVencido`, and never when it is `ElDelEntrenador`. **Do not add a second rule and do not read the month directly** — the answer already carries the case, and `test/ui/hub/la_demostracion_esta_cableada_test.dart` fails if anyone reimplements the rule.
- [X] T018 [US2] Leave `lib/ui/nadador/aviso_del_mes.dart` alone and add a comment there pointing at this feature, so the next reader knows the mid-month `SizedBox.shrink()` is deliberate and that FR-003 was deliberately **not** satisfied by a second permanent banner: «un aviso pegado para siempre deja de leerse justo cuando empieza a importar».
- [X] T019 [P] [US2] Test the marker's presence in `test/ui/nadador/la_demostracion_dice_lo_que_es_test.dart`, asserting first that her plan's name is on screen at all (feature 017's rule), then finding the marker **by its key**, never by its text. Use `test/ui/nadador/ayuda_demostracion_ui.dart`.
- [X] T020 [US2] Test the case that makes the assertion non-hollow, in the same file: with her coach's plan covering today **and her month still stored** (FR-035 keeps it on every case of the sealed), the marker is **absent** — not present saying «no». Absent, not empty, the rule feature 026 held for its collapsed line. Without this case the previous test passes on a screen that always shows the marker.
- [X] T021 [P] [US2] Test the expired-month case in the same file: `ElDeDemostracionVencido` also carries the marker, because what she is being shown is still the trial month.

**Checkpoint**: US1 and US2 both work independently. Nothing of hers is unlabelled and nothing of
his is labelled.

---

## Phase 5: User Story 3 — Her coach does not see the trial month as his own work (Priority: P2)

**Goal**: A molestia she reported during her trial month reaches him, labelled for what it is.

**Independent Test**: His molestia entry carries `molestia-del-mes-de-prueba-$registroId` when
the record's plan is her own id, and the entry is not moved, filtered or reordered.

**Scope depends on T006.** If D5 reproduced, this phase makes the molestia *arrive* and labels
it. If it did not, only the label is built — say so in the phase's commit.

- [X] T022 [US3] Decide the signal in the domain, in `lib/dominio/analisis/lectura_del_nadador.dart`: a record is from her trial month when its `planId` equals the swimmer's own id. **Not `miembroDesde`** — decision D4 of `research.md` measured that the two are not equivalent, because with her accepted and no plan delivered yet what she trains is still the trial month, so a demo record can postdate `miembroDesde`. The `planId` is on the record already, needs no join, and serves FR-001 too.
- [X] T023 [US3] If T006 confirmed D5: make the molestia reach his reading, without touching `obtenerDePlan`'s per-plan filter and without a per-swimmer query. If T006 refuted it, skip this task and record it as **not needed, with the reason**, in `specs/027-the-demo-does-not-mix/research.md` (depends on T006).
- [X] T024 [US3] Add the marker to the molestia entry in `lib/ui/analisis/lectura_de_un_nadador.dart`, keyed **`molestia-del-mes-de-prueba-$registroId`**, saying **«de su mes de prueba»** and **not** «de antes de que entrara» — the wording correction D4 forced, because the second is false in exactly the case a new coach most wants to read correctly. The marker **does not move, filter or reorder** anything: principle VIII already gives molestias their own section above the rest.
- [X] T025 [P] [US3] Test the label in `test/ui/analisis/la_molestia_del_mes_dice_de_donde_viene_test.dart`, asserting first that the molestia section exists (`molestias-de-$id`), then finding the marker by key. Use `montarLectura`, `ana()` and `conMolestia(...)` from `test/ui/analisis/ayuda_analisis.dart`, with `conPantallaAlta` if the entry sits below the fold.
- [X] T026 [US3] Test the non-hollow case in the same file: a molestia from **one of his own plans** carries **no** marker, so the test cannot pass on a screen that marks everything.
- [X] T027 [P] [US3] Assert in `test/dominio/analisis/la_molestia_sabe_de_que_plan_es_test.dart` that the domain names the trial-month record, on the domain rather than through a widget — the domain sees everything whatever the 800×600 window does.

**Checkpoint**: All three stories work independently.

---

## Phase 6: What must not have moved

**Purpose**: The invariants of `data-model.md`. These are re-run, not rebuilt — what feature 013
already holds is referenced, never reconstructed.

- [X] T028 [P] Run `flutter test test/dominio/demostracion/` and confirm feature 013's three guarantees are still green, untouched: joining does not remove her month (FR-035) and leaving grants no other (FR-037), both in `test/dominio/demostracion/unirse_no_lo_destruye_test.dart`, and expiry does not delete, in `test/dominio/demostracion/vencer_no_borra_test.dart`. If any needed editing, the change broke behaviour — that is a defect, not a step.
- [X] T029 [P] Prove I1 by counting, not by eye: assert in `test/dominio/demostracion/nada_de_su_mes_se_pierde_test.dart` that her demo sessions and answers are the same number before and after (SC-002), and that the Ley 1581 export still carries the trial month (SC-004).
- [X] T030 Prove I7 — the counting query's cost did not grow — in `test/datos/firestore/el_conteo_no_cuesta_mas_test.dart`: assert the number of queries issued for the seeded group, at thirty swimmers and at sixty, matches the two/two/three the file's own comment reasons against decision D10. A result that scales per swimmer is a regression, not a passing test.
- [X] T031 [P] Confirm `lib/dominio/analisis/` and `lib/ui/analisis/` are still clean of demo handling except the label of T024, and write it in `specs/027-the-demo-does-not-mix/research.md` so nobody later «fixes» what is not broken: `leerAlNadador` builds `todos` from `registrosDelLinaje` per mesocycle, so it uses the plan-filtered query and demo records never enter.

**Checkpoint**: Nothing that was true before this feature stopped being true.

---

## Phase 7: Measurement — its own phase, not polish

**Each control removes a behaviour, runs the named test, and records in `research.md` what fell.
Nothing is reasoned. A control that does not fire is reported NOT MEASURED with its reason — it
is never marked done quietly and never forced.**

Restore with `cp` from a backup copy, never `git checkout -- <file>`, which takes everything
uncommitted in that file with it.

- [X] T032 Control 1 — restore the unfiltered «en use» count in `lib/dominio/hub/resumen_del_entrenador.dart` and confirm T003's gate falls. This is SC-006 from the other side; record which test fell in `specs/027-the-demo-does-not-mix/research.md`.
- [X] T033 Control 2 — drop `planId` from the query's answer in `lib/datos/firestore/registros_firestore.dart` and record that it **does not compile**. That is the control's expected result, not a failure to measure: the compiler is the lock of decision D2.
- [X] T034 Control 3 — change the local implementation's pairing in `lib/datos/local/repositorios_locales.dart` while leaving the remote's correct, and confirm T011 falls. This is the half the compiler cannot see.
- [X] T035 [P] Control 4 — remove her marker while the trial month runs and confirm T019 falls.
- [X] T036 [P] Control 5 — show her marker over her coach's plan too and confirm T020 falls.
- [X] T037 [P] Control 6 — remove his molestia marker and confirm T025 falls.
- [X] T038 Control 7 — if T006 confirmed D5, remove the molestia's arrival and confirm the test of T023 falls. If T006 refuted it, record this control as **NOT APPLICABLE with its reason**, not as measured.
- [X] T039 [P] Control 8 — remove one of feature 013's three guarantees and confirm its own existing test falls, unchanged.
- [X] T040 [P] Control 9 — drop the trial month from the export and confirm T029's SC-004 assertion falls.
- [X] T041 Control 10 — shrink a label's reach below 48 px or break it at 200% text scale and confirm the reach test falls. **Measure the control itself**: feature 026's equivalent did not fire on the first attempt because `minTileHeight`, `dense` and `visualDensity` did not shrink anything — the height came from the content. If nothing shrinks, the control measured nothing; fix the control, not the test.

### The two requirements no behavioural control will catch

**Written in advance so nobody forces a control or weakens a test.** FR-005 («the rule of which
plan is now is not duplicated») and FR-011 («the demo plan does not enter `planes/`») are
**structural**. A faithful copy of a rule behaves identically, so no behavioural test can tell it
from the original. Feature 026 learned this three days ago: its control 2 replaced the shared rule
with a local copy and **2328 tests passed**. The honest answer was not to weaken the control — it
was to write the source-reading lock that was missing. **Budget for writing the locks.**

- [X] T042 Write the structural lock for FR-005 in `test/dominio/demostracion/la_regla_del_plan_no_se_duplica_test.dart`, reading the source of `lib/ui/nadador/estado_nadador.dart` and the rest of `lib/ui/nadador/` and failing if anything decides «which plan is now» without asking `quePlanToca`. Model it on `test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart`, the domain boundary of feature 001 and the theme lock of feature 005. **Expect it to need a second pass**: 026's matched `switch` patterns as if they were constructor calls, and flagged a file that legitimately returned the «nothing ahead» case when there simply was no plan. Scope the search to `return` positions and verify the list of flagged files is empty before trusting it.
- [X] T043 Write the structural lock for FR-011 in `test/datos/firestore/el_mes_no_entra_en_planes_test.dart`, reading the source of `lib/datos/firestore/demostracion_firestore.dart` and failing if any write path targets the `planes` collection. Same two-pass expectation.
- [X] T044 Measure both locks by removing what they guard — replace `quePlanToca`'s call with a local copy for T042, and point a demo write at `planes` for T043 — and record in `specs/027-the-demo-does-not-mix/research.md` that **exactly one test falls each**, naming it. If the whole suite stays green, the lock does not read what it claims to.

**Checkpoint**: Every control has a recorded result, including the ones that did not fire.

---

## Phase 8: The walk, and closing

- [X] T045 Run `flutter analyze` and confirm it is clean.
- [X] T046 Run `flutter test` and compare against the 3696 passing, 1 skipped recorded in T001, **accounting for the difference**: new tests added, and any inherited expectation that moved — each of the latter already named in `research.md` with what it asserted and why it was wrong.
- [X] T047 Run `npm test` in `firebase/` and confirm **284 of 284, unmoved**. This feature does not touch `firestore.rules`; if the count moved, something nobody asked for happened — stop and find out what, rather than writing down the new number. Stop any emulator holding the ports first.
- [X] T048 Walk the feature against seeded emulators and write it to `docs/recorridos/2026-12-21-la-demostracion-no-se-mezcla.md` **in Spanish**, covering at minimum: (1) her training the trial month with the marker visible and no coach; (2) joining, and his plan taking over with **no marker over his plan**; (3) **his HUB before and after** — the plan not counted until she answers a session **of his**, and counted the moment she does; (4) a molestia from the trial month and what he sees of it in both places; (5) everything of her month still reachable afterwards. Start them with `firebase emulators:start --project demo-natacion --only auth,firestore,functions,hosting` — without `--project` it fails with «No currently active project». The Flutter web dev server does not rebuild on its own: stop it and start it again to see a change.
- [X] T049 In that walk, **state that membership was seeded as the server writes it** — `comunidadId` and `miembroDesde` on her profile — **and why**: no screen in the coach's app enrols a swimmer, because the save omits `comunidadId` by design and the list filters on it, found by feature 026's walk and recorded in `docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md` section 1. Fixing that door is out of scope. **SC-007 expressly allows the walk to name the step it cannot take**; it does not allow pretending the step was taken.
- [X] T050 Record anything the walk found in `specs/027-the-demo-does-not-mix/research.md`, separating a defect of **this** feature from a finding about something else. Feature 025's walk found three things 3649 tests did not, and feature 026's found a defect of its own feature that 3694 did not. **Look for the same shape: built, tested, green, and reaching only one of its two sides.**
- [X] T051 Update the 027 row of `docs/ROADMAP.md` with what was built, what was measured, and what was left — including any control reported NOT MEASURED and the standing of D5.

**Do not open the PR.** The coach says when.

---

## Dependencies & Execution Order

### Phase dependencies

- **Phase 1 (Setup)**: no dependencies.
- **Phase 2 (Gate)**: depends on Phase 1. **BLOCKS every story.** T003→T004 strictly sequential;
  T005→T006 strictly sequential; the two pairs are independent of each other.
- **Phase 3 (US1)**: depends on Phase 2's T004 having failed.
- **Phase 4 (US2)**: depends on Phase 2 only. Independent of US1 — different files entirely.
- **Phase 5 (US3)**: depends on Phase 2, and **its scope depends on T006**.
- **Phase 6**: depends on all stories being done.
- **Phase 7**: depends on Phase 6 — you cannot measure a control against a suite that is not green.
- **Phase 8**: depends on Phase 7.

### Within Phase 3 (the one strictly ordered chain)

T007 (interface) → T008 and T009 in parallel → T010 (delegation, needs T009) → T011 (semantics)
→ T012 (domain) → T013 (UI) → T014 (gate green, inherited assertions named) → T015 (the
non-blanket case).

### Parallel opportunities

- T001 and T002 together.
- The two gate pairs: T003→T004 alongside T005→T006.
- T008 and T009 — different files, same shape.
- All of Phase 4 after T016 and T017: T019, T020, T021.
- T025 and T027 in Phase 5.
- All of Phase 6 except T030, which depends on T008.
- Controls T035, T036, T037, T039, T040 — different files, no shared state.

### Parallel example: Phase 4

```bash
Task: "Test the marker's presence in test/ui/nadador/la_demostracion_dice_lo_que_es_test.dart"
Task: "Test the expired-month case in the same file"
```

---

## Implementation Strategy

### MVP first (User Story 1 only)

1. Phase 1 — baseline recorded.
2. Phase 2 — **the gate, seen to fail.**
3. Phase 3 — the count by plan.
4. **STOP and VALIDATE**: his HUB stops crediting a plan he did not write, and still credits one
   he did.

That alone is the finding his walk reported, fixed where measuring found it. Everything after is
making the trial month say what it is.

### Incremental delivery

1. Setup + Gate → the defect is proven and located.
2. US1 → **MVP**, the count stops lying.
3. US2 → nothing of hers is presented unlabelled.
4. US3 → his side names what it is reading, scope decided by T006.
5. Phases 6–8 → nothing moved that should not have, every control has a result, and the walk
   names the step it cannot take.

---

## Notes

- `[P]` means different files and no dependency on an incomplete task.
- Commit per logical group, in English. Published artifacts are English; visible app vocabulary
  and `docs/recorridos/` are Spanish.
- **A control that does not fire is a result, not a failure to report.** Write its reason.
- No `python` on this machine: use `node` with a `<<'MARK'` heredoc written to a file, never
  `node -e "..."` with backticks. Every node script does `.split('\r\n').join('\n')` first and
  writes utf8 with `\n`. Check an anchor appears exactly once before substituting.
- Spec Kit's `.ps1` scripts go through the PowerShell tool; `pwsh` does not exist in bash.
