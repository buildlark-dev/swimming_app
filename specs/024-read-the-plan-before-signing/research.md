# Phase 0 — what the code actually does today

Every claim below was read out of the code on 2026-12-16, on the branch point of
this feature. Where a finding contradicts what the spec or the roadmap assumed,
the finding wins and the contradiction is written down rather than smoothed over.

## Decision 1 — reuse the swimmer's session view instead of writing the coach one

**Decision**: the coach's screens open `SesionEnLectura`
(`lib/ui/nadador/sesion_en_lectura.dart`), generalised, rather than a new
coach-side session widget.

**Rationale**: it already does what FR-002 and FR-007 describe. It renders a
session's parts, its series through the coach's own notation renderer, its
metres, its objective and its zone explanations, and it is explicitly read-only:
its header states that marking a session has one place and one rule, and that a
second door to the same act would duplicate a decision already taken once. That
is FR-007 written before FR-007 existed.

It also already refused this project's recurring defect once: `ParteDeSesion`
lives in that file precisely because it was private to the swimmer's day screen
and copying it «habría dejado dos sitios donde la notación del entrenador puede
empezar a leerse distinto, y la notación es una instrucción».

**Alternatives considered**: a coach-side renderer, rejected for the reason
above; extracting the body into a third shared widget, rejected as premature —
two readers do not yet justify a third file, and the extraction can happen the
day a third reader appears.

**What generalising costs.** Two things in that file are the swimmer's: the
`Scaffold`/`AppBar` and the title «Tu sesión del …». The coach is not «tu». So
the opening gains a way to say whose session it is, and that is the whole of the
change to the file.

## Decision 2 — the session opens over the structure, and the stated reason is his, not a technical one

**Decision**: the session is presented over the hierarchy, as a sheet or dialog,
not as a pushed screen.

**Rationale**: he asked for «un widget superpuesto». That is sufficient.

**And the honest correction**: FR-003 says dismissing must return to the same
position in the structure, and implies a pushed screen would lose it. **It would
not.** Flutter keeps the route underneath alive, so `Navigator.pop` returns to
the same scroll offset and the same expanded tiles — which is exactly what
`SesionEnLectura.abrir` does today for the swimmer, and it returns her where she
was. So FR-003's requirement is satisfiable either way and the overlay is chosen
because he asked for it, not because the alternative is broken. Writing the
reverse would have been inventing a technical justification for a preference,
and the test for FR-003 would then be measuring nothing.

**Alternatives considered**: keeping the existing pushed route for both readers,
which is cheaper and satisfies FR-003; rejected because his request is explicit
and this is a presentation decision, which is his.

## Decision 3 — the hierarchy is read lazily, mesocycle by mesocycle

**Decision**: expanding a mesocycle shows its microcycles and their sessions from
the `Plan` already in memory. Nothing new is read when a microcycle expands.

**Rationale**: the storage shape forces the question. `Macrociclo.mesociclos` is
an **ordered list of plan identifiers**, not nested documents; each `Plan`
carries its own `microciclos` and `sesiones`. So the sessions of a macrocycle
cost one document read per mesocycle — and `hub._verSuMacrociclo` already pays
exactly that, looping `_repos.planes.obtener(id)` over the list. Since US1 and
US2 both work on the screen those reads already feed, **this feature adds no
read at all**, and the design's job is to keep it that way.

**Alternatives considered**: reading every mesocycle's sessions eagerly on open,
rejected because it is a cost he pays on a phone for sessions he may not open;
reading per microcycle, rejected because microcycles are not documents — there is
nothing to read.

## Decision 4 — show the levels that exist, and do not manufacture the ones that do not

**Decision**: a plan drafted from a swimmer's request is rendered as its phase,
its microcycles and their sessions. **No mesocycle level is shown**, because it
has none.

