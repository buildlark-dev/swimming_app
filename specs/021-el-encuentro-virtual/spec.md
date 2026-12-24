# Feature Specification: The Virtual Meeting

**Feature**: 021 — Premium's live half: one slot a month, booked and held
**Branch**: `021-encuentro` (cut from `main` at `1a94daa`, the merge of PR 40)
**Created**: 2026-12-24
**Status**: Draft — three clarifications open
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

### 2. The cap of 50 places is never counted, so it closes nothing

`plazas: 50` and `tieneCupo` are in the single source of truth.
`plazasOcupadas` is threaded through **four** layers of interface —
`pantalla_ajustes.dart:84`, `pagina_de_pago.dart:37`, `pantalla_niveles.dart:63`
and the tier card — and **nobody ever supplies it**. Neither the hub nor
`main.dart` passes it, so it is always null.

The getter that decides whether a tier is full
(`pantalla_niveles.dart:176`) returns false when it is null, and its written
reason is sound: *«cerrar la venta por un dato que no se tiene sería tan
inventado como abrirla»*. The reason is right. The measured effect is that
**Premium can be sold past its cap today**.

Principle VI does not merely require a cap; it requires one that is **real**, and
calls an invented one invented scarcity. A cap that nobody counts is not invented
scarcity — it is a cap that does not exist. The 020 spec recorded the arithmetic
behind fifty precisely because *«this is the only place where anyone checks»*.
Nobody checks.

Whether closing that gap belongs to this feature is **D4** below. The argument for
is strong: Premium is the tier whose delivery consumes the coach's hours, and this
feature is what turns those hours into something that can run out.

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

So the honest position is that this was **not** modelled ahead, and the choice is
D3 below. It matters more than it looks: if a third scope is needed, this feature
goes back to every family — which is exactly the cost 004 tried to avoid and which
019b ended up paying anyway for the scope that *was* modelled and never requested.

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
- **Nobody joins.** See D2.
- **She is a minor and the call is live.** See D3.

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

**Counting the month**

- **FR-010**: A meeting MUST count once against the month's entitlement and never
  twice, enforced where a client cannot bypass it.
- **FR-011**: Which month a meeting belongs to MUST be decided explicitly and
  stated, by analogy with I8 (the video period comes from the upload).
- **FR-012**: The count MUST NOT be rebuilt or given a second home. If it shares
  shape with the video count, it reuses that shape rather than copying it.

**The cap**

- **FR-013**: Whether a Premium place is available MUST be answerable from a
  real count, or the sale MUST NOT claim a cap at all. (Scope of this
  requirement is **D4**.)
- **FR-014**: Reaching the cap MUST NOT affect anyone already subscribed,
  including at renewal (inherited: FR-015 of 020).

**What the family is told**

- **FR-015**: Before any payment detail is requested, what Premium includes —
  including the meeting — MUST be shown complete (inherited: FR-005 of 020).
- **FR-016**: Nothing in logs or analytics may carry names, marks, videos,
  meeting contents or identifiers (principle V).
- **FR-017**: No dark patterns: no false countdown on a slot, no invented
  scarcity, no pre-ticked box, no hidden cancellation.

**Both ends**

- **FR-018**: Every mechanism this feature builds MUST have both of its ends
  wired, proved by a gate that walks `lib/` and checks what is **constructed**
  rather than what is named (I16, and the lesson 019b's own gate taught).

### Key Entities

- **Slot** — an hour the coach has made available. Belongs to a month. Either
  free or held by exactly one swimmer. Created and withdrawn only by him.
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

## The decisions still open

Four, and three of them are marked in the spec as needing clarification. They are
stated here together because they interact.

### D1 — What the meeting is held on, and who provides the room

[NEEDS CLARIFICATION: does the coach paste his own meeting link on each slot, or does the app integrate a video provider? The second is a new dependency and almost certainly server credentials.]

**Open.** The roadmap bounds the scope usefully — *«a calendar with a single slot
and a hold on it, not a scheduling product»* — but does not answer this.

Two readings, and they differ by a dependency:

- **The coach pastes a link.** He puts his own Meet or Zoom link on each slot.
  Zero dependencies, zero integration. The risk is a link living in a field
  nobody validates, and a family arriving at a dead URL.
- **The app integrates a provider.** A new dependency, and almost certainly
  server credentials. Principle VII requires naming the concrete problem it
  solves. 019 spent that exception on `firebase_storage` and 019b spent it twice
  more; the argument here has to be as concrete or the dependency is not added.

**An API key never travels to the client**, which rules out any integration that
wants the key on the device, whatever else it offers.

### D2 — What happens to a meeting that nobody joins

[NEEDS CLARIFICATION: if a swimmer books a slot and does not appear, does that count as the month's meeting spent?]

**Open.** Principle VI already says monthly quotas do not roll over and that this
is said before charging. 020 implemented exactly that for videos.

But a meeting is not a file: it is an hour of the coach's week that was reserved.
If she books and does not appear, the hour was spent for him whether or not it was
spent for her. Whether that counts as the month's meeting has to be decided and
**said**, because it is precisely the kind of rule a family discovers when it is
already too late.

### D3 — Whether a live call needs its own consent scope

[NEEDS CLARIFICATION: does a live video call with a minor need guardian consent, and if so does the existing `video` scope cover it or is a third scope needed?]

**Open, and measured rather than assumed.** `Alcance` has two values and neither
names a live call. Three readings:

- `video` already covers it, because a video call is video of her.
- A third scope is needed, which means going back to every family — the cost 004
  tried to avoid, and the one 019b paid anyway.
- Consent for a live call sits outside this enum entirely, because nothing is
  stored.

This changes the size of the feature more than D1 does, which is why it is here
rather than deferred to the plan.

### D4 — Whether counting the cap belongs to this feature

**Open.** Finding 2 above is real and is in merged code: Premium can be sold past
fifty today. The argument for fixing it here is that this feature is what makes
the coach's hours exhaustible, so the cap stops being decorative exactly now. The
argument against is that it is 020's defect, and folding it in widens a feature
that already has the whole booking path to build.

Either answer is defensible. What is not defensible is shipping a third feature on
top of a cap that counts nothing.

## The walkthrough: decided here, with its reason

The coach decided on 2026-12-22 to go straight through 019, 020, 021 and 022 and
do one detailed walkthrough at the end, and confirmed it again on 2026-12-24 when
merging 019b. 019b was the exception, and its reason was specific: it introduced
two dependencies and whether a file can be picked, measured and played are
properties of the **device**, not the code.

**This feature falls inside the deferred exception, conditionally.** Booking,
holding, counting and refusing are logic, and logic is what the deferred
walkthrough was agreed for. There is no device property here that tests cannot
reach.

**The condition is D1.** If the answer is that the app integrates a video
provider, then whether a room is actually created and whether two people can
actually reach it are properties of that provider and of the network, not of this
code — and that is the same argument that earned 019b its own walkthrough. In
that case this feature needs a short one of its own, before the shared one.

If the answer is that the coach pastes his own link, there is nothing here a test
cannot reach, and the shared walkthrough covers it.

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
