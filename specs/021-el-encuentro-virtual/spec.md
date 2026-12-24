# Feature Specification: The Virtual Meeting

**Feature**: 021 — Premium's live half: one slot a month, booked and held
**Branch**: `021-encuentro` (cut from `main` at `1a94daa`, the merge of PR 40)
**Created**: 2026-12-24
**Status**: Clarified 2026-12-24 — D1, D2 and D3 answered; D4 is a scoping call for the plan
**Input**: Premium sells one virtual meeting a month. Nothing delivers one.

## Why this feature is not optional

Feature 020 shipped a Premium tier that charges ₱129.900 a month for, among other
things, **one virtual meeting**. The constitution's principle VI names that
meeting explicitly as part of what Premium covers: *«un encuentro virtual para
socializar planes, resolver dudas sobre los entrenamientos e interactuar con la
deportista»*.

Measured on `main` (`1a94daa`) on 2026-12-24: **nothing in the product can book,
hold, count or deliver one.** A family paying for Premium today is paying for
something the app has no way to give.

This is the same shape of defect feature 019b spent a whole cycle correcting —
something built that reaches only one of its two ends — and like those four, it
is in merged code.

## Two loose ends, measured on main (1a94daa) on 2026-12-24

Both were measured, not recalled. Both are 020's.

### 1. Premium sells a meeting and nothing delivers one

`encuentrosAlMes` lives in the single source of truth
(`lib/dominio/suscripcion/niveles.dart:66`) under a comment that says, in so many
words, that it **is the seam with 021**. It is `1` for Premium and `0` for the
other two tiers.

Its only consumer in the entire project is
`lib/ui/suscripcion/pantalla_niveles.dart:219`, which **displays** it. There is no
booking, no slot, no hold, no count and no record of a meeting having happened.

### 2. The cap is enforced at the till and never shown on the shelf

> **Corrected 2026-12-24, during planning.** This section first said the cap is
> never counted and that Premium can be sold past it. **That was wrong**, and the
> correction is recorded rather than quietly applied, because the reasoning that
> produced it — four unwired interface layers looking exactly like 019b's defect —
> is the reasoning that will produce the next wrong conclusion. See research.md,
> Finding 1.

`plazas: 50` and `tieneCupo` are in the single source of truth.
`plazasOcupadas` is threaded through **four** layers of interface —
`pantalla_ajustes.dart:84`, `pagina_de_pago.dart:37`, `pantalla_niveles.dart:63`
and the tier card — and **nobody ever supplies it**. Neither the hub nor
`main.dart` passes it, so it is always null.

The getter that decides whether a tier is full
(`pantalla_niveles.dart:176`) returns false when it is null, and its written
reason is sound: *«cerrar la venta por un dato que no se tiene sería tan
inventado como abrirla»*.

**The cap itself is real.** Measured in `firebase/functions/src/suscripcion.ts`
(lines 180–197): granting a subscription reads `cupos/{nivel}.ocupadas` inside a
transaction, compares it against `plazas` from the single source of truth, and
refuses with `cupoLleno`. The refusal reaches the family —
`operaciones.dart:600` maps it, `pagina_de_pago.dart:79` renders it — and FR-015
of 020 is honoured in the same place, because the check is skipped on renewal.
The 020 function suite seeds eight concurrent grants against a nearly-full cap
for exactly this reason.

**What is actually missing is the disclosure.** Nobody reads `cupos/` from the
client — zero references in `lib/`, measured with grep — so no screen ever says
how many places remain. A family learns Premium is full only after choosing it
and arriving at the payment page. Principle VI requires that what a tier includes
be shown complete *before* payment details are asked for, and that a tier cannot
be bought at all is the most complete thing there is to say about it.

So the defect is narrower than it first looked and still real: the cap is
defended at the till and never shown on the shelf. **D4** below asks whether
showing it belongs here.

## What already works and MUST NOT be rebuilt