**Rationale**: US3 scenario 1 asks for «phase, mesocycle, microcycle, session»,
which is the macrocycle's shape. A requested plan is a microcycle plan: it has a
`faseAtr` and `microciclos`, and `macrocicloId` is null — the entity's own
comment says such a plan «va por su cuenta». Rendering an empty mesocycle level
there would be the screen inventing a level of the methodology, which principle
IV forbids as surely as inventing a session's content would.

**This is a correction to the spec's wording, not to its intent.** The intent is
that he can read the plan before answering. He can, in the shape the plan has.

**Alternatives considered**: wrapping the plan in a synthetic single mesocycle so
all four levels always appear, rejected for the reason above; omitting the phase
too, rejected because the phase is genuinely there.

## Finding 5 — the macrocycle gate already reads from the single rule, and the dead end is inside the screen

The refusal of finding 10 does not happen before navigation. `hub._empezarUnMacrociclo`
pushes `PantallaEstructura` unconditionally; the screen then computes
`_faltas = faltasParaElMacrociclo(_fichaDelMacrociclo)` and its `build` splits in
two: `if (faltas.isNotEmpty)` renders one `Aviso` and stops, `if (faltas.isEmpty)`
renders the entire screen.

**So FR-013 is already satisfied before this feature starts.** The screen reads
the single rule; there is no second list. The requirement therefore changes
character: it is not work to do, it is a property to preserve — and the way to
prove it is still preserved is to remove `faltasParaElMacrociclo` from that
expression and watch a test fall.

**And a path to follow already exists.** `_fichaDelMacrociclo` merges the event
and the target style from `desdeElGenerador` when they are missing from the
record, which is why the refusal never fires on the route that comes from the
generator. The screen's own comment is careful about the limit of that merge:
nothing else of the request is allowed to reach those fields, because a test
reserves that for him. User Story 4 is the same idea for the route with no
request to borrow from, and that merge is the precedent to extend rather than a
second mechanism to invent.

**The one structural obstacle**, and the reason US4 is sequenced after US1:
`_fichaDelMacrociclo` derives from `widget.ficha`, which the screen cannot
change. Continuing after the fields are filled requires the screen to hold the
updated record in its own state.

## Finding 6 — two live defects in the read path that FR-008 names

In `hub._verSuMacrociclo`:

- `if (macrociclo == null) return;` — the macrocycle failed to read, or does not
  exist, and **the button does nothing at all**. Not a message, not an error: a
  tap that is indistinguishable from a tap that did not register.
- `for (final id in macrociclo.mesociclos) { ... if (plan != null) mesociclos.add(plan); }`
  — a mesocycle that fails to read **silently disappears from the macrocycle**.
  A four-mesocycle macrocycle whose second mesocycle will not load shows three,
  numbered one to three, with nothing missing on screen.

The second is the sharper one: it does not merely hide a failure, it produces a
plausible wrong answer. Both are what FR-008 was written for, and neither was
known when the spec was written.

## Finding 7 — the queue already states this feature's principle and then does not follow it

`cola_del_entrenador.dart` renders the draft as its name, `'N sesiones · estado'`
and the complete section-16 audit table, under this comment:

> **La misma tabla que sus propios planes.** Si aquí se enseñara una versión
> reducida, aprobar desde la cola sería aprobar con menos información que
> aprobar desde el editor.

The principle is right and it was applied to the audit. It was never applied to
the plan's contents, which is finding 5 of his walk exactly: «la pantalla no
detalla el plan». Nothing needs deciding here; the existing comment is the
specification.

## Finding 8 — what the counts already prove, and why that is not enough

Both coach screens already count correctly. `revisar_macrociclo.dart` sums
`m.microciclos.length` and `m.sesiones.length` across mesocycles and prints the
totals; `_Mesociclo` prints them per mesocycle; `pantalla_plan.dart` prints
`plan.sesionesDe(microciclo.id).length` per microcycle. After 023's task A1 those
numbers are true.

