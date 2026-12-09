---

description: "Tasks for feature 015 — the composite repetition"
---

# Tasks: The composite repetition

**Input**: Design documents from `/specs/015-composite-repetition/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/notacion-tramos.md](contracts/notacion-tramos.md), [quickstart.md](quickstart.md)

**Tests**: mandatory, not optional. Principle III is non-negotiable and requires
a typical case, at least one boundary case, and — by this project's own practice
— a **measured** negative control for every behaviour. A control that measures
zero is not a control, and three of them are named in `quickstart.md`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on unfinished work
- **[Story]**: which user story the task serves

## Phase 1: Setup

**Nothing to set up, and that is deliberate.** This feature adds no package, no
architecture layer, no state manager and no directory, so principle VII's
justification requirement does not arise. The existing tree is the tree.

---

## Phase 2: Foundational (blocking — every story needs these)

**Purpose**: the entity and the one place the metres get told the truth. No
story can be built or tested before this phase is green.

- [X] T001 [P] Create `Tramo` in `lib/dominio/entidades/tramo.dart` with `distancia` (int, MUST be > 0), `zona` (`Zona?`, null means it takes the series' zone), `ejercicio` (`Ejercicio?`, null means full swimming), `esNormal` (bool, true when the coach wrote `N`) and `textoOriginal` (String)
- [X] T002 Add `esTecnica` to `Tramo` returning `ejercicio != null`, matching how a series defines technical work (FR-013)
- [X] T003 Enforce invariant T1 in `Tramo`'s constructor: `distancia > 0`, rejected with a message naming the value
- [X] T004 Enforce invariant T2 in `Tramo`'s constructor: a stretch with `esNormal == true` MUST have `ejercicio == null` — `N` means full swimming, so naming a drill and calling it normal is a contradiction
- [X] T005 [P] Write `test/dominio/entidades/el_tramo_test.dart` covering T1 (zero and negative distance refused), T2 (normal + exercise refused), `esTecnica` both ways, and the control: remove each guard and the refusal must stop happening
- [X] T006 Add `tramos` to `Serie` in `lib/dominio/entidades/serie.dart`, `List<Tramo>` defaulting to `const []`, and extend `copiarCon` to carry it
- [X] T007 Enforce invariant S1 in `Serie`'s constructor: `tramos` is either empty or its distances sum **exactly** to `distancia`; a violation is rejected with a message naming both the sum and the repetition distance (FR-002). This is the invariant the feature rests on — if it can be broken, `metros` lies
- [X] T008 Enforce invariant S2: `tramos.length` is never 1. A single stretch covering the whole distance collapses to the simple form, so `4x50 (50N)` is `4x50 N`
- [X] T009 Add `repartoPorZona` to `Serie`: for each zone present, the metres contributed and how many are technical. With no stretches it returns one entry — `zona`, `metros`, technical if `esTecnica` — which is today's behaviour through the new path. With stretches, one entry per stretch, metres `repeticiones * tramo.distancia`, a stretch's null zone falling back to the series' zone (data-model §2)
- [X] T010 [P] Write `test/dominio/entidades/la_serie_con_tramos_test.dart` covering S1 (sums refused: `25+20` inside a 50), S2 (one stretch collapses), S3 (`metros` still `repeticiones * distancia`), S4 (order preserved), and `repartoPorZona` for both forms
- [X] T011 [P] Confirm `lib/dominio/entidades/tramo.dart` and the `Serie` change import nothing from Flutter, keeping the domain pure Dart (principle II)

**Checkpoint**: `Tramo` and `Serie` hold a composite and refuse a malformed one. Nothing reads it yet.

---

## Phase 3: User Story 1 — The coach writes it and the app does not lose it (Priority: P1) 🎯 MVP

**Goal**: his three real lines go in, come back identical, and the numbers say
what he wrote.

**Independent test**: type each line from `contracts/notacion-tramos.md` into the
editor, read the rendered notation back, and check the zone distribution against
a by-hand count.

**Why the whole risk lives here**: measured on 2026-12-09, the first line comes
back as plain full swimming with the drill gone and **zero pending fragments**,
and the other two report 200 m of A3 — 140 m of easy swimming counted as
threshold work in the third.

### Reading

- [X] T012 [US1] In `lib/dominio/notacion/analizador.dart`, detect a stretch group: a parenthesis group is a stretch list **only** when its content holds at least one distance — a number that is not a zone abbreviation. `(A1)` has none and stays a zone (research Decision 1)
- [X] T013 [US1] Parse a stretch inside the group: `<distance>` followed, in any order, by an optional zone, an optional Library exercise name, and optionally the letter `N` (contracts, Grammar)
- [X] T014 [US1] Resolve a stretch's exercise through the real Library, preserving the Library's exact spelling as FR-004 of feature 002 requires
- [X] T015 [US1] Report an unresolvable stretch as a `FragmentoPendiente` **from the stretch parser itself**, whatever the capitalisation — do not inherit the existing silent drop, which research Decision 6 measured and which belongs to feature 018
- [X] T016 [US1] Report a stretch group whose distances do not sum to the repetition as a `FragmentoPendiente` naming the sum and the distance (FR-002, contracts/Refuses)
- [X] T017 [US1] Report an unclosed stretch group as a `FragmentoPendiente`, never as a dropped stretch (FR-011)
- [X] T018 [US1] Leave `_partirPorMasDeNivelSuperior` alone and verify it already protects a `+` inside parentheses, so a stretch group is never split into two series
- [X] T019 [US1] Confirm every line that parses today still parses identically — `200 N (A1)`, `6x50 L (A2)` and the zone-in-parentheses form the parser comment at `analizador.dart:102` records (FR-028)

### Writing

- [X] T020 [US1] In `lib/dominio/notacion/renderizador.dart`, render a composite series in his format: stretches inside parentheses, separated by ` + `, in swum order (FR-010)
- [X] T021 [US1] Render a stretch written `N` as `N`, never as the zone it resolved to — that is what makes the round trip his line and not ours
- [X] T022 [US1] Render a series with no stretches exactly as today, byte for byte (FR-003, FR-028)

### What the numbers must say

- [X] T023 [US1] Change `metrosPorZona` in `lib/dominio/calculo/agregacion_plan.dart` to read `repartoPorZona` instead of `serie.zona` and `serie.metros` (FR-012). This is the defect that makes `4x50 (25A3 + 25A1)` report 200 m of A3
- [X] T024 [US1] Change `metrosSinZona` to count the stretches that have no zone rather than whole series, so the audit's honesty about unassigned metres survives a composite (FR-014)
- [X] T025 [US1] Change the technical percentage in `lib/dominio/entidades/plan.dart` and `lib/dominio/calculo/calculo_sesion.dart` to count technical metres per stretch (FR-013) — `6x50 L (25 ROZAR SUPERFICIE + 25N)` is 150 m technical and 150 m full swimming
- [X] T026 [US1] Verify `lib/dominio/auditoria/criterios.dart` inherits the fix through the aggregation and that C11 reports **no** pending fragment for a well-formed composite (FR-011, FR-015)
- [X] T027 [US1] Leave the nine readers of `serie.zona` that only label or filter untouched, as `data-model.md` §3 lists them, and add a short comment at each confirming it was considered rather than missed

### Storage

- [X] T028 [US1] Add an additive `tramos` key to `lib/datos/serializacion.dart`; an absent key reads as an empty list (research Decision 5)
- [X] T029 [US1] Round-trip a composite through serialisation and back with every stretch's distance, zone, exercise and `esNormal` intact

### Tests for US1

- [X] T030 [P] [US1] Write `test/dominio/notacion/los_tramos_se_leen_test.dart` implementing every row of the **Reads** table in `contracts/notacion-tramos.md`, including the three-stretch `4x100 (25 PN + 25 BR + 50N)` and the two unchanged lines
- [X] T031 [P] [US1] Write the **Refuses** table as tests in the same file: `25A3 + 20A1`, an unclosed group, an exercise absent from the Library **in mixed case and in capitals**, and a zero-metre stretch
- [X] T032 [P] [US1] Write `test/dominio/notacion/el_viaje_redondo_de_los_tramos_test.dart`: for every row of **Reads** and **Writes**, read → render → read returns an identical series (FR-009)
- [X] T033 [P] [US1] Write `test/dominio/calculo/los_metros_por_tramo_test.dart`: a plan holding `4x50 (25A3 + 25A1)` reports exactly 100 m of A3 and 100 m of A1, counted by hand, with zero discrepancy (SC-002)
- [X] T034 [P] [US1] Test the technical percentage against a by-hand count for a session mixing composites and simple series (FR-013)
- [X] T035 [US1] **EL CONTROL**: remove the stretch support from the parser and assert his first line loses its drill and the other two report 200 m of A3 — the behaviour measured on 2026-12-09. If this passes with the support removed, the test is not reading the parser
- [X] T036 [US1] **EL CONTROL**: make the aggregation read `serie.zona` again and assert the distribution over-reports the first zone of every composite
- [X] T037 [US1] **EL CONTROL**: remove invariant S1 and assert a series whose stretches do not sum becomes constructible, and that `metros` then lies
- [X] T038 [US1] Run `test/datos/` and `test/dominio/demostracion/` and confirm every plan and demo month composed before this feature renders byte-identically and audits identically (FR-028, FR-029, SC-006). A diff here is a broken promise to the swimmer, not a test to update

**Checkpoint**: US1 is shippable alone. The coach can type a composite, the app keeps it, and the audit tells the truth about it.

---

## Phase 4: User Story 2 — The swimmer reads it (Priority: P2)

**Goal**: one line, its stretches in swum order, each effort said in words, one rest for the whole repetition.

**Independent test**: open a session holding each of the three real lines on a phone-sized screen and read it without expanding anything.

- [X] T039 [US2] In `lib/ui/nadador/sesion_en_lectura.dart`, show a composite as one line with its stretches in swum order, the first naming its exercise and a stretch written `N` saying it is full swimming (US2 scenario 1)
- [X] T040 [US2] State each stretch's effort in words using the zone's own RPE, as feature 014's `esfuerzo_subjetivo.dart` already does, not only the zone abbreviation (FR-018)
- [X] T041 [US2] Show one rest for the whole repetition and none between stretches (FR-016, US2 scenario 3)
- [X] T042 [US2] Where a send-off is computed from a measured critical speed, compute it over the repetition's full distance using each stretch's own zone for its own metres (FR-017)
- [X] T043 [P] [US2] Write `test/ui/nadador/los_tramos_se_leen_en_pantalla_test.dart`: each stretch's distance, effort in words and exercise are present, in order, with exactly one rest per repetition
- [X] T044 [US2] **EL CONTROL**: render a composite with the stretch display removed and assert the screen shows only the repetition, losing what she does in each half

**Checkpoint**: a swimmer with no coach can execute the transfer from the screen alone.

---

## Phase 5: User Story 3 — The generator writes the transfer itself (Priority: P3)

**Goal**: technique follows the pool, and a drill becomes swimming in one repetition.

**Independent test**: generate a week for both pool lengths in each category and check the technique distances and the transfers.

- [X] T045 [US3] In `lib/dominio/generacion/como_se_escribe_una_serie.dart`, write technique over 50 m for a swimmer training in a 50 m pool (FR-019)
- [X] T046 [US3] Write technique as `2×25` or `25` in a 25 m pool for Tecnificación, Precompetitivo, Competitivo and Alto rendimiento (FR-020)
- [X] T047 [US3] Allow 25 m technique for Iniciación in a 25 m pool (FR-021)
- [X] T048 [US3] In `lib/dominio/generacion/generador.dart`, write a drill-to-swim transfer as **one** composite repetition rather than two consecutive lines (FR-022)
- [X] T049 [US3] Resolve a generated `N` stretch against the softest zone the part carries, read from the part itself once built and never from what the phase would allow (FR-007, FR-007a, research Decision 4)
- [X] T050 [US3] Leave a generated `N` stretch without a zone when its part holds no zone at all, so it counts toward the audit's unassigned metres rather than being given a zone by assumption (FR-007b)
- [X] T051 [US3] Cap the transfer at half of a session's technical metres (FR-023a, SC-008) — a session of nothing but split repetitions is the readability defect this project has already shipped once
- [X] T052 [US3] Keep the even-repetition rule of feature 014 and its velocity-band exception holding over composites, since the rule is about how many times the swimmer leaves the wall and a composite changes nothing about that (FR-027)
- [X] T053 [P] [US3] Write `test/dominio/generacion/la_tecnica_sigue_la_piscina_test.dart`: no technique over a distance other than 50 m in a 50 m pool, across the five categories and the three phases (SC-003)
- [X] T054 [P] [US3] Write `test/dominio/generacion/la_transferencia_test.dart`: a generated transfer is one repetition with two stretches, and no session exceeds the half-of-technical cap
- [X] T055 [US3] **EL CONTROL**: remove the pool-length rule and assert a 50 m pool gets 25 m technique
- [X] T056 [US3] **EL CONTROL**: remove the transfer cap and assert a session appears whose technical metres are more than half transfers
- [X] T057 [US3] Verify every generated session still satisfies the audit **by construction** across five categories, three phases and both pool lengths, with the zone distribution matching the phase within the existing tolerance and counting each stretch in its own band (FR-026, SC-005, principle III)

**Checkpoint**: a swimmer who has no coach typing for her gets the transfer too.

---

## Phase 6: User Story 4 — The initial part may end stronger (Priority: P4)

**Goal**: where the central block is demanding, the warm-up ends on something that wakes the body up.

**Independent test**: generate sessions whose central block carries A3 or harder and confirm the ending, then confirm the distribution still holds.

- [X] T058 [US4] In `lib/dominio/generacion/generador.dart`, where a session's central block carries A3 or harder, end the initial part's last repetition on a stretch harder than the one it opens with — his `4x50 (25A3 + 25A1)` and `4x50 (35N + 15A3)` (FR-024)
- [X] T059 [US4] Force no stronger ending where the central block is entirely A1 (FR-025)
- [X] T060 [US4] Give a session at most one generated stronger ending (FR-023a, SC-008)
- [X] T061 [US4] Account for the metres the stronger ending moves, so the phase distribution still passes (US4 scenario 3)
- [X] T062 [P] [US4] Write `test/dominio/generacion/el_final_fuerte_test.dart`: 100% of sessions whose central block carries A3 or harder end stronger, 0% of the all-A1 ones do, and never more than one per session (SC-004)
- [X] T063 [US4] **EL CONTROL**: remove the central-block condition and assert an all-A1 session gets a stronger ending it should not have

**Checkpoint**: all four stories delivered.

---

## Phase 7: Polish & cross-cutting

- [X] T064 Test the stale-`N` window research Decision 4 names: edit a part so its softest zone changes through a path that does not re-analyse the part, and assert what the stored zone says. The window is to be covered by a test, not assumed away
- [X] T065 `dart format lib test`, then `flutter analyze` with no new error or warning (principle VII)
- [X] T066 Full `flutter test` green. A task with red tests is not reported as complete (principle III)
- [X] T067 Walk the five checks of [quickstart.md](quickstart.md) and record each result
- [X] T068 Generate a week for the coach's own `Sem 04-08 Ago` conditions and put the composite repetitions beside his sheet in `docs/recorridos/`, as feature 014's T054 did — he judges, the engine does not grade itself
- [X] T069 Measure every control written above by actually removing the behaviour and counting the failures. A control that measures zero gets deleted or rewritten, as happened to `sinTrozosRepetidos` in feature 014

---

## Dependencies & Execution Order

```
Phase 2 (T001–T011)  ← blocks everything
        │
        ├─ Phase 3 / US1 (T012–T038)  ← MVP, and the whole risk
        │          │
        │          ├─ Phase 4 / US2 (T039–T044)   reads what US1 stores
        │          └─ Phase 5 / US3 (T045–T057)   generates what US1 stores
        │                     │
        │                     └─ Phase 6 / US4 (T058–T063)  needs US3's composites
        │
        └─ Phase 7 (T064–T069)  ← last, and T069 judges all of it