- **The single source of truth** for prices, quotas and caps
  (`lib/dominio/suscripcion/niveles.dart`). 020 made it absorb four constants
  that 013 had spread across three files. The cap of fifty, the meeting quota and
  the video quota all live here and nowhere else, with a lock that reads `lib/`
  and fails if any of them is hardcoded elsewhere.
- **The whole subscription**: two paid tiers, the free demonstration month, the
  charge, the renewal, the warning before it and cancellation.
- **The video quota count**. `contarMesesGastados`
  (`lib/datos/suscripcion/meses_gastados.dart`) is its only home and
  `VideoEnStorage.cuantosGastoEn` delegates to it. The period comes from the
  **upload**, not the viewing (I8).
- **The one scheduled job** 020 built, with its lock against a second.
- **The entire video path**, which 019b closed on 2026-12-24: five mechanisms,
  each with both of its ends, and a gate that walks `lib/` and proves it.

## What the roadmap says, and one thing it gets wrong

The roadmap's own entry sizes this feature correctly and attributes it wrongly:

> It is sized by the concern principle VIII states for reads: the binding limit
> here is not operations per day, it is one person's week.

**Principle VIII is Control de Carga Interna** — RPE, internal versus external
load, pain reports. It says nothing about reads, and neither does any other
principle; there are eight and none of them mentions operations per day. Measured
by reading the file, not recalled.

The substance of the sentence is right and stands without that support. Its
actual anchor is **principle VI**: *«Un nivel cuya entrega consume horas del
entrenador DEBE tener cupo limitado, y el cupo DEBE ser real.»* That is a stronger
footing than the one the roadmap cited, because it is a requirement rather than a
concern. The roadmap line should be corrected in a commit of its own, not inside
this feature's work.

## Law 1581 here, measured rather than assumed

A virtual meeting is a live video call with a minor. The question is whether the
guardian's verifiable consent is required for it, and if so, which scope covers
it.

**Measured**: `Alcance` (`lib/dominio/consentimiento/consentimiento.dart:23`) has
exactly **two** values — `datosDeEntrenamiento` and `video`. Neither is named for
a live call. The enum's own comment explains why video was modelled years ahead:
*«descubrirlo después obligaría a volver a pedirle el consentimiento a todas las
familias»*.

So the honest position is that this was **not** modelled ahead. **D3 settled it on
2026-12-24: no new scope, because nothing is recorded.**

What that rests on is a single fact, and the fact is therefore a requirement
rather than an observation: the product records nothing and keeps nothing
(FR-024). It is also bounded, because D1 put the room in the coach's own tool —
see *What D3 turns into a requirement, once D1 is read beside it*.

One reading was measured and rejected as dishonest rather than merely wrong:
stretching `video` to cover a live call. What a family authorises under that scope
is, in the product's own words to them, *«que se grabe y se guarde el entrenamiento
de su hija»* — recorded, stored, and a training session. A live call is none of
the three.

## Clarifications

### Session 2026-12-24

- Q: What is the meeting held on, and who provides the room? → A: The coach pastes his own link on each slot — one link per slot, not a standing room. No dependency and no credentials.
- Q: If a swimmer books and does not appear, is the month's meeting spent? → A: She may release the slot up to a cutoff without spending it; a no-show past the cutoff spends it.
- Q: How long before the meeting may she release the slot? → A: 12 hours.
- Q: Does a live video call with a minor need its own consent scope? → A: No new scope. Nothing is recorded or stored, so there is no new processing of personal data; `Alcance` keeps its two values.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A Premium family books the month's meeting (Priority: P1)

A swimmer on Premium, or her guardian, opens the app, sees that this month's
meeting is available, and books the one slot that is offered. The app holds it:
nobody else can take that slot, and she cannot take a second one this month.

**Why this priority**: Without this, Premium is charging for nothing. This is the
whole reason the feature exists, and it is the minimum that stops the product
from selling something it cannot deliver.

**Independent Test**: Subscribe a swimmer to Premium, book the slot, confirm it is
held and that a second attempt in the same month is refused with a reason that
says what actually happened.

