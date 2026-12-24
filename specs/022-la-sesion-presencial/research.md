# Research: The In-Person Session (022)

Everything here was **measured on `main` at `b52164e`** on 2026-12-24, after PR 41
merged. Nothing is recalled.

---

## Finding 1 — The hold cannot be swept, and the project already has the pattern it needs

**The question the plan had to answer.** D0 put a payment step between arranging
an appointment and holding its hour. The hour must be held in the gap, or two
families pay for the same one, and the hold must end by itself.

**The obvious answer — a scheduled sweep — is blocked twice, and both were
measured:**

1. **A lock allows exactly one scheduled job.**
   `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` reads every `.ts` under
   the server sources, strips comment lines, collects every `onSchedule(`, and
   asserts `hasLength(1)`. There is exactly one: `renovacionDiaria`, at 07:00
   Bogotá. **A second job fails that lock.**
2. **Folding it into the daily job makes a short window long.** A two-hour hold
   swept once a day is a one-day hold. The window would be decorative.

**Decision: the hold expires by being read, not by being swept.**

**Rationale, and it is the project's own precedent rather than an invention**:
`Suscripcion.estaActiva(ahora) => !ahora.isAfter(termina)`
(`lib/dominio/suscripcion/suscripcion.dart:58`). A subscription is never swept
into an "expired" state; it answers the question when asked. An hour whose hold
window has passed reads as free the same way — in the domain, in the query, and in
the rule.

**Alternatives considered:**

- *A second scheduled job* — rejected: breaks a lock that exists for a reason, and
  the reason (one job, auditable) is better than the convenience.
- *Sweeping inside the daily job* — rejected: makes the window meaningless, and
  couples an in-person booking to the subscription renewal that has nothing to do
  with it.
- *Holding nothing until payment settles* — rejected: two families would pay for
  the same hour, and refunding one of them is worse than making the other wait.

**The cost this accepts, stated rather than hidden**: a stale hold field stays on
the document until something overwrites it. **So nothing may trust the field's
presence alone** — only the field compared against now. That is invariant I21 and
it gets a measured control.

---

## Finding 2 — The seven-day window measured, and why it is wrong here

The reuse this feature would reach for first is 020's payment request, which
already expires on its own.

**Measured**: it expires after `DIAS_DE_VIGENCIA`, which is **7**
(`firebase/functions/src/consentimiento.ts:86`), imported into `suscripcion.ts` and
applied with `vence.setDate(vence.getDate() + DIAS_DE_VIGENCIA)`.

Seven days is right for what it was written for: a consent link, and then a
subscription payment request. **Neither holds anything scarce.** An appointment
request holds an hour of the coach's week, so a family that arranges one and never
pays would block it for a week — and he would never learn why nobody could book
it.

**Decision**: the hold window is **its own figure, short, in the single source of
truth beside the quotas and the floor.** Not `DIAS_DE_VIGENCIA`, not a literal in
a widget. FR-028 names this explicitly so no task reuses the seven days by
reflex.

**This also explains why 021 has no such problem**: choosing a slot there books it
outright. Putting money between choosing and holding is what opens the window, and
a window needs a figure.

---

## Finding 3 — 021's slot transfers almost whole, and the quota does not

`PlazaDeEncuentro` (`lib/dominio/encuentro/encuentro.dart`) carries `id`,
`empiezaEn`, `enlace`, `reservadaPor` (absent until booked), `reservadaEn` and
`soltadaEn`.

| 021 | 022 |
|---|---|
| `enlace` — the pasted meeting link | **`lugar`** — where it happens |
| `reservadaPor`, absent → value once | **the same**, same rule |
| spent against `encuentrosAlMes` | **nothing to spend** — it is bought |
| no payment step | **a hold**, which is the new part |

**Decision: a sibling entity, not a reuse of `PlazaDeEncuentro` and not an
extension of it.**

