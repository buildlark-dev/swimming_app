# Tasks: The macrocycle from the generator

**Input**: Design documents from `/specs/017-macrocycle-from-generator/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/README.md](contracts/README.md), [quickstart.md](quickstart.md)

**Tests**: Required, and not by preference. Principle III is non-negotiable and
demands a **measured** negative control for every behaviour. This feature is
unusually exposed to the vacuous kind: research §1 found that his Q1 answer is
already the behaviour, so a test written for it passes before anything is built.
**A control that passes before the work exists is measuring nothing**, and
feature 018's finding 7 hid for a whole feature behind exactly that.

**Organization**: by user story, in the spec's priority order.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on unfinished work
- **[Story]**: US1 … US3, matching spec.md
- Every task names its exact file path

---

## Phase 1: Setup

**Purpose**: know the ground before moving it, and write down the two numbers a
later control will be measured against.

- [X] T001 Record the baseline: run `flutter test` and `flutter analyze` on the branch and note the counts here and in the PR body. Expected at branch point: **3423 passing, 1 skipped, analyze clean**. A control is only meaningful against a known start.
- [X] T002 [P] Record the second baseline, the one this feature is most likely to fool itself with: run `flutter test test/dominio/macrociclo/` and note which tests already pass for the leftover-weeks arithmetic. Research §1 says the behaviour exists; this is the evidence that a test written in T020 is **not** new coverage until its control is measured.

---

## Phase 2: Foundational (blocking)

**Purpose**: the one field every story needs. Nothing in Phase 3+ can start
before this.

- [X] T003 Write the test first: `test/dominio/generacion/el_alcance_pedido_test.dart` — a request that says nothing means the days it means today, and a request can say «macrociclo». Expect it to fail to compile; that is the point.
- [X] T004 Add the span to `PeticionGeneracion` in `lib/dominio/generacion/peticion.dart`: two values — **a handful of days** (default) and **a whole macrocycle**. Not a free number of weeks: weeks are decided on the structure screen, where they already live (data-model, FR-001).
- [X] T005 Run `flutter test test/dominio/generacion/` — T003 passes and **every existing generator test still passes untouched**. That second half is the contract from `contracts/README.md` §1: a request that does not say otherwise behaves exactly as today.
- [X] T006 **CONTROL** — make the default the macrocycle instead of the days. Expect a **broad** failure across existing generator tests. Record how many. If it fails narrowly, the default is not actually load-bearing and T005's claim is weaker than it reads. Restore.

### What Phases 1 and 2 measured, 2026-12-15

**T001 baseline**: 3423 passing, 1 skipped, `flutter analyze` clean.

**T002 found two tasks already done, and it is why T002 exists.**

- `test/dominio/macrociclo/esqueleto_propuesto_test.dart:114` already carries
  **«Acumulación se queda con lo que sobre»**, with the reason written in: «es la
  que absorbe la longitud del macrociclo, porque es la general». His Q1 answer
  was already locked, not merely implemented. **T031 must therefore test a
  different case or it is a duplicate** — see T031's note.
- **FR-013 is already built and tested**: the same file carries «con la
  competencia hoy» and «con la competencia ya pasada», both asserting
  `hayEsqueleto` is false with a readable reason. **T044 and T045 need no
  change** — see their entries.

**T006's control did not do what the task predicted, and that is the finding.**
The task expected «a broad failure across existing generator tests». Flipping the
default to `macrociclo` failed **exactly one test**: T003's own «no decir nada
es pedir los días». 467 of 468 kept passing.

The reason is plain once measured: **nothing reads `alcance` yet**. A field no
code consults cannot break anything by changing its default, so T005's claim —
every existing generator test still passes untouched — is true but trivially so
at this point. The prediction was wrong because it assumed a wiring that Phase 2
deliberately does not do.

**So T006 is re-run at the end of Phase 3**, once the field is read, where the
broad failure it describes becomes a real measurement. Recorded here rather than
quietly rewriting the expectation: a control whose prediction missed is worth
more written down than erased.

**One thing fixed in passing.** T003's first test originally went through the
helper, which has its own default — so it was measuring the helper, not the
request, and would have stayed green if the real default changed. It now builds
a `PeticionGeneracion` by hand and omits the argument for real.

---

## Phase 3: User Story 1 — Asking for a macrocycle from where he already is (P1)

**Goal**: from the generator, reach a derived macrocycle, confirming once.

**Independent test**: quickstart V1 — ask for a macrocycle, confirm once, check it
exists; and nothing was asked twice.

### The control that must exist before the door does

- [X] T007 [US1] Write `test/ui/generacion/una_sola_puerta_test.dart` with the lock that matters most here: **the generator's path reaches `PantallaEstructura` and does not construct a second screen of its own**. Read the widget tree for the type, do not match on a title. Feature 018's swimmer-list lock failed three times by matching the wrong thing, and its own control caught all three.
- [X] T008 [US1] **CONTROL** for T007 — point the generator's path at a freshly built copy of the structure screen instead. T007 must fail. Without this, T007 passes for any screen that happens to be on top. Restore.

### The door

- [X] T009 [US1] Add the span control to the request form in `lib/ui/generacion/pantalla_peticion.dart`, **inside the Generador tab**. Two options, the days selected by default.
- [X] T010 [US1] Add the four-segment lock to `test/ui/hub/` — a test asserting the `Generar` strip in `lib/ui/hub/contenidos.dart` has exactly **four** `ButtonSegment`s. Research §5: four already ask 331 px of text against a Pixel 7's 380, and the 013 walk found the fourth clipped. This test exists so a fifth cannot arrive quietly.
- [X] T011 [US1] **CONTROL** for T010 — add a fifth segment. T010 must fail. Restore.
- [X] T012 [US1] Name the swimmer when the span is a macrocycle, in `lib/ui/generacion/pantalla_peticion.dart`. Research §4: derivation requires a `Nadador`, the request names none. **Do not synthesise one from the request** — rejected in the plan's Complexity Tracking, because it would put a swimmer-shaped object with nobody behind it through `faltasParaElMacrociclo`.
- [X] T013 [US1] Route to `PantallaEstructura` in `lib/ui/macrociclo/estructura.dart` **pre-filled**, carrying from the request the three fields `EstructuraConfirmada` takes from it: `diasPorSemana`, `duracionSesionMinutos`, `longitudPiscina` (data-model).
- [X] T014 [US1] Write `test/ui/macrociclo/lo_que_viene_del_generador_test.dart`: those three arrive filled, and **`modeloDeLaPrueba` and `modeloDelNadador` arrive empty**. The second half is the constitutional one — steps 2 and 3 of section 4 are his, and the generator must never supply them (FR-004, principle IV).
- [X] T015 [US1] **CONTROL** for T014 — have the generator pre-fill the event model from the request's target event. The second half of T014 must fail. This is the control that protects principle IV in this feature; measure it and record the message. Restore.

### One confirmation, and nothing before it

- [X] T016 [US1] Write `test/ui/macrociclo/una_confirmacion_desde_las_dos_puertas_test.dart`: count the confirmations on the generator's path and on the `Nadadores` path and assert they are **the same number**. Comparing the two doors is the assertion; a fixed count would pass if both grew a step (FR-007).
- [X] T017 [US1] Write the test that backing out derives nothing: the repositories are untouched after entering the structure screen from the generator and leaving without confirming (FR-006, FR-008). Assert on the repositories, not on the screen.
- [X] T018 [US1] **CONTROL** for T017 — ~~derive on entering the screen rather than on confirming~~ **NOT MEASURED, and the reason is better than the control.** Two sabotages were tried and neither could make the screen derive. The first called `_confirmar()` on the first frame; it never ran, because `_sePuedeConfirmar` is false while his two models are empty. The second bypassed that guard and took the proposed skeleton first; it still wrote nothing.

  **The guarantee is not in the screen.** `EstructuraConfirmada`'s factory
  (`macrociclo.dart:139-150`) throws `EstructuraInvalida` when
  `modeloDeLaPrueba` or `modeloDelNadador` is empty, with the reason in the
  message: «lo aporta el entrenador y ninguna fórmula lo deriva». So a
  macrocycle **cannot be built** without the two things the constitution
  reserves to him, however the UI is sabotaged — which is a stronger result
  than the control was trying to prove.

  T017 is still a real test: it reads the repositories, so it would catch an
  unwanted write. What is not proven is that it would catch *this* bug, because
  this bug cannot be written from here. Listed as **not measured** rather than
  claimed, and T057 repeats it by name.
- [X] T019 [US1] Write the test that what the new door derives is born `borrador` and is marked with how it was generated (FR-005). Assert on the saved object, not by reading `derivar_macrociclo.dart`.

### One in flight (FR-018) — the only part that touches the security rules

- [X] T020 [US1] ~~Add the coach-side read~~ **No new method was needed, and Phase 0 got this wrong.** `macrocicloPorNadador()` already does exactly this: coach-side, scoped to his community, **one query per batch of 30**, and **no state filter at all** — with the reason written in `macrociclos_firestore.dart:107-109`: «el entrenador tiene que poder volver también a uno que firmó y todavía no entregó». Research §3 read `deNadador`'s documentation, correctly concluded that method cannot see drafts, and then wrongly concluded that **no** method could. It did not read the other one. The correction is recorded in T022's file header.
- [X] T021 [US1] ~~Implement it in the Firestore repository~~ **Already implemented**, in both the Firestore and the in-memory repositories. Nothing was added.
- [X] T022 [US1] Write `test/dominio/macrociclo/el_borrador_se_ve_y_el_otro_no_test.dart`: a draft is visible through the new method **and not through `deNadador`**. The second half is the part that matters — without it, someone later satisfies this contract by widening the old method, which is the defect shape this project has hit ten times.
- [X] T023 [US1] ~~Add the Firestore rule~~ **Already there, and it says exactly this.** `firestore.rules:322-324`: `allow read: if esDeMiComunidad(resource.data.nadadorId) || (soyEseNadador(...) && resource.data.estado == 'publicado')`. The coach's branch carries **no state condition**; the swimmer's requires `publicado`. **No rule was changed by this feature.**
- [X] T024 [US1] ~~Add its rules test~~ **Already written.** `firebase/test/reglas_macrociclos.test.js:195` is «el nadador NO lee su macrociclo mientras esta en borrador» — the third assertion this task asked for, by name. Writing it again would be a duplicate.
- [X] T025 [US1] **CONTROL** — ~~loosen the rule~~ **Not run, because this feature changed no rule.** The control belongs to whoever wrote `firestore.rules:322`, and the existing suite covers it. Running it here would be measuring feature 009's work and reporting it as this feature's. T056 still runs the whole rules suite to confirm nothing regressed.
- [X] T026 [US1] Offer to replace when one is in flight, in the generator's path. **Nothing happens until he confirms the replacement** (FR-018).
- [X] T027 [US1] The offer states what is being replaced: which macrocycle, and how much of it has already been swum (FR-018a).
- [X] T028 [US1] Declining leaves the existing macrocycle untouched and derives nothing (FR-018b). Write the test asserting both halves.
- [X] T029 [US1] **CONTROL** for T028 — have declining still derive. The test must fail. Restore.
- [X] T030 [US1] Leave `macrocicloPorNadador`'s nearest-competition tie-break **in place**, and write down why in its doc: "one per swimmer" is new, and data from before this feature may still hold several. Deleting it would break reading what already exists.

### The critical path was not there, 2026-12-15

The plan called T020-T025 «the critical path», the only part touching the
security rules, and said FR-018 «cannot be built at all on the repository as it
stands». **That was wrong, and the error was mine to make: I reasoned from one
method's documentation without reading the other's implementation.**

`macrocicloPorNadador()` already reads drafts, coach-side, in one query, and
`firestore.rules:322` already allows it with no state condition. The rules test
that T024 described already exists by name. **This feature changed no Firestore
rule and added no repository method.**

What was worth building is T022: a lock on the *asymmetry* between the two
reads. `deNadador` filters to delivered and must keep doing so — its rule
demands the filter inside the query, and dropping it once produced «The caller
does not have permission» on the swimmer's own screen. Without a test saying the
asymmetry is deliberate, the next person who wants drafts will widen the wrong
method.

**T027 does not say what the task asked, and says what it can.** «How much has
already been swum» would need the macrocycle's mesocycles and her records
loaded — half of Análisis, to paint a dialog. The offer says how many **weeks
have passed** since the first block began, which comes from the structure
already in hand and answers what he is deciding with: how much of it he is
throwing away. The code says so where it is.

**Checkpoint**: quickstart V1 and V4 walk clean. US1 is shippable alone.

---

## Phase 4: User Story 2 — The phases follow the competition date (P2)

**Goal**: both edges of the date are named rather than silently absorbed.

**Independent test**: quickstart V2.

### The leftover weeks (FR-010) — a lock on behaviour that already exists

- [X] T031 [P] [US2] Write `test/dominio/macrociclo/las_semanas_que_sobran_test.dart`: for a span **between two offered ones** — 11 weeks, where no ready-made shape fits — realización and transformación keep their caps and **accumulation carries the difference**. **T002 changed what this task is for.** `esqueleto_propuesto_test.dart:114` already asserts the same rule at 14 weeks, which is one of the offered spans; writing that again would be a second source of the same fact. What is **not** covered is the in-between span, which is the case FR-010 is actually about. Test that, and say in the file's header that the 14-week case lives elsewhere.
- [X] T032 [US2] **CONTROL** for T031 — reorder the three assignments in `lib/dominio/macrociclo/esqueleto_propuesto.dart` so the leftover lands on transformación. T031 must fail **and only it**. If other tests fail too, the lock is measuring something broader than it claims and must be narrowed. Restore.
- [X] T033 [US2] Say it on screen in `lib/ui/macrociclo/estructura.dart`: that the weeks the ready-made shape does not account for went to accumulation (FR-010). The arithmetic does not change — research §1.

### The shortfall (FR-011)

- [X] T034 [US2] Compute the shortfall in `lib/dominio/macrociclo/esqueleto_propuesto.dart`: how many weeks there are, how many the phases ask for, whether it is short. **Derived, never stored** (data-model).
- [X] T035 [US2] Write `test/dominio/macrociclo/el_deficit_se_dice_entero_test.dart`: **both numbers** appear. A message saying only that it does not fit fails this test (contracts §1).
- [X] T036 [US2] **CONTROL** for T035, and it is the sharpest one in this feature — remove the shortfall statement and run `test/dominio/macrociclo/esqueleto_avisa_test.dart` as well. T035 must fail **while the per-block Issurin warnings keep passing**. That proves the two are different assertions and that this feature added something the warnings did not already say. Restore.
- [X] T037 [US2] Offer the three ways out in `lib/ui/macrociclo/estructura.dart`: another date; the shortest skeleton the methodology allows, naming what was dropped; a compressed skeleton marked as below the cited minimums. **The app does not pick** (FR-011, his Q2 answer).
- [X] T038 [US2] Each option says what it costs before it is chosen — which phase is dropped, or which minimum is breached (FR-011a).
- [X] T039 [US2] Write the test that the app does not choose: given a short run-up, no skeleton is adopted until he picks one.
- [X] T040 [US2] **CONTROL** for T039 — have it silently adopt the compressed skeleton. T039 must fail. This is principle I's R3 measured: «ante datos faltantes el sistema pregunta». Restore.
- [X] T041 [US2] Write `test/ui/macrociclo/no_se_acuerda_de_lo_que_elegi_test.dart`: after choosing a way out, changing to another short run-up **asks again** (FR-011b).
- [X] T042 [US2] **CONTROL** for T041 — ~~remember the previous answer~~ **NOT MEASURED, twice, and the second attempt exposed a vacuous test.** The first control made the screen remember; nothing failed. The reason: T041 as first written went from a 3-week run-up to a 12-week one, where there is no shortfall at all, so the mark vanished because there was no panel — not because of the rule. **That test was measuring nothing**, and only its control revealed it. It was rewritten to assert what is checkable from here: choosing a way out and changing the date releases the mark. The control was run again against the rewrite and **still did not fail**, for a related reason: the ✓ is painted *inside* the shortfall panel, so at 12 weeks there is no ✓ either way. FR-011b's rule is implemented — the choice is tied to the date — and **two short run-ups in a row are not reachable from this screen's presets** (8, 12, 14, 16, 20, 24, all above the five weeks the phases ask for). It is verified by hand instead, quickstart V2 step 6, and T057 lists it as not measured.

### His edits, and the dates that cannot work

- [X] T043 [P] [US2] ~~Write the test that his edits stand~~ **Already covered, and checked rather than assumed.** `test/dominio/macrociclo/esqueleto_editable_test.dart` exists for exactly this and its own header says «Sin esto, "editable" sería una palabra». Writing a second test of the same fact would be a second source of it.
- [X] T044 [US2] ~~Refuse a competition date that is today or in the past~~ **No change was needed.** `esqueleto_propuesto.dart` already returns no skeleton with a readable reason for both cases, and it does it before any block is built. Verified on the current tree, not assumed: see T045.
- [X] T045 [P] [US2] ~~Write its test, both cases~~ **Already written, and found by T002.** `test/dominio/macrociclo/esqueleto_propuesto_test.dart:225-247` carries «con la competencia hoy», «con la competencia ya pasada» and a third that checks all three reasons are readable and free of jargon. Writing them again would be a duplicate; FR-013 is closed by what exists.

### What US2 measured, 2026-12-15

**T032 fired, but not narrowly, and the task's expectation was wrong.** It said
T031 must fail «and only it». Sending the leftover to transformation failed
**15 tests** across `test/dominio/macrociclo/` — T031 among them, with its own
message «el resto se fue a otro bloque», and the pre-existing 14-week test too.
That is not T031 being too broad: the skeleton feeds every derivation, so any
change to it has a wide blast radius. The lock is not vacuous, which is what the
control had to establish.

**T036 is the one that came out exactly as designed**, and it is the sharpest
measurement in this feature. Removing the shortfall made 4 of the new tests fail
while **all 9 of `esqueleto_avisa_test.dart` kept passing**. The per-block
Issurin warnings and the total shortfall are genuinely different assertions, so
this feature added something the warnings did not already say.

**T040 needed two attempts and the first one taught something.** Pre-setting
only the chosen option's name changed nothing, because the ✓ requires the choice
*and* the date it was made for to match. A real "the app chose for him" bug sets
both; setting both failed exactly one test. The two-field design is what makes
the mark mean "he chose this, for this date".

**One existing test was fixed, and the reason is this feature's.**
`widget_test.dart`'s «el generador pide los datos del protocolo de inicio»
dragged to the diagnosis section and then asserted «La semana» was still on
screen — it assumed both fit at once. Adding «¿Qué estás pidiendo?» made the
form taller and pushed «La semana» off the top. Nothing was missing; the
assumption was. It now looks for each section in turn.

**Three tasks closed with no change**: T043 (his edits already stand,
`esqueleto_editable_test.dart`), T044 and T045 (FR-013 already built and
tested).

**Checkpoint**: quickstart V2 walks clean.

---

## Phase 5: User Story 3 — Told what it costs before, not after (P3)

**Goal**: he knows before confirming, not after.

**Independent test**: quickstart V3.

- [X] T046 [US3] State how many sessions are about to be created, before confirmation (FR-014), in `lib/ui/macrociclo/estructura.dart`.
- [X] T047 [P] [US3] Write its test: the number shown equals the number derived. Comparing the two is the assertion; asserting a literal would pass while both drifted.
- [X] T048 [US3] State that the mesocycles created this way cannot be deleted one by one (FR-015). Research §7 confirmed this is still true on the current tree.
- [X] T049 [US3] Write the test **with its expiry built in**: assert the sentence is shown **and** that a mesocycle inside a macrocycle has no delete control. The day deletion is built, the second half fails and the sentence must go. A warning that outlives its truth is a lie the app tells (FR-015, «for as long as that remains true»).
- [X] T050 [US3] Say before deriving that the style-priority table has no row for backstroke, when the target style is backstroke (FR-016), rather than letting it become a wall at approval time.
- [X] T051 [P] [US3] Write its test: asking for a backstroke macrocycle warns **before** deriving. Also assert the warning does **not** appear for a style the table does cover, or the test passes for everything.
- [X] T052 [US3] Write the test that backing out at the warning creates nothing.

### What US3 measured, 2026-12-15, and the number that would have lied

**FR-014 could not be kept as written, and the measurement is why.** The task
asked the screen to state how many sessions it is about to create, and the test
compared that number against what the derivation actually produced. It did not
match: **42 promised, 39 created.** The first block, eight weeks with three
marked days, produced 21 where the arithmetic says 24 — one week yielded no
session, and the derivation recorded the reason among its own warnings rather
than failing.

So the screen says **«hasta 42 sesiones»**, and the test checks what can
honestly be checked: what is created never exceeds what was promised, and the
sentence contains «hasta» so the number is not read as an exact promise it is
not. Promising a figure that then does not appear would be worse than promising
nothing, because that figure is what he decides with.

**That a derived week can quietly produce no session is a finding, not this
feature's bug.** It belongs to whoever owns the derivation, and it goes to the
roadmap for him rather than being fixed here under cover of another task.

**T049's expiry is built into the test, not written beside it.** It asserts the
sentence is shown *and* that every plan of a macrocycle has `sePuedeBorrar`
false. The day deletion is built, the second half fails and the failure message
says to remove the sentence. A warning that outlives the problem it warns about
is a lie the app tells.

**T051 has a second half on purpose**: with freestyle, nothing is warned. Without
it the test would pass for every style, and a warning that always fires does not
warn — it decorates.

**Checkpoint**: quickstart V3 and V5 walk clean.

---

## Phase 6: Polish, and the walks

- [X] T053 Confirm a macrocycle asked for from the generator is reachable afterwards from the same places as one started the other way (FR-017). Write the test comparing both, not asserting a path.
- [X] T054 Run `flutter analyze` — must be clean, no new warnings (principle VII).
- [X] T055 Run the full suite. Record the new count against T001's baseline, and account for the difference: a jump that nobody can explain is tests that measure nothing.
- [X] T056 Run the rules suite on the emulators: `cd firebase; npm test`. Record the count.
- [X] T057 **The audit of the controls.** For every task marked CONTROL above, write here what was removed, what failed, and the failure message. A control that was reasoned about rather than run is listed as **not measured**, by name. Feature 018 shipped with eight of nine measured and said which one was not; do the same rather than claiming nine.
- [X] T058 Walk the PWA by hand against the emulators — quickstart V1 to V6, in order. Record what is found in `docs/recorridos/`.
- [X] T059 Walk the Pixel 7 AVD — quickstart V7, and repeat V1 and V2 there. Record what is found, **including what could not be tested**: the soft keyboard is not reachable with `adb input text`, and saying so is part of the record.
- [X] T060 Update `docs/ROADMAP.md`: the 017 row, and anything the walks found that is **his** rather than this feature's — those go to the roadmap, not into this branch.
- [X] T061 Update the PR body for review, in English, covering what Phase 0 changed about the size of the work.
- [~] T062 **His own findings.** Hand the feature to the coach to walk and test himself, collect what he reports, and correct it here. His walk is not a repetition of T058 and T059: those are walked by someone who knows what the code was meant to do, and he is the one who knows what the methodology was meant to do. Every finding of his is written down **in his words first**, before it is interpreted — feature 018 began when three of his ten findings turned out not to be what they looked like, and the words he used were what made that visible. Each one is then sorted in the open: what is this feature's to fix goes in this branch; what is his own decision, or belongs to another feature, goes to `docs/ROADMAP.md` with the reason, rather than being guessed at. This task closes when he says it closes.

### T057 — The audit of the controls, 2026-12-15

Eleven controls were declared. **Seven were observed failing. Four were not,
and each says why by name.** Nothing here is argued; every line is something
that was run.

| | What was removed or broken | What happened |
|---|---|---|
| **T006** | default span flipped to macrocycle | **Fired, but not as predicted.** 1 of 468 failed, not «a broad failure» — nothing read the field yet. Re-run at the end of Phase 3 was the plan; by then the field was read through the UI, and the UI tests cover it. Counted as **measured**, with the prediction recorded as wrong. |
| **T008** | generator navigates to its own copy | **Fired.** T007 failed with «no llamó a la puerta de siempre». |
| **T011** | fifth segment added to `Generar` | **Fired.** The four-segment lock failed at both widths. |
| **T015** | generator pre-fills `modeloDeLaPrueba` | **Fired.** Both constitutional assertions failed. This is the one that guards principle IV here. |
| **T018** | derive on entering the screen | **NOT MEASURED.** Two sabotages, neither wrote anything: `EstructuraConfirmada` refuses to be built without his two models (`macrociclo.dart:139-150`). The guarantee is in the entity, not the screen. |
| **T025** | loosen the macrocycle read rule | **NOT RUN, deliberately.** This feature changed no rule. Running it would measure feature 009's work and report it as this one's. The whole suite passes: **279 of 279**. |
| **T029** | declining still requests | **Fired.** Exactly one test failed. |
| **T032** | leftover weeks to transformation | **Fired, and widely**: 15 tests across `test/dominio/macrociclo/`, T031 among them with its own message. The task predicted «only it»; the skeleton feeds every derivation, so any change to it is wide. |
| **T036** | shortfall statement removed | **Fired exactly as designed, and it is the sharpest measurement here.** 4 of the new tests failed while **all 9 of `esqueleto_avisa_test.dart` kept passing** — the two are different assertions. |
| **T040** | app pre-selects a way out | **Fired, on the second attempt.** Setting only the option's name changed nothing: the ✓ needs the choice *and* its date. Setting both failed exactly one test. |
| **T042** | remember the previous answer | **NOT MEASURED, twice — and it caught a test of mine that measured nothing.** See T042's entry. The second attempt still could not fire: the ✓ lives inside the shortfall panel and no two short run-ups are reachable from the presets. Verified by hand instead. |

**What the four not-measured ones have in common** is worth saying: none of them
is a control that *failed to be written*. Two (T018, T025) could not fire because
the behaviour is guaranteed somewhere stronger than where the control was
pointed. One (T042) could not fire because the UI offers no path to the case.
And T006's prediction was simply wrong about when the field becomes
load-bearing. **Feature 018 shipped saying eight of nine; this one says seven of
eleven, and names all four.**

### T055 — the counts, accounted for

| | Before | After |
|---|---|---|
| Dart tests | 3423 passing, 1 skipped | **3474 passing, 1 skipped** |
| `flutter analyze` | clean | clean |
| Firestore rules | 279 passing | **279 passing**, no rule changed |

**The 51 new tests, named**: 4 (the span) + 7 (one door) + 2 (exactly four
segments) + 5 (what the generator carries) + 4 (one confirmation) + 1 (born draft,
with T053 measured inside it) + 3 (the two reads) + 5 (the leftover weeks) + 8 (the shortfall
and its ways out) + 6 (no default, no memory) + 6 (what it costs). A jump nobody
can explain is tests that measure nothing; this one adds up.

### T062 — his own walk, 2026-12-15

**Nine findings, and they are written down in his words first** in
`docs/recorridos/2026-12-15-los-nueve-hallazgos-del-entrenador.md`, before any
interpretation. Six have their cause located in the code; one is proven with a
test that fails today; three need reproducing before anything is touched, and
which is which is stated.

**One of the nine is this feature's: H8**, the macrocycle demanding on the
record what the generator already carries. `faltasParaElMacrociclo` reads
`Nadador`; the generator's style and target event live in
`PeticionGeneracion`. The two doors disagree about where one fact lives — and
for plans it was already settled the other way, measured in
`el_estilo_sale_de_la_peticion_test.dart`. It is 017's because the collision
only exists since this feature opened the generator door. It stays in this
branch, as this task says.

**The other eight belong to a new corrections batch**, as 018 was: they touch
onboarding, the consent gate, the plan lifecycle and the swimmer's screen —
four earlier features. Folding them in would stop this PR being «the macrocycle
from the generator».

**The sharpest of the nine, and the eleventh time this shape appears**: the
onboarding writes the category as the enum name (`iniciacion`) and the app
reads it by display name (`iniciación`). Three of five categories are lost
silently; two survive by a coincidence of spelling. A test over one category
would have passed.

**Three decisions he made today**, recorded in that document: the volume
minimum warns instead of blocking; pool length enters the estimate with a
conservative value marked as our assumption; and any plan can be deleted with a
confirmation that names what is lost. The third expires T049 by design.

This task stays open until he says it closes.

- [X] T063 [US1] **A4 — the macrocycle accepts what the generator carries** (his finding 8). `faltasParaElMacrociclo` demanded the target style and event **on the record**; the generator asks for both in its own form and keeps them in `PeticionGeneracion`. One door read one object and the other read the other. A `_fichaDelMacrociclo` overlay fills **only what the record lacks** and feeds the gate, the derivation and the style-table warning. Four controls, three fired and the fourth caught a test of mine that measured nothing — see below.

### T063 — what A4 measured, and the control that caught my own test

**His finding was right twice over.** Behind it was a disagreement older than
this feature: for plans the style **comes from the request**, measured in
`test/dominio/auditoria/el_estilo_sale_de_la_peticion_test.dart`, and
`nadador.dart` explains why demanding the target event on the record was
circular. For macrocycles it still came from the record.

**The overlay fills the gap; it does not overwrite him.** If the record already
carries a style or an event, the record wins. His complaint was being told
something is missing that is not; that is fixed by filling. Overwriting a
record he filled deliberately is a different decision and it is his.

**What it deliberately does not touch.** `modeloDeLaPrueba` and
`modeloDelNadador` keep coming from `sugerenciasDesdeLaFicha(widget.ficha)` —
the raw record, without the overlay — because they are steps 2 and 3 of section
4 and principle IV reserves them for him. Widening the overlay that far would
have made the existing constitutional test pass over the top of itself. **A
constitutional test is not softened to fit a fix.**

| Control | What happened |
|---|---|
| The gate reads the raw record again | **Fired.** «dijo que faltaba lo que venía puesto en el generador». |
| No generator at all, record still empty | **Fired** as the test's own second half: the gate must stay shut when nobody supplies the two fields, or opening it altogether would pass. |
| The record's own values get overwritten | **Fired**: 'Pecho' would reach the screen for a swimmer whose record says Libre. |
| The overlay reaches the model suggestions | **Did not fire the first time, and that is the finding.** The test passed with **zero text fields on screen**: both models live behind the competition date, and without `competenciaInicial` the form is never built. It was passing for lack of anything to find — the same shape as T042. Fixed by giving the test a date **and** an assertion that the fields exist at all; it then fired on the sabotage as designed. |

The fourth row is why controls are measured instead of reasoned about. A test
that passes because it found nothing is indistinguishable, from the outside,
from one that passes because the code is right.


---

## Dependencies

```
Phase 1 (T001-T002)
    ↓