**Acceptance Scenarios**:

1. **Given** a swimmer on Premium who has not used this month's meeting,
   **When** she opens the meeting screen, **Then** she sees that one meeting is
   available and can book it.
2. **Given** she has just booked, **When** she returns, **Then** she sees the
   booking with its time, and no control offers a second one.
3. **Given** a swimmer on the Basic tier, **When** she opens the app, **Then**
   nothing offers her a meeting, and what she is told names the tier rather than
   an exhausted quota — because her quota is not exhausted, it is zero.
4. **Given** a swimmer whose subscription has lapsed, **When** she looks,
   **Then** her past meetings remain readable and no new one can be booked
   (principle VI: read-only, not deleted or held hostage).

### User Story 2 - The coach holds the hour, and only the hours he has (Priority: P1)

The coach sees what is booked and when. He is the only one who can offer slots,
and the number of slots that can exist in a month is bounded by his week rather
than by demand.

**Why this priority**: This is the half that makes the cap real. Principle VI
requires a real cap on a tier delivered in person, and that is the same priority
as delivering the meeting at all — a bookable meeting with unbounded slots is a
promise to oversell.

**Independent Test**: Fill every slot a month offers, then attempt one more
booking from a swimmer who is entitled to one, and confirm the refusal names the
reason and does not blame her quota.

**Acceptance Scenarios**:

1. **Given** the coach has offered slots for a month, **When** a Premium swimmer
   books, **Then** the slot leaves the pool of available slots for everyone.
2. **Given** every slot in a month is taken, **When** another Premium swimmer who
   has not used her meeting tries to book, **Then** she is told no slot is left
   this month — not that she has no meeting, because she does.
3. **Given** two swimmers attempt the same slot at the same moment, **When** both
   requests arrive, **Then** exactly one succeeds and the other is told the slot
   was taken.

### User Story 3 - The meeting happens, and the product knows it did (Priority: P2)

At the booked time there is somewhere to meet. Afterwards, the meeting is
recorded as having happened, which is what makes the month's quota spent.

**Why this priority**: The booking is worth more than the record, so this comes
after both of the above. But without it the quota never actually spends, and a
quota that never spends is a second seam of the same kind this feature exists to
close.

**Independent Test**: Complete a booked meeting and confirm the month's quota
reads as spent, and that it does not spend twice.

**Acceptance Scenarios**:

1. **Given** a booked meeting at its time, **When** either party opens it,
   **Then** there is a way to join that both can reach.
2. **Given** a meeting that has happened, **When** the month is counted,
   **Then** it counts as one meeting spent and never as two.
3. **Given** a meeting whose time has passed and which nobody joined, **When**
   she looks, **Then** what she is told matches what D2 decides and does not
   leave her guessing whether she still has a meeting.

### Edge Cases

- **Two swimmers, one slot, same instant.** Exactly one wins. 020 learned that
  two awaits in one process serialise, so a race here is not real until it is
  seeded with concurrent attempts.
- **She books and the subscription lapses before the meeting.** Principle VI
  says lapsing stops delivery of new plans and nothing else, and never ends a
  membership. What happens to an already-held slot must be decided rather than
  fall out of the code.
- **She books and then cancels Premium.** Cancelling must stay as simple as
  subscribing; whether the slot returns to the pool is part of the same decision.
- **The cap is lowered while meetings are booked.** FR-015 of 020 is explicit:
  reaching a cap must not affect anyone already active, including at renewal.
  This must hold for held slots too.
- **The month turns between booking and meeting.** The video quota's period comes
  from the upload (I8); the analogous question here is whether a meeting belongs
  to the month it was booked in or the month it happens in. They are not the same
  month at the end of December.
- **The coach offers no slots at all for a month.** A Premium family must be told
  something true, and «no hay plazas» is not the same statement as «no tienes
  encuentro».
- **Nobody joins, and she never released the slot.** The month's meeting is
  spent, and she was told so before booking (FR-023).
