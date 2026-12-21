# Phase 0 — Research: The demo does not mix with the real thing

**Date**: 2026-12-21 · **Branch**: `027-the-demo-does-not-mix`

Everything below was measured against the code, not reasoned from it. Where a
thing was derived rather than executed, it says so, because the last three
features each found their own premise wrong and two of feature 026's controls
needed a second attempt where the first attempt — not the lock — was wrong.

## Baseline measured at implementation start

Run on 2026-12-21, not taken on trust. Every number matched the prediction:

| Check | Predicted | Measured |
|---|---|---|
| `flutter analyze` | clean | **clean**, no issues found |
| `flutter test` | 3696 passing, 1 skipped | **3696 passing, 1 skipped** |
| `firebase/npm test` | 284 of 284 | **tests 284, pass 284, fail 0** |

This is what the final phase compares against, and any difference has to be
accounted for — new tests added, or an inherited expectation that moved, each of
the latter named below with what it asserted and why it was wrong.

## What the spec's re-validation already established

Carried forward and not re-measured here:

| Fact | Where |
|---|---|
| The coach's plan already wins whenever it covers today | `quePlanToca`, `lib/dominio/demostracion/que_toca_hoy.dart` |
| One pure function, one call site, structural lock against reimplementation | `EstadoNadador.queLeTocaHoy`; `test/ui/hub/la_demostracion_esta_cableada_test.dart` |
| Joining does not remove her month; leaving grants no other; expiry does not delete | feature 013, FR-035/036/037, three tests |
| The demo is distinguished structurally, not by a field | separate collections, and **its plan id is the swimmer's id** |
| His reading of her never queries demo collections | `registrosDelLinaje` → `obtenerDePlan(nadadorId, planId)` |
| Joining is observable | `miembroDesde`, server-written |
| **His HUB counts a plan of his as «En uso» on her demo answers** | measured end to end |

---

## D1 — Where the count of FR-001 gets fixed

**Decision: in the query's return shape.** `nadadoresConRegistros()` stops
returning *who answered* and starts returning *who answered what*: a map of
swimmer id to the set of plan ids she has records for.

**Rationale, and the cost is the point.** The query already fetches the whole
document and already reads one field out of it:

```
.where('nadadorId', whereIn: lote)   →  d.data()['nadadorId']
```

`planId` is **in the same document**. Reading it costs nothing: no extra query,
no extra document, no N. The current cost — «dos lecturas con el grupo sembrado,
dos con treinta nadadores, tres con sesenta», reasoned in the file against
decision D10 — **is unchanged**, and that is what makes this the right place.

**Alternatives measured and rejected:**

- **Fix it in the domain** (`ResumenDelEntrenador.de` receiving something
  richer). Rejected because *the domain cannot filter what it never received*:
  the plan identity is destroyed at the query, and no amount of logic downstream
  can recover it. Any version of this alternative ends up changing the query
  anyway — it is this decision with an extra step.
- **An intermediate filter** between query and domain. Rejected for the same
  reason, plus it would be a third place that knows about «in use», when the
  point of D10 was that there be one.
- **Ask per swimmer whether she answered this plan.** Rejected explicitly: that
  is N reads, which is precisely what D10 exists to prevent. **A solution that
  returns to N is a regression**, and it is named here so nobody reaches for it
  later thinking it is simpler.

## D2 — How the four pieces move together

`nadadoresConRegistros()` has **one interface and three implementations**:

| Piece | File |
|---|---|
| Interface | `lib/dominio/repositorios/repositorios.dart` |
| Firestore | `lib/datos/firestore/registros_firestore.dart` |
| Local | `lib/datos/local/repositorios_locales.dart` |
| Both parts | `lib/datos/registros_de_las_dos_partes.dart` (delegates to local) |

**Decision: change the interface signature, and let the compiler be the lock.**

**Rationale.** This is the one case where a type is a better guard than a test.
Changing the return type makes every implementation that does not follow **fail
to compile** — it cannot be forgotten, cannot be half-done, and cannot be green
while wrong. The defect this avoids is the one feature 023 paid for in the
swimmer profile: «dos escritores que no se conocían», where one side moved and
the other kept answering the old way, silently.

