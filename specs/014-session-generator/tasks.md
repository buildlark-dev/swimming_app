---
description: Task list for feature 014 — The session generator
---

# Tasks: The session generator

**Input**: Design documents from `/specs/014-session-generator/`

**Prerequisites**: [plan.md](./plan.md), [spec.md](./spec.md), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/la-progresion-y-la-sesion.md](./contracts/la-progresion-y-la-sesion.md), [quickstart.md](./quickstart.md)

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on an unfinished task
- **[US1]**…**[US5]**: the user story in [spec.md](./spec.md) the task serves

## Tests are not optional, and the controls are measured

Principle III is non-negotiable here: the lock goes in before the thing it guards, and
**every control is run and its number written down**. This project has already paid for
each of the rules below.

1. **A control that is not measured is not a control.** Feature 014's corrections had one
   that passed with a twenty-field list because the list never scrolled — there was no
   defect left to catch. Every `T0xx Measure the control` task below ends with a number in
   the commit message, and a control that fails nothing means the test was never measuring.
2. **The defect this feature removes is stated in the code as an intention.**
   `Presupuesto.zonasDeSesion` carries the comment *"para poder repartir cada sesión con la
   misma distribución"*. Deleting that comment is part of T012, not a tidy-up: a reader who
   meets it later will restore the behaviour it describes.
3. **Accumulation's pulling-back week is the hardest of its mesocycle, not the softest.**
   It drops 5% of volume and is the only week that reaches A3. It reads like a bug. Every
   place that implements it carries a comment saying why, or somebody will "fix" it.
4. **A correct function nobody calls is this project's most expensive defect**, five times
   over. `comoSeLeeLaSesion` and `explicarLaParte` are the two candidates here: T018 and
   T024 are the locks that watch them.

## Path Conventions

Flutter app at the repository root. Domain in `lib/dominio/` (pure Dart), interface in
`lib/ui/`, tests mirroring both under `test/`.

---

## Phase 1: Setup

**Purpose**: nothing to initialise — no dependency, no collection, no rule. What this phase
produces is the number every later control is measured against.

- [X] T001 Record the baseline on this branch: run `flutter test`, `npm --prefix firebase test` and `npm --prefix firebase/functions test`, and write the three counts into the first implementation commit. Without them, "8 tests failed when the defect came back" is a claim rather than a measurement

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: the week's position, and the type that answers "what does this week have to add
up to". Every story below depends on one or both.

**⚠️ No story work starts until this phase is done.**

- [X] T002 [P] Test in `test/dominio/generacion/la_semana_en_la_peticion_test.dart`: a request with one week field and not the other is refused; a request with both null composes **exactly** what it composes today, plan for plan. The second half is the control — if it drifts, the editor and every hand-written plan changed without anyone asking
- [X] T003 Add `semanaDelMesociclo` and `semanasDelMesociclo` (both `int?`) to `lib/dominio/generacion/peticion.dart`, and the one-without-the-other refusal to `lib/dominio/generacion/validacion_peticion.dart`. Null means a one-off microcycle, which is what the editor produces
- [X] T004 [P] Test in `test/dominio/generacion/objetivo_del_microciclo_test.dart`: `objetivoDelMicrociclo` is pure and total — every category × phase × position gets an answer, refusals included; `semana` outside `1..deCuantas` refuses rather than clamping; a category that does not use ATR gets all its volume in A1
- [X] T005 Create `lib/dominio/generacion/objetivo_del_microciclo.dart` with `ObjetivoDelMicrociclo` and the sealed `ObjetivoListo` / `NoSePudoFijarElObjetivo`, per [data-model.md](./data-model.md). **With the week's position null the target is the phase's envelope split** — which is today's behaviour, so nothing changes until US5 gives the position a value
- [X] T006 Checkpoint: `flutter test` green, and the plan a null-position request produces is byte-identical to the one before T003

---

