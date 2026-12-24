# Feature Specification: The In-Person Session (022)

**Feature Branch**: `022-presencial`
**Created**: 2026-12-24
**Status**: Ready for planning — the three decisions are answered, and one of the
answers made this feature bigger than the roadmap says it is
**Input**: A single paid booking, quoted by travel rather than listed.

---

## Clarifications

### Session 2026-12-24

- Q: Does this feature build anything, and if so how much? → A: **It builds a
  screen for requesting an in-person appointment, like a doctor's booking screen:
  a calendar, the available hours, and the information needed.**
- Q: What happens to money already paid when the session does not take place? →
  A: **One reschedule, once. No refund unless it is strictly the coach's own
  fault and it cannot be rescheduled. Missing the rescheduled appointment means
  paying for another one.**
- Q: Where is the charge issued, and in what order? → A: **A payment screen like
  the subscription's. Enter the screen → request and arrange the appointment →
  pay it → the app confirms the assignment.**
- Q: Does the product store the meeting place? → A: **There is always a fixed
  place, the public pool where the coach works. If the family wants the session
  at their home or housing complex, that is specified at the time of booking.**

---

## What D1's answer changed, and the roadmap claim it makes wrong

The roadmap says 022 *«needs less code than anything else on this list»* and *«can
run outside the app entirely until there is demand for it»*. **The answer to D1
makes the first half of that false.**

A doctor-style booking screen — a calendar, the hours that are free, the details a
family has to give — is **not** the smallest thing on the list. It is comparable
to 021's booking path, and in one respect larger: 021 offers a flat list of slots,
while this asks for a calendar.

This is recorded rather than argued. The coach asked for the screen knowing what
the roadmap said, so the screen is what gets specified. **But the roadmap's own
sizing of 022 is now out of date and should be corrected in its own commit**, the
way the principle VIII attribution was — a stale "needs the least code" is how a
later reader under-plans this.

What stays true from the roadmap: it is **one booking at a time, priced by
travel**, not a scheduling product.

---

## What already exists, measured on `main` on 2026-12-24

### 021 is merged, and it already built most of this shape

PR 41 merged as `b52164e` while this spec was being clarified, so **the slot
machinery is now on `main`** and this branch is rebased onto it.

`PlazaDeEncuentro` carries:

| 021's field | What 022 needs |
|---|---|
| `id` | the same |
| `empiezaEn` — when the half hour starts | the same, for an appointment |
| `enlace` — the link the coach pasted | **`lugar`** — where it happens |
| `reservadaPor`, absent until booked | the same, held by the same rule |
| `reservadaEn`, `soltadaEn` | the same |

**An in-person appointment is 021's slot with a place where the link was.** The
rule that holds a booking — `reservadaPor` going from absent to a value once,
asked with `in` and never `== null` — transfers unchanged, and so does the
concurrency test that proves eight simultaneous attempts resolve to one.

What does **not** transfer: the monthly quota. 021's meeting is spent against
`encuentrosAlMes`; an in-person session is bought, so there is nothing to spend.

### The payment machinery is real and it is tied to a tier

`iniciarElPago` (`firebase/functions/src/suscripcion.ts`, around line 560) takes
`{token, nivel, ciclo}` and **derives the amount from the tier**: it refuses with
*«Ese nivel no se cobra»* when `nivel.precioAlMes === 0`, and `ciclo` can only be
`mensual` or `anual`. An in-person session has neither.

### And the reason it derives the amount is the constraint this feature inherits

The amount is **not** taken from what the payer sends. If it were, a family could
change it.

> **A quoted amount is written by the coach on the server side and the payer's
> link only references it. An amount that travels in from the client is an amount
> that can be edited.**

This is a conclusion, not a question, and no clarification reopens it.

### What else is in place and MUST NOT be rebuilt

The single source of truth for prices, quotas and caps; the whole subscription
with its charging, renewal, warning and cancellation; the gateway of 020 with its
webhook, payment page and the tokenised link a guardian without an account can
use; the video path of 019 and 019b; and now 021's slots, booking rule, own count
and no-recording lock.

### What is still missing and stays out of scope

