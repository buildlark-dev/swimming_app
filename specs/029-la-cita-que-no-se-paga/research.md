# Research: The appointment that cannot be paid for

**Feature**: 029 · **Branch**: `029-la-cita` · **Date**: 2026-12-26

Everything here was measured on this branch, cut from `main` at `76feb41`, by
reading or running it. Nothing is recalled.

---

## F1 — The reference is decoded as a subscription, and the throw escapes

**Measured.** An appointment payment's reference is
`${nadadorId}|cita|${horaId}|${ahora.getTime()}` (`suscripcion.ts:640`). On
approval the webhook splits it and reads **`partes[1]` as the tier and
`partes[2]` as the cycle** (`suscripcion.ts:897-903`), then calls
`otorgarLaSuscripcion`, which looks the tier up and **throws** `No existe el
nivel cita.` (`suscripcion.ts:184`).

Nothing catches it: there is no `try` around `await anotarLaTransaccion(...)` in
the handler (`suscripcion.ts:972`). And the transaction is recorded `APPROVED`
**before** the decode, so the idempotency guard (`vistos.includes(estado)`)
dismisses every retry as `repetida`.

**Decision**: the webhook must decide **what was bought** before acting, from the
reference's own shape, and an unreadable or unknown purchase must be recorded and
surfaced rather than thrown into the gateway's retry loop.

**Rationale**: this is the only point where approval is known, and today it
guesses. The reference already carries the answer in `partes[1]`.

**Alternatives considered**: a separate webhook for appointments (rejected: two
endpoints to sign and verify, and the gateway reports to one URL); reading the
payment request instead of the reference (rejected: the request is found *by*
reference, so the reference must be legible first).

---

## F2 — An appointment can be had **for free**, through rules that are green

**This is the finding that resizes the feature, and it was not in the brief.**

`citasPresenciales` create (`firestore.rules:1318`) requires only
`nadadorId == request.auth.uid`, `yaSeTraslado == false`, `centavosPagados is
int`, `pagadaEn == request.time`. **Nothing ties it to a payment.** A client can
write `centavosPagados: 1`, or any figure, having paid nothing.

And `horasAbiertas` update branch 2 (`firestore.rules:1286`) lets whoever holds
an hour set `reservadaPor` to themselves — **no payment check either**.

**It is asserted as correct.** `reglas_presencial_firestore.test.js:386`, "una
cita nace sin trasladar", has Ana create her own appointment as a plain client
and **asserts it succeeds**. The 433 rules tests are green over a door that gives
away the product.

**Why nobody saw it**: nothing in `lib/` ever called `confirmarLaCita` (F4), so
the client path was written, asserted, and never walked. The test checks the
document's *shape*, never that money moved.

**Decision**: confirmation moves to the server. The client-side create of
`citasPresenciales`, and the client-side confirm of an hour, **both close**. The
admin SDK does not pass through rules, so the webhook keeps writing both.

**Rationale**: the spec's own FR-006 says an approved payment must produce the
appointment. If a client can also produce one, the app has two doors and one of
them is free. Leaving it open while adding the paid path would be the worse
outcome of the two: today the appointment at least cannot be *reached*; after
this feature it would be reachable and free.

**Alternatives considered**: keeping the client create and having it verify a
payment (rejected: a rule cannot read another document's payment state in any
way that is cheap or honest — `get()` per write, and the client still picks the
figure); leaving it and documenting it (rejected: the spec forbids pretending
something was paid that was not).

**This closes `confirmarLaCita`'s client-side implementation too.** It is
`citas_en_firestore.dart:100`, and after this it has no caller and no rule — the
plan removes its path rather than leaving a dead one that looks alive.

---

## F3 — Only the coach can ask for money, and the reason does not cover appointments

**Measured.** `emitirSolicitudDePago` (`suscripcion.ts:1221`) is gated
**coach-only**: `if (!esEntrenador(peticion)) throw permission-denied`. The
comment above it states the reason — a swimmer sending her own family a bill is
not a path that needs to exist, and opening it would let anyone with an account
send a stranger's family a request to pay.

**That reason is sound and it does not reach an appointment.** She is not
billing anyone: she is paying for **an hour she herself holds**. Her hold is the
authorization, and it is a fact the server can check.

