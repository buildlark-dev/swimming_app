# Feature Specification: The appointment that cannot be paid for

**Feature Branch**: `029-la-cita`

**Created**: 2026-12-26

**Status**: Draft

**Input**: The half of 022 that has no client end — found by the walk of
2026-12-24 and its re-walk, written up there as H6 and H10.

---

## Why this is 022 finishing, not a new idea

**Calling this a new feature would hide that 022 was called done without being
done.** It is numbered 029 because the roadmap numbers rows in the order they
are declared, not because it is new surface anybody asked for. Every requirement
below exists to deliver something **022 already promised and its own tests
reported as delivered**.

This is **019b's shape a second time**: a mechanism with one end built, and the
tests for that end green. 019b was numbered `019b` rather than `023` for exactly
this reason, and the same honesty is owed here — the row title says so.

The difference from 019b, and it is not in this feature's favour: 019b's missing
half meant **no family could upload a video**. This one's missing half means
**a family can be charged and get nothing**, which the next section measures.

---

## What was measured on `main` (76feb41) on 2026-12-26

Confirmed by running it, not recalled. This section exists so no later phase
re-discovers it.

| Claim | Measured |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | **4323 passing, 1 skipped** |
| Firestore rules | **433**, all passing |
| Functions | **232**, all passing |
| Calls to `iniciarElPago` in `lib/` | **zero** — the only two occurrences are comments about a *different* defect 006 fixed |
| `confirmarLaCita` | declared (`citas_presenciales.dart:25`), implemented (`citas_en_firestore.dart:100`), **called by nobody** |
| `pedirElPago`'s signature | `{nadadorId, canal}` — **no hour can be passed** |
| `EstadoNadador.miCita` | read at `pantalla_sesion_del_dia.dart:96`, **written by nobody** |
| `citaPuesta`, the flag that would write it | appears **twice in all of `lib/`**: its own declaration and its own use |
| Members of the appointments port | **eight**, and **none reads a swimmer's appointment** |
| The hold window | **30 minutes** (`minutosDeVentanaDeRetencion`) |

### The three ends that do not exist

1. **Nothing asks for the payment.** `pedirUnaCita` places the hold and stops.
   Steps 3 and 4 of 022's D0 — pay, then confirm — have no caller.
2. **Nothing writes the hour onto the payment request.** The server reads
   `horaId` from that document; `pedirElPago` has nowhere to put it.
3. **Nothing reads back a confirmed appointment.** It survives only in memory
   until the next reload.

### And a fourth, which is worse than the roadmap recorded

**The server cannot tell an appointment payment from a subscription payment,
and an approved one is processed as a subscription.**

The appointment reference is built as `nadadorId|cita|horaId|timestamp`. On
approval the webhook splits that reference on `|` and reads **`partes[1]` as the
tier and `partes[2]` as the cycle**. For an appointment that means tier `cita`
and cycle `<an hour id>`. It then calls the grant, which looks the tier up and
**throws `No existe el nivel cita.`**

Nothing catches it. The throw escapes the webhook, which answers Wompi with a
failure — and because the transaction was already recorded as `APPROVED` before
the decode, **every retry is dismissed as a repeat**. The money has moved and
the appointment is never created, by any path, ever.

**The only test touching this asserts the reference *format* at the moment it is
issued, and never feeds that reference back through the webhook.** One end,
green. The same sentence as H10, now with a bill attached.

**Nothing here is a design decision to revisit.** The server half that *was*
built is correct and this feature does not touch it: `iniciarElPago` reads
`horaId` from the request and never from the input, applies the floor, and binds
the token — exactly as 022's FR-008 requires. What is missing is who writes that
hour, and who recognises it afterwards.

---

## Why the two findings are one feature

**Splitting them leaves half a booking in each**: paying with no way to see what
was paid for, or showing an appointment that nothing creates. H6 and H10 are one
conversation seen from two ends — a family's money going in, and a family's
appointment coming out. A feature that delivered only one would still have to be
walked, and the walk would still fail.

---

## Clarifications

### Session 2026-12-26