**No coach screen enrols a swimmer.** Measured again on 2026-12-24: zero
occurrences of `inscribir` anywhere in `lib/ui/`. Out of scope here — the coach
kills it, with the consent-link fragment defect and the week-losing derivation,
after this spec.

---

## How this differs from 021, which looks similar and is not

| | 021, the virtual meeting | 022, the in-person session |
|---|---|---|
| What it is | an entitlement Premium includes | **a purchase**, on its own |
| How many | one a month, against a quota | as many as are bought |
| Unused | the month's meeting is lost | **nothing to lose** until it is paid |
| The amount | none — it comes with the tier | **quoted per trip** |
| Where | a link the coach pastes | **a place**, in the physical world |
| Choosing a time | a flat list of free slots | **a calendar with free hours** |

---

## Why the amount cannot live in the single source of truth

Tier prices live in `niveles.dart` because they are the same for everyone. **A
travel-quoted amount is different for every booking**, so writing it there as a
constant would make that file promise what it cannot keep.

But the roadmap's figure is a **floor**, and a floor *is* the same for everyone.
So two things that are easy to confuse stay separate:

- **The floor** — the least an in-person session costs. Same for everyone, belongs
  in the single source of truth.
- **The quote** — what this trip costs. Written by the coach, per booking, never
  below the floor.

Showing the floor as if it were the price is the dark pattern principle VI
forbids. If a family sees the floor and pays more, the product misled them.

---

## Law 1581 here, after D3: the default place is not personal data, the alternative is

**D3 split the question in two, and only one half carries risk.**

- **The fixed place is the public pool where the coach works.** That is his
  workplace, identical for every family, and **not personal data at all**. It can
  live in the single source of truth and be shown freely.
- **A family may instead ask for the session at their home or housing complex**,
  specified at the time of booking. **That is personal data of the sharpest kind:
  where a minor lives.**

Measured: `Alcance` has exactly **two** values, `datosDeEntrenamiento` and
`video`. Neither is named for a location.

**The assumption this spec proceeds on, and the plan must confirm it:** a home
address travels with the booking it was given for and is **not accumulated into a
profile or reused for the next booking** — 004's precedent, where the guardian's
channel travels with each request and is never stored. A family typing their own
address into that one booking is giving it for that booking.

**What stays open and the plan must answer**: whether a home address may be held
for the life of that booking at all, and if so under which scope. Stretching
`datosDeEntrenamiento` to cover where a child lives is the same stretch that was
rejected as dishonest when `video` was proposed for a live call. **FR-016 keeps
the default safe in the meantime: the product stores no place other than the fixed
one unless the plan decides otherwise, with its scope named.**

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A family books an appointment, like booking a doctor (Priority: P1)

A family opens the booking screen, sees a calendar, sees which hours are free,
gives what is needed, and has an appointment at the pool — or asks for it at their
home instead.

**Why this priority**: it is the feature. D1 named this screen specifically.

**Independent Test**: the calendar shows free hours, one is chosen, and the
appointment exists for exactly that hour.

**Acceptance Scenarios**:

1. **Given** the coach has opened hours, **When** a family opens the calendar,
   **Then** only free hours can be chosen and taken ones cannot.
2. **Given** a free hour, **When** two families choose it at the same time,
   **Then** exactly one gets it and the other is told it was taken, not that
   something failed.
3. **Given** no hours are open at all, **When** a family opens the calendar,
   **Then** it says so plainly instead of showing an empty grid.
4. **Given** the family does nothing about the place, **Then** the appointment is
   at the fixed pool, stated in words and not left blank.
5. **Given** the family asks for their home instead, **When** they book, **Then**
   they give the address for that booking and it is shown back to them before
   they confirm.

---

### User Story 2 - A family knows the whole price, and the rules, before paying (Priority: P1)

The quote for the trip is shown complete, with what happens if the session does
not take place, before any payment detail is asked for.

**Why this priority**: principle VI. A travel quote is the easiest place to hide a
final amount, and D2's rules cost a family real money.

**Acceptance Scenarios**:

1. **Given** a quote, **When** the family sees it, **Then** the amount is the
   quoted amount, complete, before any payment field appears.
