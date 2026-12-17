# Phase 0 — Research: Análisis leads with today

**Feature**: 026 | **Date**: 2026-12-17 | **Constitution**: v2.1.0

Everything below was measured by looking, not reasoned. Where a verdict changed
what the spec or this plan assumed, it says so.

## The headline: the app already answers this finding, for the other reader

`lib/ui/nadador/mi_macrociclo.dart` — the swimmer's own plan view — carries this
in its header, written before this feature existed:

> Por eso la vista se abre **en el día de hoy** y no en la semana uno (M19)

The swimmer's screen opens at today. **The coach's Análisis does not.** Finding 3
is not a new idea to design; it is M19 applied to the reader who was left out.
This is the same shape as feature 025's glossary — a thing built, reasoned
through, documented, and reaching only one of the two people who need it.

It also means the alternative to reordering is not hypothetical. It is shipped,
and its cost is written down. See «Decision 1».

## Measurement A — Does every derived session carry a date?

**Required by the spec as Phase 0 work**, because a generated session gets a date
only when the request supplies a day for it
(`lib/dominio/generacion/generador.dart`, `indice < peticion.diasEfectivos.length`),
so an undated session is representable.

**Method**: derived a real macrocycle through `derivarMacrociclo` with a
confirmed skeleton — Precompetitivo, competition 98 days out, days [1, 3, 5], 90
minutes, 25 m — and counted.

| Measured | Result |
|----------|--------|
| Mesocycles | 3 |
| Sessions in total | **42** |
| With a date | **42** |
| Without a date | **0** |

**Verdict**: a macrocycle derived today gives every session a date. The FR-006
edge — a session with no date — **cannot arise from the derivation path**. It
remains representable for a feature-003 era plan whose blocks carry no dates, and
`queTocaHoy` already excludes undated sessions on purpose (rule R3), so the
requirement stays. **What changes is its weight**: it is a guard, not a case the
coach will meet, and no task should be sized as though undated sessions were
common.

### The same measurement priced the defect

With the live descending order, on the same derived macrocycle:

| Day | Sessions above today's | Today's position |
|-----|------------------------|------------------|
| Day 1 of the macrocycle | 41 | **42 of 42** |
| Two weeks in | 35 | **36 of 42** |

On the first day of a macrocycle, the session he is looking for is **the last
row on the screen**. This is worse than the spec's own estimate and it is the
number worth carrying into the walk.

**One correction to the spec**: SC-006 says «a 39-session macrocycle». This
derivation yields 42. The 39 comes from feature 009's derivation gap — a
14-week structure yielding 13 microcycles where the arithmetic says 14 — which is
why FR-014 of feature 017 says «hasta 42». SC-006's claim holds at either figure;
the plan records 42 as what it measured rather than restating 39.

## Measurement B — Which existing rule answers «which session is now», over a macrocycle?

**Required by the spec as Phase 0 work**, and it is where FR-003's risk lives:
the rule answers over one plan, Análisis holds a macrocycle.

**Method**: read every call site and every nearby answer.

| What exists | Where | What it answers | Over what |
|-------------|-------|-----------------|-----------|
| `queTocaHoy` | `lib/dominio/calculo/sesion_del_dia.dart` | today's session / the next one / none ahead | **one** `Plan` |
| `laSesionQueViene` | same file | the next one *after* today, even when today has one | one `Plan` |
| `elPlanDeAhora` | `lib/dominio/calculo/el_plan_de_ahora.dart` | which delivered plan is the current one | a flat list of `Plan` |
| `ProgresoEnElMacrociclo.mesocicloActual` | `lib/dominio/macrociclo/progreso_en_el_macrociclo.dart` | which mesocycle contains today | a macrocycle |
| `ProgresoEnElMacrociclo.todasLasSesiones` | same file | **every session of the macrocycle, flattened** | a macrocycle |

`queTocaHoy` has exactly **one** call site in the whole codebase:
`lib/ui/nadador/estado_nadador.dart`, on the plan `elPlanDeAhora` chose.

**Two findings that settle the design:**

1. **`queTocaHoy` only ever touches `plan.sesiones`.** Nothing else about the
   `Plan` enters its body. So the rule is already a decision about *a set of
   sessions* wearing a `Plan`-shaped parameter.