## Phase 3: User Story 1 — A week whose intensity adds up (Priority: P1) 🎯 MVP

**Goal**: no session contradicts its own declared purpose, and the week's totals land on the
week's target.

**Independent test**: compose a microcycle for every category and phase; no session mixes a
declared low-intensity purpose with AT or Máx, and the sessions of a week are not all alike.

- [X] T007 [P] [US1] Test in `test/dominio/generacion/la_semana_cuadra_test.dart`: for every category and every phase the engine supports, no session holds intensity work that contradicts its declared purpose (SC-001), and the week's totals match the week's target within tolerance (SC-002)
- [X] T008 [P] [US1] Test in the same file: in every microcycle with more than one prescribed band, **at least two sessions differ in zone composition** (SC-003). This is the one that fails today for every category at once
- [X] T009 [P] [US1] Test in `test/dominio/generacion/papeles_de_la_semana_test.dart`: the roles' metres sum to the week's volume **exactly**; a `tecnicaYBase` or `recuperacion` role holds no `at` and no `resistenciaIntensiva`; a `calidad` role never immediately follows a `carga` role; roles come back in calendar order
- [X] T010 [P] [US1] Test in the same file: when the week's target cannot be met without giving a low-intensity role a band it may not hold, the result is a refusal carrying the numbers — **not** a session composed anyway
- [X] T011 [US1] Create `lib/dominio/generacion/papeles_de_la_semana.dart`: `PapelDeSesion`, `CaracterDeSesion`, and `papelesDeLaSemana({objetivo, sesiones})` returning the sealed `PapelesRepartidos` / `NoSePudoRepartir`. The load-ordering rule of section 4 step 6 — *quality first, metabolic load after* — is applied across the week here, the same rule `compositor_sesion.dart` already applies inside a session
- [X] T012 [US1] Change `lib/dominio/generacion/presupuesto.dart`: `calcularPresupuesto` consumes the week's target instead of computing the phase split itself, and **`zonasDeSesion(int)` is removed along with the comment that states the defect as an intention**. Leaving the comment leaves an instruction to restore the bug
- [X] T013 [US1] Wire `lib/dominio/generacion/generador.dart`: compose one session per role, with the role's metres and its allowed bands, instead of calling `presupuesto.zonasDeSesion(i)`
- [X] T014 [US1] Update the existing tests in `test/dominio/generacion/` that assume every session of a week is alike. Each one that changes gets a line saying why the old expectation was wrong — they were locking the defect
- [X] T015 [US1] **Measure the control**: restore the per-session split, run the suite, write the number of failures into the commit message, restore the fix. Expected to be large; if it is small, T007–T010 are not measuring what they claim
- [X] T016 [US1] Checkpoint: US1 is deliverable on its own. A week whose intensity adds up is the difference between output that can be swum and output that cannot

---

## Phase 4: User Story 2 — A session that says what it is (Priority: P2)

**Goal**: the one line above a session is true of the session.

**Independent test**: compose sessions covering every zone combination the engine can
produce; no description names a band the session does not hold, and none omits the hardest
band it does.

- [X] T017 [P] [US2] Test in `test/dominio/generacion/la_descripcion_no_miente_test.dart`: a session with only A1 and A2 is described as such; a session holding any Máx says so **whatever the dominant band is by metres** (SC-004); the previewed RPE comes from the hardest band present and not from the one with the most metres
- [X] T018 [P] [US2] Lock in the same file: read the source of `lib/dominio/generacion/generador.dart` and fail if `_zonaDominante` appears in the description path. The function stays — "which band has the most metres" is a real question — but it stops being the answer to a different one
- [X] T019 [US2] Create `lib/dominio/generacion/como_se_lee_la_sesion.dart`: `comoSeLeeLaSesion(Sesion)` returning the description and the previewed RPE, derived from the session's own series and from nothing else
- [X] T020 [US2] Wire `lib/dominio/generacion/generador.dart`: `_objetivoFisiologico` and `_rpePrevisto` are computed **after** composition, from the composed session. The microcycle keeps being named by its accentuated component, and that name is never the source of a session's intensity description (FR-012)
- [X] T021 [US2] **Measure the control**: put the description back on `_zonaDominante`, run the suite, write the number into the commit message
- [X] T022 [US2] Checkpoint: US1 + US2 — a week that can be swum and a label that does not lie about it