- Q: Between the family paying and the gateway confirming, what does she see? (D1) → A: **Say the payment is on its way**, and show the appointment only once confirmed. Plus: the coach already publishes the days and hours he has free, and **when a published hour is taken, it is confirmed the moment the payment lands** — he does nothing to confirm it.
- Q: When the money arrives and the hour is gone, what happens to it? (D2) → A: **Block the hour the instant a payment is approved**, so nobody else can even ask for it, and tell a second payer «Este espacio ya fue tomado por otra persona, escoge otro horario». And for the case blocking cannot prevent — a slow payment landing after the payer's own hold lapsed and someone else took the hour — **no automatic refund**: the app tells both the family and the coach, and offers the family two choices, **book another time** or **ask for the money back**. The request reaches the coach, and **he makes the refund himself, outside the app**.
- Q: Where is a confirmed appointment read back from? (D3) → A: **A new member on the appointments port** that reads a swimmer's own appointment — the honest one, not hanging it off something already fetched.
- Q: Is a confirmed appointment shown in one place or more? (D4) → A: **Also a notice where she lands**, besides the calendar — because D1 and D2 gave her things she must be told, and a notice buried in the day's session screen is not a notice. (The question's first premise was wrong: there was only ever one place rendering it.)
- Q: Where may the refund send the money, and what may the app hold of it? (D5) → A: **Back to the method already used, through the gateway.** The transaction is already known, so **the app never asks for a destination and never holds one**. He refunds in the gateway's own console.

**What this answer also settled, and what it did not change.** The coach stated
his side as a requirement: he must be able to say which days and hours he has
free. **That already exists and is wired** — `HorasDelEntrenador` is built into
the coach's home and `abrirUnaHora` is called from the hub — and the family's
calendar already shows 60 days ahead. So this feature does **not** build it, and
the requirement below records it as a dependency that holds rather than as work.

What is new is the second half: **confirmation is immediate and automatic.** No
step of this feature may wait for the coach to approve a booking. That rules out
any design where an approved payment sits waiting for him, and it narrows D2
below, because it means nobody is standing between the money and the hour.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A family pays for the hour it arranged (Priority: P1)

A family picks a free hour, is told the price, and pays. The money leaves their
account **once**, for that hour, and the app does not pretend anything happened
that did not.

**Why this priority**: it is the only story that moves money, and today it moves
money and delivers nothing. Everything else is worthless until this is true.

**Independent Test**: arrange an hour in a test environment, pay with the
gateway's sandbox, and confirm a single charge for the quoted amount bound to
that hour.

**Acceptance Scenarios**:

1. **Given** a free hour she has arranged and is holding, **When** the family
   asks to pay, **Then** the payment request carries **that hour**, and the
   amount comes from the hour's quote and never from anything the family sent.
2. **Given** an approved payment for an appointment, **When** the gateway
   reports it, **Then** the system recognises it **as an appointment** and not
   as a subscription, and no tier is granted.
3. **Given** an approved payment, **When** it is reported twice, **Then** the
   family is charged once and one appointment exists.
4. **Given** a payment that is declined, **When** the gateway reports it,
   **Then** no appointment exists and the family is told plainly.

---

### User Story 2 - She sees the appointment she paid for (Priority: P1)

After paying, the family can see the appointment: when, where, and that it is
theirs. **It is still there after closing and reopening the app.**

**Why this priority**: also P1, and not P2, because an appointment nobody can see
is indistinguishable to a family from an appointment that was never made. 022's
screens for this are already built and simply never reached.

**Independent Test**: with a confirmed appointment in place, reload the app and
confirm it is still shown.

**Acceptance Scenarios**:

1. **Given** a confirmed appointment, **When** the family opens the app fresh,
   **Then** the appointment is shown with its hour and its place.
2. **Given** no appointment, **When** the family opens the app, **Then**
   nothing claims there is one.
3. **Given** a confirmed appointment, **When** the family looks in both places
   that can show it, **Then** the two agree.

---

### User Story 3 - Nobody pays for an hour they can no longer have (Priority: P2)

The hold lasts **30 minutes**. Paying can take longer. A family must not be
charged for an hour that has gone, and if it is, the money must not simply stay.