**Rationale**: the fields overlap but the lifecycle does not. An appointment has a
hold, a quote, and a reschedule count; a meeting slot has none of those and must
not grow them. Extending the 021 entity would put four fields on it that its own
feature never reads — the same "one thing answering two questions" that 020 spent
a feature undoing for the video count.

**What IS reused, unchanged**: the rule predicate
`!('reservadaPor' in resource.data)` — never `== null`, because a document
carrying the key set to null *has* the key — and **021's eight-way concurrency
test, which is merged and can be copied rather than rewritten.**

---

## Finding 4 — How the paying function learns an amount that is not a tier's

`iniciarElPago` (`firebase/functions/src/suscripcion.ts`, around line 560) takes
`{token, nivel, ciclo}`, refuses with *«Ese nivel no se cobra»* when
`nivel.precioAlMes === 0`, and returns `centavos` derived from the tier.

**The reason it derives rather than trusts is the constraint this feature
inherits**: an amount taken from the payer's input is an amount the payer can
edit.

**Decision**: the quote is written into the appointment's own document by the
coach, and the payment path **reads it from there by the request's token** — the
same way it reads the tier today. The client sends a token and nothing else that
decides money.

**Rationale**: this keeps the property that made the tier path safe, without
making the quote a constant it cannot be. The token already identifies one
request; the amount hangs off the thing the token names.

**Alternatives considered:**

- *Accept `centavos` as a parameter* — rejected outright. It is the hole FR-008
  exists to prevent, and a signature is not a defence.
- *A second paying function for one-offs* — rejected: a new function must declare
  an instance ceiling (Finding 5) and would duplicate the webhook's reference
  handling. The existing function learning one more source is smaller.

**Functions move for this reason and no other.** No new function, no second
scheduled job.

---

## Finding 5 — The instance ceiling, which any function change must respect

A 020 deploy failed with *«Quota exceeded for total allowable CPU per project per
region»* and **took out eight functions, the payment webhook among them**. None
declared a ceiling, so each reserved the full margin.

**The ceiling lives in `firebase/functions/src/index.ts` and nowhere else**, says
the file itself, and a lock in `firebase/functions/test/suscripcion.test.js`
asserts it is there and in the index.

**Decision**: this feature declares no new function, so the ceiling is untouched —
but the lock is listed in the "does not touch" assertions so a later change cannot
quietly drop it. **The symptom does not resemble the cause**: services nobody
edited fail with a container message, which is exactly why the lock exists.

---

## Finding 6 — D3 defused most of the privacy problem, and the half that is left

**Measured**: `Alcance` (`lib/dominio/consentimiento/consentimiento.dart:24`)
begins at `datosDeEntrenamiento` and has `video`. **Neither is named for a
location.**

D3's answer splits the question:

- **The fixed place is the public pool where the coach works.** His workplace,
  identical for every family, **not personal data at all.** It belongs in the
  single source of truth beside the other product-wide facts, and may be shown
  freely.
- **A family may ask for their home instead**, said at booking time. **That is
  personal data of a minor of the sharpest kind.**

**Decision**: a home address is held for the life of **that one booking** and is
never accumulated, never reused for the next booking, and never read into a
profile. The next booking asks again.

**Rationale**: 004's precedent exactly — the guardian's channel travels with each
request and is never stored. A family typing their own address into one booking is
giving it for that booking. And a third `Alcance` value would send this feature
back to **every family already consented**, the cost 004 moved early to avoid and
019b paid anyway.

**Rejected**: stretching `datosDeEntrenamiento` to cover where a child lives. It
is the same stretch rejected as dishonest when `video` was proposed for a live
call — what a family authorises under that scope is her training data, not her
address.

**FR-019 keeps the default closed**: no place other than the fixed one is stored
unless this decision is revisited with a scope named. A lock fails if a second
place field appears.

---

## Finding 7 — The screen bank reaches the payment shape but not a calendar

021 reported its bank coverage **NOT MEASURED** because `ayuda_pantallas.dart`
supplies neither of its screens' callbacks.

