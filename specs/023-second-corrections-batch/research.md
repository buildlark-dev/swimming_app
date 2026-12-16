# Phase 0 — what was measured, 2026-12-15

Five measurements. **One refuted the hypothesis this feature's spec was
written around**, and refuting it found the real cause. One found a security
rule that genuinely blocks a requirement — read directly this time, not
inferred, because feature 017's Phase 0 declared a critical path that did not
exist by reasoning from one file's documentation instead of reading the other's
code.

---

## 1. The approval regression: the hypothesis was wrong, and measuring it found the cause

**What was assumed** (spec Assumptions, FR-010): that feature 015's composite
repetition produces an impediment the audit criteria predate, that approval is
therefore refused, and that the plan stays in draft.

**First signal, and it was misleading.** `criterios.dart` mentions `tramos`
**zero times**, and so does `agregacion_plan.dart`. That looks like proof the
criteria cannot see composite repetitions.

**What the measurement showed.** A generated precompetitive plan was approved
twice: once plain, once with `4x50 (35N + 15A3)` inserted into its first part,
each stretch carrying its own zone.

| | Result |
|---|---|
| Without the composite | `TransicionHecha`, no impediments |
| **With the composite** | **`TransicionHecha`, no impediments** |

The composite's `repartoPorZona` returns `[140 m A1, 60 m A3]`, so
`metrosSinZona` is 0 and the blocking zone criterion is satisfied. The zero
mentions of `tramos` were a red herring: `metrosPorZona` iterates
`serie.repartoPorZona`, and feature 015 added that very loop with the comment
explaining why — «Por tramo, no por serie».

**The hypothesis is abandoned, as FR-010 requires.**

### And then the real cause, which is older and simpler

`lib/ui/planes/pantalla_plan.dart:75` — `_aprobar()`:

```
case TransicionHecha(:final plan):
  setState(() => _plan = plan);
  ScaffoldMessenger…showSnackBar('Plan aprobado bajo la metodología …
                                  Queda bloqueado contra edición.')
```

**It updates local state, tells him it is approved and locked, and writes
nothing.** The file contains no persistence call of any kind. Its constructor
takes `plan`, `versionMetodologia`, `nadadores`, `conConsentimiento`,
`yaAsignados` and **`alEntregar`** — there is a callback for delivering and
none for approving.

**And both of the routes he named land there.** `hub.dart:814` and
`planes_del_entrenador.dart:361` both build `PantallaPlan` with `alEntregar`
and no approve callback. That is why it failed from two different screens.

`cola_del_entrenador.dart:740` *does* call `guardarAprobado`, which is why
feature 018's walk never caught this: that walk approved from the queue.

**Why he connected it to feature 015 is not explained by any of this**, and the
honest answer is that it is probably coincidence of when he began exercising
that screen. The defect does not depend on composite repetitions — measured —
and the screen's approve path has not been touched since feature 016's width
pass, which changed layout and not persistence.

**The snackbar is the worst part.** It does not merely fail silently: it tells
him the plan is approved and locked against editing, which is false. FR-009
asks screens to say when approval is refused; this screen says the opposite of
the truth when it succeeds locally and never lands.

---

## 2. The category round trip: proven, and the blast radius is three of five

Written by onboarding as the enum name (`estado_alta.dart:365` sends
`categoria.name`); read by display name (`serializacion.dart:599` calls
`Categoria.porNombre`, which compares against `categoria.nombre`).

| Stored | Looked for | |
|---|---|---|
| `iniciacion` | `iniciación` | **lost** |
| `tecnificacion` | `tecnificación` | **lost** |
| `precompetitivo` | `precompetitivo` | survives |
| `competitivo` | `competitivo` | survives |
| `altoRendimiento` | `alto rendimiento` | **lost** |

A test written over the five fails on the first: «el alta guardó "iniciacion" y
al leerla volvió null». **A test written with precompetitivo would have
passed**, which is why FR-003 requires all five.

The server side is correct and was nearly blamed in error:
`firebase/functions/src/perfil.ts:157` writes the category, and the compiled
`lib/perfil.js:121` matches. The fault is entirely on the reading side.

---

## 3. Deleting any plan needs a Firestore rule change — read, not inferred