**But the compiler only pins the shape, not the meaning.** It cannot catch a
local implementation that returns the right type with the wrong pairing. So one
test pins the semantics: the local and the Firestore-shaped answer must agree on
the same seeded records. That test is the half the compiler cannot do, and it is
the only new test this decision needs.

## D3 — Where the labels go

### Hers (FR-003)

**Decision: beside the plan's name, not as another notice.**

`AvisoDelMesDePrueba` returns `SizedBox.shrink()` mid-month **on purpose**, and
the reason is written in the file: «un aviso pegado para siempre deja de leerse
justo cuando empieza a importar». That reasoning is correct and this feature does
not get to overrule it by adding a second permanent banner — which would be the
same mistake with a new name.

The demo plan's name carries no signal on its own: measured, it is
«Un mes de fondo» against the coach's «Mesociclo 1». Nothing in the name says
which is which.

So the label goes **where the plan is named**, as a small marker beside it —
exactly the shape feature 026 built three days ago for `MarcaDeSesion`: a bounded
container with an icon and a word, keyed, placed next to the thing it qualifies.
There is a working precedent in this codebase and no new component is needed.

### His (FR-004)

**Decision: in the molestias section, where principle VIII already puts them.**

Principle VIII keeps external and internal load apart and `molestiasSinSesion`
already has its own section above the rest. The label is a marker on the entry,
not a new section and not a filter.

## D4 — How «from before» is known, and a correction to FR-004's wording

Two signals exist and **they are not equivalent**:

| Signal | Answers | Cost |
|---|---|---|
| `registro.planId == nadadorId` | «this is from her trial month» | free — already on the record |
| `registro.registradoEn < miembroDesde` | «this is from before she joined» | needs her profile, already loaded |

**Decision: the record's `planId`.**

**Rationale.** It is on the record already, so there is no join and no second
read. It answers exactly the question FR-001 also needs — *which plan did she
answer* — so **one signal serves two requirements** instead of two signals
drifting apart, which is this project's recurring defect in its purest form.

**And measuring found the two are not interchangeable.** Measurement A of the
spec showed that with the swimmer accepted and **no plan delivered yet**, what is
presented is her demo month, still running. So **she can train the demo after
joining**, and a demo record can be dated *after* `miembroDesde`.

**Therefore FR-004's phrase «from before she joined» is not accurate in every
case.** The honest label is **«from her trial month»**, which is what the record
actually attests. This does not change his decision of 2026-12-20 — the molestia
reaches him, labelled — it corrects what the label says. Carried into the
contract and into tasks.

## D5 — The contradiction the measurement derived, and the gate must confirm

Two queries disagree, and **not in the same direction**:

- The Análisis **list** marks a swimmer who reported a molestia in the last 42
  days, using `quienesReportaron`, which filters `where('nadadorId', whereIn:
  lote)` and **not by plan**.
- Her **reading**, opened, fetches records through `registrosDelLinaje` →
  `obtenerDePlan(nadadorId, planId)`, **per mesocycle of his macrocycle**. A demo
  record's plan id is hers, so it is never among them.

**Derived consequence: a molestia she reported during her demo month marks her in
his list, and opening her shows nothing.** A mark that leads nowhere — which is
the same sentence `lectura_del_nadador.dart` already wrote about the orphan
defect the Pixel 7 walk found: «dos pantallas de la misma app diciendo cosas
contrarias, con el dato en el servidor».

**This is derived, not measured end to end**, and it is written that way on
purpose: only Firestore implements `LectorDeMolestias`, so confirming it needs
the emulator. **The gate of phase 1 must confirm or refute it before anything is
built on it.** If it does not reproduce, the premise is wrong and the work stops
to find out where, exactly as feature 026's gate required.

If it does reproduce, FR-004 is larger than a label: the molestia has to *arrive*
before it can be labelled.

## D5 answered on 2026-12-21 — it reproduces, and FR-004 is larger than a label

The gate measured it. **Both halves of the contradiction hold**, and the two
halves have different standing, which is written here rather than blurred:

**The reading half — MEASURED**, on the domain, with a probe that seeded one
molestia whose `planId` is her own id and then opened her reading:

```
planes preguntados: [p-del-entrenador]
sinSesion: 0
molestiasSinSesion: 0
```

Her reading asks only for **his** plan ids, per mesocycle, so a record whose plan
id is hers is never fetched. **He sees no molestia at all.**