**Why this priority**: P2 because it is the uncommon path, and P2 rather than P3
because bank transfer can settle past thirty minutes — a family redirected to
their bank may finish slowly or come back later. **This was argued on cash too
until FR-003a removed it**, so the race is less frequent than first written and
still real: when it happens, a family has paid and has no hour.

**Independent Test**: let a hold lapse between asking to pay and the payment
being approved, then confirm what the family is told and what happens to the
money.

**Acceptance Scenarios**:

1. **Given** a hold that has lapsed, **When** the family opens the payment form,
   **Then** they are told the hour is gone **before** paying.
2. **Given** an hour whose payment has just been approved for someone else,
   **When** another family tries to pay for it, **Then** they are told «Este
   espacio ya fue tomado por otra persona, escoge otro horario» and are **not
   charged**.
3. **Given** a payment approved after the payer's own hold lapsed and the hour
   was taken by someone else, **When** the system processes it, **Then** no
   second appointment is created for that hour, **both the family and the coach
   are told**, and the family is offered the two ways out.
4. **Given** that family choosing to book another time, **When** they pick a free
   hour, **Then** the money they already paid covers it and they are **not
   charged again**.
5. **Given** that family asking for the money back, **When** they do, **Then**
   the request reaches the coach and **stays in front of him until he settles
   it**, and the family is told he makes the refund himself.

---

### Edge Cases

- The payment is approved for an hour that **no longer exists** because the
  coach withdrew it.
- The payment is approved **twice** by the gateway, which it is allowed to do.
- The gateway reports an appointment payment whose reference the system cannot
  read.
- The family pays while **already holding a different** appointment.
- An appointment exists for an hour **that has already passed**.
- The family closes the app mid-payment and returns through the link later.
- A guardian with **no account** pays — the normal case, since the swimmer is
  usually a minor.

---

## Requirements *(mandatory)*

### Functional Requirements

**Asking to be charged**

- **FR-001**: The system MUST let a family, having arranged and held an hour,
  ask to pay for it.
- **FR-002**: The payment request MUST record **which hour** is being paid for.
- **FR-003**: The amount MUST come from the hour's own quote. The system MUST
  NOT accept an amount from the caller, in any form.
- **FR-003a**: The system MUST NOT take or make cash payments. Only methods that
  can receive a refund to source may be offered, which is what makes D5's answer
  cover every payment this feature can produce.
- **FR-004**: The system MUST refuse to open a payment for an hour the family
  is not currently holding.

**Recognising what was paid for**

- **FR-005**: On an approved payment the system MUST determine **what was
  bought** before acting on it, and MUST NOT read an appointment payment as a
  subscription.
- **FR-006**: An approved appointment payment MUST result in a confirmed
  appointment for that family and that hour.
- **FR-007**: An approved payment reported more than once MUST produce **one**
  appointment and **one** charge.
- **FR-008**: A payment the system cannot interpret MUST be recorded and
  surfaced rather than discarded, and MUST NOT leave the gateway retrying
  something that can never succeed.
- **FR-009**: The system MUST NOT grant any subscription tier as a result of an
  appointment payment.

**Seeing it**

- **FR-010**: A family MUST be able to see its confirmed appointment after
  closing and reopening the app.
- **FR-011**: The appointment, and anything she is waiting to be told about it,
  MUST be shown **both** in the calendar and where she lands (D4). The two MUST
  take it from **one** source, and something MUST fail if they diverge — not be
  left to care, since two layers agreeing by hand is where 021's defect came
  from.
- **FR-012**: The system MUST NOT show an appointment it has not confirmed.
- **FR-013**: A family MUST NOT be able to read another family's appointment.

**The race**

- **FR-014**: The system MUST tell a family the hour is gone **before** taking
  money, whenever it can know this.
- **FR-014a**: The instant a payment is approved, the hour MUST become
  unavailable to everyone else, so no other family can even ask for it.
- **FR-014b**: A family that tries to pay for an hour already taken MUST be told
  so plainly and sent to pick another — «Este espacio ya fue tomado por otra
  persona, escoge otro horario» — and MUST NOT be charged.