`firebase/firestore.rules:249`:

```
allow delete: if esEntrenador() && !planExistenteEsInmutable();
```

and `planExistenteEsInmutable()` is true for `aprobado` and `publicado`. **So
FR-012 cannot be satisfied on the rules as they stand**: the client could offer
the control and the server would refuse the write.

This is the one part of this batch that touches security, and unlike feature
017's Phase 0 claim, it was established by reading the rule itself. It needs
its own rules tests in `firebase/test/`, and the existing suite — 279 passing —
has to stay green.

**It also reopens a question the rule was answering.** Immutability exists
because an approved plan carries his signature (FR-025 of feature 001). Letting
him delete one is not the same as letting him edit one, and the rule has to
distinguish those two, not simply drop the condition.

---

## 4. The community question already exists, in the right vocabulary

`lib/dominio/comunidad/membresia.dart` has a sealed `DondeEsta` with
`Pertenece`, `Esperando`, `NoHaPedido` and `LeDijeronQueNo`, and `Nadador`
carries `comunidadId` and `pertenenciaTerminadaEn`.

So the gate at `peticion_del_nadador.dart:194` is not missing a concept — it is
asking the wrong one of two that both exist. `ficha == null` stood in for «has
a coach» until feature 013's demo month began creating records for strangers,
and the two stopped being the same thing.

**And one constitutional point constrains the fix.** Principle VI says letting
a subscription lapse does not end a membership. So the gate asks about
belonging, not about paying, and `pertenenciaTerminadaEn` is the only thing
that ends it.

---

## 5. The pool factor is real but tiny, and it works against what he wants

`EstimacionDuracion` takes only the category. Adding pool length is what he
asked for, and the measurement of its size matters more than the mechanism:
short course is **faster**, because there are twice as many push-offs, so a
50 m pool should ask for slightly **more** minutes.

At the confirmed precompetitive pace of 50 m/min, 1800 m takes 36 minutes; a 2%
penalty is **under one minute**. Decision: 2%, declared in the same place and
in the same voice as the pace itself — an assumption of ours, not a rule of
his.

**He was told this when he asked for it**, and asked for it anyway. What
unblocks his 60-minute session is FR-015, which turns the refusal into a
warning; this changes only the wording of that warning.

---

## 6. Feature 017's expiring sentence will fire here

`test/ui/macrociclo/lo_que_cuesta_se_dice_antes_test.dart` asserts both that
the structure screen says mesocycles cannot be deleted one by one **and** that
every plan of a macrocycle has `sePuedeBorrar` false. FR-012 makes the second
half false, the test fails, and its own failure message says to remove the
sentence.

**That is the design working, not a problem to route around.** It is the only
task in this batch that announces itself.

---

## US1 closed, 2026-12-15 — what the controls measured

**FR-010 is discharged.** The spec required the approval regression to be
**measured, not assumed**, and to record the contradiction if the measurement
disagreed with the hypothesis. It disagreed: a generated plan approves cleanly
with a composite repetition inserted. The hypothesis is abandoned and the real
cause — `PantallaPlan` approving in memory — was found by abandoning it.

| Control | What happened |
|---|---|
| **T008** — keep the snackbar, remove the write | **Fired, and it is the sharpest measurement in this batch.** Three storage tests failed while **thirteen** other tests in `test/ui/planes/` kept passing, including every one that reads the screen. That is exactly the condition that hid this: the screen told the truth about itself and a lie about the world. |
| **T013** — swallow the write failure | **Fired.** Both of T014's tests failed. |
| **T011** — the queue path still persists | **Already covered, and not rewritten.** `cola_del_entrenador_test.dart` carries «**y queda firmado, no en borrador**» from feature 018. Writing a second one would have added a test and measured nothing new. |

### What T016 found

Only one screen approved in memory. `revisar_macrociclo.dart` looked like a
second case — it builds plans with `EstadoPlan.aprobado` inside a `setState` —
but it calls `firmarElMacrociclo` with both repositories first, so the local
state is a mirror of a write that happened. It is correct.

### Two things the implementation changed beyond the obvious