2. **The flattening already exists and the reading already holds it.**
   `ProgresoEnElMacrociclo.todasLasSesiones` is «todas las sesiones del
   macrociclo, en el orden en que llegan», and `LecturaDelNadador` already
   carries a `progreso` of exactly that type.

**Verdict**: no new rule is needed and none may be written. The existing rule is
widened to accept the set of sessions it was already working on, and the `Plan`
entry point delegates to it. **One rule, two doors** — not two rules.

### Why restricting to the current mesocycle would be wrong

The tempting composition — `mesocicloActual` to pick the mesocycle, then
`queTocaHoy` on it — **fails a real case and was rejected by looking at it**: when
the current mesocycle has ended and the next has not begun, or when today falls
in a gap between blocks, the nearest upcoming session is in a *different*
mesocycle, and a rule scoped to one would answer «none ahead» over a swimmer who
has 20 sessions ahead of her. That is the shape of feature 009's defect, which is
what FR-003 exists to prevent, reproduced by the very composition that looks like
reuse.

## Decision 1 — Reorder, rather than scroll to today

**Decision**: change the order of what Análisis presents.

**Rationale**:

- His words are about which session is **first**: «que la primera que uno
  encuentre sea la de hoy o la próxima». Scrolling changes what is on screen,
  not what is first.
- Scrolling has a measured cost in this repo. `mi_macrociclo.dart` documents it:
  `Scrollable.ensureVisible` needs the target to exist in the tree, so that
  screen had to stop lazily building rows — «en la semana diez la sesión de hoy
  no se construye nunca». Análisis would inherit that for 42 rows.
- **Scrolling and the collapsed group he asked for are incompatible.** You
  cannot scroll to a row that is collapsed, and with the collapse in place the
  list is short enough that there is nothing left to scroll to.