**The list half — READ FROM THE SOURCE, not executed.** Only
`MolestiasFirestore` implements `LectorDeMolestias` and no test exercises it,
so there is no way to run it without the emulator — which is what this document
said when it called D5 derived. Reading
`lib/datos/firestore/molestias_firestore.dart`: `quienesReportaron` filters
`where('nadadorId', whereIn: lote)` and then reads `nadadorId`, `molestia`
and the date out of each document. **It never reads `planId`.** So a molestia
from the trial month marks her, and nothing in that function could prevent it.
The end-to-end confirmation belongs to the walk, which opens both screens.

**Conclusion: a mark in his list that leads to an empty reading.** The same
sentence `lectura_del_nadador.dart` already wrote about the orphan defect:
«dos pantallas de la misma app diciendo cosas contrarias, con el dato en el
servidor».

### What that forces, and the choice it forces

FR-004 cannot be satisfied by a label alone: **the molestia has to arrive before
it can be labelled.** That raises a design question the gate's outcome created,
answered here:

**Decision: her reading additionally fetches her trial-month records — one
`obtenerDePlan(nadadorId, nadadorId)` — and keeps only those carrying a
molestia.**

- **Why it is not a D10 regression.** D10 was about his *list*, where one query
  per swimmer would be N reads to draw one screen. This is his *reading of one
  swimmer*, which already issues one query per mesocycle of her macrocycle. One
  more is +1 on a screen that is already per-swimmer, and the list is untouched.
- **Why only the ones with a molestia.** His decision of 2026-12-20 was that a
  *molestia* reaches him, not that her whole trial month does. Letting all her
  demo records through would put thirty rows of a month he did not write into
  his reading — the very mixing this feature exists to end.
- **Why it needs no new section.** `sinSesion` already exists for «a record
  whose session is not in the plan», `molestiasSinSesion` already filters it to
  the ones carrying pain, and principle VIII already places them above the rest.
  Nothing is moved, filtered or reordered.
- **Adherence is untouched.** `sinSesion` is «se enseñan y no se cuentan»: a
  session that is not in his plan was not programmed, so it never enters the
  count. The lock in `la_adherencia_no_se_recalcula_test.dart` stays green.

## The inherited assertions, examined on 2026-12-21 — none of them was wrong

The rule is that every inherited expectation that moves gets named here with
what it asserted and **why it was wrong**, never adjusted in silence. Feature
025 found two that were, and one carried the contradiction written down as if it
were the rule, so the expectation going in was that there would be some here too.

**There were none.** `test/dominio/hub/resumen_del_entrenador_test.dart` has
five «en uso» cases that seed the counting argument. All five **changed shape**
— `{'n1'}` became `{'n1': {'p1'}}` — and **none changed meaning**:

| Case | Still true? |
|---|---|
| publicado, asignado, y respondió algo: sí | yes — the record is for `p1` |
| asignado y sin tocar no es en uso | yes — untouched, no seeding at all |
| publicado sin asignar no es en uso | yes |
| un aprobado no es en uso aunque tenga registros | yes |
| se cuenta el plan una vez con dos nadadores | yes |
| basta con que uno haya respondido | yes |

Every reason those tests state remains true, because in each of them the record
was always for the plan being counted — the seeding simply had no way to say so.
The file's own header definition was tightened to say «algún registro **de ese
mismo plan**», which is what it always meant.

After the change: `test/dominio/hub/` **44 passing**, `test/ui/hub/` and
`test/datos/` together **518 passing**. Nothing fell.

**What did move was the type, in twenty test doubles**, which the compiler
listed one by one — three production implementations, the HUB's call site, and
every fake in `test/` that implements `RepositorioRegistros`. That is the
lock of decision D2 doing exactly what it was chosen for: not one of them could
be forgotten.

## D3 corrected on 2026-12-21 — her screens do not name the plan at all

The plan said the marker goes «beside the plan's name». Building it found that
**while she is training the trial month, no screen of hers names the plan**:

- `elegir_el_mes.dart` names it, but that is *before* she accepts, where it is
  already unmistakably a trial.
- Once accepted, «Ver Plan» falls through to `PantallaSesionDelDia`, because
  `contenidos.dart` only builds `PantallaMiMacrociclo` when there is a
  macrocycle and **a trial month has none**.