**The order.** The write now happens **before** the message, and a failed write
produces «No se pudo guardar la firma» instead of the success text. The
original defect was not that the write was missing; it was that the message
claimed it had happened. A silent failure gets discovered. A message asserting
something that did not happen gets believed.

**The callback had to be threaded through four widgets, not one.**
`planes_del_entrenador.dart` is a chain of three — the screen, the list, the
row — and `contenidos.dart` sits above them. All four passed `alEntregar` and
none had anything for approving, which is the shape of the defect: a screen
that could deliver but not sign.

---

## US2 closed, 2026-12-15 — and it was wider than the spec said

The spec named one lost fact. The round trip found three, and the second and
third were only visible because the first was being fixed.

| Control | What happened |
|---|---|
| **T018** — the same test with only Precompetitivo | **Fired, and it is the demonstration FR-003 asked for.** Against the broken reader, the five-category test fails naming exactly `iniciacion`, `tecnificacion`, `altoRendimiento`; the one-category test **passes**. Not argued — run. |
| **T022** — read only the display spelling | **Fired**, naming those same three. |
| **T027** — open the gate to everyone | **Fired.** Both halves of T023 failed and T024 stayed green, which is what proves the gate is a gate and not a wall. |

### Three losses, not one

**1. The category, as specified.** Two writers (`serializacion.dart` wrote the
display name, `perfil.ts` the enum name), one reader that knew only the
display name. Two of five survived by coincidence of spelling.

**2. The style, found by looking for the same shape elsewhere.**
`Estilo.combinado` displays as «CI». Stored as `combinado`, read as `ci`, it
came back null. Same defect, second enum, no finding of his pointed at it.

**3. `Nadador.copiarCon` silently dropped the community.** Feature 012 added
`comunidadId`, `miembroDesde` and `pertenenciaTerminadaEn` to the entity and
not to the copier, so **every copy threw the swimmer out of her community** —
`RepositorioNadadoresMemoria.guardar` calls `copiarCon(id: id)` on every save.
Nothing noticed because nothing on the swimmer's path asked about community
until the new gate did. It failed on the first run.

### A correction to what the walk reported

Lucía Mesa (`n-inicia`) is seeded **with** her category — `'iniciacion'`. When
the macrocycle screen said «falta la categoría» about her during the feature
017 walk, that was reported here as the gate working correctly on a
deliberately incomplete record. It was not: her record is complete and the app
could not read it. The same bug, seen and misfiled.

### Two decisions worth their reasons

**Reading accepts both spellings; writing settles on one.** Tolerance at the
read is a migration path — it cures every stored record the moment it is read,
with no data rewrite and nothing for him to retype. Writing two spellings is
what caused this, so the swimmer record now writes the enum name, matching the
server and the emulator seed. Plans were left alone: one writer, one query,
agreeing with each other. «Fixing» them for consistency would have broken that
query for everything already stored.

**Storage and export were one function and wanted opposite things.** Unifying
the writer put `altoRendimiento` into what she downloads under Ley 1581 — a
programmer's identifier in place of her data. They are now separate:
`nadadorParaExportar` renders the readable name. An existing test caught this,
not a line of reasoning.

---

## US3 closed, 2026-12-15

| Control | What happened |
|---|---|
| **T033/T034** — stop the field reaching the record | **Fired.** The adult is held again, which is the exact state he reported. |
| **T035** — make the age rule lenient | **Fired, four tests.** This control exists to prove nobody fixed his finding by weakening the rule. The rule's third case — «sin nada, menor» — is still there, with its reason: the error of asking for a consent that was not needed gets fixed; the error of not asking does not. |

### Typed, not picked — and the second reason is his finding 7

He enrols a group in one sitting: typing `1996-04-12` beats scrolling a
calendar twenty-eight years back, fifteen times over. And his finding 7 is that
the onboarding's date picker hides the continue button. Putting that same widget
into this dialog before knowing why would plant the same defect somewhere new.

### T038 looked for a second disagreeing writer and found the two agree

`corregirPerfilDe` also writes `fechaNacimiento` into the swimmer record, with
merge, so correcting a name never wipes the category he set. Two writers of one
fact is the shape this batch keeps closing, so it was checked rather than
assumed: the server writes the `AAAA-MM-DD` string it received, and the Dart
strips the time on purpose to produce exactly that. A test now fixes it.