---

## Phase 5: User Story 3 — Each part explains itself (Priority: P3)

**Goal**: a swimmer opens a part and reads what it is for, why its series are there, and
what it should feel like.

**Independent test**: open every part of a generated session; each one carries an
explanation or says it could not be explained, and none makes a claim about the reader.

- [X] T023 [P] [US3] Test in `test/dominio/generacion/explicacion_de_parte_test.dart`: every part of every generated session, across all categories and phases, either carries an explanation or carries the reason it could not be explained (SC-005). No part is silently blank
- [X] T024 [P] [US3] Lock in the same file: **no explanation the engine can produce contains a claim about the reader** (SC-006, FR-015). Generate the full matrix and check every sentence. This is the lock that stops the engine from acquiring an opinion about a swimmer it has never seen
- [X] T025 [P] [US3] Test in the same file: exercise names inside explanations match the Library exactly — no abbreviating, no rewriting, no correcting (FR-018, and FR-004 of feature 002)
- [X] T026 [US3] Create `lib/dominio/generacion/explicacion_de_parte.dart`: `explicarLaParte({parte, fase, componenteAcentuado})` returning `ExplicacionDeParte`. Every sentence traces to the zone, the exercise as the Library names it, the phase, the accentuated component, or the interval. **Derived, never stored** — which is what makes FR-037 free and FR-017 true by construction
- [X] T027 [US3] A part opens into its explanation in `ParteDeSesion`, `lib/ui/nadador/sesion_en_lectura.dart`. One change covers two screens: `pantalla_sesion_del_dia.dart` already uses the same widget, which is why it was moved out of it in the corrections PR
- [X] T028 [P] [US3] Widget test in `test/ui/nadador/una_parte_se_explica_test.dart`: a part opens, reads in Spanish, and reads with no connection. The control: a part the engine cannot explain shows the reason and not an empty expandable
- [X] T029 [US3] **Measure the control**: make `explicarLaParte` return generic text for everything, run the suite, write the number into the commit message
- [X] T030 [US3] Checkpoint: a stranger can read a session and know what she is doing

---

## Phase 6: User Story 4 — A session shaped like one of his (Priority: P4)

**Goal**: declared intervals, a technical focus per session, styles that rotate.

**Independent test**: compose a full microcycle and compare its shape against the
methodology's session structure and against sheet **Sem 04-08 Ago** of the coach's
macrocycle.

- [X] T031 [P] [US4] **Desbloqueada y cerrada el 2026-12-09.** Test de que cada serie declara su intervalo (FR-019). Lo que estaba en duda era de dónde sale un tiempo de salida sin velocidad crítica, y el entrenador lo cerró: «Esos ritmos no estarán. Solo se trabajará con tiempos de descanso indicando el esfuerzo (subjetivo) al que se debe realizar el ejercicio». Así que el intervalo tiene dos formas y no una: con velocidad crítica medida, tiempo de salida calculado; sin ella, descanso por zona más esfuerzo subjetivo. Medido en `test/dominio/generacion/los_tiempos_test.dart` y `el_descanso_de_mientras_test.dart`
- [X] T032 [P] [US4] Test in the same file: each session of a microcycle carries a technical focus distinct from its siblings (FR-020), and styles rotate within the prescribed distribution (FR-021)
- [X] T033 [US4] **Cerrada con T031.** `Serie.tiempoSalida` se pone desde la velocidad crítica cuando se sabe, y se deja nulo cuando no. Se intentó desde `EstimacionDuracion` y no se sostiene: ese ritmo es una media por categoría **que incluye las pausas**, buena para saber si el volumen cabe en la sesión y falsa como instrucción para salir de la pared — daba un 50 de A1 saliendo cada 2'25". Los cinco ritmos por categoría que lo arreglarían **no van a existir** por decisión del entrenador, así que la rama sin velocidad crítica entrega descanso y esfuerzo en lugar de un número inventado
- [X] T034 [US4] Give each session of a microcycle its own technical focus in `lib/dominio/generacion/generador.dart`, derived from the role and the rotating style
- [X] T035 [US4] Extend the style rotation in `_estiloDeSesion` so it rotates across the week rather than repeating, within the prescribed style distribution
- [X] T036 [US4] **Measure the control**: drop the intervals and the per-session focus, run the suite, write the number into the commit message
- [X] T037 [US4] Checkpoint: a generated week is recognisable as this coach's work