- **FR-015**: When a payment is approved for an hour that is no longer
  available, the system MUST NOT create a conflicting appointment, and MUST
  **tell both the family and the coach** that it happened. The money MUST NOT be
  refunded automatically.
- **FR-015a**: That family MUST be offered exactly two ways out: **book another
  time** with the money already paid, or **ask for the money back**. The system
  MUST NOT choose for them, and MUST NOT leave the choice unanswered and
  forgotten.
- **FR-015b**: If they book another time, the amount already paid MUST carry to
  the new hour, and the family MUST NOT be charged twice.
- **FR-015c**: If they ask for the money back, the request MUST reach the coach
  identifying **which payment** is to be refunded, and MUST stay visible to him
  until he marks it settled. **The refund itself happens outside the app, by his
  own hand, back to the method already used**; the app never moves money.
- **FR-015e**: The system MUST NOT ask the family where to send the money, and
  MUST NOT hold a destination for it. The payment already names its own method,
  which is the only destination this feature recognises.
- **FR-015d**: The family MUST be told plainly that the refund is made by the
  coach and is not instant, so nobody waits for something automatic that is not
  coming.
- **FR-016**: Between asking to pay and the appointment being confirmed, the
  system MUST tell the family **the payment is on its way**. It MUST NOT show a
  confirmed appointment that has not been confirmed, nor leave the family unable
  to tell whether their money went anywhere.
- **FR-016a**: An appointment MUST be confirmed **the moment the payment is
  approved**, with no action by the coach. No step may hold an approved payment
  waiting for him to accept it.
- **FR-016b**: The coach's ability to publish the days and hours he has free is
  a **dependency that already holds**, not work in this feature: the screen
  exists and is wired, and the family's calendar already shows the window ahead.
  This feature MUST NOT rebuild it, and MUST NOT change its shape.

**Law 1581 and money**

- **FR-017**: The system MUST NOT store card data anywhere — not in the
  repository, not in the database.
- **FR-017a**: The same holds for **bank account or any other payout details**,
  which this feature never collects at all (D5). A bank account number is no
  better than a card number, and for a minor's family arguably worse.
- **FR-018**: Logs and analytics MUST NOT carry a name, an address, a place, or
  an identifier (principle V).
- **FR-019**: A guardian without an account MUST be able to complete the
  payment, as 004's public redemption shape already allows.

**Not breaking what exists**

- **FR-020**: The existing subscription payment path MUST keep working, and its
  suites MUST pass **without being edited**. This MUST be verified
  mechanically, not asserted.
- **FR-021**: The project MUST still have exactly **one** scheduled job.

### Key Entities

- **Payment request**: what a family is about to pay for. Already exists; today
  it cannot say that an hour is what is being bought.
- **Open hour**: an hour the coach offers, carrying its quote and its hold.
  Already exists and is not reshaped here.
- **Appointment**: a confirmed booking of an hour by a family. Already exists as
  a shape; what is missing is that anything creates one, and that anything reads
  one back. **It gains a life of its own** (D3): it is read directly, not carried
  inside something else.
- **Transaction**: the gateway's record of money moving. Already exists; today
  it cannot distinguish what the money was for.

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A family can go from a free hour to a confirmed appointment
  without leaving the app, and **without anyone touching the database by hand**.
  Today this is impossible by any route.
- **SC-002**: A confirmed appointment is still visible after the app is closed
  and reopened. Today it survives zero reloads.
- **SC-003**: An approved appointment payment creates **exactly one**
  appointment, however many times the gateway reports it.
- **SC-004**: No approved appointment payment results in a subscription tier
  being granted or attempted. Today **every one of them** attempts exactly that.
- **SC-005**: Of payments approved after the payer's own hold lapsed and the
  hour was taken, **none** produces a conflicting appointment, and **every one**
  reaches both the family and the coach with the two ways out offered.
- **SC-005b**: **No such case is left unresolved**: every one ends either as a
  new appointment or as a refund the coach has marked settled. A case sitting
  unanswered is a failure of this feature, not a quiet edge.
- **SC-005a**: Once a payment for an hour is approved, **no other family can
  reach a payment form for that hour at all**.
- **SC-006**: The existing subscription path's test files show an empty
  `git diff` at the end of the feature.

---