- **She releases it with less than 12 hours to go.** Same as not appearing: the
  meeting is spent. The slot still returns to the pool, because a free slot helps
  somebody even when it helps nobody in particular.
- **She releases it in time and no other family takes it.** The half hour is lost
  to the coach and charged to nobody. This is the cost the 12-hour window accepts.
- **She is a minor and the call is live.** No consent scope is required because
  nothing is recorded (D3) — which is exactly why FR-024 has to hold. A recording
  added later would remove the ground that decision stands on.

## Requirements *(mandatory)*

### Functional Requirements

**Delivering the meeting**

- **FR-001**: A swimmer on a tier whose `encuentrosAlMes` is greater than zero
  MUST be able to book one meeting per month, from inside the app.
- **FR-002**: A swimmer on a tier whose `encuentrosAlMes` is zero MUST NOT be
  offered a booking, and MUST NOT be shown a disabled control as a decoy
  (H12, since 007).
- **FR-003**: The monthly entitlement MUST come from the single source of truth.
  No screen, rule, count or fixture may carry a meeting quota of its own.
- **FR-004**: An entitlement MUST NOT roll over. A meeting not used in a month
  does not pass to the next, and this MUST be said before charging rather than
  after (principle VI).
- **FR-021**: A swimmer MUST be able to release a booked slot. Released 12 hours
  or more before the meeting, the slot returns to the pool and her entitlement is
  untouched; released later, or not at all, the month's meeting is spent (D2).
- **FR-022**: The release window MUST come from the single source of truth. No
  screen, rule, count or fixture may carry twelve anywhere.
- **FR-023**: The consequence of not appearing MUST be stated where she books,
  before she books — not after. A rule a family meets only once it has cost them
  something is the pattern principle VI bans.
- **FR-005**: A refusal MUST say what actually happened, and the five possible
  refusals MUST be mutually exclusive: the tier includes no meeting; the month's
  meeting is already used; no slot is left this month; the subscription has
  lapsed; the request failed for a technical reason.

**Holding the slot**

- **FR-006**: A slot MUST be held for exactly one swimmer. Two concurrent
  bookings of the same slot MUST resolve to exactly one success.
- **FR-007**: The number of slots that may exist in a month MUST come from the
  same single source of truth as the prices and the cap, not from a second place.
- **FR-008**: Only the coach may create or withdraw slots. No client may grant
  itself a slot, book on another swimmer's behalf, or read another swimmer's
  booking.
- **FR-009**: Withdrawing a slot that is already held MUST NOT silently discard
  the booking; the swimmer MUST be told.
- **FR-019**: A slot MUST carry the meeting link the coach pasted, and the app
  MUST refuse to offer a slot that has none. It MUST NOT claim the room exists:
  the app can check the field is present and shaped like a link, and nothing
  more (D1).
- **FR-020**: The coach MUST be able to see the link on each slot before anyone
  books it. A link nobody ever looks at again is this option's failure mode, so
  the product owes him the look rather than the validation it cannot do.

**Counting the month**

- **FR-010**: A meeting MUST count once against the month's entitlement and never
  twice, enforced where a client cannot bypass it.
- **FR-011**: Which month a meeting belongs to MUST be decided explicitly and
  stated, by analogy with I8 (the video period comes from the upload).
- **FR-012**: The count MUST NOT be rebuilt or given a second home. If it shares
  shape with the video count, it reuses that shape rather than copying it.

**The cap**

- **FR-013**: How many Premium places remain MUST be shown before any payment
  detail is asked for, read from the count the server already keeps. The
  enforcement stays on the server; this requirement is about disclosure, not
  about the cap (D4).
- **FR-014**: Reaching the cap MUST NOT affect anyone already subscribed,
  including at renewal (inherited: FR-015 of 020).

**What the family is told**

- **FR-015**: Before any payment detail is requested, what Premium includes —
  including the meeting — MUST be shown complete (inherited: FR-005 of 020).
