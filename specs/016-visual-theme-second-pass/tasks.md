---

description: "Task list for feature 016 — the visual theme's second pass"
---

# Tasks: Visual theme, second pass

**Input**: Design documents from `/specs/016-visual-theme-second-pass/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/sistema-visual.md](contracts/sistema-visual.md),
[quickstart.md](quickstart.md)

**Tests**: included and non-negotiable. Principle III of the constitution
requires a test for every rule that reaches the swimmer, **each with a measured
negative control**. A control is measured by removing the behaviour and counting
the failures — not by reasoning that it would fail. A control that measures zero
gets deleted or re-aimed, which is what feature 014's `sinTrozosRepetidos` and
feature 015's T055 each cost to learn.

**Organization**: by user story, so each can be delivered and judged alone.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on unfinished work
- **[Story]**: US1–US4 from [spec.md](spec.md); setup, foundational and polish carry no label

---

## Phase 1: Setup

**Purpose**: nothing is installed and nothing is scaffolded. This feature adds no
dependency (principle VII), so setup is only making the measurement repeatable.

- [X] T001 Add the Phase 0 probe as a permanent measurement in `test/ui/tema/el_estado_de_las_pantallas_test.dart`: mount all twenty-one screens of `pantallasDeLaApp()` in both themes and report, per screen, the count of texts, distinct `fontSize` values, cards, expanders and finite width constraints. It asserts nothing yet — it is the instrument the rest of the feature is measured with, and it must keep working when the screens change
- [X] T002 Record in that file's docstring the numbers measured on 2026-12-09, verbatim from [research.md](research.md), so a later reader can see what moved: type sizes 2–6 per screen, five screens with no card, `plan` at 67 texts, `macrociclo — el del nadador` at 120 texts and 39 expanders, five of twenty-one screens with a width cap

---

## Phase 2: Foundational — the floor, which is a defect and not an improvement

**Purpose**: `Tipografia.escala()` builds a `TextTheme` of eight styles and leaves
`labelSmall` unset, so the framework's 11 px default passes straight through a
declared floor of 13 px. `lib/ui/tema/tipografia.dart` states the floor and its
reason: *«No baja de aquí. [...] algunos de quienes leen esto tienen nueve
años.»* Two screens render at 11 px today — `plan` and `análisis — la lectura de
una nadadora`.

**This blocks every user story**, because FR-013 counts type sizes and one of the
sizes being counted is a bug.

- [X] T003 In `lib/ui/tema/tipografia.dart`, define `labelSmall` in `escala()` at `Tipografia.menor` (13) with the weight the other label styles use, so no style slot is left to the framework's default (FR-013a)
- [X] T004 In `test/ui/tema/frontera_tema_test.dart`, add the lock: **fail when any style slot of the theme's text scale is unset**. Read the `TextTheme` the app builds and assert every slot has a `fontSize`. This is the sibling of the colour-literal lock, and it exists because a floor that can be walked around by asking for an unfilled style is a convention, not a floor (FR-013b, C5)
- [X] T005 In `test/ui/tema/tamano_de_letra_test.dart`, assert over all twenty-one benched screens, in both themes, that **no text renders below `Tipografia.menor`** (C4). Before this feature the count of offending screens was two; the test asserts zero
- [X] T006 **EL CONTROL**: remove `labelSmall` from the scale again and assert both T004 and T005 fail. If T004 passes with the slot removed, the lock is reading something other than the scale the app builds

**Checkpoint**: nothing a nine-year-old reads is below 13 px, and forgetting a slot is a failing test rather than a surprise on a screen.

---

## Phase 3: User Story 1 — A screen has somewhere for the eye to land (Priority: P1)

**Goal**: a very light grey page with white cards on it, a hero figure that is
the subject, rows that look the same everywhere, section titles outside the card,
and at most two body type sizes.

**Independent test**: mount the twenty-one screens in both themes and check the
surface system, the row pattern, the hero figure and the type scale on each. The
coach judges whether it is pleasant; these tests judge whether the rules were
followed.

### The theme's missing values

- [X] T007 [US1] In `lib/ui/tema/paleta.dart`, add `superficieDePagina` and `superficieDeTarjeta` for both modes, **derived from `Paleta.marino`** rather than picked by eye, so the identity does not change. This is the only file in the project allowed a colour literal and `frontera_tema_test.dart` enforces that by reading the source of `lib/`, so the values have exactly one home (data-model §1)
- [X] T008 [US1] In `lib/ui/tema/paleta.dart`, add `acentoTenue` as the accent at 12% — the value `FilaDeAjuste` already uses, inside his stated 10–15% — derived from `marino` and never written as a separate literal
- [X] T009 [P] [US1] In `lib/ui/tema/espaciado.dart`, add `anchoDeLectura` (the single reading-width cap) and `sombraDeTarjeta` (the one named "barely perceptible" value). `radioAmplio = 16` already exists and is inside his 16–20, so it is reused as the card radius rather than duplicated
- [X] T010 [US1] In `lib/ui/tema/tema.dart`, fix `cardTheme`: **drop the `BorderSide` and give it the shadow**. Today it is `elevation: 0` with a border — the exact opposite of «sombra apenas perceptible [...] sin bordes». Set the card colour to `superficieDeTarjeta` and the scaffold background to `superficieDePagina`, in both modes (FR-001, FR-002)

### The components

- [X] T011 [US1] Rename `lib/ui/componentes/fila_de_ajuste.dart` to `fila_con_icono.dart` and `FilaDeAjuste` to `FilaConIcono`, keeping its docstring and its reason intact. **The row pattern already exists** — tinted square at 12% of the accent, radius 12, icon, title, subtitle — built for `Ajustes` from finding 3 of the PWA walk. It is generalised, not invented, and the tint now comes from `acentoTenue` (FR-007, FR-014)
- [X] T012 [P] [US1] Create `lib/ui/componentes/cifra_protagonista.dart`: the hero figure with a smaller grey label above it. The figure must be the largest text in its card and must use the tabular figures `Tipografia.notacion` already provides, because a figure that is the subject of a screen is a figure somebody reads off a wet phone (FR-012)
- [X] T013 [P] [US1] Create `lib/ui/componentes/ancho_de_lectura.dart`: one wrapper that caps content at `anchoDeLectura` and centres it, leaving `superficieDePagina` visible on both sides (FR-015, FR-016)

### Adoption, screen by screen

- [X] T014 [US1] Put every one of the twenty-one benched screens through `AnchoDeLectura`, and **remove the three local caps**: the 420 of `lib/ui/acceso/pantalla_acceso.dart`, the 640 of `lib/ui/consentimiento/pantalla_confirmacion.dart`, and the seven finite constraints in `Ajustes`. One value, applied once (FR-016, C6)
- [X] T015 [US1] Give a card to the five screens that have none — `hub — entrenador`, `acceso`, `alta — nombre` and `ajustes` — using the existing `Tarjeta`, so no screen puts card content directly on the page surface (FR-001, C1)
- [X] T016 [US1] Replace every hand-built row that duplicates the pattern with `FilaConIcono`, across the twenty-one screens (FR-014, C7)
- [X] T017 [US1] Apply `CifraProtagonista` where a screen has a figure that is its subject — session metres, weekly volume, the macrocycle's totals — and **leave screens that have no such figure without one**, rather than promoting something arbitrary (FR-012, edge case)
- [X] T018 [US1] Move every section heading outside the card it describes, using the existing `cabecera_seccion.dart` (FR-004)
- [X] T019 [US1] Reduce each screen to at most two body type sizes, starting with the six-size screens `mi progreso` and `plan` and the five-size screens. Headings and the hero figure are counted separately, because they are what the hierarchy is made of (FR-013)

### Tests and controls

- [X] T020 [P] [US1] Write `test/ui/tema/superficies_test.dart`: for all twenty-one screens in both themes, the page is `superficieDePagina`, every card is `superficieDeTarjeta`, the two differ, every card takes its radius and shadow from the theme, and **no card draws a border** (C1, C2)
- [X] T021 [P] [US1] Write `test/ui/tema/jerarquia_test.dart`: at most two body type sizes per screen; where a hero figure exists it is the largest text in its card with a smaller muted label above; at a viewport wider than `anchoDeLectura` content is capped and centred and **no screen declares a cap of its own** (C4, C6)
- [X] T022 [US1] Extend `superficies_test.dart` with the row pattern: every list of same-kind items uses `FilaConIcono`, and the count of hand-built duplicates is zero (C7)
- [X] T023 [US1] **EL CONTROL**: make `superficieDeTarjeta` equal `superficieDePagina` and assert the surface test fails **on every screen, not on some**. A control that fails on three screens out of twenty-one is reading three screens
- [X] T024 [US1] **EL CONTROL**: put back the `BorderSide` on `cardTheme` and assert the no-border check fails
- [X] T025 [US1] **EL CONTROL**: remove `AnchoDeLectura` from the wrapper and assert sixteen screens stretch again — the sixteen measured in [research.md](research.md) as having no width behaviour

**Checkpoint**: delivered alone, with nothing else from this feature, the app stops reading saturated.

---

## Phase 4: User Story 2 — Colour means something or it is not there (Priority: P2)

**Goal**: nothing is coloured to look nice. Second, because it is what keeps US1
from quietly breaking the zone ramp — the one piece of colour that carries
meaning for training.

**Independent test**: collect every coloured element on the twenty-one screens
and name each one. Any colour that cannot be named a meaning is a failure.

- [X] T026 [US2] Write `test/ui/tema/el_color_significa_test.dart`: walk the widget tree of all twenty-one screens in both themes and collect every colour in use. Assert each is one of exactly six — `acento` on a primary button, active nav pill, icon or link; `acentoTenue` behind a row's icon; a zone colour on something with a zone; a plan-state colour; a notice colour; `exito`/`error` on a comparison in `Análisis` — and that the count of unnameable coloured elements is **zero** (FR-008, C3)
- [X] T027 [US2] Assert in the same file that a screen with no zones and no comparisons carries no colour beyond text, surfaces and the accent (FR-008)
- [X] T028 [US2] Assert that `Paleta.zonas`, `Paleta.zonasOscuro` and `Paleta.marino` are **byte-identical** to their values before this feature. The seven zone colours are a methodology fact (principle I), and this is the check that keeps a swimmer's zone readable (FR-009, SC-006, C3)
- [X] T029 [US2] Assert that `Paleta.exito` and `Paleta.error` appear **only** on comparisons in `Análisis` and nowhere else in the app (FR-010)
- [X] T030 [US2] Remove or re-point every colour T026 names as unnameable. Each removal gets a one-line comment saying what the colour used to claim, so nobody puts it back
- [X] T031 [US2] Confirm the primary button is filled with the accent and the secondary is outlined in it, in `lib/ui/componentes/boton.dart` (FR-005, FR-006)
- [X] T032 [US2] **EL CONTROL**: put the accent on something that is not interactive — a decorative divider — and assert T026 names it unnameable. If it passes, the test is listing allowed colours rather than checking what carries them
- [X] T033 [US2] **EL CONTROL**: change one zone colour by one unit and assert T028 fails

**Checkpoint**: a coloured thing on screen tells the swimmer something, or it is gone.

---

## Phase 5: User Story 3 — The technique is one line, and the names are still exact (Priority: P3)

**Goal**: `8×50 TEC E` as one line with the four exercise names beneath, which is
how he writes it. *«Leer tantas líneas hace que uno abandone cuando ve tanto
texto.»*

**Independent test**: render a part holding four consecutive technical series of
the same shape, confirm one line and four names, then confirm the stored session
still holds four series with the Library's exact names.

- [X] T034 [US3] **The bench must be able to see this first.** The current `sesión del día` fixture is an 800 m session of two parts and shows **no series line at all** — they sit inside closed expanders. Add to `test/ui/tema/ayuda_pantallas.dart` a fixture whose technical block is four consecutive series of the same repetitions, distance and zone, with the expander open. Measuring a behaviour the bench cannot see is how a control comes to measure zero
- [X] T035 [US3] Create `lib/ui/nadador/lineas_de_parte.dart` with `LineaDeParte` — fields `repeticiones`, `distancia`, `zona`, `nombres`, `metros` — and a **pure function** from a `Parte` to a list of lines. It lives in `lib/ui/` because it is presentation; feature 001's architecture test keeps it out of `lib/dominio/` (data-model §2)
- [X] T036 [US3] Implement invariant **L3**: series are collapsed only when they are consecutive in the part **and** share `repeticiones`, `distancia` and `zona`. Anything else would state a distance nobody swims (FR-019, FR-022)
- [X] T037 [US3] Implement invariant **L4**: a run of one series produces a plain line with **no** name list — one series was already one line (FR-023)
- [X] T038 [US3] Implement invariants **L1** and **L2**: `metros` equals the sum of the metres of the series the line stands for, and `nombres.length` equals the number of series collapsed. A line that reports a different number is worse than four lines, and losing a name is losing what the swimmer is supposed to do (FR-021)
- [X] T039 [US3] Implement invariant **L5**: building the lines MUST NOT mutate the part. The stored session keeps every series with the Library's exact name, because FR-004 of feature 002 requires those names character for character and collapsing in the domain would destroy them (FR-020)
- [X] T040 [US3] Use the lines in `lib/ui/nadador/sesion_en_lectura.dart`, and leave `lib/ui/editor/pantalla_editor.dart` showing what he typed line by line — that is the text he is editing (assumption in spec.md)
- [X] T041 [P] [US3] Write `test/ui/nadador/las_lineas_de_una_parte_test.dart`: L1–L5, **without mounting a screen**. These are rules about metres and names and principle III wants them tested the way the domain's rules are tested (C9)
- [X] T042 [P] [US3] Write the screen-level test: the new fixture shows one line and four names, and the stored session still holds four series with their exact Library names (C9, SC-004)
- [X] T043 [US3] **EL CONTROL**: collapse series that differ in distance and assert the metres check fails, because the line would then state a distance nobody swims
- [X] T044 [US3] **EL CONTROL**: drop the name list and assert the screen test fails, losing what she does in each repetition
- [X] T045 [US3] **EL CONTROL**: run T042 against the **old** fixture, whose expander is closed, and confirm it passes vacuously. That is the measurement that justifies T034, and it is written down rather than assumed

**Checkpoint**: the screen he complained about carries the least text it can without losing a single Library name.

---

## Phase 6: User Story 4 — The explanation takes the whole screen, and teaches (Priority: P4)

**Goal**: the explanation opens as a dialog over the screen — *«para que la
atención se centre sólo en leer la explicación»* — and is written so a
first-time reader learns the term rather than just seeing it.

**Independent test**: open the explanation from a session part, confirm it arrives
as a dialog, that the screen behind does not grow, and that a term a beginner
would not know is explained.

- [X] T046 [US4] In `lib/ui/nadador/sesion_en_lectura.dart`, replace the `ExpansionTile` at the `¿Qué es esta parte?` trigger with a dialog over the screen (FR-024)
- [X] T047 [US4] Preserve the reader's scroll position across opening and dismissing, so a reader who opens three explanations does not end up on a page three screens taller than the one she started on (FR-025)
- [X] T048 [US4] Write the explanation with enough detail that a zone, an exercise or a methodological term is **explained in words**, not only named. The detail comes from the methodology documents already in the repository, whose checksums CI verifies — it is not new methodology and none of it is the coach's judgement being delegated (FR-026)
- [X] T049 [P] [US4] Write `test/ui/nadador/la_explicacion_es_un_dialogo_test.dart`: it opens as a dialog, the screen behind does not grow, dismissing returns the reader to the same place, and a named term carries its explanation (C10)
- [X] T050 [US4] **EL CONTROL**: put the `ExpansionTile` back and assert the dialog test fails
- [X] T051 [US4] Record, without acting on it, that `macrociclo — el del nadador` renders **39 expanders** and 120 texts. They are not the explanation and turning them into dialogs is not what he asked for, so the number is written down so the question can be asked rather than answered by me (research Decision 7)

**Checkpoint**: all four stories delivered.

---

## Phase 7: Polish & cross-cutting

- [X] T052 Turn T001's probe into an assertion: the numbers it reports must now satisfy C1, C4 and C6 on every screen. The instrument becomes the guard
- [X] T053 `dart format lib test`, then `flutter analyze` with no new error or warning. Suppressing a lint requires a comment saying why (principle VII)
- [X] T054 Full `flutter test` green. A task with red tests is not reported as complete (principle III)
- [X] T055 Confirm the contrast, touch-target and tabular-figure tests of feature 005 pass unchanged **in both modes** (FR-018, FR-029, SC-009)
- [X] T056 Confirm every plan and demo month that existed before this feature audits identically and renders the same text. A demo month is born published and feature 013 promised the swimmer it does not change by itself, so a diff here is a broken promise, not a test to update (FR-028, SC-007)
- [X] T057 Confirm no copy anywhere was reworded except the explanation text of FR-026, by diffing the user-facing strings. He said the app is not offered to anyone outside yet, and a visual pass is not a licence to rewrite what things say (FR-027)
- [X] T058 Walk the seven checks of [quickstart.md](quickstart.md) and record each result in the file
- [X] T059 **Measure every control written above** by actually removing the behaviour and counting the failures. Record the number next to each. A control that measures zero gets deleted or re-aimed, as happened to `sinTrozosRepetidos` in feature 014 and to T055 in feature 015
- [X] T060 Take screenshots of the restyled screens, in both modes and at both widths, and put them where he can look at them — and **ask him the question of SC-010**: are the three complaints of 2026-12-09 addressed? That is his answer and principle IV reserves it for him; no test in this list can close it

---

## Dependencies

```
Phase 1 (T001–T002)          the instrument
      │
