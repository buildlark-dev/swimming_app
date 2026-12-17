---

description: "Task list for feature 025 — the session says what it means"
---

# Tasks: The session says what it means

**Input**: design documents in `/specs/025-the-session-says-what-it-means/`

**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/ui.md, quickstart.md — and the checklist's final section, «Re-validated 2026-12-16, after feature 024», which says what changed in this spec and why.

**Branch**: `025-the-session-says-what-it-means`, cut from the tip of 024 because both touch `sesion_en_lectura.dart`.

**Tests**: yes, and the order matters. The measurement in Phase 1 must FAIL before anything is built.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: different file, no dependency on an unfinished task
- **[Story]**: US1, US2, US3

---

## What no task may do

Read this before starting. Each of these is settled, and reopening one is rework:

- **Move `lineasDe` into `lib/dominio/`.** An architecture test from the 001 keeps presentation out of the domain.
- **Collapse in the generator.** It would lose the Biblioteca's exact names, which FR-004 of the 002 requires character by character (invariant L5).
- **Change what a plan stores.** SC-003: the same session generated before and after holds the same series, metres and order.
- **Flatten the composite repetition** of feature 015.
- **Offer to edit a session.** Signed is immutable; the 024 added the test.
- **Add a dependency to `pubspec.yaml`.** Principle VII requires a named problem and this feature has none.
- **Touch `firestore.rules`.** If the rules count moves off 284, stop and find out what happened.
- **Write a definition the app composed.** Principle IV. Seeding a *test* fixture is fine and is not the same thing — say which you are doing.
- **Create a new table of meanings.** The house exists and is empty; see research.md decision 3.

---

## Phase 1: Setup and the measurement that must fail

**Purpose**: establish the baseline, and prove the defect is where the plan says before touching anything.

- [X] T001 Record the baseline in `specs/025-the-session-says-what-it-means/research.md` under a new heading: run `flutter analyze` (expect clean), `flutter test` (expect 3602 passing, 1 skipped) and `cd firebase; npm test` (expect 284 of 284). **If the rules count differs, stop**: this feature changes no rule, so a different number means something nobody asked for.
- [X] T002 Write `test/ui/nadador/las_lineas_suman_lo_que_la_parte_dice_test.dart`: generate a session per category, and for each part assert that the sum over `lineasDe(parte)` of `linea.repeticiones * linea.distancia` equals `parte.metros`. **This test MUST FAIL now** — Iniciación's initial part gives 150 against 250, Precompetitivo/Acumulación's gives 500 against 800. Record both numbers in the test as a comment.
- [X] T003 **Gate.** If T002 passes before any change, the defect is not where the plan says. **Stop, find out where it is, and write that down** in `research.md` before continuing. Do not adjust the test until it fails.

**Checkpoint**: the defect is reproduced by a test, in numbers, before a line of production code moves.

---

## Phase 2: Foundational (blocking)

**Purpose**: the one thing both US1's tests and the measurement phase need.

- [X] T004 In `test/dominio/notacion/ayuda_pruebas.dart` (or a new sibling if it does not fit), add a helper that generates one session for a given category and phase using `Generador` with `cargarBibliotecaReal()` and `cargarIndiceReal()`. Build `PeticionGeneracion` with at least three `diasDisponibles`; **Iniciación goes without `faseAtr`** because it does not use the ATR model and the generator throws `GeneracionImposible`; **Competitivo/Acumulación at 90 minutes is `GeneracionImposible`** and is not a usable case. Cover Iniciación, Precompetitivo/Acumulación and Precompetitivo/Transformación.

**Checkpoint**: sessions can be generated from a test without each test rebuilding the request.

---

## Phase 3: User Story 1 — a grouped line states the repetitions it holds (Priority: P1) 🎯 MVP

**Goal**: the line stops understating the work. Three series of `2×25` read as six.

**Independent Test**: T002 passes, and a line's own stated repetitions times its distance equals its own metres.

**Why it is the MVP**: it fixes a number a swimmer acts on and a coach approves, and it needs nothing from him.

### Tests for US1 — write first, confirm they fail