---

## Phase 7: User Story 5 — Weeks that go somewhere (Priority: P5)

**Goal**: the weeks of a mesocycle progress the way the coach's rule says, per phase.

**Independent test**: compose mesocycles of four, five and six weeks in each phase and check
volume and ceiling move the way that phase says.

- [X] T038 [P] [US5] Test in `test/dominio/metodologia/progresion_del_mesociclo_test.dart`: Accumulation rises 5%, 5%, falls 5%, repeating; Transformation holds; Realisation falls. A five-week Accumulation rises again at week five — **the fall is a period, not "the last week"**
- [X] T039 [P] [US5] Test in the same file: in Accumulation the ceiling rises and the hardest band the phase admits appears **only in the pulling-back week and in a single session of it**; in Transformation and Realisation the ceiling holds
- [X] T040 [P] [US5] Test in `test/dominio/generacion/objetivo_cumple_el_envolvente_test.dart`: **the envelope property** — for every category, every phase and every length from 2 to 6, the per-week targets sum into the phase's published envelope. This is what replaces auditing the envelope on every plan, and it covers every mesocycle the engine could produce rather than the ones that happen to exist
- [X] T041 [P] [US5] Test: the engine refuses with a stated impediment when a step would leave the category's volume range, and does **not** clip. A clipped week silently stops being the week the rule asked for
- [X] T042 [US5] Create `lib/dominio/metodologia/progresion_del_mesociclo.dart`: one `ProgresionDelMesociclo` per `FaseAtr`, total over the enum. **A phase without one must not compile** — no runtime fallback to "rises", because a forgotten phase would then silently get Accumulation's rule
- [X] T043 [US5] Wire the progression into `objetivoDelMicrociclo` in `lib/dominio/generacion/objetivo_del_microciclo.dart`. Realisation's volume may go below the category's range: section 250 of the methodology allows it when the fall is deliberate and progressive
- [X] T044 [US5] Add the second branch to `CriterioIntensidadesFase` in `lib/dominio/auditoria/criterios.dart`: a plan that declares its position in a mesocycle is measured against **that week's target**; one that does not keeps today's envelope comparison exactly. The signature `evaluar(Plan)` does not change, and the other twelve criteria are not touched
- [X] T045 [P] [US5] Test in `test/dominio/auditoria/la_auditoria_mide_la_semana_test.dart`: a correct first week of Accumulation — pure A1-A2, Z3 at 0% — **passes** C03, and the control that a hand-written plan with no declared position is still measured against the envelope, with the same verdict as before this feature
- [X] T046 [US5] `lib/dominio/demostracion/armar_el_mes.dart` passes each week its position: 1..4 of 4. The month inherits the progression and gets no rule of its own (FR-023 of this spec, and the comment the file already carries predicting this)
- [X] T047 [US5] `lib/dominio/macrociclo/derivar_macrociclo.dart` passes each mesocycle's own numbering to each of its microcycles
- [X] T048 [P] [US5] Test in `test/dominio/demostracion/el_mes_progresa_test.dart`: a trial month's four weeks walk the coach's numbers for Precompetitivo — 1900 · 2000 · 2100 · 2000 — and the fourth is the **only** one that reaches A3, in a single session. If the fourth week comes out as the easiest of the four, the rule was implemented upside down
- [X] T049 [US5] **Measure the control**: flatten the progression so every week is the same, run the suite, write the number into the commit message
- [X] T050 [US5] Checkpoint: all five stories done