## The decisions

**All five were answered on 2026-12-26** — four asked, and a fifth raised while
answering them. Each answered one records the reasoning it was chosen
on, and what it cost, so a later phase does not re-argue it from scratch. **Two
of them changed shape while being answered** — D1's assumption about 020 turned
out to be false, and D4's question had the wrong premise — and both say so,
because a decision recorded without its correction teaches nothing.

022's own decisions are **not reopened**. D0's order of steps, D1's booking
screen, D2's one-reschedule-and-the-coach's-own-fault refund rule, and D3's
fixed public pool all stand and are cited, not re-argued. What follows is what
022 did not have to answer because it never reached these steps.

### D1 — What she sees between paying and the appointment being confirmed — **ANSWERED**

**Answered: say the payment is on its way**, and show the appointment only once
confirmed. **And confirm it the moment the payment lands, with no action by the
coach** (FR-016, FR-016a).

**020 did not settle this, which is worth recording because the spec first
assumed it had.** Measured: the only thing 020 built for this is the warning
*before* paying, on the coach's side — "nothing has been charged yet: it is
charged when the family picks a tier and pays" — and `Suscripcion` has **no
in-flight state at all**. It is active or it is not. So 020 answered this window
with silence, without ever writing it down as a decision.

**That silence does not transfer here, and the reason is the hold.** A
subscription holds nothing scarce. An appointment holds **one hour of his week
for 30 minutes**. A family left in silence can pay twice believing the first
attempt failed, or lose the hour without ever learning why — and all the while
an hour nobody can book is sitting there.

Rejected: showing the appointment immediately and correcting it on failure
(FR-012 forbids it, and it is the constitution's "never pretend" read from the
other side), and staying silent (020's de-facto answer, cheapest, and it leaves
the family unable to tell whether their money went anywhere).

### D2 — What happens when the money arrives and the hour has gone — **ANSWERED**

**Answered in two parts, and the first part is prevention.**

**Block the hour the instant a payment is approved**, so no other family can even
ask for it, and a family that tries is told plainly and not charged (FR-014a,
FR-014b). The coach answered this way deliberately: make the window so tight
that the race is rare rather than plan around it happening.

**But blocking cannot prevent the sequence that runs the other way**, and this
was put to him explicitly rather than assumed away: family A pays by a slow
method, **A's own 30-minute hold lapses**, the hour is released, family B takes
it and pays quickly and is confirmed — and then A's money lands. A has paid and
the hour is B's. Blocking at approval stops B from asking *after* A is
confirmed; it does nothing about A's money arriving *after* B is.

**How often this happens narrowed after FR-003a, and the spec says so rather
than keeping the stronger claim.** The case was first argued on cash *and* bank
transfer routinely settling past thirty minutes. With cash no longer accepted,
it rests on bank transfer alone — a family redirected to their bank, who may
finish slowly or come back later. **That is still real and no longer routine**,
which lowers the frequency without changing what must happen when it does: a
family has paid and has no hour.

**For that case: no automatic refund.** The app tells **both** the family and
the coach, and offers the family two ways out — **book another time** with the
money already paid, or **ask for the money back**. The request reaches him and
stays in front of him until he settles it, and **he makes the refund himself,
outside the app** (FR-015 through FR-015d).

**He revised this decision after first choosing the automatic refund, and the
revision is the stronger answer.** Automatic looked symmetrical with the
immediate confirmation of D1 — the system charged on its own, so it would undo
on its own. Three things make the manual route better here:

- **It offers the family the outcome they usually want.** Most people who
  arranged a session still want a session. An automatic refund takes the money
  back and the lesson with it; booking another time keeps both.
- **It never moves money on its own.** With D5 answered, the money goes back
  through the gateway's own console, by his hand. Nothing in this app refunds
  anything, so the one case nobody is watching is not the case where an automated
  payment path runs for the first time.

  **A correction belongs here, because it changes what gets built.** This reason
  first read "it never fires an untested money path" on the belief that
  `devolverElDinero` moves money. **It does not**: measured, it only stamps
  `devueltaEn` on the appointment document. It is bookkeeping, not a payment
  operation — which makes it the natural home for FR-015c's "mark it settled",
  not a hazard to avoid. **So it does not stay dead; this feature gives it its
  first caller.** One snag the plan must close: it keys off an appointment id,
  and in this race **no appointment was ever created**, so there is nothing yet
  for it to stamp. Where the settled mark lives is the plan's to settle.