- [X] T005 [P] [US1] In `test/ui/nadador/lineas_de_parte_test.dart` (extend if it exists), assert **on the line itself** that `linea.repeticiones * linea.distancia == linea.metros`, for every line of every part of every generated session. **Do NOT compare either number to a hand-written fixture**: a fixture with the wrong count in it passes, and that is exactly how this defect survived features 014 and 016.
- [X] T006 [P] [US1] In `test/ui/nadador/lineas_de_parte_test.dart`, assert that a run of three same-shape series yields **one** line whose `repeticiones` is three times one series' count, and that `series.length` is 3.
- [X] T007 [P] [US1] In `test/ui/nadador/lineas_de_parte_test.dart`, assert invariant **L4 unchanged**: a part whose series are all different yields lines with empty `nombres`, and each such line reads byte for byte as today. A run of one is not a group and its count was never wrong.
- [X] T008 [P] [US1] In `test/ui/nadador/lineas_de_parte_test.dart`, assert invariant **L3 unchanged**: series of different distances do not group; series of different zones do not group; a non-technical series does not group with a technical one; and **same-shape series that are not adjacent are not collected together**, because order within a part is his.
- [X] T009 [P] [US1] In `test/ui/nadador/lineas_de_parte_test.dart`, assert the composite repetition of feature 015 is not flattened when it sits beside same-distance siblings.
- [X] T010 [US1] In `test/ui/nadador/la_linea_dice_sus_repeticiones_test.dart`, a widget test: mount a session, assert first that `linea-de-parte-inicial-1` **exists** (the 017 rule), then read it and confirm it states the combined count and each drill's share. The notation uses `×`, the multiplication sign, inside a `SelectableText` — **find it by key, never by its text**.

### Implementation for US1

- [X] T011 [US1] In `lib/ui/nadador/lineas_de_parte.dart`, change `repeticiones: primera.repeticiones` to the combined count — `tirada.length * primera.repeticiones`. Add a doc comment on the field stating the invariant **FR-001b**: repetitions times distance equals metres, which holds because `_seJuntan` forces every series in a run to share both, and explaining that the two numbers drifted apart once and nothing noticed.
- [X] T012 [US1] In `lib/ui/nadador/lineas_de_parte.dart`, expose each drill's share alongside its name so the widget can write `2: O. KICK`. The share is that series' own repetitions. Keep `nombres` empty for a run of one (L4).
- [X] T013 [US1] In `lib/ui/nadador/sesion_en_lectura.dart`, in `_UnaLinea`, write the second line as the shares instead of `nombres.join(' · ')`. **Keep it one `SelectableText` of two lines with one style**: the 005's V6 lock rejected two stacked selectable texts because each is a 48 px touch target and a collapsed line would measure 96 — taller than the four lines it replaced.
- [X] T014 [US1] In the same file, give each line the key `linea-de-parte-$tipo-$i` from `contracts/ui.md`. Without it the regression test cannot name which line claimed what, which is part of why this lived through two features.
- [X] T015 [US1] Run `flutter test test/ui/nadador/` and confirm T002 now **passes**. Run `flutter analyze`.

**Checkpoint**: US1 is complete, shippable alone, and needs nothing from the coach.

---

## Phase 4: User Story 2 — whoever is reading can find out what a word means (Priority: P1)

**Goal**: any drill name or intensity abbreviation in a session can be asked about, by either reader, and is answered or named as unexplained.

**Independent Test**: open a session with the meanings table **empty** and confirm every term answers honestly by name.

### Research task, measured not reasoned

- [X] T016 [US2] **Measure whether the zones are already answered.** `ZonaTid.descripcion` in `lib/dominio/metodologia/zonas.dart` holds a real sentence for all seven, and the session already prints «A1: suave (1-2 de 10), descansa 15°». Print all seven descriptions, compare them against what the spec asks for — the meaning of the word, not the label expanded — and **write the verdict into `research.md` with the evidence**. If they already qualify, that is seven fewer things he has to write; if not, say why. **Do not reason this: look at the seven strings.**

### Tests for US2 — write first, confirm they fail