---

## Phase 8: Polish & verification

- [X] T051 [P] `dart format lib test` and `flutter analyze` clean. Watch for the drift that has twice dragged unrelated files into a commit: format only what this feature touched, and check `git status` before staging
- [X] T052 Run the three suites and record the counts against T001's baseline: `flutter test`, `npm --prefix firebase test`, `npm --prefix firebase/functions test`. The last two are regression only — this feature touches no rule and no function
- [X] T053 Walk it: un mes de Acumulación generado entero, volcado y leído contra la hoja `Sem 04-08 Ago`. Lo que encontró y las 2850 pruebas no está escrito en la sección «The walk» del [quickstart](./quickstart.md): **las series se construyen por aritmética y no como series** —`650 O. KICK`, `11×50`, `575`— y falta el nado de calentamiento con el que él abre. Es el resto del hallazgo 7, no es una regresión, y necesita que él diga cómo arma una serie, igual que hizo con la progresión
- [ ] T054 **SC-009, and it is the coach's to answer**: put a generated Accumulation week for Precompetitivo next to sheet `Sem 04-08 Ago` of `Macrociclo - Precompetitivo Agosto.xlsx` and ask whether it is the same kind of week. No test settles this one
- [X] T055 **SC-012**, comprobado por construcción y no por instantánea: el diff de `lib/` no contiene ni una escritura a `mesesDeDemostracion` ni ningún `.set(`/`.update(` nuevo. Los dos campos nuevos viven en `Plan` y se escriben solo al componer; las explicaciones se derivan al leer, de la sesión guardada, sin tocarla. Un mes compuesto antes de esta feature se lee idéntico porque nada lo reescribe
- [X] T056 `docs/ROADMAP.md`: 014 en revisión con lo que el entrenador dictó y las dos entradas que siguen pendientes —los descansos y cómo se arma una serie—, que es lo que 015 no tiene que volver a descubrir

---

## Phase 9: How a set is written, and the intervals

**Purpose**: the rest of finding 7, and FR-019. Everything here was decided by the coach on
2026-12-08 — see *How the intervals are decided* and *How a set is written* in the spec.
Nothing in this phase waits on anybody; two derived tables go back to him for correction
before they are used, which is review and not a block.

### Cómo se escribe una serie

- [X] T057 [P] Test en `test/dominio/generacion/la_sesion_se_escribe_como_serie_test.dart`: el 40/50/10 sale **exacto** en toda la matriz, con la apertura y el cierre escalando con el volumen de la sesión. Control: hoy sale 800/975/200 sobre 1975, que no es 40/50/10
- [X] T058 [P] Test en el mismo archivo: **ninguna serie generada pasa de 12 repeticiones ni sale una repetición única de más de 400 m**. Es `650 O. KICK`, `11×50` y `575` convertidos en cerrojo
- [X] T059 [P] Test en el mismo archivo: un bloque que no cabe en una serie limpia se parte en **compuesta, de mayor a menor** — su propio ejemplo, `400 + 4×100 + 8×50`
- [X] T060 Crear `lib/dominio/generacion/como_se_escribe_una_serie.dart`: distancias admisibles por categoría, estrechadas por la fase; la de la serie principal sale de la prueba objetivo; y el reparto en compuesta. Puro y total
- [X] T061 Cambiar `lib/dominio/generacion/compositor_sesion.dart` para que la apertura y el cierre escalen y el 40/50/10 salga exacto
- [X] T062 Cambiar `_serie` en `lib/dominio/generacion/generador.dart` para que deje de emitir una repetición de todo cuando nada divide: usa `comoSeEscribeUnaSerie`
- [X] T063 Añadir el nado de apertura —su `300 Nado Libre (A1)`, escalado— antes del trabajo técnico de la parte inicial
- [X] T064 Rotar los drills **dentro** de la serie técnica, dos repeticiones por drill, en lugar de repetir uno solo. Su `8×50 TEC E` recorre cuatro
- [X] T065 **Enseñada el 2026-12-08 y corregida el 2026-12-09.** La tabla de categoría × fase con sus distancias. Lo que corrigió no fueron las distancias sino **cómo se escribe la línea**: «no se tiene que leer todo por repeticiones. Si al inicio es 300 de Crol suave se escriben los 300 cerrados». De ahí sale `cerradoSiCabe` en `comoSeEscribe`, y el candado en `la_sesion_no_se_fragmenta_test.dart`
- [X] T066 **Medir el control**: devolver `_serie` a la aritmética de hoy, contar y escribir el número