### Principle V, flagged in the plan rather than waved through

The date is a new personal datum about a minor. T037 checks it reaches both
Ley 1581 rights: it appears in what she downloads, and it goes when she is
erased.

---

## US4 closed, 2026-12-15

| Control | What happened |
|---|---|
| **T042** — let delivery proceed with nobody | **Fired**, and it also exposed that **three existing tests published to nobody**. One of them, in `trabajar_sin_consentimientos_test.dart`, was named «se puede publicar: publicar no es entregar a nadie» and asserted the exact behaviour his finding calls a bug. The suite encoded the defect. |
| **T046** — loosen *editing*, not only deleting | **Fired, three tests**, and the third is the point: my new «pero BORRAR NO ES EDITAR» fell alongside feature 001's two originals, which proves it guards the distinction rather than restating it. |
| **T050** — delete without reading the answer | **Fired.** |
| **T051 control** — a fixed sentence for every plan | **Fired**: a draft must not claim to be delivered. |

### A scope correction made mid-task

`sePuedeBorrar` was briefly changed to `true` for everything. That made feature
017's expiry test fire, and the sentence on the structure screen was removed as
its message instructed. **That was wrong, and both were restored.**

His finding and his decision are about **state**: approved and published plans
he could not remove. The macrocycle restriction is not a state question at all —
it is referential integrity. A macrocycle stores its mesocycles' identifiers, so
removing one from the plan list leaves it pointing at a plan that does not
exist, and nothing fails until somebody opens it. He never hit that, and lifting
it would have introduced a new defect of exactly the kind this batch closes.

So `sePuedeBorrar` is now `macrocicloId == null`: the state half falls, the
structural half stays. **Feature 017's T049 is still in place**, still watching
for the day the other half goes, because that day has not arrived. The expiry
mechanism worked — it is the first reading of it that was wrong.

### Deleting is not editing, and that is measured

FR-025 of feature 001 says a signed plan is not modified, and it is not ours to
repeal. The Firestore rule's `delete` no longer consults
`planExistenteEsInmutable()`; `update` still does. T046 is what keeps those two
apart: loosening the edit path makes a rules test fail, so FR-012 cannot quietly
swallow FR-025.

Rules: **282 passing, 0 failing** — the original 279 with two deletion
prohibitions replaced by their opposites plus five new ones. None of the
surviving originals turned red.

### What the confirmation now says

«No se puede deshacer» was already there. What was missing was the size:
deleting a three-session draft and deleting a twelve-session delivered
mesocycle were asked with the same words. It now names the session count and,
when the plan is delivered, says so — that is what makes his decision honest
rather than merely permitted.

### And one promise that outlived its truth

`noSeBorra` had a second branch: «un plan firmado o entregado no se borra».
Nothing refuses for that reason any more, so the sentence had stopped denying
anything and started misdirecting — sending him to look for a permission he
already has. It is gone; the macrocycle reason is the only one left.

---

## US5 closed, 2026-12-15

| Control | What happened |
|---|---|
| **T057** — make the minimum volume block again | **Fired.** |
| **T062** — stop the pool length counting | **Fired**, with its own message: «la longitud de piscina no llegó a la cuenta». |

### Nothing was pinning the table

Doubling every pace broke **no test at all**. The two that existed were loose
enough to pass either way — 2.000 m still does not fit in 20 minutes at
50 m/min, and still fits in 90. So his confirmed numbers are now pinned, all
five, together with both readings of his sentence: Precompetitive is exactly 50
and the mean of the five is exactly 50. The next person to change them has to
mean it.

### His words are in the file, because they change how the numbers read

> «Las sesiones llevan ese tiempo de nado efectivo, lo demás es el tiempo de
> explicación.»

These minutes are **effective swimming**, not session length. Sixty declared
minutes in Precompetitive are 36 of swimming and 24 of explaining, correcting
and resting between sets. That is why a volume that «does not fit» in the
declared minutes is almost never an impediment — it is a different split of the
same hour — and the warning now says so to him directly.

### Warnings are a second channel, not a softer impediment