**This is worth stating because it bounds the feature.** Nothing is being fixed
in the reading, the counting or the derivation. What is missing is one step
further down: the count is a promise the screen does not let him check. And
`sesionesDe` is already the single rule from microcycle to sessions, so the step
down needs no new mapping.

## Finding 9 — `ExpansionTile` is already the idiom on the screen that needs it

`_Mesociclo` holds an `ExpansionTile` keyed `auditoria-mesociclo-$indice` for the
audit table. The hierarchy is therefore a second expansion in a place that
already expands, not a new interaction model introduced to this screen. That is
why the plan treats US1 as the cheapest of the four stories despite being the
most important.

## What stayed out, and why

**The derivation's missing week is not touched.** A 14-week structure with three
marked days promised 42 sessions and created 39, and the reason is in the
derivation's warnings. `estructura.dart` already says «hasta» rather than a flat
number for exactly this reason, in a comment that records the measurement. This
feature **shows what is there**: if a mesocycle holds nine sessions, nine
sessions are listed, and the structure does not assert that one is missing. That
question belongs to feature 009 and needs a decision of its own.

**The adult divergence is not touched.** Recorded by 023 without deciding: the
client prefers the date of birth and falls back to the declaration kept for
pre-006 accounts, the server's rule reads only the date of birth. It is his
decision, it is narrow, and nothing in this feature depends on it.

**No rule and no server function changes.** A signed plan stays immutable because
`firestore.rules` says so, and FR-007 exists so the UI does not offer an edit the
server will refuse. The rules suite must finish at 284 or higher with no
prohibition inverted.

## Baseline measured, 2026-12-16

Run at this branch's point, before any task touched the code, so the end has
something to be compared against.

```text
flutter analyze      No issues found!
flutter test         01:10 +3566 ~1: All tests passed!
cd firebase; npm test  # tests 284
                       # pass  284
                       # fail  0
```

**The rules count is the one to watch.** This feature touches no rule, so a
number that moves means something nobody asked for happened. The instruction for
that case is to stop and find out what, not to record the new number.

## Finding 10 — the hub's own call site cannot be driven from a test, and why

**Tasks T015–T018 asked for `test/ui/hub/lo_entregado_se_sigue_leyendo_test.dart`
and that file does not exist. It was written and then deleted.** The reason is
worth recording rather than working around.

`hub.dart` gates the entry point:

```dart
alVerSuMacrociclo: widget.recursos.firestore == null ? null : _verSuMacrociclo,
```

and `montarHub` in `test/ui/hub/ayuda_hub.dart` never sets `firestore` — it
has no reference to it at all. So in any hub test the callback is null, the
«Ver su macrociclo» button is never built, and the route cannot be tapped. The
test failed on `find.text('Nadadores')`, which is a symptom: the Nadadores tab
lives inside the Ver Plan destination and the whole branch is unreachable.

**So `_verSuMacrociclo` has never had a test, and still does not.** That is not
new to this feature — the gating and the harness both predate it — but it is
where this feature's US2 lands, so it has to be said plainly.

What is measured instead, at the level where each defect actually lives:

| Defect | Measured by |
|---|---|
| A mesocycle that fails to read disappears | `test/dominio/macrociclo/leer_los_mesociclos_test.dart` — four ids, one that throws, and the result names position 1 |
| A macrocycle that fails to read does nothing | the same file's «uno que simplemente no está cuenta igual», plus the hub's new message, which is **not** covered by a test |
| «could not be read» is not «has none» | `test/ui/macrociclo/las_sesiones_del_macrociclo_test.dart` — the failure key is shown and the empty key is not |

The reading logic was extracted into `lib/dominio/macrociclo/leer_los_mesociclos.dart`
precisely so the defect could be measured without a Firestore double. **The hub's
three new lines — the null-macrocycle message and passing `noSeLeyeron` through —
are the part that remains unmeasured**, and the reason is the harness, not a
choice. Giving `montarHub` a Firestore double is a change to shared test
infrastructure that nothing in this feature asked for; it belongs to whoever
needs the whole route under test, and it would unlock `_empezarUnMacrociclo`
too.