- **It is the one place a person belongs.** The money moved because of a race no
  one caused. A refund decided and made by him is slower, and it is accountable.

**Its cost, recorded rather than argued**: the family waits for a human, and the
request can sit unattended — so FR-015c keeps it in front of him until settled
and SC-005b makes "left unresolved" a failure rather than a quiet edge.

Rejected: the automatic refund, for the three reasons above, and auto-assigning
the next free hour (it books a family into a time nobody agreed to — note this
is *not* what "book another time" means: there the family picks). 022's D2 is
**cited, not reopened**: there the only fault ever judged is his own, and here
the fault is nobody's — a case that decision did not cover.

### D3 — Where a confirmed appointment is read back from — **ANSWERED**

**Answered: a new member on the appointments port** that reads a swimmer's own
appointment. The port goes from eight members to nine, and the ninth is the
first that reads rather than writes.

**Why the honest one and not the cheap one.** Hanging the appointment off
something the app already fetches is less code, and it ties the appointment's
lifetime to that other thing's — **the exact shape that produced 021's real
defect**, where two layers had to agree and nothing checked that they did. An
appointment that only exists as a passenger disappears whenever its carrier does,
which is a second version of the bug this feature exists to fix.

**Its cost, recorded rather than argued**: this is new surface. It needs its own
Firestore rule and its own rules test — specifically the negative one, that a
family cannot read another family's appointment (FR-013). Against a collection
with no rule, every such denial passes for the wrong reason, so the positive
behind it is required too.

### D4 — Where a confirmed appointment is shown — **ANSWERED, after the question was corrected**

**The question as first written had a false premise, and measuring caught it.**
The spec said the day's session screen and the calendar each read `miCita`, two
places that would have to agree — 021's defect again. They do not. The day's
session screen reads `estado.miCita` **only to hand it to the calendar**, which
is the single widget that renders it. One place, one source; 021's shape is not
here.

**Answered: also show a notice where she lands**, in addition to the calendar —
a line on her home saying she has an appointment and when.

**The reason comes from D1 and D2, not from the appointment itself.** Those
answers gave her things she has to be *told*: a payment on its way, or an hour
lost with a choice to make between another time and her money back. **A notice
she must open the day's session screen to find is not a notice.** The
appointment is the easy half; what D1 and D2 added is the half that cannot stay
buried.

**Its cost, recorded rather than argued**: this is the second place, and two
places that must agree is where 021's real defect came from. It is accepted on
the condition the spec already sets — FR-011 requires both to take it from
**one** source, and requires something that fails if they diverge. The cost is
real; it is paid deliberately, not inherited by accident.

Rejected: the calendar alone (cheapest, nothing new, and with D1 and D2 on top
it leaves the messages she needs inside a screen she may not open for days), and
adding the coach's own view of his booked appointments (it gained weight under
D2, since refund requests must reach him and stay there — but it is a new
coach-side screen and widens the feature well past the other two options; FR-015c
requires the request to reach him and stay in front of him, and **where** that
lives is the plan's to settle, not a decision this spec reopens).

---

### D5 — What the app may hold of a refund — **ANSWERED**

**The refund needs somewhere to send the money, and the obvious answer collides
with a standing rule of this project.** The coach's instruction was that the app
asks for the details of where to refund — and added «o qué otro camino hay»,
which is what this decision picks up.

A family's bank account or card details are exactly what this project has
refused to hold: nothing of the sort goes in the repository or in Firestore.
A bank account number is not better than a card number; for a minor's family it
is arguably worse. **So the destination details are not something this feature
can simply store**, and the choice of route is a decision, not a detail:

- **(a) Refund to the payment method already used, through the gateway.** The
  transaction is already known, so **no new data is needed from the family at
  all** — this is the "other path" his own words left room for, and it is the
  only option that stores nothing. The coach still decides and still acts; he
  acts in the gateway's own console rather than in this app. Its one cost — that
  it refunds only where the original method can receive one — **stopped being a
  cost when FR-003a removed cash**, since every remaining method can.