An impediment says «this cannot be generated». A warning says «this comes out
like so, and you decide». Putting them in one list would force every reader to
tell them apart, and whoever forgot would block again. So `avisos()` sits beside
`validar()`, the way `ValidacionFase` already sat beside both.

What remains an impediment of duration is a negative session — not a preference
of his, but something that does not exist.

### The pool length, with the warning he was given

Short course is the fast one: twice the walls, and a wall pushes harder than a
stroke. Adding the length therefore makes 50 m ask for **more** minutes, against
what he was after. Two percent, chosen short on purpose: 43 seconds on the 36
swimming minutes of an 1.800 m precompetitive session. What unblocked his 60
minutes is the volume warning instead of blocking, not this.

T063's fourth test is the control for the other three: `EstimacionDuracion`
could accept the length while the validation never passed it, which is exactly
what happened before — the field existed on the request and never reached the
arithmetic.

---

## US6 closed, 2026-12-15

| Control | What happened |
|---|---|
| **T069** — take the control away | **Fired, four tests.** |
| **T070's second half** — «Dejarlo» puts no date | **Fired** when the date was taken before she confirmed. |

### The picker opened on a day she could already reach

Its first offer was twenty-eight days out — which is exactly the «En 4 semanas»
shortcut. The test caught it: choosing the default left the screen showing «Otro
día», because the chosen day *was* a shortcut. It now opens six weeks out, which
is the gap he named in his own words: a competition in six weeks had nowhere to
go.

Adding is not replacing. The four shortcuts and «No lo sé» all stay — they are
what serves most of the time, and typing a date is more work.

---

## T082 — the audit of every declared control, by name

Twelve were declared in `plan.md`. **Twelve fired.** Feature 017 closed at seven
of eleven and named the four that did not; this batch has none to name, and the
reason is worth stating plainly: every control here was written against a
behaviour that already existed and could be removed, rather than against a
guarantee that lives somewhere a test cannot reach.

| # | Control | Result |
|---|---|---|
| 1 | Read only the display spelling | **Fired**, naming exactly `iniciacion`, `tecnificacion`, `altoRendimiento` — three, not one. |
| 2 | Let the gate ask `ficha == null` again | **Fired**: the no-community half failed, the with-community half stayed green. |
| 3 | Remove the age field from the record | **Fired**: the adult is held again. |
| 4 | Make the age rule lenient | **Fired, four tests.** The control that protects Ley 1581. |
| 5 | Drop the persistence from the approve path | **Fired** — measured by the same sabotage as 6, which is the stricter form of it. |
| 6 | Keep the snackbar, lose the write | **Fired, and it is the sharpest measurement in this batch**: three storage tests fell while **thirteen** others in the same directory kept passing, every one of them a test that reads the screen. |
| 7 | Let delivery proceed with no swimmer | **Fired**, and it also exposed three existing tests that published to nobody. |
| 8 | Remove the deletion cost dialog | **Fired.** |
| 9 | Loosen the rule to allow *editing* a signed plan | **Fired, three rules tests** — including this batch's own «pero BORRAR NO ES EDITAR» falling beside feature 001's two originals, which is what proves it guards the distinction. |
| 10 | Turn the volume warning back into a refusal | **Fired.** |
| 11 | Revert Precompetitive's pace to 25 | **Fired, four tests.** |
| 12 | Remove the exact-date control | **Fired, four tests.** |

### And the standing rule from feature 017 held

Every UI test in this batch asserts first that what it is about to look at
exists. It caught two things that would otherwise have passed silently: the
approval dialog in T012, and the date picker in T070.

---

## The findings of his own walk of 2026-12-16, and what measuring them turned up

Eight tasks were added to `tasks.md` as Phase 10 after the implement had
closed, from the twelve findings he reported walking the deployed PWA from his
phone. What follows is only what measuring them taught that the tasks did not
already say.

### A4 — the duplicate was not in the button, and it was in two places

One shape, twice: **the plan's identifier had two homes.** In the editor,
`leAsignaronId` wrote `_planId` while `planRevisado` — the plan that travels to
be signed — was built from `_planGenerado`, which kept none. Measured:

```text
planId=plan-1  planRevisado.id=null
```