### Los tiempos

- [X] T067 [P] Test en `test/dominio/generacion/los_tiempos_test.dart`: con marcas de 200 y 400 del estilo, el motor estima la velocidad crítica y de ahí el tiempo de salida; con una sola marca, o ninguna, **no la inventa**
- [X] T068 [P] Test en el mismo archivo: sin velocidad crítica cada serie lleva un **descanso proporcional al tiempo nadado**, creciente con la intensidad, y la misma proporción da más segundos detrás de un 200 que de un 50
- [X] T069 [P] Test en el mismo archivo: una nadadora con mes de prueba —sin marcas— nunca recibe un tiempo de salida calculado, y **sí** recibe descansos
- [X] T070 Crear `lib/dominio/generacion/velocidad_critica.dart`: estimarla de `Nadador.marcas` con los esfuerzos máximos de 200 y 400 del estilo (sección 9). Nula cuando falten, sin aproximar
- [X] T071 Crear `lib/dominio/generacion/descansos.dart`: el descanso como fracción del tiempo nadado, por zona, en un solo sitio y declarado como `Supuesto` en cada plan que lo use — igual que `ritmoMedioMetrosPorMinuto`
- [X] T072 Poner `Serie.tiempoSalida` en `generador.dart` por los dos caminos, y dejar dicho en el plan cuál se usó
- [X] T073 **Enseñarle los segundos** que salen de las proporciones para sus propias series —`8×50 TEC`, `6×100 A2`, `8×100 AT`— y corregir antes de cerrar
- [X] T074 **Medir el control**: quitar los descansos, contar y escribir el número

---

## Dependencies

```text
Setup (T001)
  └─ Foundational (T002–T006)   ← blocks everything
       ├─ US1 (T007–T016)   P1 · MVP · deliverable alone
       │    └─ US2 (T017–T022)   P2 · needs composed sessions to describe
       │         └─ US3 (T023–T030)   P3 · explaining an incoherent session makes it worse
       ├─ US4 (T031–T037)   P4 · independent of US2 and US3
       └─ US5 (T038–T050)   P5 · needs US1's roles; T044 only becomes necessary here
            └─ Polish (T051–T056)
```

**US4 can run in parallel with US2 and US3** — different files, no shared expectation.

**T044 belongs to US5 and not to US1.** Under US1 alone each week's target *is* the phase's
envelope, so `CriterioIntensidadesFase` stays green without touching it. It is the
progression that makes a correct week sit outside the envelope on purpose.

## Implementation Strategy

**MVP is US1 and nothing else.** A week whose intensity adds up and no session that
contradicts its phase is what makes the output trainable; everything after it makes a
correct plan easier to read, which is worth nothing on a plan that is wrong.

Ship US1, walk it, then US2. US3 is where the feature starts paying for a stranger who has
never been coached, and US5 is where four weeks stop being the same week four times.