And `solicitudesDePago` is **server-only** in rules (`firestore.rules:1127`,
`allow create: if false`), with the reason written: whoever could write there
would mint their own token summary and issue themselves a payment link. So the
hour cannot be written into the request from the client under any design.

**Decision**: a **new** server callable for an appointment payment, not a second
mode of `emitirSolicitudDePago`. It is gated on the caller **holding that hour,
with the hold still alive**, and it writes `horaId` into the request the server
already reads.

**Rationale**: the two gates are different in kind — one asks "are you the
coach", the other "do you hold this hour" — and folding both into one callable
means a single function whose permission check depends on its payload, which is
how the 028 origin-vs-caller defect was born. Keeping them apart also leaves
`emitirSolicitudDePago`'s suite untouched, which FR-020 requires.

**Alternatives considered**: a `canal`-style discriminator on the existing
callable (rejected for the reason above); letting the client write the hour
(impossible — rules forbid it, correctly).

---

## F4 — The four ends that were already known, re-measured

| End | Measured |
|---|---|
| Calls to `iniciarElPago` in `lib/` | **zero** — both occurrences are comments (`main.dart:292`, `enlace_de_pago.dart:7`) about a defect 006 fixed |
| `confirmarLaCita` | declared `citas_presenciales.dart:25`, implemented `citas_en_firestore.dart:100`, **no caller** |
| `pedirElPago` | `{nadadorId, canal}` (`operaciones.dart:188`), calls `emitirSolicitudDePago`; **no hour fits** |
| `EstadoNadador.miCita` | written by nobody; `citaPuesta` appears **twice in all of `lib/`** (its declaration, its use) |

And the server half that **is** correct and is not touched: `iniciarElPago`
(`suscripcion.ts:622-652`) reads `horaId` **from the request and never from the
input**, checks the hour exists, applies `SUELO_PRESENCIAL`, and writes
`{horaPedida, referencia, pedidoEn}`. **`horaPedida` is written and never read
again** — one line in the whole file, 640. This feature gives it its reader.

---

## F5 — `devolverElDinero` does not move money

**Measured** at `citas_en_firestore.dart:164`: it only stamps
`{'devueltaEn': FieldValue.serverTimestamp()}` on the appointment document.
Bookkeeping, not a payment operation.

**Decision**: it is the settled-mark FR-015c asks for, and it **gains its first
caller** — but **not for the race**, because in that race no appointment was
ever created, so there is nothing to stamp. The refund request is its own
record, and `devolverElDinero` keeps marking refunds on appointments that exist
(022's D2 case: the coach's own absence).

**Rationale**: forcing the race's refund through a member keyed on `citaId`
would mean creating a phantom appointment just to stamp it — a document that
says a session was bought, for a session that never existed.