**Measured today**: the bank supplies **thirteen** callbacks, including
`alPedirElPago`, `alSuscribirse`, `alPedirElAlcanceDeVideo`, `alConfirmar` and
`alCancelar`. So a payment screen in the subscription's shape **is** reachable.
A calendar's are not there.

**Decision**: this feature **adds the calendar's callbacks to the bank** rather
than repeating 021's report. If a screen still cannot be reached afterwards, it is
reported NOT MEASURED with its reason, as 019b and 021 both did — but the default
here is to fix the instrument, not to excuse it.

---

## Finding 8 — Why D2 does not make the coach an arbiter

021's D2 was chosen specifically so he never has to judge whose fault an absence
was. D2 here allows a refund "when the coach himself cannot attend".

**That is not the same thing, and the difference is the whole point**: the only
fault ever judged here is **his own**. He never rules on whether a family's excuse
is good enough — a family that misses has used its one move or lost the money, by
a rule it was told before paying. A coach recording that he could not make it is
not adjudicating anyone else.

**Consequence for the design**: the refund path is reachable only by him, for his
own absence, and the rules must enforce that a family cannot reach it. No
"request a refund" control exists on her side, because one would be a false
promise.

---

## Finding 9 — Baseline, run rather than recalled

| | `main` at `b52164e` |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 4057 passing, 1 skipped |
| Firestore rules | 352 |
| Storage rules | 17 |
| Functions | 191 |

The figures in this spec's first draft — 3989 and 345 — were `main` before PR 41
merged and no longer apply.

---

## Finding 10 — The gate's first draft fell into the trap its own tasks warn about

**T001 confirmed by running it**: `flutter analyze` clean, `flutter test` 4057 + 1
skipped, rules 369 (Firestore 352, Storage 17), functions 191.

**The gate's first draft failed for a reason that measures nothing, and that is
worth recording rather than quietly fixing.** Both its assertions failed because
the thing they looked for did not exist yet — the five classes, then the three
figures. **That is a compile error dressed as a test**, which is exactly what
tasks.md's own trap list warns about and what 027 paid for. A gate has to fail on
a claim about code that is already there.

**So the real one-ended thing was measured instead of assumed.** Grep over `lib/`
and `firebase/functions/src/`: **zero occurrences of `presencial` anywhere in the
code.** The only occurrence in the whole project is
`.specify/memory/constitution.md:213`, which has sold this since version 2.1.0:

> «Hay **servicios sueltos que no son suscripción** —la sesión presencial,
> cotizada según el desplazamiento—. No entran en ningún nivel ni se venden como
> cuota.»

**That is the same shape as 021's `encuentrosAlMes`**: the product promises
something and only one end exists. There, a tier figure was displayed and never
delivered; here, the governing document sells a service the code has no figure
for.

So the gate now asserts: **what the constitution sells, the code has somewhere to
put.** It fails on the constitution's own sentence, inside a document that has
been there for several features, and it passes once T005 gives the floor, the
fixed place and the hold window a home that something reads.

It also guards against measuring nothing in two ways the 021 gate did not:

- it asserts the constitution **still** sells the in-person session, so that
  removing that sentence makes the gate say so rather than pass silently;
- it asserts the file is over 1000 characters, so an empty read cannot look like
  success.

**The first assertion in the file is kept but marked in its own comment as not a
measurement** — it checks both ends of five classes, which is useful once they
exist and worthless before.

---

## The measurement: twelve controls, each removed and run

Every control was **measured** — the behaviour taken out, the named assertion run,
the result recorded. None was reasoned about. Files were copied to the scratchpad
and restored with `cp`, never `git checkout --`, which would have taken the whole
uncommitted tree with it.