- [X] T017 [P] [US2] In `test/dominio/notacion/significado_de_un_termino_test.dart`, a test that builds a `Glosario` with `incorporados` holding one clarified term and confirms it is found, case-insensitively. **This is a test fixture, not methodology** — it is a made-up word for a test, not a definition shipped to anyone.
- [X] T018 [P] [US2] In `test/dominio/notacion/significado_de_un_termino_test.dart`, confirm that a term with no meaning returns the **not-explained-yet** outcome naming the term, and **never a composed sentence**. This is FR-006, and it is rule R3 of the 002 restated for the reader.
- [X] T019 [P] [US2] In `test/dominio/notacion/significado_de_un_termino_test.dart`, a test that each family routes to its own home: drill name to `Ejercicio`, intensity to `ZonaTid`, implement to `Implemento`, modifier to `Modificador`. No term resolves in two families (the ambiguity edge case in the spec).
- [X] T020 [US2] In `test/ui/nadador/preguntar_que_significa_test.dart`, a widget test: assert `que-significa-$termino` exists beside a term, tap it, assert `significado-de-$termino` appears, dismiss it and assert the session is back at the same position (FR-010).
- [X] T021 [US2] **The coach-side test**, in `test/ui/nadador/preguntar_que_significa_test.dart`. Mount a session with `paraElEntrenador: true` and assert `que-significa-$termino` is there too. Without this, «both readers, four places» is only true by reading the code. One test is enough — all four places render the same widget.
- [X] T022 [US2] In `test/ui/nadador/preguntar_que_significa_test.dart`, a test that with the table **empty**, asking still works and `sin-significado-$termino` names the term. This is the test that proves the feature is deliverable before he writes anything.

### Implementation for US2

- [X] T023 [US2] In `lib/dominio/repositorios/repositorios.dart`, add `RepositorioGlosario` with read-all and write-one. Document in its doc comment that `Glosario(incorporados:)` has existed since the 002 and **has never had a caller** — searching `lib/` and `test/` for `incorporados` outside its own file returns nothing — so this is the way in, not a new house.
- [X] T024 [US2] Implement it twice, as every repository in this project is: the in-memory double in `lib/datos/memoria/repositorios_memoria.dart` and the persistent one in `lib/datos/local/`, so a clarification survives the screen closing and is readable with no connection (FR-007). **Not in memory**: the 023's signature looked saved and was not.
- [X] T025 [US2] In `lib/dominio/notacion/significado_de_un_termino.dart`, build the lookup that routes a term to its family and returns found / not-explained-yet / not-a-term, reading the `Glosario` built from the repository. Put it where the domain can hold it; **no code path may compose a definition**.
- [X] T026 [US2] In `lib/ui/nadador/sesion_en_lectura.dart`, make a term askable with key `que-significa-$termino`, the answer `significado-de-$termino`, the refusal `sin-significado-$termino`. **Unconditioned on `paraElEntrenador`** — he decided on 2026-12-16 that this is not one of the three pieces that are hers.
- [X] T027 [US2] Run `flutter test test/ui/nadador/ test/dominio/notacion/` and `flutter analyze`.

**Checkpoint**: asking works, with nothing written, for both readers.

---

## Phase 5: User Story 3 — the coach sees which words have no meaning yet (Priority: P3)

**Goal**: the gap is a list he works through, not something a swimmer discovers.

**Independent Test**: with some terms unexplained, exactly those are listed; with none, it says so.

- [X] T028 [P] [US3] In `test/ui/nadador/los_terminos_sin_significado_test.dart`, a test that exactly the unexplained terms appearing in sessions are listed under `terminos-sin-significado`, each as `termino-sin-significado-$termino`.
- [X] T029 [P] [US3] In `test/ui/nadador/los_terminos_sin_significado_test.dart`, a test that when every term has a meaning, `todos-los-terminos-explicados` is shown. **An empty list and a failed read look identical**, and this project already paid for that confusion — FR-008 of the 024 exists because of it.
- [X] T030 [US3] Implement the view with those three keys, in `lib/ui/nadador/terminos_sin_significado.dart`, reached from where the coach already reads his swimmers.
- [X] T031 [US3] Run `flutter test` for the touched directories and `flutter analyze`.

**Checkpoint**: all three stories work independently.

---

## Phase 6: Measurement — ten controls, removed not reasoned

**Purpose**: prove each control fires by taking it out and seeing what falls. **This is a phase, not polish.** In the 024 it found an assertion that had been deleted with a test file, leaving a stated requirement unguarded and the suite green.

**Rule**: a control that does not fire is reported **NOT MEASURED with its reason** in `research.md`, never ticked quietly.