**Alternatives considered**: widening `devolverElDinero` to take a payment id
instead (rejected: it would change a member 022 built and tested for a different
case, and FR-020's spirit is not to disturb what works).

---

## F6 — There is no in-flight state anywhere, and 020 did not invent one

**Measured.** `Suscripcion` has `estaActiva(ahora)` against `termina` and
`estaCancelada` against `canceladaEn` — **nothing between**. 020's only answer to
the pay-then-confirm window is the warning *before* paying, on the coach's side
(`pedir_el_pago.dart:116`).

**Decision**: the in-flight state is **not a new field on the appointment** — an
appointment that is not confirmed must not exist (FR-012). It is the **payment
request's own state**, which already exists server-side and already carries
`horaPedida`. She is shown "payment on its way" when a request of hers names an
hour and has no settled transaction yet.

**Rationale**: putting it on the appointment would mean writing an appointment
before it is confirmed, which FR-012 forbids and which is the "never pretend"
rule read from the other side. The request is the thing that is genuinely in
flight.

**Alternatives considered**: a status field on the hour (rejected: the hour is
the coach's, and a family's payment state is not his data); a fourth
`EstadoNadador` field fed from nowhere (rejected: that is exactly `citaPuesta`'s
shape, which is why `miCita` never worked).

---

## F7 — Where the second surface reads from, and what fails if they diverge

**Measured.** `pantalla_sesion_del_dia.dart:96` passes `estado.miCita` into
`CalendarioDeCitas`, the only widget that renders it, in `_laCitaQueTengo(cita)`
(`calendario_de_citas.dart:69/217`) — **unreachable in the real app today**.

**Decision**: both surfaces read the **same field of `EstadoNadador`**, and a
source-walking test asserts that the notice widget does not own a second reader
— it takes what it shows from the same place, and **the test fails if a second
source appears**.

**Rationale**: FR-011 requires one source *and* something that fails on
divergence. Care is not a mechanism; 021's defect was two layers agreeing by
hand.

**Alternatives considered**: each surface fetching independently (rejected
outright — it is the 021 shape verbatim).

---

## F8 — The counts, predicted with their reasons

Baseline on this branch, confirmed by running it: see `plan.md`.

- **Firestore rules rise, for three reasons and only three**: the swimmer's own
  appointment becoming readable through a port (with its negative — another
  family cannot read it), the client-side create of `citasPresenciales`
  **closing**, and the client-side confirm of an hour **closing**.
- **Functions rise, for four reasons and only four**: deciding what was bought,
  creating the appointment on approval, the new appointment-payment callable
  with its hold gate, and idempotency — one approval, one appointment.
- **Storage stays at 17.** This feature does not touch the bucket.
- **Dart rises**, across the gate, the port's ninth member, the two surfaces and
  the two ways out.

**A move for a reason not predicted here is a stop-and-find-out, not a number to
write down.**

---

---

## F9 — The measurement traps this feature inherits

- **Confirm the mutation entered.** 028 reported a control as "did not fire"
  when the anchor had not matched because of **line wrapping**, so the mutation
  never happened and `433/433` was not a result. Every "did not fire" is checked
  with `git diff --stat` first.
- **`noUnusedLocals` is on** in `firebase/functions`: deleting a control leaves
  unread symbols and the build fails, and **a build failure measures nothing**.
  Controls there are made inert with `if (false && …)`, as 028 had to do.
- **Copies with `cp`, restores with `cp`.** `git checkout --` takes everything
  uncommitted.
- Gate lessons that cost real time: whole-filename comparison, never
  `endsWith`; strip `//`, `///`, `*` lines **before** walking source; pair a
  class **declaration** with its **construction**, never a type annotation; read
  files **inside** each test (`expect` outside one throws
  `OutsideTestException`); an assertion watching **one spelling** is blind; and a
  gate can point at the wrong file — **in this project no screen calls a port,
  the calls live in `hub.dart`** — or assert against the **test bench** instead
  of the app.

---

## F10 — The button says «Pagar y reservar» and does neither

**Measured** at `calendario_de_citas.dart:206-212`: the control keyed
`pagar-la-cita` is labelled **«Pagar y reservar esta hora»** and its handler is
`widget.alPedirLaHora(...)`, wired through `pedirUnaCita` to `sostenerLaHora`.
**It holds the hour. It does not pay and it does not reserve.**

This is the gap stated as plainly as it can be: **the app shows a family a
sentence that is not true of what the button does.** It is also why a UI test
asserting the button exists would pass over the whole defect — the 020 lesson,
that behaviour tests pass just as well over a control built and unwired.

**Decision**: the key stays and its handler gains the payment step. Nothing is
renamed.

**Rationale**: the key is contract, the label is the coach's own wording, and the
defect is in the handler, not the name.

---

## F11 — The baseline, run on this branch rather than recalled

| Suite | Result |
|---|---|
| `flutter analyze` | **No issues found!** |
| `flutter test` | **4323 passing, 1 skipped** |
| Firestore rules | **433 / 433 / 0 fail** |
| Functions | **232 / 232 / 0 fail** |

**Re-run at T001 on this branch with six documentation commits on it, and
identical**, so none of them moved anything, as expected.

| Also measured, T002 | Result |
|---|---|
| Storage rules (`reglas_video_storage.test.js`) | **17**, and they must not move |
| `onSchedule(` in the server | **1** real — `renovacionDiaria` at `suscripcion.ts:1121` |

**On that last count, a trap worth recording**: a raw `grep -c "onSchedule("`
reports **three** lines — `comunidad.ts:718` and `suscripcion.ts:1184` are prose
*about* the lock. The lock at `cancelar_y_vencer_test.dart:290` strips comment
lines before counting, so its `hasLength(1)` is right and the raw grep is what
lies. **Counting a symbol without stripping comments first is the same mistake
021's gate made over its own prose.**

---


---

## F12 — The gate's first run was a FAILED MEASUREMENT, and it failed the way 021 did

**Predicted: all six assertions fail. Measured: five failed and one PASSED**, so
by the standing rule the run stopped there rather than being accepted.

The one that passed was «la regla no regala una cita», and **it passed for the
wrong reason**. It asserted `create.contains('false')`, and the current
predicate contains `false` — inside `yaSeTraslado == false`. A substring with
nothing to do with who may write.

**That is 021's defect written inside the gate built to catch it**: measuring a
substring instead of the permission, which is also how 028's gate accused the
wrong file. Two features in a row have now produced a gate carrying the very
mistake it exists to find, which is worth recording as a pattern rather than as
an incident.

**Corrected** to normalise whitespace and require the whole predicate to read
`allow create: if false` — the permission itself, asked once, with nothing to
match by accident. **Re-run: all six fail.** That is the prediction, and only
now is it a result.

**The discipline is what caught this.** Had "five of six, close enough" been
accepted, the feature would have been built on a gate that could not see the
free door — the exact condition the feature exists to repair.

---

## F13 — The free door is shut, and TWO existing assertions had to be inverted, not one

**T007/T008 before the change**: exactly the three predicted failures — a client
creating her own appointment, a client creating one for any amount she liked,
and the holder of an hour declaring it reserved. Two assertions written
alongside them **passed already** and were kept as the positives they are: the
coach cannot create an appointment by hand either, and someone who does not hold
an hour cannot reserve it.

**One failure was NOT predicted, and it was my fixture, not the rule.** «su
entrenador lee la cita de su comunidad» failed because the suite seeded
`comunidadId: 'c-uno'`, and `miComunidad()` returns `request.auth.uid` — **the
community id IS the coach's own uid**. The read rule was correct all along. A
fixture with the right field and the wrong value fails exactly like a defect and
looks like one; recorded because 028 already paid for a fixture that used one
value where two were needed.

**After closing both doors, TWO existing assertions failed, where tasks.md
predicted one.** T012 named only `reglas_presencial_firestore.test.js:386`
(«una cita nace sin trasladar»). The second is «quien sostiene la hora la
confirma al pagar» at line 307, which asserted branch 2 — the client-side
confirm — as correct.

Both assert **the same open door**, from its two sides: one that a client may
create the appointment, one that a client may mark the hour paid. So T012's
scope is two assertions, both inverted with the reason written in the file.
**This is not a second exception**: it is the one declared exception, measured to
be larger than the task's estimate. The count that matters is unchanged — no
suite outside this one was touched, and the FR-020 prohibition covers the
SUBSCRIPTION suites, which T065 checks mechanically.

**T013: 446 / 446 / 0 fail**, up from 433 by **thirteen** — eleven new
assertions plus the two inverted ones, which were already counted.

---

## F14 — T037 asked for a rule that already existed, and T015's "four doubles" was fourteen

**T037** said to add the rule for reading her own appointment, using
`esDeMiComunidad`. **It is already there and already correct**:

```
allow read: if autenticado()
    && (resource.data.nadadorId == request.auth.uid
        || esDeMiComunidad(resource.data.nadadorId));
```

Both halves of FR-013 were already enforced — hers readable, another family's
not. So no eighth way to ask was invented and no rule was added; T036's
assertions measure the rule that exists. **What was missing was never the rule:
it was a caller.** The read was reachable and nobody read.

**T015 said "the four new port members"; the members are four, the doubles are
fourteen.** Every one is its own `implements OperacionesDelServidor`, so each
needed all four. Each throws rather than faking, following the double at
`nada_bloquea_test.dart:110` — a double returning a credible payment would let a
test believe it is paying while nothing pays, which is the exact shape this
feature exists to repair. `flutter analyze` is what names them all; the suites
would not have.

The four: `pedirElPagoDeUnaCita` (its own gate — the hold is the authorisation),
`usarElPagoEnOtraHora` (FR-015b, so choosing another slot costs nothing more),
`pedirLaDevolucion` (carrying **which payment** and **no destination of any
kind**), and `marcarDevolucionResuelta` (coach only; he refunds in the gateway's
console, outside the app).

---

## F15 — The gate pointed at the wrong file TWICE, in the same way 028's did

Running the gate after the payment path was built left two entries red, and
neither was the product:

1. **The two widget entries asked for their construction in `hub.dart`.** They
   are composed by the screens that contain them — her notice by
   `home_del_nadador.dart`, which is literally where she lands, and his refunds
   list by `home_del_entrenador.dart`, beside his hours.
2. **«la cita confirmada se vuelve a leer» counted `citaPuesta:` inside
   `estado_nadador.dart`**, where only its declaration and its use live. The
   caller was never going to appear there — it is in `hub.dart`.

Both are **028's defect repeating inside the gate written to catch it**:
accusing the wrong file for not knowing where the end actually lives.

**The rule this project has is TWO rules, not one**, and the gate was written
knowing only half of it:

- **Port calls live in `hub.dart`** — no screen calls a port here; they receive
  callbacks. That half the gate had, and it is right.
- **A widget is composed by the screen that contains it.** That half it did
  not, even though 028 itself used exactly that pair for `PantallaInscribir` in
  `planes_del_entrenador.dart`.

Corrected with the reason written in the file: the widget entries name the real
composers, and the `citaPuesta` count now runs over **all of `lib/`**, so it does
not depend on which file the caller ends up in. An assertion that the field
still exists was added beside it, or deleting it would make the count pass
empty.

**With that, the gate passes 6 of 6**: all five mechanisms have both ends.
Counting F12, this gate carried **two** separate instances of the mistake it
exists to find. Two features running, so the pattern is not an incident: a gate
is written from a belief about where code lives, and that belief is the thing
most worth measuring.

**Dart: 4334 passing, 1 skipped**, up from 4323.

---

## F16 — The bench found three things, and only one of them was a screen defect

The screen bench earned its place again. Giving it the five new screens
surfaced, in order:

1. **A real defect in the refunds list.** The sentence explaining that refunds
   happen in the gateway was **inside the per-request loop**, repeated once per
   refund owed. Besides being noise, two identical `const Text` widgets **are
   the same widget**, so the bench's own measurement broke on it. One symptom,
   two problems. The sentence now appears once, above the list.

2. **A limit in the instrument, twice.** Both `el_estado_de_las_pantallas` and
   `tamano_de_letra` did `tester.element(find.byWidget(texto))`, and `byWidget`
   matches by identity — so **any screen with two buttons that say the same
   thing** (a list, in other words) failed with «Bad state: Too many elements».
   That is not a defect in the screen; it is the instrument unable to measure
   it. Both now walk **elements**, which also carry the context the inherited
   style needs, so it is more direct as well. This is 022's precedent: fixing
   the instrument is how it earns its keep.

3. **A guard coupled to list order, which is worth naming even though nothing
   broke in the end.** `area_pulsable_test.dart` measures
   `pantallasDeLaApp().first`, so inserting a text-only screen at the top of the
   list made it fail — the notice legitimately has nothing tappable. The new
   screens were moved to the end, with the reason written in the file, and that
   guard was left alone. **But a guarantee that depends on where a line is
   inserted is not a guarantee**: the next feature that adds a screen at the top
   will meet this again. Not fixed here because it is outside this feature and
   changing someone else's guard to suit mine is how guards get loosened.

**Bench count: 35 → 40.** The lock was updated with the reason, as 028 did for
its six.

**Dart: 4424 passing, 1 skipped.**

---

## F17 — Two tasks rested on premises that measuring contradicted

### T050: the refund request is created by the SERVER, not by her

T050 asked for rules where **she creates her own request** and cannot create
another family's. Building it showed that cannot be right: **FR-015c requires
the request to identify WHICH PAYMENT**, and a client able to write there could
name any reference, another family's included. The only party that knows a
payment was orphaned is the webhook.

So the record is created through the admin SDK when the race is detected, and
the rules read: she reads hers, another family does not, the coach reads his
community's, and **create, update and delete are all closed**. The suite
asserts the stronger version of what T050 wanted — not «she may create only
hers» but **«no client creates one at all»** — and both axes still vary, in both
directions. Deleting is closed too: a deleted request is the fastest way for a
refund to stop being owed without having been made.

### T060: `devolverElDinero` already had a caller

T060 said to give it its **first** caller. It has one, and it is wired:
`_noPudeAsistir` in `hub.dart` → `alNoPoderAsistir` → the button
`no-pude-asistir-${cita.id}` in `horas_del_entrenador.dart:163`. The claim that
it was dead is **wrong**, and nothing was added.

What is true is narrower and more interesting: **the caller was live and
unreachable**. The button only renders for an appointment that exists, and
until this feature **no appointment could ever exist** — the create was
reachable by rule and nothing in `lib/` ever called `confirmarLaCita`. So 022's
own D2 case, the coach refunding for his own absence, was a complete path whose
first step could never happen.

**This feature does not give it a caller; it gives it a world where its caller
can fire.** That is the same shape as the feature itself, and worth saying
precisely rather than restating the task's wording.

---

## F18 — The twelve controls: all twelve fire, and three of them only after being fixed

Every control was seeded, **its mutation confirmed with `git diff --stat`
before any «did not fire» was accepted**, and the file restored with `cp` from
the scratchpad, never `git checkout --`.

| # | Mutation | Fired? | What fell |
|---|---|---|---|
| 1 | read `partes[1]` as the tier again | **yes** | «una cita se reconoce por partes[1]» **and «produce UNA cita»** |
| 2 | remove the hour-free check | **yes** | both race cells, and «NINGUNA cita en conflicto» |
| 3 | remove the hold gate | **yes** | Table 2's whole bottom row |
| 4 | remove the liveness check | **yes** | the lapsed cell and both I21 assertions |
| 5 | **restore** the client create | **yes** | including **T012's inverted assertion** |
| 6 | **restore** the client confirm | **yes** | including **the second inverted assertion** |
| 7 | remove the already-reserved refusal | **yes** | FR-014b and the character-by-character wording |
| 8 | remove the read rule | **yes** | **both positives** of FR-013 |
| 9 | delete the writer of `miCita` | **yes, after a failed mutation** | the gate's reader count |
| 10 | make the notice read another source | **yes, after the test was strengthened** | the accessor assertion |
| 11 | drop the carried transaction | **yes, after the test was fixed** | «la cita nueva CITA la transacción» |
| 12 | **add** a second appointment creator | **yes** | the creator count |

### Control 1 fired for the RIGHT reason, which was not guaranteed

The prediction warned it would fire for the wrong one: re-reading `partes[1]`
as the tier makes the grant **throw**, which can look like the appointment
branch failing when it is the old defect returning. **The assertion that fell
names the appointment that was not created** («la cita pagada no se creo»),
which is what makes it a measurement rather than a coincidence. The race suite
stayed green, correctly: it calls `crearLaCitaPagada` directly and never
decodes a reference.

### Control 8 shows why the positive has to sit beside the negative

What fell was **both positives** — she reads hers, the coach reads his
community's. The negative stayed green, because against a collection with no
rule **everything** is denied. A suite with only the negative would have reported
this control as firing nothing while FR-013 was gone.

### Control 9: the first mutation was a FAILED MEASUREMENT

Disabling the writer with `if (… && false)` left the text `citaPuesta:` in the
file, so the gate's reader count still found it — **the mutation went in and did
not remove what was being measured**. Exactly 028's lesson, in a new shape:
there the anchor never landed; here it landed and changed nothing that mattered.
Re-run by **deleting** the call: the gate fires.

**And the reload test stayed green either way**, which is worth stating plainly:
it drives a test-local helper, not `hub.dart`'s own load path, so it is blind to
the real writer. The gate is the only thing holding that property. Defeating it
properly would need a UI test that drives the hub's own load, which is out of
this feature's scope and is recorded here rather than quietly assumed.

### Control 10 was predicted not to fire, did not fire, and said WHY

The walk counts readers by **name**, so a surface receiving
`horaQueSePerdio: null` still satisfies it: the parameter is named correctly and
the value comes from nowhere. That is more than the prediction knew, and it
named its own fix — assert the **accessor**, that each surface passes
`estado.<campo>`. Added, and the control then fires. The prediction said two
surfaces agree by luck as easily as by design; the measurement showed the
counter could not tell the difference.

### Control 11 exposed a test that did not test the product

It did not fire because `no_se_cobra_dos_veces.test.js` **reimplemented the
transaction** and asserted against its own copy — it would have stayed green with
the production code broken. That is 020's «built and not wired» and 028's gate
inside an `onCall` that no test could reach, both at once, **in a test I wrote in
this feature after already applying that lesson once** to the hold gate.

Fixed by extracting `usarElPagoAprobadoEnOtraHora` out of the `onCall` and
calling it. The control then fires.

### What the measurement changed about the code

Three files, all strengthenings and no reversals: the extracted helper, the test
that now calls production, and the accessor assertion. **None of the twelve
found a product defect** — the three failures were all in what was doing the
measuring, which is the same thing 019 found and the reason the phase exists.

---

## F19 — The final accounting, and the two counts the prediction got wrong

| Suite | Baseline (T001, run) | Final (run) | Move |
|---|---|---|---|
| `flutter analyze` | **clean** | **clean** | — |
| `flutter test` | **4323 passing, 1 skipped** | **4440 passing, 1 skipped** | **+117** |
| Firestore rules | **433 / 433 / 0** | **454 / 454 / 0** | **+21** |
| Functions | **232 / 232 / 0** | **259 / 259 / 0** | **+27** |
| Storage | **17** | **17** | **unmoved** |
| Screen bench | **35** | **40** | **+5** |
| Real `onSchedule(` | **1** | **1** | **unmoved** |

**Storage did not move and no second scheduled job exists**, which were the two
hard stops. The lock at `cancelar_y_vencer_test.dart:290` is **still green and
was never edited**.

### The rules rose for FOUR reasons, not the three the plan predicted

Predicted: her own appointment readable with its negative, the client `create`
closing, the client confirm closing. The fourth is **the refund request's own
rules** — read for her and for her coach, every write closed.

**Investigated, as the rule requires, rather than written down as a number.**
The plan itself put that record in this feature (D2, FR-015c) and left «where it
lives» to the plan; what it did not do is carry it into the counting
prediction. So the prediction **undercounted its own design** — it is not an
unexplained movement, and nothing about the fourth reason is outside what the
feature was asked to build. Saying «three» here would have meant quietly
redefining the check to fit the result.

### The functions rose for SIX reasons, not four

Predicted four: deciding what was bought, creating the appointment on approval,
the new callable with its hold gate, and idempotency. The other two:

5. **The race's two ways out** — no appointment in conflict, the orphaned
   payment recorded, and **no second charge** when she books another time
   (FR-015b).
6. **The single-creator source walk**, which is control 12's assertion and had
   to exist before control 12 could be run at all.

Both were in the plan's design and neither was in its count. Same shape as the
rules: **the prediction was narrower than the feature it predicted.** The useful
lesson is not that the numbers moved but that *«N reasons and only N»* has to be
derived from the task list, not written once at plan time — a prediction that
cannot be met by the work it describes stops being a check and becomes noise the
next feature learns to wave through.

### What held exactly as predicted

- **Storage unmoved** — this feature never touched the bucket.
- **One scheduled job**, its lock green and unedited.
- **FR-020 in substance**: no subscription assertion, fixture or expectation
  changed. See F20 for the one mechanical exception and why it is not a
  loophole.

---

## F20 — FR-020 does not come out mechanically clean, and that is reported rather than redefined

T065 asked for `git diff --stat` over the **subscription** suites to come out
**empty**. It does not. One file moved:

```
test/ui/suscripcion/el_camino_de_quien_paga_test.dart | 29 ++++++++++++++++++++++
```

**29 insertions, 0 deletions** — verified with `git diff --numstat`, not read off
the `--stat` summary.

### What the 29 lines are

The four port members this feature added, as **throwing stubs**, because that
file holds one of the fourteen `implements OperacionesDelServidor` doubles and
**Dart will not compile a class that does not implement its interface**. No
assertion, fixture, expectation or helper in that file changed. The stubs throw
rather than returning a plausible payment, for the reason written beside them:
a double that faked one would let a test believe it was paying while nothing
paid — *the exact shape this feature exists to repair.*

### Why this is reported and not waved through

FR-020's intent — **the existing subscription path passes without its suites
being edited** — holds: nothing that decides whether a subscription test passes
was touched. But the check as written is mechanical on purpose, and **the honest
report is that the mechanical check fails**, with the diff shown, rather than
narrowing «empty» to mean «empty of assertions» after seeing the result.

The underlying tension is real and worth naming for the next feature: **a port
with fourteen hand-written doubles cannot gain a member without touching
fourteen test files.** So «the subscription suites are never edited» is not
actually achievable while any of them doubles the server port, and a requirement
that the work cannot satisfy will be waved through sooner or later. Either the
requirement should exempt interface-conformance stubs explicitly, or the doubles
should come from one shared base — and that is a decision for a feature, not a
thing to settle quietly here.