2. **Given** the same screen, **When** they read it, **Then** it says that a
   session may be rescheduled **once**, that missing the rescheduled one means
   paying again, and that money comes back only if the coach himself cannot make
   it and no new date works.
3. **Given** a quote below the floor, **When** the coach tries to issue it,
   **Then** it is refused.
4. **Given** the floor, **When** anything shows it, **Then** it is never presented
   as the price.

---

### User Story 3 - A session is rescheduled, once (Priority: P1)

Something falls through. The appointment moves to another free hour. It can move
**once**.

**Why this priority**: D2 made this the normal path rather than the exception, so
it is not a P2 edge case.

**Acceptance Scenarios**:

1. **Given** a paid appointment that has never moved, **When** it is rescheduled,
   **Then** it moves to a chosen free hour and no money moves.
2. **Given** an appointment that has already moved once, **When** anyone tries to
   move it again, **Then** it is refused, and the refusal says a session moves
   once.
3. **Given** a rescheduled appointment that is missed, **When** the family wants
   another, **Then** it is a new purchase at a new quote.
4. **Given** the coach himself cannot attend and no new date works, **When** that
   is recorded, **Then** the money is returned.
5. **Given** any of the above, **When** the hour is freed, **Then** it becomes
   available to others again rather than staying blocked.

---

### User Story 4 - The coach opens the hours he actually has (Priority: P2)

He opens hours on the calendar, quotes the trips, and sees what a family will see.

**Why this priority**: nothing in US1 exists without hours to choose from, but the
booking side is what proves the feature.

**Acceptance Scenarios**:

1. **Given** an hour he opens, **When** he looks at it, **Then** he sees the place
   and the quote exactly as the family will, character for character.
2. **Given** an hour nobody has taken, **When** he withdraws it, **Then** it
   disappears from the calendar.
3. **Given** an hour someone has paid for, **When** he tries to withdraw it,
   **Then** it is refused: a paid appointment is not his to delete.

---

### Edge Cases

- **Two families, one hour** — exactly one wins, as 021's merged rule already
  enforces.
- **A quote never paid** — it expires, and expiry creates no debt and frees the
  hour.
- **An appointment already moved once** — it cannot move again; this is the state
  the booking has to carry.
- **A session missed with no reschedule left** — the money is spent; the family is
  told this before paying, not after.
- **The coach's own fault with a date that works** — reschedule, not refund. The
  refund is only for when no new date works.
- **A home address given for one booking** — it does not carry to the next
  booking, which must ask again.
- **A quote at or below zero** — refused.
- **A lapsed subscription** — changes nothing. A bought session is bought.
- **An hour in the past** — cannot be opened and cannot be booked.

---

## Requirements *(mandatory)*

### The calendar and the booking

- **FR-001**: A family MUST be able to see a calendar of the hours the coach has
  opened and choose a free one.
- **FR-002**: An hour already taken MUST NOT be choosable.
- **FR-003**: Two simultaneous bookings of the same hour MUST resolve to exactly
  one, enforced by the same mechanism 021 uses rather than by the client.
- **FR-004**: An empty calendar MUST say so rather than render blank.
- **FR-005**: An hour in the past MUST NOT be opened or booked.
- **FR-006**: Only the coach MUST be able to open or withdraw an hour, and he MUST
  NOT be able to withdraw one already paid for.

### The quote

- **FR-007**: An appointment MUST carry an amount quoted for that booking, not
  taken from a tier.
- **FR-008**: The quoted amount MUST be written on the server side by the coach.
  **A payer MUST NOT be able to influence it.**
- **FR-009**: A quote MUST NOT be below the floor, and the floor MUST come from
  the single source of truth.
- **FR-010**: The floor MUST NOT be shown as if it were the price.
- **FR-011**: The coach MUST be able to see the quote and the place exactly as the
  family will, before the family is asked to pay.
- **FR-012**: A quote already paid MUST NOT have its amount changed.

### What the family is told before paying

- **FR-013**: The complete amount MUST be shown before any payment detail is
  requested.
- **FR-014**: The reschedule and refund rules MUST be stated in the same place as
  the price, before payment: **one reschedule; missing the rescheduled appointment
  means paying again; money returns only when the coach himself cannot attend and
  no new date works.**