- [ ] T032 Put back `primera.repeticiones` in `lib/ui/nadador/lineas_de_parte.dart`. Expect T005 and T002 to fall. Record which and how many.
- [ ] T033 **Expected NOT to fire, and this is written in advance so nobody forces it.** In `test/ui/nadador/lineas_de_parte_test.dart`, rewrite the FR-001b assertion to compare each number against a hand-written fixture instead of against each other, then restore the false count. **The suite is expected to stay green** — and that is the whole argument for pairing the two numbers. Report NOT MEASURED with that reason; **do not invent a failure and do not weaken anything**. Then restore both.
- [ ] T034 In `lib/ui/nadador/sesion_en_lectura.dart`, join the names with `·` again instead of the shares. Expect the US1 form test to fall.
- [ ] T035 In `lib/ui/nadador/lineas_de_parte.dart`, give a single-series line a `nombres` list. Expect the L4 test to fall.
- [ ] T036 In `lib/ui/nadador/lineas_de_parte.dart`, let `_seJuntan` ignore distance. Expect the grouping test to fall.
- [ ] T037 In `lib/ui/nadador/lineas_de_parte.dart`, gather same-shape series across the whole part instead of only adjacent runs. Expect the order test to fall.
- [ ] T038 In `lib/ui/nadador/lineas_de_parte.dart`, drop the composite-repetition guard. Expect the 015 test to fall.
- [ ] T039 In `lib/ui/nadador/sesion_en_lectura.dart`, remove the `que-significa-$termino` key. Expect the US2 test to fall.
- [ ] T040 In `lib/dominio/notacion/significado_de_un_termino.dart`, return a composed sentence for an unexplained term. Expect the FR-006 test to fall. **This is the principle IV control** and it matters most of the ten after the count.
- [ ] T041 In `lib/ui/nadador/sesion_en_lectura.dart`, condition the asking key on `paraElEntrenador`. Expect the coach-side test (T021) to fall.
- [ ] T042 Write all ten results into `research.md` as a table: control, what was removed, what fell. Say plainly which did not fire and why. Confirm the tree is clean afterwards with `git status`.

**Checkpoint**: every control is measured or explicitly reported unmeasured.

---

## Phase 7: Closing

- [ ] T043 Run the full suite: `flutter analyze`, `flutter test`, and `cd firebase; npm test`. Compare against the T001 baseline. **Rules must still be 284 of 284.**
- [ ] T044 Walk it by hand against the seeded emulators, as the coach and as the swimmer, following `quickstart.md`. Write it up in `docs/recorridos/` **in Spanish**, dated. **It must include the empty-table case**: if asking with zero meanings written is useless, this feature cannot be delivered before he writes seventy definitions, which is what the plan set out to avoid. Say what the walk did not cover.
- [ ] T045 Update the 025 row in `docs/ROADMAP.md` with what landed, the test count, and the measurement outcome including the controls that did not fire.
- [ ] T046 Write `specs/025-the-session-says-what-it-means/pr.md` in English, leading with the false count and what measuring found. **Do NOT open the PR**: the coach says when.

---

## Dependencies and execution order

- **Phase 1 blocks everything.** T003 is a real gate: if the defect does not reproduce, the plan is wrong about where it is.
- **Phase 2** blocks US1's tests and the measurement phase.
- **US1 (Phase 3)** is independent of US2 and US3 and is the MVP.
- **US2 (Phase 4)** is independent of US1 — different files except `sesion_en_lectura.dart`, which both touch, so they do not run in parallel on the same checkout.
- **US3 (Phase 5)** depends on US2's lookup for what counts as unexplained.
- **Phase 6** depends on every story it measures.
- **Phase 7** depends on all of it.

### Parallel opportunities

- T005–T009 all live in `test/ui/nadador/lineas_de_parte_test.dart`, so they are **not** parallel with each other despite the [P] marks; the block as a whole can be written while T016 is measured, which touches nothing.
- T017–T019 share `test/dominio/notacion/significado_de_un_termino_test.dart`; T020–T022 share `test/ui/nadador/preguntar_que_significa_test.dart`. The two blocks are different files and can be written in parallel.
- T028 and T029 share `test/ui/nadador/los_terminos_sin_significado_test.dart`; write them together.

---

## Implementation strategy

**MVP is US1 alone.** It fixes a wrong number, needs nothing from the coach, and is four characters of production change plus the tests that keep it honest. Stop after Phase 3 and it is worth shipping.

**Then US2 with an empty table**, which is more than today — today asking is not possible at all. **Then US3**, which turns the emptiness into his worklist.

The order is not negotiable on cost: it is that a false number in front of someone acting on it outranks vocabulary that is merely missing.