**Alternatives considered**: scroll to today and keep the order (what the
swimmer's screen does, M19) — rejected above, and the difference between the two
screens is legitimate: one browses a plan, the other reads answers.

## Decision 2 — The order lives in the domain, where the current one lives

**Decision**: replace `_deLaMasRecienteALaMasAntigua` in
`lib/dominio/analisis/lectura_del_nadador.dart`. The UI keeps presenting what it
receives, in the order it receives it.

**Rationale**: the order is already a domain decision, applied where `respuestas`
is built. Adding a second order in the UI over a domain order is the two-houses
defect this project has been paying for since feature 009 — and this feature was
measured into existence by one. The domain stays pure Dart (principle II); an
ordering needs no Flutter.

**Note the asymmetry with feature 025**, so nobody reads a precedent backwards:
there, `lineasDe` stays in `lib/ui/` because an architecture test from feature
001 forbids moving it to the domain. Here the thing in question is already in the
domain. The rule is «one house», not «always the UI».

**Alternatives considered**: order in the UI — rejected, two houses. Order in
both with the UI winning — rejected, that is the same defect with extra steps.

## Decision 3 — The groups are derived getters, not stored fields

**Decision**: `LecturaDelNadador` gains getters that name the four groups the
screen presents — the leading session, the ones whose date has passed, the
remaining upcoming ones, and the undated ones — each derived from `respuestas`.

**Rationale**: the file already states this pattern and its reason, twice, about
`conMolestia` and `esperandoQueLasMire`: «Es un getter y no un campo a propósito:
así no puede discrepar de `respuestas`.» Following it makes **FR-009 true by
construction**: the collapsed line's count cannot disagree with what it opens to,
because both read the same getter. A stored count is the hand-written figure that
carried feature 025's defect through two features.

**Alternatives considered**: have the screen split the list itself — rejected,
that puts the grouping rule in the UI and invites a second one.

## Decision 4 — The collapsing control reuses the house precedent

**Decision**: use Flutter's `ExpansionTile`, as
`lib/ui/macrociclo/revisar_macrociclo.dart` already does twice. No new component
in `lib/ui/componentes/`, and no new dependency.

**Rationale**: one use site does not justify a shared component (principle VII),
and the precedent already exists in this codebase rather than being imported.

**And it carries an obligation this plan adopts explicitly**, from
`mi_macrociclo.dart`: «los controles de plegado se miden al 200% de letra y en
área pulsable como todo lo demás desde la feature 005: un control que un niño de
nueve años no puede tocar hace el contenido alcanzable en teoría y no en la
práctica». The reader here is the coach rather than a nine-year-old, but the lock
is the screen's, not the reader's, and the repo already has the harness for it.

## Decision 5 — How this plan avoids the test that measures the label

**The trap, stated**: feature 023's phase 10 caught two tests that found a
control by its text and passed with the behaviour removed. Feature 025 needed the
same discipline again.

**How this feature avoids it:**

- Every control is found **by key or by type, never by its text.** The keys are
  fixed in `contracts/ui.md` and used literally.
- Every UI test **asserts first that the thing it is about to look at exists**
  (the lesson of feature 017), then asserts about it.
- The order is asserted on the **sequence of keys**, not on which text appears
  first on screen.
- **The count is never written by hand.** SC-005 requires both sides to be
  derived from the same seeded plan.

## The blind spot that kept this green, and what it costs to fix

**Measured in both places, and it is one blind spot wearing two coats:**

| Where | What it seeds | Against |
|-------|---------------|---------|
| `test/dominio/analisis/lectura_del_nadador_test.dart` | 2, 4 and 6 November | `hoy` = 10 November |
| `test/ui/analisis/ayuda_analisis.dart` | 2, 4 and 6 November | `hoyDePrueba` = 20 November |

**Every session seeded anywhere in Análisis is in the past.** Descending and
correct agree in exactly that case, and it is the only case tested. Thirteen UI
tests hang off that helper.

**So fixing the helper is part of the feature, not housekeeping.** Seeding a
future session into `ayuda_analisis.dart` may move inherited tests, and **those
moved tests are the finding** — exactly as feature 025's two inherited assertions
were. The plan's position: **do not quietly rewrite an inherited expectation.**
Each one that moves gets named, with what it asserted before and why it was
wrong, in the same way 025 recorded the fixture that carried its defect.

## What this feature must not do

Taken from the spec and the constitution, listed here so tasks can be checked
against it:

- No second «which session is now» rule.
- No change to what is stored about a session or a plan. This feature reads.
- No recalculation of adherence — `ProgresoEnElMacrociclo` computes it and the
  reading reads it; the lock is
  `test/dominio/analisis/la_adherencia_no_se_recalcula_test.dart`.
- No joining external load with internal (principle VIII, decision D8).
- No turning a failed read into an empty reading. They are opposite sentences and
  this project has shipped them confused twice.
- No change to what Análisis shows **about** a session, as opposed to the order
  and the collapsing.
- No new dependency in `pubspec.yaml` (principle VII).
- No change to `firestore.rules`. The count stays at 284; if it moves, stop.

---

# What implementation measured

Appended during `/speckit-implement`, 2026-12-17. Phase 0's measurements are
above; this section records what the build itself measured, in the order it
happened.

## T001 — The starting baseline, confirmed by running it

Measured on this branch after merging `main` with feature 025 (PR #35) in:

| Check | Result |
|-------|--------|
| `flutter analyze` | **No issues found** |
| `flutter test` | **3649 passing, 1 skipped** |
| Firestore rules | 284 of 284 (not re-run here; this feature does not touch `firebase/firestore.rules`) |

The figures match what the plan was written against. **If the rules count moves
at T046, something nobody asked for happened**: stop and find out what, rather
than writing down the new number.

## T002 / T003 — The gate failed, in the predicted numbers

`test/dominio/analisis/la_primera_es_la_de_hoy_test.dart`, run before a line of
production code changed:

| Seeded case | Predicted in advance | Measured |
|-------------|----------------------|----------|
| Small case, 7 sessions | today's at 4 of 7 | **first is `dentro-de-tres-meses`** — today's is not leading |
| Derived macrocycle, day 1 | **42 of 42** | **42** |
| Derived macrocycle, two weeks in | **36 of 42** | **36** |

Both macrocycle figures matched to the digit. The defect is where Phase 0 said it
is, and the stop condition in T003 did not trigger.

### But the gate caught itself first, and it is the trap tasks.md lists third

**The first run passed two of its three cases, and the code was not why.**
Sessions derived for a macrociclo carry **no identifier** — the generator builds
each `Sesion` with a `microcicloId` and a `fecha` and no `id` — so the first
version of this gate, which compared `sesion.id ?? '(sin id)'`, collapsed all 42
sessions into the same token and compared that token with itself. **It asserted
over nothing**, which is exactly what left feature 025's T038 hollow with
`if (serie.esCompuesta) { expect(...) }`.

Two things changed, in the test and not in the code:

- Where the macrocycle is read, the position of today's session is found **by
  date**, and the assertion is on that position against the predicted figure.
- Where sessions are compared **by identifier**, the helper now asserts first
  that every session has one and that they are distinct. A comparison by
  identifier is only a comparison if the identifiers exist.

**The phase that catches hollow assertions caught one before the fix this time,
rather than during the measurement phase.** Third feature running in which this
shape appears.

## T004 / T006 — The rule gained a second door, and nothing else moved

`queTocaDeEstas(List<Sesion>, DateTime)` holds the body that already existed;
`queTocaHoy(Plan, DateTime)` is now one line delegating to it. The same was done
for `laSesionQueViene`, which had the same shape.

**T006's result, which is the point of the task:**

| Suite run | Result | Inherited tests edited |
|-----------|--------|------------------------|
| `test/dominio/calculo/`, `test/ui/nadador/`, `test/dominio/demostracion/` | **589 passing** | **none** |
| `test/dominio/hub/`, `test/ui/hub/` | **223 passing** | **none** |

`git status` on `test/` showed one untracked file — the new test — and nothing
modified. The widening changed no behaviour, which is the only outcome that
counts as a step rather than a defect.

## T007 / T008 — The blind spot opened, and what moved was not what the plan guessed

`test/ui/analisis/ayuda_analisis.dart` now seeds a session dated today
(`hoyDePrueba`) and one ahead of it, alongside the three past ones it already
had. The three original dates and `hoyDePrueba` were left exactly as they were,
so what moves is only what depended on everything being in the past.

**Three inherited assertions moved, and all three are the same one.** They are
named here, with the honest verdict on each:

| Where | Asserted | Now | Wrong, or different? |
|-------|----------|-----|----------------------|
| `la_adherencia_se_lee_como_adherencia_test.dart` | «1 de 3» | «1 de 5» | **Different, not wrong.** |
| the same file | «0 de 3» | «0 de 5» | **Different, not wrong.** |
| `lectura_de_un_nadador_test.dart` | contains «1 de 3» | contains «1 de 5» | **Different, not wrong.** |

**Said plainly, because the task asks for the distinction and inventing a finding
would be worse than not having one**: these three are the adherence denominator,
which counts the scheduled sessions in the seeded plan. The plan now has five
instead of three, so five is right and three was right before. The figure still
comes from `ProgresoEnElMacrociclo`, the feature 009 calculation this feature is
forbidden to touch, and nothing about how it is derived changed. Each edit
carries a comment saying so, so the next reader does not mistake it for a
recalculation.

**What did not move is the finding.** Thirteen UI tests hang off this helper and
cover the screen that presents a list of sessions, and **not one of them failed
when sessions ahead of today appeared in that list.** Whether any of them asserts
anything at all about the order is a question this run cannot answer, because the
order has not changed yet — it is answered at T017 and T045, after US1 lands.

### A correction to the plan's own wording

The plan said `conPantallaAlta` lives in `test/ui/macrociclo/ayuda_macrociclo.dart`
and not in the Análisis helper. **It is in both**, with the same body;
`test/ui/analisis/ayuda_analisis.dart` has had its own copy since feature 010. The
new UI tests use the local one.

## T017 — The gate passes, and it answers the question T008 left open

| | Before US1 | After US1 |
|---|---|---|
| Small case, 7 sessions | first was `dentro-de-tres-meses` | **first is `hoy`** |
| Derived macrocycle, day 1 | today's at **42 of 42** | **at 1 of 42** |
| Derived macrocycle, two weeks in | today's at **36 of 42** | **at 1 of 42** |
| `flutter analyze` | clean | **clean** |
| `flutter test` | 3649 passing, 1 skipped | **3676 passing, 1 skipped** |

**And the deferred question has its answer: reordering the list broke nothing.**
T008 recorded that the three inherited assertions that moved were all the
adherence denominator, and left open whether any inherited test asserted anything
about order. It does not. Thirteen UI tests cover the screen that presents this
list, plus the domain suite, and **the order could be reversed end to end without
one of them noticing** — which is precisely how a defect visible on the first
screen of a phone survived from feature 010 to feature 026.

The only inherited domain test about order was the one named “las sesiones vienen
de la más reciente a la más antigua”, and it seeded three past dates. The sibling
test added at T009 is what now holds this file honest.

### One design note worth recording

`LecturaDelNadador` had no `hoy`, even though `leerAlNadador` already received one
for the progress calculation. It has one now, because «which session leads» and
«which are still ahead» are questions about a specific day. The reading is built
twice — once to ask it how the sessions group, once with them in order — which is
cheap over getters on a list and avoids writing the grouping in two places, which
is how two places come to disagree.

## T023 to T031 — US3, and two of its own tests were wrong before the code was

**The collapsed group works**, with six tests plus the reach measurement. Two
things went wrong on the way, and both were in what this feature wrote, not in
what it inherited.

### The count test was not measuring a count

`el_conteo_es_el_grupo_test.dart` used the shared seed, which leaves **one**
session ahead. One is announced in the singular — «Otra sesión programada», with
no figure — so the test's regular expression found no digit and died on a null.
**A test about a count that seeds no plural is not testing the count.** It now
seeds its own plan with three ahead, and asserts first that the group opens more
than one row, so it cannot silently slide back into the singular case.

### T031 — The reach measurement, and the theme lock caught the implementation

| Measured | Result |
|----------|--------|
| Control height at normal text | **≥ 48 px** |
| Control height at 200% text | **≥ 48 px** |
| Still opens at 200% | **yes** — tapped it and the hidden row appeared |
| Title truncated at 200% | **no** — `didExceedMaxLines` is false |

And the thing worth recording: the first version wrapped the `ExpansionTile` in a
`Theme` to hide its divider, using `Colors.transparent`. **The V1 theme lock
failed the build** — «solo paleta.dart define colores» — and it was right. The
precedent this feature claimed to follow, `revisar_macrociclo.dart`, uses the
`ExpansionTile` plain. Following it properly removed the literal and the problem.
A lock from an earlier feature caught this one's implementation within minutes of
it being written.

---

# Phase 7 — The measurement, control by control

Each control removed a behaviour, ran the named tests, and the result is what
fell. Restored with `cp` from a backup, never `git checkout --`, which takes
every uncommitted change in that file with it.

| # | What was removed | Result | Tests that fell |
|---|------------------|--------|-----------------|
| 1 | The new order — descending-by-date restored | **FIRES** | 9 |
| 2 | The shared rule, replaced by a local comparison | **FIRES — but see below** | 1 |
| 3 | The exclusion of the leading session from `lasQueVienen` | **FIRES** | 11 |
| 4 | Unanswered past sessions dropped from `lasQueYaPasaron` | **FIRES** | 24 |
| 5 | Undated sessions allowed into `lasQueVienen` | **FIRES** | 7 |
| 6 | The distinction between today's and the next one | **FIRES** | 1 |
| 7 | The collapsed line shown even when the group is empty | **FIRES** | 1 |
| 8 | The count made to lie by one | **FIRES** | 2 |
| 9 | One session dropped from the reading | **FIRES** | 34 |
| 10 | The marking's **key**, with its word left on screen | **FIRES** | 3 |
| 11 | The collapsing control shrunk below 48 px | **FIRES — but see below** | 1 |

## Control 2 — it did not fire, and that was the finding

**First attempt: 2328 tests passed.** The call to `queTocaDeEstas` was replaced by
a date comparison written inside the reading, the way someone would write it who
did not know the shared rule existed — today's session, else the nearest ahead,
else the most recent behind. Nothing fell, because the copy was *correct*. No
behavioural test can tell a faithful duplicate from the original.

**And that is exactly the defect FR-003 is about.** What the feature 009 walk paid
for was not one of two rules being wrong on day one; it was that there were two,
and in time they diverged, and the Home said «Hoy no hay sesión» on a day she had
one. **A duplicate that is right today is still a duplicate.** What FR-003 asks
for is structural, and SC-004 asked a behavioural question about it.

So the guard FR-003 actually needs was written —
`test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart` — reading the
source, as this project already does twice: the domain boundary from feature 001,
which caught a `firebase_auth` in `main.dart`, and the V1 theme lock, which caught
this feature's own `Colors.transparent` an hour earlier.

**Writing that guard took two corrections, both from measuring:**

- Searching for `SesionDeHoy(` flagged four innocent files: a `switch` destructures
  with the same syntax that constructs. Narrowed to `return SesionDeHoy(` — whoever
  *reads* the answer names it, whoever *decides* it returns it.
- `return const SinSesionesPorDelante(` flagged `estado_nadador.dart`, which
  returns it when the swimmer has no plan at all. That is not choosing a session;
  it is having none to choose. Dropped from the list.

**Then the control was re-run, and it still did not fire** — because it had only
removed one of the two call sites; `laQueEncabezaEsLaDeHoy` also asks the rule.
With the rule removed from the reading entirely, **exactly one test falls: the new
structural guard.** Control 2 fires.

## Control 11 — the first attempt measured nothing

Setting `minTileHeight: 24`, `dense: true` and `visualDensity: -4` on the
`ExpansionTile` **did not shrink it below 48 px**, so no test fell. The reason is
not that the guard is weak: **the control's height is driven by its content** — an
icon, a title and a subtitle — not by the tile's minimum, so lowering the minimum
changes nothing.

Removing the icon and the subtitle and dropping the title to the smallest style
**did** shrink it, to **42.0 px**, and the guard caught it. Control 11 fires, and
what the first attempt established is worth keeping: this control is hard to
shrink by accident, because what makes it tall is what it says.

## What the measurement says overall

**Eleven controls, eleven firing.** Two needed a second attempt, and in both cases
the first attempt was wrong rather than the guard: control 2 had removed one of
two call sites and was asking a behavioural question about a structural
requirement, and control 11 had not actually shrunk anything.

**One guard was written because measuring said it was missing**, which is the
point of doing this as its own phase rather than as polish.

---

## T047 — The hand walk, and it found what 3694 tests did not

Walked against seeded emulators as a real coach, with a macrocycle generated in
the app: 39 sessions, 3 mesocycles, signed and delivered. **The feature works** —
Análisis led with 18/12 marked «La próxima», with the other 38 collapsed behind
one line, and the group opened from 21/12/2026 to 22/03/2027. **That last row was
what the screen used to lead with.**

### The defect the walk found, in the empty-group case

Shifting all 39 sessions 120 days into the past — the state the walk was
required to cover — produced the right absence and the wrong marking:

- **Right**: no collapsed line anywhere. Absent, not «Otras 0 sesiones
  programadas». FR-010 holds.
- **Wrong**: the leading session, dated 22/11/2026, carried **«La próxima»** on
  17 December.

The contract forbids it in so many words — «una pasada no lleva ninguna marca» —
and a test for it existed. It passed, **because it measures past sessions that
do not lead**. When the whole plan is behind, the leading one IS a past session,
and nothing seeded that.

**Third trap of tasks.md again**: an assertion conditioned on something the seed
never produced — the same shape that left feature 025's T038 hollow and this
feature's own gate hollow on its first attempt.

Cause, in one line: **the marking had two states and the rule has three.**
`laQueEncabezaEsLaDeHoy` being false read as «it is the next one», when it can
also mean «there is none ahead».

Fixed with one more getter derived from **the same shared rule**, not a new
comparison — `laQueEncabezaEstaPorDelante` — and a UI that asks about three cases.
Two tests written before the fix, failing on the exact defect, and **control 12**,
which drops them when the third case is removed. Re-checked in the running app.

### A pre-existing finding, recorded and not touched

Creating a swimmer from «Nuevo perfil» writes a document with **no
`comunidadId`** — correctly, since feature 012 made membership server-written —
while the coach's own list queries `where('comunidadId', isEqualTo: mia)`. Both
decisions are right alone. Together, **the screen that creates a swimmer and the
screen that lists them disagree about what makes her his**, and the step that
reconciles them — enrolment — has no door anywhere in `lib/ui/` for the coach.

From his chair: he fills the form, saves, and nothing appears. No message, no
error, no path. Out of scope for 026; recorded in the walk.