- `PantallaSesionDelDia` titles the session's technical objective and the
  metres. It never names the plan.

**And the app bar was the wrong answer too.** That file already carries the cost
of trying: «al día hasta el 20/10 a las 07:00» **overflowed by 279 pixels** at
200% text scale, and the person who enlarges the text is exactly the one who
needs to read this. The comment is still in the file.

**So the marker sits at the head of what is being presented**, on the two screens
that present it: her Home — the first screen she opens, the same reason FR-032
gave for the notice — and her session of the day. That is the nearest true
reading of «beside what it qualifies» when the thing has no name on screen.

The notice itself was **not** touched beyond a comment. Making it speak mid-month
would have been the defect it exists to avoid, wearing this feature's name.

## What Analysis knows about the demo after this feature, so nobody «fixes» it

Phase 0 recorded that `lib/dominio/analisis/` and `lib/ui/analisis/` had not a
single line mentioning the demo, and that his reading of her was already clean
because `registrosDelLinaje` queries per mesocycle. **That is still true of the
plan-filtered path**, and it must stay true:

- Her sessions and her answers still come only from **his** mesocycles. No demo
  session ever enters `respuestas`, `laQueEncabeza`, `lasQueVienen` or the
  adherence count. A test asserts the last one directly by comparing a reading
  with a trial-month record against one without it.
- The only thing that crosses is **a molestia, and only a molestia**, into its
  own list, because the gate measured that his list marked her while her reading
  showed nothing.

After the change the two directories mention the demo in exactly two files:
`lectura_del_nadador.dart`, which fetches the trial-month molestias and answers
whether a record is one, and `lectura_de_un_nadador.dart`, which labels the
entry. **Anything beyond those two is not this feature** and should be read as a
regression rather than an improvement.

## The measurement phase, run on 2026-12-21

Every control removed a behaviour, ran the named test, and the result is below.
Nothing here was reasoned.

| # | What was removed | Tests that fell |
|---|---|---|
| 1 | «en uso» counts any answer again | **2** — both gate cases |
| 2 | `planId` dropped from the query's answer | **1** — «lee el plan del mismo documento» |
| 3 | local pairs the swimmer with herself instead of the plan | **2** — both local pairing cases |
| 4 | her marker never appears | **3** |
| 5 | her marker asks «does she have a month?» | **1** — the control case, exactly |
| 6 | his molestia label removed | **3** |
| 7 | the trial-month molestia never arrives | **4** |
| 8 | joining hides her month (FR-035) | **4**, including feature 013's own test, unchanged |
| 9 | the export loses what she wrote in her month | **2** |
| 10 | her label clipped at 200% text | **1** — *second attempt, see below* |
| FR-005 lock | a screen chooses between the two plans itself | **1** |
| FR-011 lock | the month written into `planes` | **1** |

**Every control fired.** None had to be reported NOT MEASURED.

### Control 2 answered better than it was predicted to

The plan predicted it would **not compile**, treating that as the result because
the compiler is D2's lock. Measuring showed the prediction was too coarse:
dropping `planId` while keeping the key **compiles fine** — `flutter analyze`
reported zero errors — because the type pins the *shape*, `Map<String,
Set<String>>`, and an implementation can satisfy it while throwing the pairing
away.

What caught it was the source-reading half of
`la_local_y_la_remota_cuentan_igual_test.dart`, with exactly one test. **So the
control confirmed the gap that half exists for is real**, which is a better
result than the predicted one. The compiler still catches the shape: changing the
return type back to `Set<String>` broke three production implementations, the
HUB's call site and twenty test doubles, which is how phase 3 began.

### Control 10 needed a second attempt, and the reason was the opposite of 026's

**First attempt: it did not fire.** Forcing the marker's text into a 60-pixel box
with `softWrap: false` left all five tests green.

Feature 026's control 11 failed because the control changed nothing real. **This
one was the reverse: the control broke something real and the test was blind to
it.** Flutter clips that text *silently* — no overflow is thrown — so
`takeException()` saw nothing. A marker reading «Tu mes de pr» would have
shipped, and the test said reach was fine.

So the test was the weak one, and it was strengthened rather than the control
weakened: both reach tests now compare the rendered paragraph's width against its
intrinsic width, which is what «it fits» actually means. Re-measured, the control
falls exactly one test.