## What measuring produced, 2026-12-16

Ten controls, each removed and the named test run. **Two do not fire and are
reported NOT MEASURED with their reason**, as the quickstart said they would be;
one did not fire for a reason nobody predicted, and that one was a real gap.

| # | Control | Removed | Result |
|---|---|---|---|
| T033 | The hierarchy on a mesocycle | The `sesiones-mesociclo-$i` expansion | **FIRES** — 5 tests fell in `las_sesiones_del_macrociclo_test.dart` |
| T034 | The session opens superimposed | Replaced with a pushed route | **NOT MEASURED** — see below |
| T035 | «could not be read» is said | The failure notice on the review screen | **FIRES** — 1 fell |
| T036 | A failed mesocycle read is reported | Restored `if (plan != null) add(plan)` | **FIRES** — 1 fell in `leer_los_mesociclos_test.dart` |
| T037 | The silent macrocycle speaks | Restored `if (macrociclo == null) return;` | **NOT MEASURED** — see below |
| T038 | The FR-009 notice | Its key | **FIRES** — 1 fell |
| T039 | Signing stays possible | Disabled signing until a session is opened | **FIRES** — 9 fell |
| T040 | Read-only on a signed plan | A `TextField` inside the session | **FIRES, but only after a test was added** — see below |
| T041 | The gate reads the single rule | Replaced it with a list written inline | **FIRES** — 1 fell |
| T042 | The gate is not loosened | `faltasParaElMacrociclo` returns empty | **FIRES** — 24 fell |

### T034 — NOT MEASURED, and the prediction was half wrong

research.md decision 2 predicted nothing would fall, because a pushed route also
preserves the caller's position. **One test did fall**, and it is worth being
exact about which: `«y en cuanto abre una, el aviso se va»`, in
`las_sesiones_se_pueden_abrir_test.dart`. It fell because that test dismisses the
session with an explicit `Navigator.pop`, which is written for a sheet. **It is
measuring the FR-009 notice, not position preservation**, so its falling says
nothing about FR-003.

So the finding stands and is now measured rather than predicted: **no test in this
feature asserts that dismissing a session returns to the same position in the
structure**, and a pushed route would satisfy FR-003 anyway. The overlay is here
because he asked for «un widget superpuesto». Reported NOT MEASURED, and no test
was weakened to make it fire.

### T037 — NOT MEASURED, for the reason already written down

Nothing fell: 416 tests passed with the silent-macrocycle defect restored. This
is exactly what finding 10 above predicted. `montarHub` never sets `firestore`,
`hub.dart` leaves `alVerSuMacrociclo` null without it, so the route cannot be
driven from a test and `_verSuMacrociclo` has no coverage at all. The sibling
control T036 fires, because the reading was extracted into
`leerLosMesociclos` precisely so that it could be measured; the hub's three new
lines cannot be.

### T040 — the measurement found a gap of my own making

The first run did not fire. The reason was not the code: **the FR-007 assertion
had been deleted along with `lo_entregado_se_sigue_leyendo_test.dart`**, so a
`TextField` could be put inside an opened session and nothing said anything.

A test was added to `las_sesiones_del_macrociclo_test.dart` — a session opened
from a macrocycle under review contains no `TextField`, `Checkbox` or `Switch` —
and the control then fires. **This is the whole argument for measuring rather than
reasoning**: the suite was green, the feature looked finished, and one of its
stated requirements had no guard at all.

### T041 — the property was preserved, not built

As the task said it would be: `estructura.dart` already read the single rule
before this feature started, so this measurement proves it is **still** read.
Replacing it with an inline list makes the FR-013 test fall, which is what
«preserved» means in practice.