- **FR-015**: No countdown, no invented scarcity, and no pre-ticked box.

### The place

- **FR-016**: An appointment MUST have a place, and the default MUST be the fixed
  public pool, stated in words rather than left blank.
- **FR-017**: A family MUST be able to ask for their home or housing complex
  instead, at the time of booking.
- **FR-018**: A home address MUST NOT carry over to another booking, and MUST NOT
  be accumulated into a profile.
- **FR-019**: The product MUST store no place other than the fixed one unless the
  plan decides otherwise and names the consent scope that covers it.
- **FR-020**: No name, address, place or identifier may appear in logs or
  analytics.

### Rescheduling

- **FR-021**: A paid appointment MUST be reschedulable exactly **once**, to
  another free hour, with no money moving.
- **FR-022**: A second reschedule MUST be refused, and the refusal MUST say that a
  session moves once.
- **FR-023**: Missing a rescheduled appointment MUST spend the money, and another
  session MUST be a new purchase at a new quote.
- **FR-024**: Money MUST be returned when the coach himself cannot attend and no
  new date works.
- **FR-025**: Rescheduling or releasing an hour MUST free it for others.

### The purchase

- **FR-026**: A paid session MUST produce exactly one appointment.
- **FR-027**: An appointment MUST be visible to the family and to the coach, and
  to nobody else.
- **FR-028**: An hour MUST be held while its payment is pending, and the hold MUST
  expire after a window that comes from the single source of truth. **That window
  MUST NOT be `DIAS_DE_VIGENCIA`**, which is seven days and holds nothing scarce.
  An expired hold MUST free the hour and MUST NOT create a debt.
- **FR-031**: After the payment settles, the app MUST confirm the assignment to
  the family — the hour, the place, and the amount paid.
- **FR-032**: A payment that fails or is abandoned MUST leave no appointment and
  MUST free the hour when the hold expires.
- **FR-029**: Letting a subscription lapse MUST NOT affect a session already
  bought.
- **FR-030**: No card data anywhere in the repository or in Firestore, and no key
  that can charge on the client.

---

## Key Entities

- **Open hour** — a time the coach has opened, with its place and its quote. Same
  shape as 021's slot, with the place where the link was.
- **Appointment** — what a paid booking becomes. Carries **whether it has already
  been rescheduled**, because that is what makes "once" enforceable.
- **Quote** — an amount for one trip, with a floor it cannot go below.

---

## Success Criteria *(mandatory)*

- **SC-001**: A family can go from opening the calendar to a confirmed appointment
  without ever seeing an hour that is already taken.
- **SC-002**: A family sees the complete price, and the reschedule and refund
  rules, before being asked for any payment detail, in every case.
- **SC-003**: No family is shown a figure lower than what they are charged.
- **SC-004**: A quote cannot be paid for less than the coach wrote, under any
  input a payer controls.
- **SC-005**: An appointment can be moved exactly once; a second attempt is
  refused with a reason.
- **SC-006**: Two families choosing the same hour at the same moment produce one
  appointment, never two.
- **SC-007**: A session already bought survives a lapsed subscription.
- **SC-008**: No place other than the fixed pool is recorded beyond the booking it
  was given for, and a lock fails if that changes.

---

## Assumptions

- **021's slot machinery is reused**, now that it is merged: the booking rule, the
  absent-to-value predicate, and the concurrency test. Its quota machinery is not.
- The gateway of 020 is reused for the charge. A one-off payment is what a gateway
  does natively, so this is **less** work than 020's renewal, which had to be
  built because Wompi has no native recurring charge.
- The tokenised link shape of 004 is reused: a guardian without an account pays.
- The floor and the fixed pool are product-wide and belong in the single source of
  truth. The figures themselves stay out of this document: pesos in a spec would
  be a second place for a price to live.
- **The charge is issued from inside the app**, in the shape of the subscription's
  payment screen. This is settled, not left to the plan, and it makes this feature
  **the project's first real charge** — see the walkthrough section.

---

## The decisions, answered

### D0 — The order of the four steps, and the defect it would have introduced

**Answered**: enter the screen → request and arrange the appointment → pay it →
the app confirms the assignment. The payment screen follows the subscription's.