In the coach's queue, an answered petition reopens from «Ya respondidas» with
its button live, and the draft is regenerated in memory with no identifier, so
`resultado.plan.id ?? guardarBorrador(...)` skipped the plan the petition
already pointed at. Measured: `boton habilitado=true`, `planes guardados=1`,
with the earlier plan orphaned.

A third measurement is worth recording because it caught a test cheating: the
double-tap test looked for the button by its text, and **passed with the lock
removed**, because while signing the label reads «Firmando…» and the finder
matched nothing. It was measuring the label. It looks for the button by type
now.

### A5 — which handlers shared the stale-read gap

Removing `_recargar` from each call site in turn, over 3540 tests:

| Where | What falls |
|---|---|
| `_firmar` | **1** |
| `_borrarElPlan` | **2** |
| `_entregar` | **none at first, 1 once A7 unblocked the test** |

Delivery had the reload in code and no test, and the reason was not laziness:
its dialog could not be driven from the hub at all. That turned out to be
finding 9.

### A7 — the gate nobody answered

The task offered two hypotheses, and the answer was a third. `PantallaPlan`
takes `conConsentimiento`, the set of who may receive a plan, and its default is
the empty set — chosen fail-closed on purpose, with its reason written beside
it. **Neither route passed it.** Not the hub's `_revisarPlan`, not the list's
`_abrir`. So the delivery dialog marked *everybody* as lacking consent, adult or
child, before the server was ever asked. Her date of birth was beside the point.

This is the project's recurring defect in its quietest form: a fact with a home
nobody writes to. It does not show up as a wrong value — it shows up as a
permanently closed door that looks like policy.

The rule now lives in `lib/dominio/consentimiento/quien_puede_recibir.dart`,
called from both routes, because the question is asked from two places and two
calculations that resemble each other are two places to be wrong. The age rule
in `edad.dart` was not touched.

### A divergence found on the way, and left for him to decide

The client and the server do not answer «is this person an adult?» the same way.

- `edad.dart` prefers the **date of birth**, and falls back to
  `declaraSerMayorDeEdad` for accounts created before feature 006 (decision D2).
- `esMayorDeEdad` in `firestore.rules` reads **only** `fechaNacimiento`.

So a swimmer who self-registered declaring adulthood and has no date is offered
a checkbox the server will refuse. It is narrow — swimmers the coach enrols get
the date field from US3 — and it is **not** closed here, because closing it
either way is his call: tightening the client holds back adults the domain rule
accepts, and loosening the rule makes a self-declaration sufficient proof of
majority on the server. Recorded, not decided.

What *was* done is the part that needed no decision: the dialog now says **what
is missing**. With no date of birth the age rule answers «menor» by its third
case, which is correct, but the old message sent him to ask a guardian who may
not exist. It names the record field instead.

### A8 — the verdict on his finding 10, measured

The task fixed the criterion in advance so the answer would not depend on
anyone's impression: if her record **has** the event and the target style and
the gate still refuses, it is US2's reading defect coming out through another
field and it belongs in this batch; if it **has neither**, the gate is telling
the truth and the flow is what is wrong, and it belongs outside with findings 5
and 11.

**The gate is telling the truth. Finding 10 goes outside this batch.**

Measured in two steps, in
`test/dominio/macrociclo/por_que_se_niega_el_macrociclo_test.dart`:

1. The reading is sound. A record written with the enum spelling and one written
   with the display spelling both come back whole, `Estilo.combinado` included —
   which is where the defect would have hidden, since it displays as «CI».
   `faltasParaElMacrociclo` is empty for both. So nothing US2 fixed is leaking
   out through this field.
2. A record as sign-up leaves it is missing exactly those two fields.
   `firebase/functions/src/perfil.ts` writes three things into `nadadores` —
   name, date of birth and, if given, category — and never the event or the
   target style. No other server function writes them either: `comunidad.ts`
   only touches membership. So whoever registers reaches «Empezar un
   macrociclo» without the two things the gate asks for, and the gate asks for
   them because they are not there.

The control: with both fields set, the gate lets him through. Without it, a gate
that refused everything would have produced the same verdict off a broken gate
instead of an incomplete record.

