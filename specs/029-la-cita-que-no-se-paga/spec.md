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
because in Colombia it is **not rare** — the gateway's cash and bank-transfer
methods routinely settle well outside thirty minutes, so the race is ordinary,
not exotic.

**Independent Test**: let a hold lapse between asking to pay and the payment
being approved, then confirm what the family is told and what happens to the
money.

**Acceptance Scenarios**:

1. **Given** a hold that has lapsed, **When** the family opens the payment form,
   **Then** they are told the hour is gone **before** paying.
2. **Given** a payment approved after the hold lapsed and the hour was taken by
   someone else, **When** the system processes it, **Then** no second
   appointment is created for that hour and the family is not left silently out
   of pocket.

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
- **FR-011**: Where the appointment is shown in more than one place, those
  places MUST agree, and MUST take it from **one** source.
- **FR-012**: The system MUST NOT show an appointment it has not confirmed.
- **FR-013**: A family MUST NOT be able to read another family's appointment.

**The race**

- **FR-014**: The system MUST tell a family the hour is gone **before** taking
  money, whenever it can know this.
- **FR-015**: When a payment is approved for an hour that is no longer
  available, the system MUST NOT create a conflicting appointment, and MUST
  resolve the money by the rule named in D2 below rather than leaving it
  unaddressed.
- **FR-016**: Between asking to pay and the appointment being confirmed, the
  system MUST say what is actually true. It MUST NOT show a confirmed
  appointment that has not been confirmed, nor claim nothing happened when a
  payment is in flight.

**Law 1581 and money**

- **FR-017**: The system MUST NOT store card data anywhere — not in the
  repository, not in the database.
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
  one back.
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
- **SC-005**: Of payments approved after the hold lapsed, **none** produces a
  conflicting appointment, and **none** is left with the money unaccounted for.
- **SC-006**: The existing subscription path's test files show an empty
  `git diff` at the end of the feature.

---

## The decisions still open

022's own decisions are **not reopened**. D0's order of steps, D1's booking
screen, D2's one-reschedule-and-the-coach's-own-fault refund rule, and D3's
fixed public pool all stand and are cited, not re-argued. What follows is what
022 did not have to answer because it never reached these steps.

### D1 — What she sees between paying and the appointment being confirmed

The charge is not instant and the gateway reports when it reports. There is a
window in which a family has paid and has no appointment.

**Look at what 020 did for the subscription before inventing anything** — it met
this same window and whatever it settled on should be reused unless there is a
stated reason not to. The options and their cost:

- **(a) Say a payment is in flight**, and show the appointment only once
  confirmed. Honest, and it needs a state the family can see and understand.
- **(b) Show the appointment immediately and correct it if the payment fails.**
  Fewer states, and it means the app sometimes shows an appointment that does
  not exist — which FR-012 forbids and which the constitution's "never pretend
  something was requested that was not sent" covers in its other direction.
- **(c) Say nothing until it is confirmed.** Cheapest, and the family is left
  wondering whether their money went anywhere.

### D2 — What happens when the money arrives and the hour has gone

The hold is 30 minutes and the gateway's slower methods routinely take longer.
`devolverElDinero` **already exists in the port** and has no caller, so this
decision also decides whether that member stays dead.

- **(a) Refund automatically.** Cleanest for the family. It uses a path that has
  never run, and it spends money without a person deciding.
- **(b) Hold it for the coach to resolve**, who can offer another hour or refund
  it. Matches D2 of 022, where **the only fault ever judged is his own** — and
  here the fault is nobody's, which is a case D2 did not cover.
- **(c) Give the family the next equivalent hour automatically.** Avoids a
  refund entirely, and it books a family into a time nobody agreed to.

**Whatever is chosen, FR-015 requires the money is resolved and not merely
logged.**

### D3 — Where a confirmed appointment is read back from

- **(a) A new member on the appointments port** that reads a swimmer's
  appointment. Honest, and it is new surface with its own rule and its own
  rules test.
- **(b) Hang it off something already read.** Less code, and it couples the
  appointment's lifetime to another thing's, which is the shape that produced
  021's defect.

### D4 — One place or two

The day's session already reads `miCita`, and the appointments calendar has its
own `miCita`. **Two places that must agree is exactly where 021's real defect
came from** — two layers having to agree on the name of a field.

- **(a) One place**, and the other stops showing it.
- **(b) Both**, from one source, with something that fails if they diverge.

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