**This produced a real defect by being asked, and it is the kind that only shows
up when the order is written down.** Between arranging and paying, the hour has to
be held — otherwise two families pay for the same hour. The obvious move is to
reuse 020's payment request, which already expires on its own.

**Measured: it expires in `DIAS_DE_VIGENCIA`, which is 7, borrowed from the
consent link** (`firebase/functions/src/consentimiento.ts:86`). Seven days costs
nothing on a subscription, because a subscription request holds no scarce thing.
**An appointment request holds an hour.** A family that arranges one and never
pays would block that hour for a week, and the coach would never know why nobody
could book it.

So the hold window is **its own figure, short, and from the single source of
truth** — not `DIAS_DE_VIGENCIA`, and not a literal. FR-028 states it.

**This is also why 021 has no such problem**: there, choosing a slot books it
outright, with no payment step in between. Adding money between choosing and
holding is what creates the window, and the window is what needs a figure.

### D1 — A booking screen, like a doctor's

**Answered: build it.** A calendar, the hours that are free, and the information a
family has to give. Chosen over doing nothing in code and over a record-only
minimum.

**Its cost, recorded rather than argued**: this is no longer the smallest item on
the roadmap, and the roadmap still says it is. That sizing needs its own
correction commit.

### D2 — One reschedule, and a refund only for the coach's own fault

**Answered.** A session moves **once**. Missing the moved one means paying again.
Money comes back only when the coach himself cannot attend and no new date works.

**Why this does not make him an arbiter, which is what 021's D2 was chosen to
avoid**: the only fault ever judged here is **his own**. He is not deciding
whether a family's excuse is good enough — a family that misses simply used its
one move or lost the money. A coach saying he could not make it needs no arbiter,
because he is not ruling on someone else.

**What it costs a family**, and FR-014 requires saying it before payment: a second
absence is a second purchase.

### D3 — A fixed public pool, with the family's home as an opt-in

**Answered.** The default is the pool where he works — a public place, his
workplace, **not personal data**, and therefore free of the whole 1581 problem.

A family may ask for their home instead, said at booking time. **That half is
personal data of a minor**, and this spec proceeds on the assumption that such an
address travels with its booking and is never accumulated — 004's precedent.
FR-019 keeps the default safe until the plan names a scope, because `Alcance` has
no value for a location and stretching `datosDeEntrenamiento` to cover where a
child lives is the stretch already rejected once.

---

## The walkthrough

**Inside the bounded exception**, which the coach decided on 2026-12-22 and has
confirmed since: one detailed walkthrough at the end for 019–022.

**One check sits outside it, and it IS needed — that is now settled rather than
left to the plan.** The charge is issued from inside the app, so this feature
carries the project's **first real charge**, and the coach already said the first
real charge gets reviewed separately alongside Resend. That is a different check,
not a deferred walkthrough, and it is the one thing here that cannot be proved by
any suite: that real money moves, once, for the right amount.

**And one thing no test in this repository can reach regardless**: that a family
and the coach actually meet at the place and hour the app agreed on.

---

## Out of scope

- The missing enrolment gate — zero `inscribir` in `lib/ui/`, measured again
  today, and the coach's next job.
- The consent link that does not read its fragment token.
- The derivation that loses a week (017's finding 3).
- Anything about subscriptions, tiers, quotas or caps.
- Rebuilding the video path, its retention or its destruction.
- Rebuilding 021's slots, its booking rule, its count or its no-recording lock.
- Reopening D1 of 019, D1–D3 of 019b, or D1–D4 of 021.
- The two 021 screens the screen bank does not reach — reported NOT MEASURED with
  their reason, and theirs to fix.
- Turning this into a scheduling product. The roadmap's limit still holds: one
  booking at a time.

---

## Starting state

**PR 41 merged as `b52164e` during this clarification**, so this branch is rebased
onto it and 021's code is present.

Measured on `main` after that merge: `flutter analyze` clean, `flutter test`
**4057 passing and 1 skipped**, rules **369** (Firestore **352**, Storage **17**),
functions **191**.

**That is this feature's baseline.** The earlier figures in this spec's first
draft — 3989 and 345 — were `main` before the merge and no longer apply.