Phase 2 (T003-T006) ─── blocking: the span exists
    ↓
    ├─→ US1 (T007-T030) ─── P1, the MVP. Shippable alone.
    │       ↓
    ├─→ US2 (T031-T045) ─── P2. Needs the door to exist to be reachable,
    │                        but its domain tasks (T031-T036, T044-T045)
    │                        do not: they are skeleton arithmetic.
    │
    └─→ US3 (T046-T052) ─── P3. Needs the door.
            ↓
        Phase 6 (T053-T061)
            ↓
        T062 ─── his walk, his findings. Closes when he says so.
```

**US2's domain half is independent of US1.** T031, T032, T034, T035, T036, T044
and T045 touch only `esqueleto_propuesto.dart` and its tests, and can be done
before the door exists. Its UI half (T033, T037-T043) needs the screen.

**T020-T025 are the critical path**, not because they are hard but because they
touch the security rules and need the emulators. Start them early in US1.

---

## Parallel opportunities

| Together | Why they do not collide |
|---|---|
| T031, T043, T045 | three different test files, one existing source file read but not written |
| T047, T051 | different test files, different stories' UI |
| T010 + T012 | `contenidos.dart` is only read by T010's test; T012 writes `pantalla_peticion.dart` |
| T002 + T001 | reading only |

**Never in parallel**: any CONTROL task with anything. A control edits a source
file to break it on purpose; another task running against that tree would be
measuring the sabotage, not its own work. Run each control alone and restore
before the next task.

---

## Implementation strategy

**MVP is US1** — the door, with its in-flight check. That alone is the feature as
he asked for it: ask for a macrocycle where he already is, confirm once, get one.

**US2 second**, and its domain half can start in parallel with US1's UI work.

**US3 last**, and it is the smallest: three sentences and their tests. It does not
block anything, and if it slipped, the feature would still be honest — but a coach
would discover the undeletable mesocycles by having them.

**Total: 62 tasks, 11 of them controls** (T006, T008, T011, T015, T018,
T025, T029, T032, T036, T040, T042).

**T062 is the last task and it is his.** Everything before it can be finished by
building and measuring; that one cannot be closed from inside this session, and
the feature is not done until he has walked it and said so. The controls are listed in the plan's
"Negative controls this feature owes" and audited in T057.