```

- **US2 and US3 are independent of each other** and can be built in either order once US1 is green.
- **US4 depends on US3**, because the stronger ending is written by the same composer.
- Within a phase, `[P]` tasks touch different files and can go together.

## Parallel Example: Phase 2

```
T001  tramo.dart            ─┐
T005  el_tramo_test.dart     ├─ different files, no shared state
T011  the purity check      ─┘
```

T006–T009 are sequential: all four touch `serie.dart`.

## Implementation Strategy

**MVP is US1 alone.** It is shippable by itself: the coach types a composite, the
app keeps it, the audit tells the truth about it. If the feature stopped there it
would already have fixed a plan that silently over-reports hard volume.

**Then US2**, because a repetition stored correctly and displayed confusingly is
the defect this project already shipped once — a session whose label contradicted
its content.

**Then US3 and US4**, which reach the swimmers who have nobody typing for them.

## Notes

- **69 tasks**: 11 foundational, 27 for US1, 6 for US2, 13 for US3, 6 for US4, 6 polish.
- **Nine negative controls** (T035–T037, T044, T055, T056, T063, plus T005 and T010's inline controls), all to be **measured** in T069.
- **One new dependency: none.** Principle VII's justification requirement does not arise.
- **The thing most likely to go wrong** is not the parser. It is a reader of
  `serie.zona` that should have moved to `repartoPorZona` and did not, because
  that failure is silent — which is the fifth time this shape has appeared in
  this project and the reason T027 writes the decision down at each of the nine
  sites that stay.

---

## Phase 8: What he answered on 2026-12-09, reviewing the open PR

- [X] T070 In `lib/dominio/generacion/generador.dart`, where the closing zone is AT or harder, the stronger ending MUST be a single repetition and its hard stretch MUST be 25 m — his answer, verbatim: «25 Velocidad para cerrar un calentamiento no es mucho siempre y cuando sólo sea una repetición». The 30% proportion wrote `140N + 60Velocidad` on a 200, more than double what he approved
- [X] T071 The soft stretch MUST be the longer one, or the ending stops being a close and becomes another series. With the fixed 25 m that means no ending below 75 m — which is the repetition he actually judged
- [X] T072 Write the two assertions in `test/dominio/generacion/el_final_fuerte_test.dart`, and **measure** that no generated ending today falls in A2 or A3, with a note saying what to read the day it changes rather than discovering it by surprise
- [X] T073 **EL CONTROL**: drop his 25 m and his one repetition and assert the proportion comes back on a velocity band → 1 failure