The coach **can** fill both — `pantalla_perfiles.dart` has the fields — but the
refusal does not lead there; it ends there. That is the same shape as A6: a door
that names a path owes the path an answer. It is recorded here and left for the
feature that takes findings 5 and 11.

### A6 — a door that names a path owes the path an answer

His finding 4: «cuando pido unirme a una comunidad no me da ningún aviso, ni me
muestra que quedó pendiente». Two complaints, and they had two different causes.

The first is plain: the sheet wrote the request and closed, and nothing was
said. Over a write that already went to the server, silence is indistinguishable
from having done nothing. `pedirEntrarEnUnaComunidad` now returns **which**
community it asked, instead of a bare `true`, so the message can name it — «listo»
would not tell her the app understood which one — and say what is missing next.

The second is the recurring defect again, in a shape worth naming because it will
recur: **Ajustes opens «Con quién entrenas» as its own page, pushed onto the
`Navigator`.** A pushed page is built once. The hub's `setState` rebuilds the hub,
not a route above it, so the card kept saying she is with no coach, with the ask
button still live — inviting her to ask again for what she had just asked.

The fix keeps one home: `EstadoNadador` holds `dondeEsta` in a `ValueNotifier`
and exposes it as a `ValueListenable`; `dondeEsta` reads from it, so there is no
second copy to disagree. The pushed page listens.

Controls: replace the listenable with the snapshot → the pending test falls;
remove the message → the message test falls. That second one only measures
anything because the test looks for the text **inside the `SnackBar`**. Scoped to
the whole screen it passed with the message removed, because the «Lo que
pediste» card names the community too — it was measuring the other half of the
fix. That is the second test in this phase caught measuring the wrong thing, and
both were caught the same way: by removing the behaviour and watching nothing
happen.

### A3 — my own fix of 2026-12-15 was half of one

The deletion confirmation was corrected that day to stop claiming a count it did
not have: «con sus 0 sesiones» became «con sus sesiones». That was honest and it
was not enough. Deleting three sessions and deleting twelve are not the same
question, which is the only reason this sentence exists.

A1 made the whole plan readable by id, so the row now reads it before asking and
names the real number. The zero branch stays for a read that does not arrive:
not knowing is still possible, and then it says nothing, as before.

Control: open the dialog with the list's copy again → the new test falls, and
only that one.

### The audit of phase 10's controls

Eight tasks, and every control fired. Each was measured by removing the
behaviour and running the suite, never by reasoning.

| Task | Control | Result |
|---|---|---|
| A1 | Open the detail with the list's copy again | **Fired**, 1 — and only that one |
| A2 | — | A2 *is* A1's control |
| A3 | Open the deletion dialog with the list's copy | **Fired**, 1 |
| A4 | Drop the identifier from `planRevisado` | **Fired, 3** |
| A4 | Let an answered petition be approved again | **Fired**, 1 |
| A4 | Remove the in-flight lock, **both halves** | **Fired**, 1 — each half covers the other, so removing one alone fires nothing; recorded because a half-control that looks like a control is worse than none |
| A4 | Remove the «ya respondida» notice | **Fired**, 1 |
| A5 | Remove the reload after signing | **Fired**, 1 |
| A5 | Remove the reload after delivering | **Fired**, 1 — *after* A7 made the test writable; before that, none |
| A6 | Replace the live listenable with the snapshot | **Fired**, 1 |
| A6 | Remove the confirmation message | **Fired**, 1 |
| A7 | Drop the consent set on the list route | **Fired, 2** |
| A7 | Drop it on the hub route | **Fired**, 1 |
| A8 | Set both fields and ask the gate again | **Fired** — without it the verdict would have come off a broken gate rather than an incomplete record |

### One cost added on purpose, and said out loud

`quienPuedeRecibirPlan` reads one consent document per swimmer who needs a
guardian — most of them, by his own account. That is up to one read per swimmer
each time «Ver Plan» mounts, where before there were none, because before there
was no answer at all.

It is once per mount and not once per build, and adults short-circuit without
any read. The cheaper design would ask only when the delivery dialog opens,
since that is the only place the answer is used; it was not done because it puts
a loading state in front of the dialog, and the screen currently has the set
before it needs it. Worth revisiting if his group grows. Recorded so it is a
decision and not an oversight.