Phase 2 (T003–T006)          the floor — BLOCKS everything, because FR-013
      │                      counts type sizes and one of them is a bug
      ├──────────────┬──────────────┬──────────────┐
      ▼              ▼              ▼              ▼
US1 (T007–T025)   US3 (T034–T045)  US4 (T046–T051)
   the system      the lines        the dialog
      │
      ▼
US2 (T026–T033)   depends on US1: it checks what US1 put on the screens
      │
      ▼
Phase 7 (T052–T060)
```

**US3 and US4 are independent of US1 and of each other.** Both touch
`sesion_en_lectura.dart`, so they run one after the other rather than in
parallel — the only file-level conflict in the feature.

**US2 depends on US1** and not the other way round: there is no point naming the
colours on a screen before the screen has its surfaces and its rows.

## Parallel opportunities

- **Within Phase 1**: T001 and T002 are one file, so no.
- **Within US1**: T009, T012 and T013 are three different new files with no
  dependency between them. T020 and T021 are two different new test files.
- **Within US3**: T041 and T042 are different files.
- **Across stories, after Phase 2**: US1's theme values (T007–T013) and US3's
  pure function (T035–T039) touch no common file.

## Implementation strategy

**The MVP is Phase 2 plus US1.** Phase 2 alone is worth shipping — it is a defect
on a screen a nine-year-old reads. US1 alone is what his complaint actually
names: delivered with nothing else, the app stops reading saturated.

Then US2 locks it down, US3 takes the most text off the screen he complained
about, and US4 is the smallest and last.

**The order puts the riskiest thing second, not last.** US1 is twenty-one screens
of adoption and it is where this feature can go wrong; doing it early leaves room
to find out.

## Task count

| Phase | Tasks | Of which controls |
|---|---|---|
| 1 — Setup | 2 | — |
| 2 — Foundational (the floor) | 4 | 1 |
| 3 — US1 (the system) | 19 | 3 |
| 4 — US2 (colour means) | 8 | 2 |
| 5 — US3 (the lines) | 12 | 3 |
| 6 — US4 (the dialog) | 6 | 1 |
| 7 — Polish | 9 | — |
| **Total** | **60** | **10** |