- **(b) The family sends the details to him directly**, outside the app, through
  a channel he already uses. The app says a refund is owed and carries no
  account details anywhere. Cost: it is manual at both ends and nothing records
  that it was settled unless he marks it.
- **(c) The app collects the details and shows them to him once, storing
  nothing.** Closest to what he described. Cost: "shows but never stores" is
  very hard to be sure of — it passes through logs, caches and screens — and
  getting it wrong means a family's bank details sitting somewhere this project
  promised they would never be.

**Answered: (a) — refund to the payment method already used, through the
gateway.** It is the only option that stores nothing, because the transaction is
already known: **the app never asks the family for a destination and never holds
one** (FR-017a). The coach still decides and still acts; he acts in the gateway's
own console rather than in this app, which is what keeps the standing rule
intact instead of carving an exception into it.

**The case this answer would have left uncovered is closed, by a decision of the
coach's own.** A refund to source only works where the original method can
receive one, and Colombia's cash methods generally cannot — so cash payers would
have been the one group this route could not serve. He closed it rather than
patch it: **the app neither takes nor makes cash payments** (FR-003a). Every
method it accepts can receive a refund to source, so (a) covers **all** of them
and no family ever has to hand over account details.

Rejected: the family sending details to him directly for every refund (stores
nothing, and is manual at both ends with nothing recording that it settled), and
the app collecting the details and showing them to him once (closest to the
first instruction, and "shows but never stores" is very hard to be sure of —
logs, caches, screens — with a family's bank details as the price of getting it
wrong).

---

## The walkthrough

**This feature carries its own walkthrough.** The bounded exception for 019–022
was spent on the walk of 2026-12-24, and 028 already returned to per-feature
walks.

The reason here is stronger than usual: **this moves real money**. The spec
therefore separates two things that are easy to confuse:

- **What can be walked without charging anyone**: the hold lapsing, the refusal
  before payment, the appointment surviving a reload, the two places agreeing,
  and a duplicate report producing one appointment. All of this is reachable
  with the gateway's sandbox.
- **What cannot**: that real money moves, once, for the right amount. **The
  project's first real charge is already a separate review**, in
  `docs/recorridos/2026-12-24-el-primer-cobro-real.md`, and this feature's real
  charge belongs with it rather than inside this walk.
- **And what no suite can reach because it is now a person's job**: that the
  coach actually settles a refund he was told to make. D2's answer puts a human
  in that path on purpose, so the walk covers that the request reaches him and
  stays in front of him — never that the money came back, which happens outside
  the app entirely.

And one thing no suite in this repository can reach regardless: that a family
and the coach meet at the place and hour the app agreed on.

---

## Out of scope

- **Anything from 028**, merged the day before: the invitation, the code, the
  redemption, the expiry sweep, her caller gate, the repaired `nadadores`
  create.
- Reshaping `HoraAbierta`, `PlazaDeEncuentro` or `CitaPresencial` beyond what
  this feature needs. If it needs to, it says so explicitly.
- The quota transaction of `otorgarLaSuscripcion`, and the quota itself.
- The video quota count, video retention, the `Video` entity, the destruction
  path and their rules.
- 021's no-recording lock.
- A second scheduled job. There is exactly one and a lock asserts it.
- The instance cap. A 020 deploy once failed with a CPU quota error and took
  eight functions down with it, the payment webhook among them.
- Rescheduling and refunds **as a policy** — D2 of 022 already settled that. This
  feature only decides what happens to money in the race it creates.
- Figures in pesos, here or in the constitution.

---

## Assumptions

- The gateway's sandbox can report an approved payment on demand, so User
  Story 1 is testable without real money.
- The existing server half is correct as 022 built it, and this feature adds to
  it rather than reworking it.
- The guardian paying may have no account, and that stays true.
- A family holds at most one appointment being paid for at a time. If that turns
  out to be wrong, FR-004 is where it surfaces.
- The hold window stays at its current figure; this feature does not re-tune it,
  it handles what happens when it lapses.