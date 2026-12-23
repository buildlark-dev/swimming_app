# Research: Subscription and payment (feature 020)

**Date**: 2026-12-23 · **Branch**: `020-suscripcion` · **Base**: `main` at 7b2951e

---

## Baseline, measured rather than remembered

| | Value |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 3793 passing, 1 skipped |
| Firestore rules | 287 |
| Storage rules (feature 019) | 17 |
| Rules total (`npm test` in `firebase/`) | 304 |
| Functions (`npm test` in `firebase/functions/`) | 125 |

---

## Finding 1 — Wompi has no native recurring billing, and that decides the architecture

**This is the finding this research phase existed to produce.** The spec assumed
"an integrated gateway with webhooks, retries and automatic renewal, through
Wompi". Automatic renewal turns out not to be something Wompi does.

Read from Wompi's own documentation (Spanish; three of the five pages wanted
returned HTTP 403 and linked same-site pages were read instead):

> "Al tener disponible un id de una fuente de pago, podrás usarlo para hacer
> cargos a tus usuarios sin necesidad de que ellos intervengan directamente en
> cada ocasión."
> — [Fuentes de pago](https://docs.wompi.co/docs/colombia/fuentes-de-pago/)

That sentence is about the **payer** not intervening. It is not about Wompi
charging on a schedule. The documented flow is: tokenise the card → create a
payment source from the server with the private key → **create a transaction
yourself**, each time, passing `payment_source_id`. There is no subscription
object, no billing cycle and no scheduler anywhere in the documentation read.

Confirmed from a second direction: third-party integrations build the schedule
themselves — one public implementation uses a Cloudflare Workers cron to charge
stored payment sources, and Treli sells "débito automático" on top of Wompi
precisely as a service Wompi does not provide.

**What follows, and it is the largest consequence in this feature**: see
Decision D4. "Automatic renewal" means *this project* charges, every month,
with nobody present.

### What else the documentation settled

| Question | Answer | Source |
|---|---|---|
| Event names | `transaction.updated`, `nequi_token.updated`, `bancolombia_transfer_token.updated`; the list may grow | [Eventos](https://docs.wompi.co/docs/colombia/eventos/) |
| Identifying fields | `data.transaction.id`, `data.transaction.status`, plus `amount_in_cents`, `reference`, `payment_source_id` | Eventos |
| Environment marker | `environment`: `"test"` in Sandbox, `"prod"` in production | Eventos |
| Signature header | `X-Event-Checksum`, same value also at `signature.checksum` | Eventos |
| Signature formula | `SHA256(values of the fields named in signature.properties, in order, read from data + timestamp + events secret)`, no separator documented | Eventos |
| Which secret | A dedicated **events secret** (`test_events_` / `prod_events_`), distinct from the private key and from the integrity secret. The events page does not mention the integrity secret at all | Eventos |
| **Event id** | **None documented.** No field identifies an event; `timestamp` and `sent_at` exist but the docs do not say a retry keeps either | Eventos |
| Retries | Up to 3 over 24 hours on any non-200: at ~30 minutes, ~3 hours, ~24 hours. The response body is ignored | Eventos |
| Declines | Status `DECLINED`, reported through `transaction.updated`. **No automatic retry of a charge is documented**; the documented retry is payer-initiated, within 3 minutes, sharing the reference | [Reintento de pago](https://docs.wompi.co/docs/colombia/reintento-de-pago/) |
| Statuses | `PENDING` while in progress; final: `APPROVED`, `DECLINED`, `VOIDED` (cards), `ERROR`. **How long a transaction may stay `PENDING` is not stated** | [Seguimiento](https://docs.wompi.co/docs/colombia/seguimiento-de-transacciones/) |
| Sandbox | Yes. `https://sandbox.wompi.co/v1`; keys `pub_test_`, `prv_test_`, `test_events_`, `test_integrity_`. Published test cards: **4242 4242 4242 4242** approves, **4111 1111 1111 1111** declines, anything else errors | [Ambientes y llaves](https://docs.wompi.co/docs/colombia/ambientes-y-llaves/), [Datos de prueba](https://docs.wompi.co/docs/colombia/datos-de-prueba-en-sandbox/) |

### Two gaps worth carrying forward rather than guessing at

1. **No event id** means idempotency cannot be built the obvious way. See D5.
2. **No published card-on-file test flow.** The sandbox publishes cards for
   single transactions; nothing documents testing a stored payment source being
   charged again. So the renewal path cannot be proved end to end against the
   sandbox from the documentation alone, and the implementation must not
   pretend otherwise. Named and deferred to the shared walkthrough of 019–022.

---

## Finding 2 — The free tier's limits already have three homes

Measured on the code, not inferred:

| Constant | File | Value |
|---|---|---|
| `estructurasQueHacenFalta` | `lib/dominio/demostracion/catalogo_de_demostracion.dart:19` | 3 |
| `diasDeUnMesDeDemostracion` | `lib/dominio/demostracion/mes_de_demostracion.dart:24` | 28 |
| `diasDeAvisoAntesDeVencer` | `lib/dominio/demostracion/mes_de_demostracion.dart:27` | 7 |
| `microciclosDeUnMes` | `lib/dominio/demostracion/armar_el_mes.dart:56` | derived from the first |

See Decision D1.

---

## Finding 3 — Two precedents exist and neither is reinvented

**Atomic writes under contention.** Feature 013 already settled a two-writes-or-
none problem with `db.runTransaction` (`firebase/functions/src/demostracion.ts:262`),
and its test says why it is tested against the emulator rather than a double:
*"una transacción que no es atómica se comporta igual que una que sí lo es
hasta el día que falla a la mitad"*. The Premium cap is the same shape. See D7.

**Server clocks.** `FieldValue.serverTimestamp()` is already how this project
refuses to trust a device's clock, and
`test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` is the
lock that keeps the knowledge of `Timestamp` in one file — written because the
010 walkthrough found every travelled record unreadable on a Pixel 7. FR-022 is
satisfied by that existing mechanism, not by a new one. See D2.

---

## Decisions

### D1 — The four free-tier constants move into the single source of truth

The declarations move; feature 013's files import them.

**Why moving rather than re-exporting.** An index that re-exports three
declarations is a directory, and a directory of truths is still three truths:
the next person adding a free-tier limit would add it beside its feature, the
index would fall behind, and nothing would notice. "Defined in one single source
of truth" means the declaration lives there.

**What it costs, said plainly.** This edits production code of a merged feature
for a reason that is not about that feature. It is mechanical — a declaration
moves and an import appears — and feature 013's tests are the net. The gate for
this feature is built on exactly this (see the Gate section).

**The ambiguous one is recorded.** `diasDeUnMesDeDemostracion = 28` is both a
free-tier limit and a fact about how a demo month is built. It moves, and a
comment at the new site records the ambiguity so that nobody moves it back
"where it belongs" in six months.

**The lock.** A test reads `lib/` and fails if any free-tier limit, price,
quota or cap is declared outside the single source. Modelled on feature 019's
locks, with 019's lesson applied to itself: before trusting it, break something
on purpose and confirm it fires, because a matcher that matches nothing looks
exactly like a file with nothing wrong in it.

### D2 — The monthly quota is derived, never reset. No scheduled job for it.

"How many videos are left this month" is answered at the moment of asking: the
tier's quota minus what has been counted inside the current period. Nothing
resets, exactly as feature 019's expiry closes by comparing dates with nothing
running.

The period is the subscription's own, not the calendar month (spec assumption).
All comparisons use server time through `FieldValue.serverTimestamp()`, so
FR-022 holds through the mechanism the project already has: changing a phone's
date changes nothing.

### D3 — A spent month is recorded separately from the video, in the same transaction

**The question**: derive the count from feature 019's video documents, or write
it down?

**Derived loses, and here is the case that decides it.** Feature 019's deletion
destroys. If the count were derived from video documents, destroying a video
the coach had already watched would hand back a quota she had already spent —
one deletion, one free video, repeatable.

So a spent month is its own record: one document per counted video, carrying
the swimmer, the period and the video's id. **It survives the video's
destruction**, which is the whole point.

**This is not a second home for one fact; it is one home each for two facts.**
The video document says a video exists. The quota record says a month was
spent. Destroying the first must not undo the second, and that is only possible
if they are different records.

**What it costs**: an extra write, and two records that could disagree if one
of them failed. Both are Firestore documents, so they are written in **one
transaction** — the 013 shape again. If either fails neither exists, and
feature 019's FR-013 already forbids reporting an upload as succeeded when it
is not known to have succeeded.

**And the count never reads the bucket**, which was already feature 019's rule:
Firestore is the only authority on whether a video exists.

### D4 — Automatic renewal needs the project's first scheduled job, and it is unavoidable

The project has none. Feature 013 deliberately avoided depending on one, with
its reason written. Feature 019 avoided one again by making expiry close
through a date comparison. **This feature cannot.**

The argument, from Finding 1: Wompi does not charge on a schedule. A charge
happens because this project asks for it. A date comparison can tell you a
charge is *due* — it cannot move money. Something has to run.

**What 013's reason does and does not cover.** It was about not depending on a
job to answer a question about state. That still holds and D2 honours it. It
was never about initiating an outbound action, and no amount of comparing dates
initiates one.

**One job, not two.** FR-024's warning before each renewal needs the same
property — nobody is present — so it rides the same scheduled job rather than
getting its own. A warning computed only when she opens the app is not a
warning; it is a sign seen by whoever was already looking.

**What is honestly not covered.** If the job does not run, nobody is charged
and nobody is warned. That is a *failure to collect*, not a failure that costs
a family money, and it is the right way round. The opposite design — charging
from a client, or charging speculatively ahead of time — could take money
nobody authorised.

### D5 — Idempotency keys on the transaction, because Wompi documents no event id

Wompi retries up to three times on any non-200 and publishes no event
identifier. So the receiver cannot be idempotent on the event; it must be
idempotent on **what the event says happened**: a Wompi transaction id together
with the status it reached.

Processing `transaction.updated` for a transaction already recorded at that
status is a no-op that still answers 200 — because answering anything else
makes Wompi retry an event that was handled correctly.

**The retry schedule is why this matters more than it looks**: 30 minutes, 3
hours, 24 hours. A webhook that double-credits on retry would hand out up to
four periods for one payment, and the second one would arrive half an hour
later, long after anybody was watching.

### D6 — The signature is verified from each event's own `signature.properties`

Not from a hardcoded field list. The documentation warns the list can change,
so the hash is built by reading the named properties out of `data` in the order
given, appending the integer `timestamp`, then the **events secret** — which is
a different secret from both the private key and the integrity secret.

An event whose checksum does not match is ignored. It is an untrusted request
until that check passes: anyone can post to a public endpoint claiming a
payment succeeded, and the difference between a paid subscription and a free
one is this comparison.

The comparison is constant-time, and the secret is server-side only (FR-010).

### D7 — The cap is a counter under a transaction, and 50 lives in one place

The 013 shape: read the count of taken places and write the new subscription in
one `runTransaction`, so two guardians paying for the last place within seconds
cannot both get it.

**Standing, not per month** (D1 of the spec): it counts places taken, so a
place frees when a subscription ends, not when a month turns.

**Fifty appears exactly once**, in the single source of truth. No screen, rule
or count may carry it. The coach lowered it from 100 to 50 within a day of
giving it, which is the argument: the next change must cost one line.

**Lowering it never ejects anyone** (FR-015). The cap gates new sales only; an
active subscription renews even when the count is over a newly lowered cap, and
places come back as subscriptions end.

### D8 — The subscription lives at `suscripciones/{nadadorId}`, and no client writes it

One document per swimmer. Read by her, read by her coach through the existing
`esDeMiComunidad` predicate — **no seventh way of asking** — and written only
by the server.

**No rule may let a client grant itself a tier.** That is the single most
valuable write in the system, so `allow write: if false` for every client and
every path, with the server reaching it through admin credentials, which do not
pass through rules at all.

It never carries `comunidadId`. Membership has one home in `nadadores/{id}`,
feature 012 owns it, and feature 019 already paid the cost of saying so.

### D9 — The guardian without an account pays through a public callable

The `canjear` shape, reused rather than reinvented: a public `onCall` reached
with a single-use token sent to the guardian, because the person paying is not
a user. Feature 004 settled that a guardian has no account; this does not
settle it again.

### D10 — The seam with 021 is the quota and the cap, both already in the single source

Feature 021 builds the calendar with its single slot and the booking. This
feature defines how many meetings a tier includes and how many places Premium
has. Nothing in 021 needs to undo anything here, and this feature builds no
calendar.

---

## What the rules will do, stated in advance

Firestore's count **rises from 287**, for three reasons and no others:

1. The new `suscripciones` collection: who may read it, and that no client may
   write it.
2. The new spent-month records: readable by her and by her coach, writable by
   nobody from a client.
3. The cap counter: readable, never client-writable.

**A movement for any other reason is a reason to stop and find out, not a
number to write down.**

---

## Measurement, and what it has to carry this time

The measurement phase is its own phase. Feature 019 finished teaching the
expensive lesson and this plan budgets for it: **three of its twelve controls
did not fire, and all three were blind tests rather than wrong code.** The
worst was a rule distinction written, commented since feature 010 and carried
through a refusal being lifted, which collapsed with 301 tests still green
because nothing had ever sent the document shape it guarded against.

So this plan predicts the same for everything structural here — signature
verification, idempotency, the cap — and budgets **writing locks that read the
source** rather than explaining them. It also budgets a control needing its
rare case seeded before it can be measured at all, the way 019's control 6
needed real bytes in the bucket before destroying could be told apart from
unlinking.

**And measurement carries more weight than usual.** Until feature 027 each
feature closed with its own walkthrough and three in a row found something the
tests did not. The coach decided on 2026-12-22 to go straight through 019–022
and walk once at the end; 019 already closed that way. What a walkthrough
usually caught must be caught here by the controls, or by nobody.

Two things are named as **not provable here** and deferred to that shared
walkthrough: that a stored payment source can actually be charged again (no
card-on-file test flow is published), and that the scheduled job runs on time
in production.

---

## What was measured during implementation

Appended as the controls ran. A control that did not fire is recorded here
**as not measured, with its reason** — never marked done quietly.

### The baseline, confirmed by running it

On `9d8a7c3`: `flutter analyze` clean, `flutter test` **3793 passing and 1
skipped**, rules **304** (Firestore 287 + Storage 17), functions **125**.
Matches what the plan assumed; nothing drifted while the documents were
written.

### The gate fired, and corrected its own prediction

`test/dominio/suscripcion/los_limites_del_gratuito_tienen_una_casa_test.dart`
failed **on its own assertion**, inside code that already existed, having first
passed the anti-vacuum guard — so it genuinely read `lib/` rather than finding
nothing and calling that tidy:

```
Expected: an object with length of <1>
  Actual: Set:['lib/dominio/demostracion/catalogo_de_demostracion.dart',
                'lib/dominio/demostracion/mes_de_demostracion.dart']
   Which: has length of <2>
```

**Two files, not the three `tasks.md` predicted.** The difference is worth
keeping rather than quietly correcting: `armar_el_mes.dart` does declare
`microciclosDeUnMes`, but it **derives** it from the month's length instead of
writing a number. A derivation is not a second home for a fact — it cannot
exist without the first — and the gate deliberately does not count it. The task
list had counted it, which is exactly the kind of thing a measurement is for.

The other two free-tier limits share `mes_de_demostracion.dart`, so there are
three declarations across two files. The assertion is about **files**, because
the constitution's requirement is one home, not one line.

### Moving feature 013's constants: what it actually cost

Three constants moved into `lib/dominio/suscripcion/niveles.dart`. The cost was
not the move — it was the fan-out, which is the point of the gate:

**Eight files reached those constants by re-export** and needed the new import:
`armar_el_mes.dart`, `lib/ui/generacion/catalogo_de_demostracion.dart`,
`lib/ui/nadador/elegir_el_mes.dart`, and five test files. Three of them are
production code of a merged feature, edited for a reason that is not about that
feature.

**Four test files then had their feature 013 import removed**, because it
existed only to reach a constant. That is worth noting rather than tidying
away: four of 013's own tests depended on its module solely for a number, which
is what a shared limit declared beside its first use looks like from the
outside.

**No feature 013 test was weakened.** `flutter test` went from 3793 passing and
1 skipped to **3794 and 1** — the single new test is the gate — with every
inherited assertion still asserting the same thing.

### An existing lock fired on this change, and was made stricter rather than weaker

`test/ui/nadador/sin_pedir_pago_test.dart` failed. It reads the demo-month
screen's source and forbids the word `suscrip`, and the new import's path
contains it.

**It did exactly what it was written to do**: it asked why that screen names a
subscription. The answer is that it reads how long the free month lasts, which
the constitution requires to be declared beside the prices, and reading a
free-tier limit is the opposite of asking for payment.

Excluding import lines outright would have weakened it, so the fix pairs that
exclusion with a **stricter** assertion over the imports themselves: from
`suscripcion/` only the single source of truth is admitted, **by name**. A
gateway client or anything that can charge is now caught by name rather than by
the accident of containing `suscrip`. The test's own comment carries the
reason, so the next person reads why before loosening it further.

### The rules moved for a fourth reason, and it is a defect in feature 019

The plan said Firestore's 287 would rise for three reasons and no others, and
that **a movement for any other reason is a reason to stop and find out**. One
appeared, so this is the finding.

**Feature 019 has no Firestore rule for its `videos` collection.**
`lib/datos/video/video_en_storage.dart` writes `videos/{id}` from the client,
and `firestore.rules` had no `match /videos` anywhere, so that write fell
through to the closing `allow read, write: if false`. And because the Storage
rule reads that same document to decide whether the bytes may be read, the
effect was total: no document, no video. **The feature was dead in production
with its 304 tests green.**

Why nothing saw it: 019's Storage suite seeds the documents with
`withSecurityRulesDisabled`, which is right for testing who reads them, and its
Firestore suite never tried writing one as a client. It is the same shape 019
found three times in its own twelve controls — a mechanism nothing exercises —
except here it is a mechanism that was **missing**, and nothing missed it.

It was found by asking what permission writes the document that the spent month
has to be written beside (I7). It is fixed here rather than deferred because
020's central invariant has nothing to attach to without it, and the fix is the
rule 019 should have had, not a redesign of how a video is stored.

**And 019's invariant I4 now lives in the rules too.** `vistoEn` goes from
absent to a time once, and the reason written in `lib/dominio/video/video.dart`
is literally this feature: if it could be written twice, 020 would count the
same video twice against the month's quota. Until today that invariant existed
only in the domain, where a client that writes Firestore directly never passes.
The key is asked with `in` rather than `== null`, which is the distinction 019
measured at the very end after nine features of carrying it unexercised.

### T031 was wrong about the spent month, and the asymmetry is the reason

`tasks.md` said all three new collections should be client-unwritable. For the
spent month that would have made **I7 impossible**: feature 019 writes the
video document from the client, and "in the same transaction as the video
document" cannot be satisfied from the server without moving 019's entire
upload path, which is out of scope.

The asymmetry holds up. Writing a subscription **grants** a tier; writing a
spent month **spends** a quota, and nobody benefits from spending their own.
What would do damage is the reverse — un-spending it — so it is created and
never updated or deleted.

**What that does not do, said plainly**: it does not stop a modified client from
skipping the record and uploading an extra video. The quota is derived at the
moment of asking (D2) and enforced in the app, not in the rules; the rules
guarantee only that a spent quota is **never returned**. An extra video is seen
by the coach and expires in 90 days. A returned quota would be infinite and
silent.

### Rule counts after this phase

Firestore **287 → 320**, for four reasons: `suscripciones` (+?), `mesesGastados`,
`cupos`, and the missing `videos` rule. Storage **17, unmoved**. The suites:
`reglas_suscripcion.test.js` 19, `reglas_video_firestore.test.js` 14.

### The single source of truth had a second home the plan never named: the server

D1 resolved the Dart side — feature 013's constants moved in. It did not name
the other half, and the other half is worse: **the server needs the same
figures**. It decides how much to charge and whether a place is left, and
neither may ever come from the client, which could send a price of one peso.
Dart cannot be imported from TypeScript.

Two authored homes would be exactly the defect this project keeps paying for.
So the server's copy is **generated, not written**:
`firebase/functions/tools/generar_niveles.js` reads the Dart and emits
`src/niveles.generado.ts`, and
`firebase/functions/test/niveles_derivados.test.js` regenerates it and compares.
A figure changed in the Dart without regenerating turns that suite red.

That makes the TypeScript a derivation, which is the same relationship
`microciclosDeUnMes` has with the month's length: **a derivation has no figures
of its own, so it has nothing to disagree with.** The Dart lock exempts the
generated file by name with the reason written, and the equality check lives in
the functions suite where node can run it — both halves of the lock, each where
it can execute.

### Wompi's three secrets are three different things

Named apart in the code rather than passed around as "the Wompi key", because
using one where another belongs fails in a way that looks exactly like a bad
signature: the **private key** creates payment sources and transactions, the
**events secret** signs webhooks, the **integrity secret** signs checkout
links. Only the public key is publishable, and it is publishable because it
cannot charge.

### The webhook answers 200 to a forged event too

Deliberate, and worth writing down because it looks wrong. Telling a forger
which checksums were close is information, and Wompi is the only caller whose
retries matter — a non-200 makes it retry. What a forged event does not get is a
subscription.

### FR-022 needed a mechanism the plan had not named either

"The quota cannot be reset by changing the phone's clock" has a hole if the
period a video counted against is a string the device wrote. A tampered clock
writes a different period, and a count that filters on that string sees room
every time.

So the spent month carries **`apuntadoEn: FieldValue.serverTimestamp()`**, and
the count filters on that, not on the device's `periodo`. The window itself is
derived from the subscription's `comienza`, which the server also wrote. Neither
the numerator nor the denominator moves when the clock does. The device's
`periodo` is kept because it makes a record readable when someone looks at it,
and a test asserts the count does **not** trust it.

This reuses the project's existing refusal to trust a device clock rather than
inventing a second mechanism — the same one
`las_fechas_del_servidor_se_normalizan_test.dart` protects, written because
019's walkthrough found every travelled record unreadable on the Pixel 7.

### Three existing locks fired on this phase, and the third found a real defect

1. **`el_video_solo_donde_el_contrato_dice_test.dart`** (019) refused the two
   new screens, which is what it is for: adding video to a screen has to be a
   deliberate act with a name. Both were added with the reason — they state a
   number of videos, they show none.
2. **`sin_pedir_pago_test.dart`** fired earlier, covered above.
3. **The screen bank (A15, feature 016) found a defect of mine.**
   `PantallaNiveles` was a bare column with no scrolling and **overflowed 68
   pixels on a phone**, so the third tier — the one with the cap, the one that
   has to be read whole before paying — sat below the fold with no way to
   reach it. At 200% font it would have been worse.

The third is the one worth keeping. The screen's own tests passed because they
mounted it inside a `ListView` of their own making, which is a place it does not
live. The bank mounted it as what it claims to be — a screen — and it broke
immediately. It is now a `Scaffold` with its own scrolling, the content split
out as `ListaDeNiveles` for embedding, and its tests mount the real screen.

### The figures lock was measured before being trusted (T067)

Planted `static const int precioPlantado = 39900;` in
`lib/ui/suscripcion/cuota_de_video.dart` and ran it. It **fired**, naming the
file and the figure:

```
Actual: ['lib/ui/suscripcion/cuota_de_video.dart: «39900»']
```

Restored with `cp` from a backup rather than `git checkout --`, which would have
taken every uncommitted change with it, and confirmed with `git status` that the
file matches HEAD again.

This mattered: feature 026's equivalent lock needed two passes because a matcher
that matches nothing reads exactly like a clean file. The prices the lock
watches are read **out of the single source**, not copied into the test, so
changing a price keeps the lock watching the new one without anyone updating it
— copying them would have created the second home the lock exists to prevent.

---

## The twelve controls, measured

Each removed the behaviour, ran the named assertion, and is recorded with what
actually fell. **Ten fired. Two taught something, and one of those two is the
most useful result in this feature.**

| # | Removed | Fired | What fell |
|---|---|---|---|
| 1 | The screen reading the source | **partly** | only the two code locks |
| 2 | Re-declared a free-tier limit | yes | the gate, 2 files where 1 is asserted |
| 3 | Let a client write `suscripciones` | yes | rules 6, 7 and 9 |
| 4 | The cap check | yes | 2 of the cap table's cells |
| 5 | The transaction around cap-and-subscription | **after fixing the test** | "2 subscriptions for one place" |
| 6 | Signature verification | yes | 6 of the 7 signature assertions |
| 7 | Idempotency on transaction-and-status | yes | the repeated-event assertion |
| 8 | Order protection | yes | the late-PENDING assertion |
| 9 | The spent-month record (derived instead) | yes | 3 assertions |
| 10 | The batch around video-and-spent-month | yes, by a lock | the source lock |
| 11 | `comunidadId` written into the subscription | **partly** | only the lock |
| 12 | Read-only on lapse (blocked instead) | yes | the character-by-character text |

### Control 5: the prediction was right, and the remedy was the prescribed one

Removing the transaction — same reads, same writes, same order, no atomicity —
left **all 157 tests green**. Feature 013 had written down why: *a transaction
that is not atomic behaves exactly like one that is until the day it fails
halfway.*

The race was not real. Two `await`s from the same process serialise enough that
the second read sees the first write, so the two payments never overlapped. The
task said what to do: **seed the race, and fix the test, not the control.** With
**eight** concurrent payments for one free place, the non-transactional version
oversold immediately — *"hay 2 suscripciones Premium para una sola plaza"* — and
the transactional one still sells exactly one.

### Control 1: the behavioural price tests are blind to a correct hardcode

Replacing `pesos(nivel.precioEn(ciclo))` with hand-written strings carrying
**today's correct prices** left all nine behavioural assertions green. Of course
it did: they compare the screen against the source, and the hardcode agreed with
the source on the day it was written.

What fired were the two locks that read the code — the figures lock naming three
files and figures, and the screen's own no-handwritten-digits assertion.

**That is the answer to why both halves exist.** SC-002 alone would have passed
a screen frozen at today's prices right up to the first price change. The
measurement found the blind spot rather than the bug, which is what a
measurement is for.

### Control 11: a screen cannot see a server-side membership write

Writing `comunidadId` into the subscription fired the lock and left the screen
assertion green — correctly, because the screen never reads that field. Recorded
rather than smoothed over: **FR-026's screen half and its data half are two
different assertions**, and only the lock covers the data.

### Control 10: measured by a lock, which measures less than execution

The batch's removal is caught by a source lock, not by running it.
`cloud_firestore` needs platform channels and does not run under `flutter test`,
which is the project's standing reason for reading the source instead. The lock
asserts one `batch()` and exactly one `commit()`, and it does **less** than the
emulator would. Said here rather than implied, the way 019's control 9 was.

### What stayed green on purpose

Control 6's positive counterpart — a genuinely signed event is still accepted —
stayed green while the six forged-event assertions fell. A verifier that refused
everything would have left all six green, which is why that assertion exists and
why it is the first one in the file.