| # | What was removed | What fell |
|---|---|---|
| 1 | Each of the three wiring ends, **separately** | the gate, all three times |
| 2 | The floor check in his screen | his screen's tests |
| 3 | Gate order: taken before past | table 1's bottom-right cell |
| 4 | `sigueSostenida` compares → tests presence | the I21 test |
| 5 | The rules' `in` → `== null` | **10 rules tests** |
| 6 | The single-reschedule check | the double-reschedule test |
| 7 | The rule's `yaSeTraslado == false` | a rules test |
| 8 | Refund opened to her side | a rules test |
| 9 | `centavos` accepted from the caller | the tampered-amount test |
| 10 | The server-side floor | a functions test |
| 11 | **A second place field ADDED** to `Nadador` | the I25 lock, naming `nadador.dart` |
| 12 | Reschedule button disabled instead of removed | her screen's H12 test |

**All twelve fired. Nothing is reported NO MEDIDO.**

### The four predicted to misbehave, and why they did not

The plan predicted controls 4, 5, 6 and 9 would stay green. **Each prediction was
about the suite, not the code, and each suite was built to defeat it:**

- **Control 4** would not fire against a suite that never advances the clock past
  the window, because presence and validity would never come apart. The test
  **moves the clock** and asserts the hour reads free while the field is still
  there.
- **Control 5** would not fire from sequential attempts, because two `await`s in
  one process serialise. The eight-way test was **copied from 021**, not
  rewritten. And it tore down **ten** tests, not one: the null-keyed document was
  seeded from day one, so the distinction 019b took nine features to exercise was
  measurable immediately.
- **Control 6** would not fire against a suite that reschedules once. The test
  **reschedules twice**.
- **Control 9** would not fire unless something sends a tampered amount. The test
  sends `centavos`, `centavosCotizados`, `importe`, `monto`, a free tier and a
  cheaper `horaId` **at once**.

### Control 11 was mismeasured once, and that is recorded rather than hidden

Its first run reported NO DISPARÓ. **It had not been measured at all**: the script
pointed at `lib/dominio/nadador/nadador.dart`, which does not exist — the entity
lives in `lib/dominio/entidades/nadador.dart` — so node aborted and the mutation
never happened. A control that is never applied cannot fire, and reading that
silence as a result would have been the exact mistake 021's control 1 made.
Re-run against the real file, it fired and **named the right file**, which is what
021's gate failed to do when `endsWith('niveles.dart')` also matched
`pantalla_niveles.dart`.

---

## Finding 11: building it found six defects that no reasoning found

Each was found by something running, and each is the project's recurring shape —
something built that reaches only one of its two ends, or a figure that lives in
two places:

1. **The floor was written in centavos** while `precioAlMes` is `39900` — pesos.
   The single source of truth would have carried two units at once. **This is the
   budgeted risk from Finding 1 landing in the figures rather than in the hold**:
   two layers disagreeing about what a field means, which is exactly what 021
   found.
2. **The reschedule use case never read `devueltaEn`**, though
   `CitaPresencial.sePuedeTrasladar` did. The promise in one place, the mechanism
   in another.
3. **Both screens returned a bare `Column`** and overflowed when the bench
   mounted them as a screen ships. A month of open hours would have overflowed in
   the app.
4. **Neither screen had a single card.** Content on the screen floor reads as text
   on a page, which is what 016 fixed in four screens.
5. **`Duration(days: 60)` sat literally in the hub**, which this feature's own
   tasks forbid by name.
6. **The inherited video-retention lock was measuring its own comments.** It
   flagged a comment in `niveles.dart` that writes `Duration(days: 60)` while
   explaining why that figure must not live in a widget — the same lesson 021 paid
   for when its "no `runTransaction`" test failed on its own prose. It now strips
   `//`, `///` and `*`, like every other source traversal here.

**Defects 3 and 4 are the argument for fixing the bench rather than repeating
021's NO MEDIDO report.** Neither would have been caught by any of the thirty UI
tests this feature wrote, because every one of them mounts inside a
`SingleChildScrollView` that lends the screens the scrolling they lacked. The
instrument saw what the tests could not.

And the guard written for T050 **fell into Finding 10's trap itself**: its first
draft looked for `int contarMesesGastados(` when the real signature is
`Future<int>`, so it failed by finding nothing. Recorded here rather than quietly
corrected, because a test that fails for want of a string is not a measurement.