- **FR-016**: Nothing in logs or analytics may carry names, marks, videos,
  meeting contents or identifiers (principle V).
- **FR-024**: The product MUST NOT record or store any part of a meeting, and
  MUST offer no control that produces a recording. A lock MUST fail if one is
  added, because the whole reason no consent scope is required is that nothing is
  recorded (D3).
- **FR-025**: What the family is told about the meeting MUST say that the product
  keeps no recording of it. Saying nothing would leave them to assume either way
  about a live call with their daughter.
- **FR-017**: No dark patterns: no false countdown on a slot, no invented
  scarcity, no pre-ticked box, no hidden cancellation.

**Both ends**

- **FR-018**: Every mechanism this feature builds MUST have both of its ends
  wired, proved by a gate that walks `lib/` and checks what is **constructed**
  rather than what is named (I16, and the lesson 019b's own gate taught).

### Key Entities

- **Slot** — a half hour the coach has made available, **with the meeting link he
  pasted on it**. Belongs to a month. Either free or held by exactly one swimmer.
  Created and withdrawn only by him.
- **Booking** — the link between one swimmer and one slot, with when it was made.
  What makes it count against the month is decided in FR-011 and D2.
- **Meeting entitlement** — derived, not stored: the tier's `encuentrosAlMes`
  minus what the month has spent. Derived on asking, like the video quota (D2 of
  020), so a job that fails to run does not grant or deny anything.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A Premium family can book the month's meeting without being told
  anything untrue about what they are entitled to.
- **SC-002**: A meeting can be booked, held and completed end to end by a real
  person, with no step requiring the Firebase console.
- **SC-003**: Two simultaneous bookings of one slot resolve to exactly one
  success, demonstrated with concurrent attempts rather than sequential ones.
- **SC-004**: The month's entitlement cannot be spent twice, demonstrated where
  a client cannot bypass the check.
- **SC-005**: Every quota, cap and slot count in the product traces to one value
  in the single source of truth; a lock fails if any is hardcoded elsewhere.
- **SC-006**: Each of the five refusals is reachable and says what actually
  happened, with its text compared character by character.
- **SC-007**: Every mechanism built here has both ends, proved by a gate that
  fails when either is unplugged.
- **SC-008**: No recording of a meeting exists anywhere in the product, proved by
  a lock that fails if one is introduced rather than by reading the code once.

## Assumptions

- A meeting is **half an hour**. This is not a new decision: 020's own capacity
  arithmetic is built on it — fifty places is *«50 meetings and 150 videos a
  month: roughly 37 hours a month, about 9 a week»*, at half an hour a meeting
  and five minutes a video. Changing the length changes that arithmetic and
  therefore the cap.
- The coach, not the app, decides which hours of his week exist as slots. This
  follows principle IV: the product does not derive his availability any more
  than it derives his methodology.
- Booking is done by the swimmer or her guardian, not by the coach on her behalf
  — the inverse of 019b's scope request, where he asks and the family answers.
- Everything visible stays in Spanish; what is published to GitHub, this spec
  included, is in English.
- The meeting link is the coach's own (Meet, Zoom or anything else he uses) and
  the app neither creates nor verifies the room. Settled in D1 on 2026-12-24.

## The decisions

Four. **D1, D2 and D3 were answered on 2026-12-24** in a clarification session
and each is recorded below with what it costs. **D4 is still open** and is a
scoping call rather than a blocking ambiguity.

They are kept together because they interact, and two of them turned out to
interact in a way neither stated alone — see *What D3 turns into a requirement*.

### D1 — What the meeting is held on, and who provides the room

**Answered 2026-12-24: the coach pastes his own link, one per slot.** The roadmap bounds the scope usefully — *«a calendar with a single slot
and a hold on it, not a scheduling product»* — but does not answer this.

Two readings, and they differ by a dependency:

**Chosen: the coach pastes a link, one per slot.** Zero dependencies, zero
credentials. Principle VII makes this the default: without a concrete problem
that only an integration solves, the option is not to add it — and a room can be
opened without integrating anything. 019 spent that exception on
`firebase_storage` and 019b spent it twice more on `image_picker` and
`video_player`; a third in a row, for something a pasted link solves, is exactly
what that principle exists to stop.

**Rejected: one standing room link for everything.** It was the simplest option
of the three and it loses on a point that is not about convenience: anybody who
ever received that link could join any future meeting, including another
swimmer's. With a minor on the other end that is not a trade-off worth the saved
keystrokes.

**Rejected: integrating a provider.** No concrete problem required it. It would
also have brought server credentials — and an API key never travels to the
client, which rules out any integration wanting the key on the device whatever
else it offers.

**What this costs, stated plainly.** The app can check that a slot carries
something shaped like a link; it cannot know the room exists. A family can still
arrive at a dead URL, and no test in this repository can prevent that. What the
feature owes in exchange is that the coach sees the link he pasted, on the slot,
before anyone books it — a link nobody ever looks at again is the failure mode
here.

### D2 — What happens to a meeting that nobody joins

**Answered 2026-12-24: she may release the slot up to 12 hours before. A no-show past that spends the month's meeting.** Principle VI already says monthly quotas do not roll over and that this
is said before charging. 020 implemented exactly that for videos.

But a meeting is not a file: it is half an hour of the coach's week that was
reserved. If she books and does not appear, the time was spent for him whether or
not it was spent for her.

**Chosen: a release window.** Cancelling 12 hours or more before the meeting
returns the slot to the pool and leaves her entitlement intact. Not appearing,
without having released it, spends the month's meeting.

This was chosen because it needs no arbiter. The coach does not have to judge
whose fault an absence was — which is what the other fair-looking option would
have required, and which principle IV never asked of him. She is not punished for
something unforeseen as long as she says so in time, and releasing the slot gives
back the thing that actually costs him: the half hour.

**Rejected: booking alone spends it.** Simplest to build and to say, but it
treats an unforeseen problem exactly like a no-show and gives her no way to free a
slot she already knows she cannot use.

**Rejected: only an actual meeting spends it.** Kindest to the family and
unbounded for him — she could book and miss every month at no cost, with the slot
blocked for another family who would have used it.

**Twelve hours, and the cost it accepts.** The coach chose 12 over the 24 that
was recommended. The trade-off was named before he chose and is his to carry: a
slot released late at night is unlikely to be retaken, so the half hour is lost
to him even though it is not charged to her. Twelve is more forgiving to her than
to his week, deliberately.

**The number is his and lives in the single source of truth**, beside the prices
and the cap. Changing it costs one line, which is exactly what the cap needed when
he moved it from 100 to 50 within a day of setting it.

### D3 — Whether a live call needs its own consent scope

**Answered 2026-12-24: no new scope. Nothing is recorded, so there is no new processing of personal data.**

**Measured rather than assumed.** `Alcance` has two values and neither
names a live call. Three readings:

**Chosen: the call needs no scope of its own.** Nothing is recorded and nothing
is stored, so no personal data is processed that the guardian has not already
consented to; the coach already trains her in person, and a live conversation is
not more exposure than a session at the pool. `Alcance` keeps its two values and
no family receives another email.

**Rejected: a third scope.** It was the recommendation, and its cost was smaller
than it first looked — only Premium families, capped at fifty, asked through the
flow 019b just built. The coach weighed that against asking families for
permission to do something that leaves no trace, and chose not to ask.

**Rejected: stretching `video`.** This one is worth recording because it was
measured, not reasoned. What a family actually authorises under the `video` scope
is, in the product's own words to them, *«que se grabe y se guarde el
entrenamiento de su hija»*. A live call is not recorded, not stored, and not a
training session. Reading `video` as covering it would have meant treating as
granted something nobody was asked. Whatever else is true, that option was never
the honest one.

**What this answer costs, and it is not nothing.** The judgement now sits with us
rather than with the family. The project's pattern until today has been to ask
rather than to reason, and this is a deliberate departure from it, resting on one
fact: that nothing is recorded.

### What D3 turns into a requirement, once D1 is read beside it

Neither decision says this on its own, and together they do.

The entire basis for not asking consent is that **nothing is recorded**. That
stops being an observation and becomes something the feature owes: not recording
is now a property that has to hold, not an assumption that happens to be true
today. The product must store no recording, offer none, and provide no control
that produces one — and a lock must fail if a later feature adds one, because
adding a recording silently withdraws the ground this decision stands on.

**And there is a limit the app cannot close, named here rather than discovered
later.** D1 put the room in the coach's own Meet or Zoom. Those tools can record,
and the app cannot see whether he presses the button. So the guarantee the product
can make is bounded and must be stated as such: *this product records nothing and
keeps nothing.* What happens inside his own tool is between him and the family,
the same as a conversation at the poolside — but unlike the poolside, it has a
record button. If he ever wants to record a meeting, that is a consent scope and a
different conversation, and this spec says so now so that nobody has to work it
out afterwards.

### D4 — Whether counting the cap belongs to this feature

**Answered 2026-12-24 during planning, after the question changed.**

D4 originally asked whether *making the cap real* belongs here. Measuring it
showed the cap is already real and already defended — see Finding 2 above and
research.md Finding 1. The question that survived is smaller: **does showing the
remaining places, before payment, belong here?**

**Yes, in scope.** It is one read of `cupos/{nivel}` wired into a supply that
already exists through four layers, and the argument is stronger than the
original D4's: this is the feature that makes those places mean something, since
a place is now an hour of his week that can actually be spent.

What it does **not** become is a rewrite of the cap. The enforcement stays where
it is, on the server, inside the transaction that already works.

## The walkthrough: decided here, with its reason

The coach decided on 2026-12-22 to go straight through 019, 020, 021 and 022 and
do one detailed walkthrough at the end, and confirmed it again on 2026-12-24 when
merging 019b. 019b was the exception, and its reason was specific: it introduced
two dependencies and whether a file can be picked, measured and played are
properties of the **device**, not the code.

**This feature falls inside the deferred exception, and D1 settled it.** Booking,
holding, counting and refusing are logic, and logic is what the deferred
walkthrough was agreed for. There is no device property here that tests cannot
reach.

The condition was D1, and the answer removed it: the coach pastes his own link,
so no room is created by this code and no provider or network sits between the
feature and its outcome. Had the answer been to integrate a provider, whether a
room is actually created and whether two people can reach it would have been
properties of that provider rather than of this code — the same argument that
earned 019b its own walkthrough — and a short one would have been needed first.

**One thing the shared walkthrough must carry because of D1**: that a pasted
link actually opens a room both parties can reach. No test here can check it, and
it is the one failure the chosen option accepts by design.

## Out of scope

- **The in-person session (022).** The roadmap says plainly it *«needs less code
  than anything else on this list»* and can run outside the app until there is
  demand.
- **Anything in the video path.** 019b closed it on 2026-12-24; its retention,
  its entity, its destruction path and its deployed rules are not touched here.
- **Rebuilding the video quota count or giving it a second home.**
- **The missing enrolment gate.** No coach screen enrols a swimmer. Recorded in
  `docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md` section 1 and in
  the research of 019, 020 and 027. Still out of scope, still merged code.
- **The consent link that does not read its token from the fragment.** Reported,
  merged code.
- **Reopening** D1 of 019 (no written reply channel; he answers at the pool) or
  D1, D2 and D3 of 019b.
- **Correcting the roadmap's attribution of the sizing concern to principle
  VIII.** It is wrong, it is recorded above, and the roadmap says changes to it
  belong in a commit of their own.

## Starting state, measured on main (1a94daa) on 2026-12-24

| | |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 3989 passing, 1 skipped |
| Rules | 345 — Firestore 328, Storage 17 |
| Functions | 191 |

Confirmed by running them, not recalled.
