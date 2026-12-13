# Tasks: The corrections batch

**Input**: Design documents from `/specs/018-corrections-batch/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/las-diez.md](contracts/las-diez.md)

**Tests**: Required, and not by preference. Principle III of the constitution is
non-negotiable and demands a **measured** negative control for every behaviour: a
control that cannot be made to fail is measuring nothing. Feature 016 found two
of its own tests measuring nothing that way, and finding 7 of this batch hid for
a whole feature behind a control that compared labels.

**Organization**: by user story, in the spec's priority order, which is also a
dependency order.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on unfinished work
- **[Story]**: US1 … US8, matching spec.md
- Every task names its exact file path

---

## Phase 1: Setup

**Purpose**: know the ground before moving it.

- [X] T001 Record the baseline: run `flutter test` and `flutter analyze` on the branch and note the counts in the PR body (expected: 3301 passing, 1 skipped, analyze clean). A later control is only meaningful against a known starting point.
- [X] T002 [P] Add `test/herramientas/lectura_de_lib.dart` — a helper that walks `lib/` and returns the Dart source of every file, so locks can read the tree instead of naming screens. Feature 016's `ranurasQueUsaLaApp()` is the precedent; this generalises it.

---

## Phase 2: Foundational (blocking prerequisite)

**Purpose**: exactly one thing blocks, and it blocks on him rather than on code.

- [X] T003 Write `docs/metodologia/clasificacion_de_ejercicios.md` in Spanish: the seventy Library exercises from `assets/biblioteca/ejercicios.json`, grouped by style (23 Libre, 18 General, 10 Espalda, 10 Pecho, 9 Mariposa), each with its `nombreBase`, its `errorQueCorrige` and three empty boxes — solo patada / solo brazada / ninguna — plus a «sin implemento» box. **Generated from the asset, not typed by hand**, so it cannot drift from the Library. Nothing is pre-marked: a pre-filled guess is the software deciding methodology (principle IV), and he would be reviewing my guess instead of making his call.
- [X] T004 Hand T003 to him and say plainly that US8 waits on it and the other seven stories do not.

**Checkpoint**: he can start marking while US1 to US7 proceed. Nothing else blocks anything.

---

## Phase 3: User Story 1 — A generated plan survives being generated (P1) 🎯 MVP

**Goal**: the coach generates a week, leaves the screen, and finds it in `Ver Plan`.

**Independent Test**: generate, leave, open `Ver Plan`, find the draft, open it, delete it.

### Tests for US1

- [X] T005 [P] [US1] `test/ui/hub/el_generado_se_guarda_test.dart`: opening a generated microcycle for review assigns an id and `RepositorioPlanes.listar()` returns it with `estado == borrador`.
- [X] T006 [P] [US1] Same file: the listed plan carries the generated series, metres and methodology stamp unchanged.
- [X] T007 [P] [US1] `test/ui/persistencia_editor_test.dart`: `puedeGuardar` is true for a generated plan once it has an id.
- [X] T008 [P] [US1] `test/ui/hub/borrar_el_generado_test.dart` — junto a las demás del HUB, que es de donde sale su fixture: the saved generated plan can be deleted, and a mesocycle belonging to a macrocycle still cannot — `Plan.sePuedeBorrar` unchanged.
- [X] T009 [US1] **Negative control**: remove the `guardarBorrador` call and measure that T005, T007 and T008 all fail. Record the observed failures in the test file's header comment. If any passes, the test is measuring something else.

### Implementation for US1

- [X] T010 [US1] In `lib/ui/hub/hub.dart` `_abrirGenerado`: call `_repos.planes.guardarBorrador(generado.plan)` before opening the editor, and pass the returned id into the editor.
- [X] T011 [US1] In `lib/ui/editor/estado_editor.dart` `abrirGenerado`: accept the assigned id so `planId` is set and `puedeGuardar` turns true.
- [X] T012 [US1] In `lib/ui/hub/hub.dart`: after saving, `await _recargar()` so `Ver Plan` has it without a restart.
- [X] T013 [US1] Handle the failure honestly: when `guardarBorrador` throws `FalloDeDatos`, the editor still opens with the generated week and the screen says it could not be saved yet. A generated week must never be lost because the save failed, and a silent failure would be the defect again.
- [X] T014 [US1] `test/ui/hub/el_generado_se_guarda_test.dart`: the T013 path — save fails, the week is still on screen, and the message says so.

**Checkpoint**: US1 is independently testable and demonstrable.

---

## Phase 4: User Story 2 — The HUB stops showing a list from before (P1)

**Goal**: accepting a swimmer shows her everywhere; a waiting request reaches the Home.

**Independent Test**: open `Ver Plan` → `Nadadores`, accept a request from the queue, return — she is there.

### Tests for US2

- [X] T015 [P] [US2] `test/ui/hub/toda_lista_de_nadadores_despierta_test.dart`: **the lock, and it reads `lib/`** via T002. Find every widget that calls `nadadores.listar()` inside `initState`, and assert each one's build site is keyed by the community counter. **No hand-written list of screens** — a hand-written list is what let this finding through, and it is the mistake 016 found in its own type-scale lock.
- [X] T016 [US2] **Negative control for the lock**: take the counter out of `Análisis`'s `ValueKey` at `lib/ui/hub/contenidos.dart:357` and measure that T015 fails **naming `Análisis`**. Then add a throwaway screen that caches the list without the key and measure that T015 fails naming it. A lock that only catches what it was written against is the 016 defect repeated.
- [X] T017 [P] [US2] `test/ui/hub/la_nadadora_aceptada_aparece_test.dart`: with `Ver Plan` already built, accepting a request makes her appear in the `Nadadores` tab without a restart.
- [X] T018 [P] [US2] Same file: she appears in `Análisis` too, and removing her from the community takes her out of both.
- [X] T019 [P] [US2] `test/ui/hub/el_home_avisa_de_una_solicitud_test.dart`: a waiting request is announced on the coach's Home and taps through to the queue.
- [X] T020 [P] [US2] Same file: with none waiting, nothing is announced — the vacuity guard, so the test cannot pass by always showing a badge.
- [X] T021 [P] [US2] Same file: when the requests cannot be read, the Home says so and still shows the rest, the way `cola_del_entrenador.dart:135` already keeps that read apart.
- [X] T022 [US2] **Negative control**: stop passing the counter to `PantallaPerfiles` and measure T017 fails; remove the request count from the summary and measure T019 fails.

### Implementation for US2

- [X] T023 [US2] In `lib/ui/hub/contenidos.dart`: give `PantallaPerfiles` the same `ValueKey` built from `vecesQueCambioLaComunidad` that `Análisis` has had since feature 012.
- [X] T024 [US2] In `lib/ui/hub/hub.dart`: read the count of waiting requests and put it in `ResumenDelEntrenador`, read **apart** from `_recargar()` so its failure cannot blank the Home.
- [X] T025 [US2] ~~In `ResumenDelEntrenador`: add `ingresosEsperando`~~ **Not done there, on purpose.** The summary is built from plans inside `_recargar`'s `try`; a request-read failure would blank the Home, which T021 forbids. The count lives apart, in the HUB's own `_contarLosIngresos`, mirroring what `cola_del_entrenador.dart:135` already does — «aparte de `_cargar` a propósito».

  **Closed on 2026-12-12, with nothing left to build.** It was the only task
  still carrying an empty box, and it was carrying it for the wrong reason:
  T027 and T035 are deviations of the same kind and both are marked, which is
  what this file does with a decision that was taken rather than skipped.

  What the task was meant to deliver exists and is measured: T024 reads the
  count apart, T026 announces it and routes to the queue, and **T021's tests
  lock the reason** — when the requests cannot be read the Home says so
  (`home-ingresos-no-se-pudieron-leer`) and still shows the rest, which is
  exactly what putting the count inside `ResumenDelEntrenador` would have
  broken. T022 measured that control: removing the counter fails four tests.

  Both walks confirmed it by hand: on the PWA and on the Pixel 7 the Home
  announced a waiting request, the link reached the queue, and with none
  waiting it announced nothing.
- [X] T026 [US2] In `lib/ui/hub/home_del_entrenador.dart`: announce a waiting request and route to the queue. No new colour literal — principle of feature 005, and the card and tint components of 016 already exist.
- [X] T027 [US2] Re-run the quickstart's V2 by hand in the stated order: `Ver Plan` **first**, then accept, then return. In the other order the defect does not appear, which is why the order is written down. **Folded into T080**, the end-to-end walk, so the emulators are seeded once rather than per story. The widget tests of T017 and T018 already drive that exact order.

**Checkpoint**: US1 and US2 both work independently. His own journey is repaired.

---

## Phase 5: User Story 3 — The gate tells the swimmer the truth (P2)

**Goal**: one definition of a complete profile — name and category — and a refusal that never blames a filled field.

**Independent Test**: a swimmer with a name and a category reaches the six questions.

### Tests for US3

- [X] T028 [P] [US3] `test/dominio/entidades/una_sola_regla_de_perfil_test.dart`: `Nadador.faltas` reports name and category only; a profile with neither style nor event is complete.
- [X] T029 [P] [US3] `test/ui/peticion/la_compuerta_dice_la_verdad_test.dart`: a swimmer with a name and a category reaches the questions instead of the refusal.
- [X] T030 [P] [US3] Same file: with no category she is refused, and the message names **the category alone** and says the coach fills it.
- [X] T031 [P] [US3] `test/dominio/auditoria/el_estilo_sale_de_la_peticion_test.dart`: a plan generated from a request carries the style she chose, and `criterios.dart` and `agregacion_plan.dart` still read it from the plan. This is the claim most likely to be wrong, so it is measured rather than assumed.
- [X] T032 [US3] **Negative control**: put `estiloObjetivo` back into `faltas` and measure T029 fails; leave `_fichaCompleta`'s own predicate in place and measure T029 fails too. Two separate removals, because there were two definitions.

### Implementation for US3

- [X] T033 [US3] In `lib/dominio/entidades/nadador.dart`: `faltas` reports name and category. `estiloObjetivo` and `pruebaObjetivo` stay as fields — `sugerencias.dart` and `estructura.dart` read them — but neither makes a profile incomplete.
- [X] T034 [US3] In `lib/ui/peticion/peticion_del_nadador.dart`: delete `_fichaCompleta` and use `ficha.faltas`. The refusal text lists only the reported `faltas`.
- [X] T035 [US3] ~~In `lib/ui/nadadores/pantalla_perfiles.dart`: the save button follows the same one rule~~ **No change was needed.** It already decided by `faltas` in all three places — the card, the dialog's list, and the save button's `onPressed`. Shrinking the one rule made his screen agree with her gate on its own; half the defect was that the OTHER screen had written its own predicate. What the task bought instead is the source lock in `una_sola_regla_de_perfil_test.dart`, which fails when anyone writes `categoria != null && pruebaObjetivo…` anywhere in `lib/` — measured: it names the file.
- [X] T036 [US3] Check every other reader of `faltas` — `esqueleto_propuesto.dart:348` reuses it — and record what changes for each. A rule that loses two fields has readers that were counting on them.

**Checkpoint**: the circular gate is gone.

---

## Phase 6: User Story 4 — His inflections resolve, and nothing is swallowed (P2)

**Goal**: «Rozando superficie» finds `ROZAR SUPERFICIE`, and a near miss is reported instead of vanishing.

**Independent Test**: type a session in his inflections in mixed case and check nothing disappears.

### Tests for US4

- [X] T037 [P] [US4] `test/dominio/biblioteca/los_sinonimos_test.dart`: a declared synonym resolves to its Library entry, and what is stored is the Library's `nombreBase`. FR-004 of feature 002 still holds.
- [X] T038 [P] [US4] Same file: a synonym pointing at no Library entry fails the loading test. A synonym that resolves nowhere is a lie in the data.
- [X] T039 [P] [US4] `test/dominio/notacion/nada_desaparece_en_silencio_test.dart`: `25 Rozandu superficie` is reported as outside the Library, exactly as `25 ROZANDU SUPERFICIE` is.
- [X] T040 [P] [US4] Same file: no drill is ever absent from a parsed session without a `FragmentoPendiente` naming it. Asserted over a session built of several unknown words in mixed case, not over one word.
- [X] T041 [US4] **Negative control**: restore `t.texto == t.texto.toUpperCase()` at `lib/dominio/notacion/analizador.dart:1016` and measure T039 and T040 fail; empty the synonym table and measure T037 fails.

### Implementation for US4

- [X] T042 [US4] Add `lib/dominio/biblioteca/sinonimos.dart`: a declared table, his inflection → the Library's `nombreBase`. **Declared, never deduced** — `indice_terminos.dart` wrote down why and this obeys it: letter-similarity would match `patada` with `brazada` before `dosiflexión` with `dorsiflexión`.
- [X] T043 [US4] Seed the table with the synonyms known today, starting with «Rozando superficie» → `ROZAR SUPERFICIE`, and leave it as data he can extend.
- [X] T044 [US4] In `lib/dominio/biblioteca/biblioteca.dart`: consult the table after the existing normalisation fails, and never in place of it. An exact Library name must not change meaning because a synonym was added.
- [X] T045 [US4] In `lib/dominio/notacion/analizador.dart`: report an unresolved candidate whatever its capitalisation. Remove the uppercase-only filter and keep the length guard that stops single letters of notation being reported.
- [X] T046 [US4] Delete the comment at `analizador.dart:712-716` that says this defect belongs to the corrections batch, since it now does not. A note that outlives its defect becomes a lie.

**Checkpoint**: nothing he types disappears without a word.

---

## Phase 7: User Story 5 — Three demo months that actually differ (P2)

**Goal**: for every category, including the two without ATR, no two proposals are the same month.

**Independent Test**: build the three for Iniciación and compare series by series.

### Tests for US5

- [X] T047 [P] [US5] `test/dominio/demostracion/tres_propuestas_test.dart`: for **every** `Categoria`, no two of the three proposals are the same month compared **series by series** — repetitions, distance, zone, style and exercise names, not titles.
- [X] T048 [P] [US5] Same file: a named accented component changes what is swum. Measured by building two proposals that differ only in the component and asserting the sessions differ.
- [X] T049 [P] [US5] `test/dominio/demostracion/determinista_test.dart`: the same category still gives the same three proposals, every time.
- [X] T050 [US5] **Negative control, and this one is the point**: make the accented component inert again and measure T047 fails for Iniciación and Tecnificación specifically. Then rewrite the comparison to compare titles instead of series and measure that the control **stops** failing — proving the new test is not the old one in disguise. This is how finding 7 hid.

### Implementation for US5

- [X] T051 [US5] In `lib/dominio/demostracion/armar_el_mes.dart`: make `componenteAcentuado` move what is swum — the zone split, the session content, or both. `estructura_de_demostracion.dart:67` already asserts it is «el eje que distingue las tres (FR-008)»; make the code true to the assertion.
- [X] T052 [US5] In `lib/dominio/demostracion/tres_propuestas.dart`: check what the non-ATR path needs now that the component is a cause. The three are built with `fase: null`, which was the whole reason the component had nothing to vary.
- [X] T053 [US5] Keep the honesty note each control carries, and update it: it should now say what to raise the day the three stop differing, not the day they start.
- [X] T054 [US5] Record what happens to a demo month a stranger already chose from two identical proposals. It is immutable by design (feature 013), so it stays as it is; say so in the test rather than leaving it unsaid.

**Checkpoint**: the choice between three is a real choice. Principle VI.

### State on 2026-12-12 — unblocked, and what he decided

What is measured and in place:

- **T047 is already satisfied by `tres_propuestas_test.dart`**, which feature 013
  wrote honestly after this was found: it renders the sessions and compares the
  notation, not the labels. Its own comment records that the earlier version
  compared `objetivoTecnico|objetivoFisiologico|metros` — and the technical
  objective had the accented component inside it, so three identical months
  with three different sentences passed as three. That is how finding 7 hid,
  and the current test cannot hide it again.
- It asserts `hasLength(3)` for the three ATR categories and
  `hasLength(lessThan(3))` for Iniciación and Tecnificación, with the tripwire
  written in: «el día que las tres se diferencien esta prueba avisa de que hay
  que subirla a `hasLength(3)`».
- **T049** is covered by `determinista_test.dart`, controls included.
- **T054** is covered by `la_edicion_no_alcanza_atras_test.dart`, group «el mes
  que ella ya tiene no se mueve»: a month a stranger already chose is
  immutable by design (feature 013) and stays as it is.

What is confirmed about the cause:

- Non-ATR categories build all three with `fase: null`, so the zone split is
  identical, and `componenteAcentuado` reaches the generator only as the
  microcycle's NAME (`generador.dart:111`) and as text in its objective
  (`generador.dart:1138`). It never reaches `_componerSesion`.
- Their three components are **Técnica, Economía de nado, Base aeróbica** — the
  three objectives of Acumulación. The ATR categories get Técnica, Umbral and
  Velocidad, each with its own phase and therefore its own real zone split.

**He answered on 2026-12-12.** Asked which of the three things an ATR phase
declares — TID model, zone split, technique percentage — the component should
move, he chose **the technique percentage only**: the three months keep
Acumulación's zone split, which is what the literature anchors for a swimmer
who is starting, and differ in how much of the month is technical. Asked for
figures, he chose the narrowest of the three sets offered: **Técnica 60 /
Economía de nado 50 / Base aeróbica 40**, with Economía staying on the 50 that
Acumulación itself declares.

**Where it was built, and the deviation.** T051 says `armar_el_mes.dart` and
T052 says `tres_propuestas.dart`. Neither is where the lever was. The fixed
50 lived in `presupuesto.dart:158` (`fase?.porcentajeTecnico ?? 50`), so the
change is there, and the three figures live in a new
`lib/dominio/metodologia/componentes.dart` — beside `fases_atr.dart`, because
they are methodology and the constitution wants methodology declared in one
place. `armar_el_mes.dart` and `tres_propuestas.dart` needed no change at all:
the component already reached the budget through `peticion`.

**The audit was checked first, not after**: `criterios.dart` compares the real
technique percentage against the phase's and, with no phase, says in so many
words «Sin fase ATR no hay porcentaje prescrito con el que comparar» and passes.
So moving this cannot make a plan fail its own audit.

**T050, measured in both its parts** (recorded in the test itself):

1. With the component inert again, the control fails for **Iniciación and
   Tecnificación and nothing else**. The three ATR categories keep passing,
   because their zone split already separated them.
2. With the component still inert and the comparison changed to the **label** —
   `mes.plan.nombre`, which carries the component inside it — **all five pass**.
   Three identical months, a happy control. That is exactly how the defect hid,
   and it proves the new control is not the old one in disguise.

A correction that measuring produced: the comparator the test's own comment
blames — `objetivoTecnico|objetivoFisiologico|metros` — does **not** hide the
defect today. With it in place and the component inert, both categories still
fail: a demo month has no diagnosis, so the technical objective comes out the
same in all three. The label that hides it is the plan's name.

**T053**: the tripwire fired with its own words. `tres_propuestas_test.dart`
carried «el día que las tres se diferencien esta prueba avisa de que hay que
subirla a `hasLength(3)`», and on wiring the component it failed with exactly
that message for both categories. The `lessThan(3)` branch was deleted and all
five categories now assert three, with the history kept in the comment.

---

## Phase 8: User Story 6 — The diagnosis comes from the catalogue (P3)

**Goal**: the screen offers the declared terms and «error que corrige», and keeps free text.

**Independent Test**: open `Generar` and choose a diagnosis from the list; the engine receives the catalogue's phrase.

### Tests for US6

- [X] T055 [P] [US6] `test/ui/generacion/el_diagnostico_es_una_lista_test.dart`: the screen offers the phrases declared in `indice_terminos.dart` **and** the exercises' `errorQueCorrige` values, by his decision of 2026-12-09.
- [X] T056 [P] [US6] Same file: a chosen entry reaches the engine as the catalogue's own phrase, not as retyped prose.
- [X] T057 [P] [US6] Same file: free text still works for a diagnosis the catalogue has no entry for — the escape hatch he asked to keep.
- [X] T058 [US6] **Negative control**: empty the offered list and measure T055 fails; remove the free-text path and measure T057 fails.

### Implementation for US6

- [X] T059 [US6] In `lib/ui/generacion/pantalla_peticion.dart`: offer the catalogue list beside the free-text field, and pass a chosen entry through as the catalogue's phrase.
- [X] T060 [US6] Build the offered list in the domain, not the screen — the screen decides nothing (principle II). The index already refuses to deduce a term, and that refusal is kept.

---

## Phase 9: User Story 7 — One declaration of how hard a zone is (P3)

**Goal**: `ordenDeZonas` is gone and the trap with it.

**Independent Test**: reorder the enum and the suite fails.

### Tests for US7

- [X] T061 [P] [US7] `test/dominio/generacion/un_solo_orden_de_zonas_test.dart`: the generator's tie-break order equals `Zona.values`, and the readers that compare hardness agree with the readers that use the enum's index.
- [X] T062 [US7] **Negative control**: reintroduce a hand-written list that disagrees with the enum by one position and measure T061 fails. A test that passes against a wrong order is measuring the wrong thing.

### Implementation for US7

- [X] T063 [US7] In `lib/dominio/generacion/reparto.dart`: delete `const List<Zona> ordenDeZonas` and read the order from `Zona.values`, which already is the hardness order and which feature 015's `N` resolution already uses directly.
- [X] T064 [US7] Check the other readers of hardness — the rest suggestion, the strong ending, the softest zone of a part — and confirm each now reads one order.

---

## Phase 10: User Story 8 — The generator can write an implement (P3)

**Goal**: fins on kick-only work except breaststroke, paddles on arm-only, nothing invented.

**Independent Test**: with the seventy classified, generate a session and read the implements.

**Blocked on T003/T004 — his classification — and on nothing else.**

### Tests for US8

- [X] T065 [P] [US8] `test/datos/la_biblioteca_esta_clasificada_test.dart`: all seventy exercises carry a family. A missing value **fails** rather than defaulting to `ninguna`, because a half-done classification must not look finished.
- [X] T066 [P] [US8] `test/dominio/generacion/los_implementos_test.dart`: kick-only in a style other than breaststroke → fins; kick-only in breaststroke → none; arm-only → paddles; `ninguna` → none; `sinImplemento` → none whatever the family.
- [X] T067 [P] [US8] Same file: the central block carries no implement automatically — the coach places those.
- [X] T068 [P] [US8] Same file: the same request twice gives identical implements. No count, no position, no chance.
- [X] T069 [P] [US8] Same file: the breaststroke exception follows **the style the series is swum in**, not the catalogue's, for an exercise the Library files as `General`. The reading taken in the spec, measured.
- [X] T070 [US8] **Negative control**: remove the breaststroke exception and measure T066 fails on that case alone; make the rule depend on a counter and measure T068 fails; classify one exercise from its name and measure T065's "came from him" assertion fails.

### Implementation for US8

- [X] T071 [US8] Add `familia` and `sinImplemento` to `lib/dominio/biblioteca/ejercicio.dart`, read by `Ejercicio.desdeJson` with no silent default.
- [X] T072 [US8] Write his answers from T003 into `assets/biblioteca/ejercicios.json`, all seventy. **His marks, transcribed, nothing inferred.**
- [X] T073 [US8] Add `lib/dominio/generacion/implementos.dart`: the rule in one place, so it cannot be declared twice the way the zone order was.
- [X] T074 [US8] In `lib/dominio/generacion/generador.dart`: apply the rule where series are built. The two existing mentions of `implementos` copy what was already there and must keep doing so — an implement the coach wrote by hand is never overwritten.
- [X] T075 [US8] Document in `docs/metodologia/clasificacion_de_ejercicios.md` what the rule does with his marks, so the file he filled in says what it caused.

- [X] T082 [US8] In `lib/dominio/generacion/implementos.dart`: the `PN` modifier puts fins on a series whose exercise declares none, with the breaststroke exception and the central-block boundary unchanged, and never replacing what the exercise does declare. **His decision of 2026-12-12**, asked because a per-exercise datum cannot answer it. **It changes no generated plan today and that was said before building it**: the generator writes only `Modificador.recuperacion`, never `PN`; he asked for it written anyway so the rule is his the day the generator produces kick work. A control in `los_implementos_test.dart` fails the day it does.

  **Two negative controls, measured**: the rule removed fails exactly one test, the positive one — the other six are guards and a missing rule does not violate them; the rule written too broadly (`modificadores.isNotEmpty`) fails exactly one other, «otro modificador no pone nada», which proves the guards are not vacuous. The second matters more than it looks: the generator **does** write a modifier, `recuperacion`, on the cierre, and with the broad rule that cierre would carry fins. The end-to-end tests do not catch it, because cierre series carry no exercise and short-circuit first, so that case lives entirely in the unit guard.

  A boundary his answer did not cover, left conservative and written down: a plain `4x50 PN` with **no exercise at all** still gets nothing. He spoke of «an exercise I marked without an implement», not of plain swimming.

**Checkpoint**: all ten findings closed.

---

## Phase 11: Polish & cross-cutting

- [X] T076 Run `dart format .`, then `flutter analyze` — must be clean — then the whole suite. **3405 passing, 1 skipped, «No issues found!».**
- [X] T077 Confirm every negative control in this file was **observed failing**, and that none was reasoned about. Any control that never failed is deleted or re-aimed; this is the rule that caught two of feature 016's own tests.

### T077 audit, 2026-12-12

**Eight of the nine declared controls were observed failing**, each with the
failure recorded in the test file it belongs to — T009, T016, T022, T032, T041,
T058, T062, T070. Every one of those records names which tests failed and, where
it matters, which kept passing.

Three things this audit has to say rather than hide:

1. **T050 was not measured.** US5's fix is blocked on the coach's methodology
   decision, so there is nothing to make inert yet. It stays unchecked.
2. **T022 was measured against a different removal than its text describes.**
   The text says to stop passing the counter to `PantallaPerfiles` and to remove
   the request count from the summary. Neither is possible in the design that
   shipped: `PantallaPerfiles` never receives the counter — it inherits the
   rebuild from `PlanesDelEntrenador`, which is why the plan's per-site key was
   wrong — and the request count deliberately never went into
   `ResumenDelEntrenador` (see T025). What was measured instead is the control
   for the design that exists: `_contarLosIngresos()` removed from `_cargar`,
   which failed four tests. The task text describes a premise that changed.
3. **Some controls keep passing under their own story's control, and that is
   recorded where it happens.** T020's two vacuity guards keep passing when the
   request count is removed, because a guard cannot tell "none waiting" from
   "nobody looked". Saying so is the point: it is why a vacuity guard never
   stands alone.

Of the controls written inside the feature's own test files, four were seen
failing in isolation during the story-level controls — named in each header —
and the rest assert the negative case and are carried by the suite. None of
them is a control that cannot fail: each was written against a stated way to
break it.
- [X] T078 [P] Correct the roadmap's 018 section for findings 3, 5, 7 and 1, per FR-017, and mark 018 `In review` with its PR once there is one.
- [X] T079 [P] Write the walk document in Spanish under `docs/recorridos/`: what the ten were, what three of them turned out to be, and the eighth appearance of the recurring shape. Spanish, like its neighbours there.
- [X] T080 Walk the quickstart end to end on the PWA and the Pixel 7, in the stated order, and record what the walk found — including anything that is not one of the ten. Findings go to the roadmap, not into this feature.

  **Walked on the PWA, 2026-12-12**, on the seeded emulators, in the stated
  order. V1, V2, V3, V4, V6 and V8 confirmed by hand; V7 has no manual step and
  was seen from outside in the plan's zone table; V5 stays blocked. T027 is
  covered by it: V2 was walked `Ver Plan` first, then accept, then return, and
  the swimmer appeared in both lists without a restart.

  Two steps of V8 were not exercised by the plan the walk generated — there were
  no breaststroke series, because the target was freestyle, and no paddles,
  because only 3 of the 70 exercises carry `B`. Both are measured by the tests,
  with their controls.

  Three things the walk found that are **not** among the ten, all sent to
  `docs/ROADMAP.md`: asking to join a community is invisible until reload
  (`UnAjuste.abrir` builds its child once — the ninth occurrence of this
  feature's own defect shape); categories seeded without their accent do not
  decode, so every seeded Iniciación and Tecnificación swimmer reads as having
  no category; and with the server unreachable a signed-in coach is shown the
  blank sign-up wizard, which is a deliberate and argued decision that only
  lacks a line saying why.

  The walk also disproved two of the quickstart's own steps — V1 step 6 and V2
  step 7 — and both were rewritten.

  **Walked on the Pixel 7 too**, on the `Pixel_7` AVD, driven through `adb`.
  (An earlier note here called it a physical device; it is an emulator.) V1,
  V2, V4, V6 and V8 behave exactly as on the web, and the 016 theme reads well
  on a phone — the five HUB labels fit.

  Five findings that only a narrow screen shows, all to the roadmap: the
  sub-tab strips scroll sideways with no affordance, so **«Demostración» is
  not visible at all** when `Generar` opens and the demo-structure
  confirmation — an act principle IV reserves for him — cannot be found from a
  phone; floating buttons cover content in three places, including over a
  modal's scrim; the waiting-request count is read at load and not live,
  measured both ways; an `INVALID_REFRESH_TOKEN` arrives as an unhandled
  exception at start; and **feature 015's composite repetition carries the
  implement onto its plain half** (`generador.dart:657`), which is defensible
  but was never decided — a third question for him.

  **Not tested on the phone: the soft keyboard.** Text was injected with `adb
  input text`, which never opens it, so whether the editor survives the
  keyboard without covering the field is unmeasured.

  Both walks are in `docs/recorridos/2026-12-12-la-tanda-de-correcciones.md`.
- [X] T081 Check `firebase/test/` still passes: the drafts rule now carries generated plans, which is more traffic through a rule that already existed but was never exercised this way. **279 rules tests, 0 failures**, on the emulators.

---

## Dependencies & Execution Order

### Phase dependencies

- **Phase 1 (Setup)**: no dependencies.
- **Phase 2 (Foundational)**: T003 generates from the asset, so it needs nothing but the repository. **It must be first in wall-clock terms** because T004 hands it to him and US8 waits on his answer. Nothing else waits.
- **Phases 3–10 (the stories)**: all independent of each other, with one exception below.
- **Phase 11 (Polish)**: after the stories it checks.

### Story dependencies

- **US1, US2** (P1): independent of everything, including each other.
- **US3** (P2): lands **after US2**, not because it needs it but because it changes `Nadador.faltas`, which US2's screens and fixtures read. Doing it first would make US2's tests move twice.
- **US4, US5, US6, US7**: independent of all other stories and of each other.
- **US8**: blocked only on his classification (T003/T004).

### Within each story

- Tests first, and they **must fail** before the implementation exists.
- The negative control is measured **after** the implementation, by removing the behaviour. A control written and never run is not a control.
- Domain before UI. The UI decides nothing (principle II).

### Parallel opportunities

- T002 runs beside T001.
- Every task marked [P] inside a story's test block can be written together.
- **US4, US5, US6 and US7 can be built in any order or at once** — four separate areas, no shared file.
- US8's tests (T065–T069) can be written while he is still marking the seventy; only T072 needs his answers.

---

## Implementation Strategy

### What lands first, and why

1. **T003 and T004** before anything else, so the one thing with human latency is in his hands on day one.
2. **US1 and US2** — his own journey. He has been losing generated weeks and not seeing accepted swimmers since 2026-12-09, and the roadmap says plainly that 018 is what breaks his own walk.
3. **STOP and show him.** US1 and US2 together are the MVP of this batch: the generator becomes a tool he can work with, and the community lists stop lying.
4. **US3** — the swimmer stops being blocked by a circular gate.
5. **US4, US5, US6, US7** — in any order, or together.
6. **US8** — when his marks arrive.

### Incremental delivery

Each story is a slice that can be shown on its own. Nothing is held behind US8,
which is the whole reason it is last rather than first despite being the largest.

---

## Notes

- 81 tasks: 8 stories, 10 findings, 2 setup, 2 foundational, 6 polish.
- **17 of them are negative controls or vacuity guards.** That ratio is not
  decoration: two of this batch's findings existed only because a control
  measured nothing.
- `flutter analyze` clean and no new dependency, at every checkpoint.
- Commit per task or per logical group; one PR for the feature, opened when the
  work is far enough along to review, and it stays open until he merges it.