That is the third time in three features that measuring a control found the
*test* wrong rather than the code, and it is the argument for this phase existing
at all.

### FR-005 needed no new lock, and writing one would have been the defect

The lock T042 asked for **already exists**: feature 013 built it in
`test/ui/hub/la_demostracion_esta_cableada_test.dart`, and it is exactly the
right shape — it reads the source, sweeps `lib/ui/nadador`, `lib/ui/hub` and
`lib/ui/macrociclo`, carries its own «se leyeron $leidos: estaría vacía» guard
and its own CONTROL test, and forbids `quePlanToca(` anywhere but
`estado_nadador.dart`. Writing a second one would have been the duplication it
exists to prevent.

It was verified to still fire against this feature's new code, and FR-005 ends up
guarded from both sides: that lock catches a screen **choosing between the two
plans**, and control 5 showed that a screen **asking the month instead of the
rule** — a form the lock does not and should not try to match, since
`aviso_del_mes.dart` reads the month legitimately — is caught behaviourally by
the US2 control test.

FR-011 had no lock, so one was written.

## What the walk found, and what it could not reach

Written up in Spanish in
`docs/recorridos/2026-12-21-la-demostracion-no-se-mezcla.md`. Separating a
defect of **this** feature from a finding about something else, as the rule asks:

### A finding about the feature's own trigger — not a defect

**The state this feature repairs cannot be reached by walking forward through the
app, and now for two reasons rather than one.** The spec already knew the first:
no coach screen enrols a swimmer. The walk found the second: **once she is in a
community the app never offers her a trial month again** — correctly, since the
month is for someone with no coach.

So the sequence this feature fixes — have a month, *then* join — is only
reachable if the month already existed. Both decisions are right; the
consequence is that this state is hard to produce, **which is a large part of why
the defect lived so long unseen**. It is also an argument for the missing
enrolment door being more than a footnote in feature 026's walk.

### A note for the next seeding — not a defect either

The profile gate reads **`usuarios/`**, not `nadadores/`. Seeding only the
swimmer record leaves the account going round the six-step onboarding with a
complete record sitting on the server. The two collections are different things
and the code says so; it simply costs half an hour if nobody wrote it down.

### What was seen

Her Home in the no-plan state, with **no trial-month marker** — absent rather
than saying «no», which is the contract's rule and what control 5 guards — and
**no offer of a trial month**, correctly, because she is already in a community.

### What was NOT seen, and is recorded as not seen

- **His HUB, before and after.** His test account has no coach role, the role is
  granted outside the app, and he asked for the commands rather than to be
  promoted. The walk gives him the commands.
- **The trial-month molestia on both of his screens** — the thing the gate
  discovered was missing entirely.
- **Her marker mid-month.** The month was seeded whole —12 sessions and a
  molestia— and the documents sit where the repository looks, with rules that
  permit her to read them, so the likeliest explanation is a missing piece of the
  seeding rather than a fault in the app. **But it was not measured, so it is
  written as not seen.**

Three features in a row found something in the walk that 3600-odd tests did not.
This one did not get far enough to say whether there was a fourth.

## What this feature must not do, carried from the spec and the constitution

- No second rule for «which plan is now». Widen the existing one if needed.
- No deletion of demo data or its records; no removing her access to it.
- No demo plan written into `planes/`.
- No new field: `miembroDesde` and `planId` are both already there.
- No read failure turned into an empty reading. `quienesReportaron`'s `catch`
  returns empty **deliberately**, with its reason written; it is not touched.
- No return to a per-swimmer query (D10).
- No recalculated adherence, no change to what a session stores, no new
  dependency, and no `firestore.rules` unless measuring proves otherwise — in
  which case the 284 move on purpose and it is said why.

## The obstacle, named rather than assumed away

The walk of feature 026 found that **no screen in the coach's app enrols a
swimmer**: the save omits `comunidadId` by design (feature 012 made membership
server-written) and the list filters on it. Recorded in
`docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md`, section 1.

**This feature's trigger therefore cannot be reached end to end through the app's
own screens, and fixing that door is not in scope.** For the walk, membership is
seeded in the emulator exactly as the server writes it — `comunidadId` and
`miembroDesde` on her profile — and the walk says that it did so and why. SC-007
allows precisely this.
