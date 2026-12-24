# Feature Specification: The In-Person Session (022)

**Feature Branch**: `022-presencial`
**Created**: 2026-12-24
**Status**: Draft — three decisions open, and the first one is whether this
feature should exist in code at all
**Input**: A single paid booking, quoted by travel rather than listed.

---

## Why this spec opens by questioning itself

**The roadmap already decided this feature is not urgent, and said so in its own
words**: it *«needs less code than anything else on this list»*, *«can run outside
the app entirely until there is demand for it»*, and is *«recorded here so it is
not forgotten, not because it is next»*.

The coach asked for the spec anyway on 2026-12-24, and said the three measured
pendings would be killed after it. So the spec is written. But a spec that assumed
the whole thing must be built would be quietly overruling what the roadmap already
settled.

**So D1 is not «how do we build it» but «do we build it, and if so what is the
minimum».** Everything below is written so that either answer leaves a usable
document.

---

## What already exists, measured on `main` (`1a94daa`) on 2026-12-24

### The payment machinery is real and it is tied to a tier

`iniciarElPago` (`firebase/functions/src/suscripcion.ts`, around line 560) takes
`{token, nivel, ciclo}` and **derives the amount from the tier**:

- it refuses with *«Ese nivel no se cobra»* when `nivel.precioAlMes === 0`;
- `ciclo` can only be `mensual` or `anual`;
- it returns `centavos`, `referencia`, `vence` and `correo`, and the family pays on
  Wompi's own hosted form, which is what keeps every key that can charge on the
  server side (FR-010 of 020).

**An in-person session has no tier and no cycle.** It is one purchase for an amount
the coach quotes per trip. So the existing call cannot issue a link for it as it
stands.

### And the reason it derives the amount from the tier is the constraint here

The amount is **not** taken from what the payer sends. If it were, a family could
change it. That is why the tier path looks it up server-side instead of trusting
its input — and it is the single most important thing this feature inherits:

> **Whatever a quoted amount turns out to be, it is written by the coach on the
> server side and the payer's link only references it. An amount that travels in
> from the client is an amount that can be edited.**

This is a conclusion, not a question, and no clarification reopens it.

### What else is in place and MUST NOT be rebuilt

- The single source of truth for prices, quotas and caps
  (`lib/dominio/suscripcion/niveles.dart`).
- The whole subscription: two paid tiers, charging, renewal, advance warning and
  cancellation as simple as subscribing.
- The gateway: Wompi in sandbox, the payment page, the webhook, the tokenised link
  a guardian without an account can use — the shape 004 established with
  `canjear`.
- The video path of 019 and 019b, with its retention and destruction.
- `contarMesesGastados` as the only house of the video quota count.

### What is pending merge and therefore not on `main`

**021, the virtual meeting, is in open PR 41 and is not merged.** Its slot, its
booking rule, its own count and its no-recording lock are not in `main`. If this
feature depends on any of them, implementation waits for that merge, and this spec
says so rather than assuming.

### What is still missing and stays out of scope

**No coach screen enrols a swimmer.** Measured with grep on 2026-12-24: zero
occurrences of `inscribir` anywhere in `lib/ui/`. It has been flagged since 019's
research and it is **out of scope here** — the coach will kill it, along with the
consent link that does not read its fragment token and the derivation that loses a
week, after this spec.

---

## How this differs from 021, which looks similar and is not

| | 021, the virtual meeting | 022, the in-person session |
|---|---|---|
| What it is | an entitlement Premium includes | **a purchase**, on its own |
| How many | one a month, counted against a quota | as many as are bought |
| Unused | the month's meeting is lost, it does not accumulate | **nothing to lose**: nothing is bought until it is paid |
| The amount | none — it comes with the tier | **quoted per trip**, different each time |
| Where it happens | a link the coach pastes | a place, in the physical world |

The booking **shape** may be reusable — a slot the coach offers, held by a rule
that moves a key from absent to a value once. The quota machinery is not: there is
no quota here.

---

## Why the amount cannot live in the single source of truth

The roadmap quotes *«from $80.000 COP upward by travel»*. Tier prices live in
`niveles.dart` because they are the same for everyone. **A travel-quoted amount is
different for every booking**, so writing it there as a constant would make that
file promise something it cannot keep.

But the figure the roadmap names is a **floor**, and a floor *is* the same for
everyone. So the spec distinguishes two things that are easy to confuse:

- **The floor** — the least an in-person session costs. Same for everyone, belongs
  in the single source of truth if it is shown anywhere at all.
- **The quote** — what this trip costs. Written by the coach, per booking, and
  **never below the floor**.

Showing the floor as if it were the price is exactly the dark pattern principle VI
forbids. If a family sees «$80.000» and pays more, the product misled them.

---

## Law 1581 here: a place is a personal datum of a minor

An in-person session happens somewhere, and where a minor will be at a given hour
is personal data of a sensitive kind.

**The starting position is that it is NOT stored.** 004 decided the guardian's
channel travels with each request and is never kept, and a meeting place has the
same shape: needed once, dangerous to accumulate.

Measured: `Alcance` (`lib/dominio/consentimiento/consentimiento.dart`) has exactly
**two** values, `datosDeEntrenamiento` and `video`. Neither is named for a
location. If this feature decides to store a place, it must say which scope covers
it or whether a third is needed — and a third means going back to every family,
which is the cost 004 moved early to avoid and 019b paid anyway.

**This is D3 below.**

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A family buys one session, knowing the full price first (Priority: P1)

A family wants a session in person. The coach quotes the trip. The family sees the
**whole** amount before any payment detail is asked for, pays once, and has a
booking.

**Why this priority**: it is the entire feature. Without it there is nothing.

**Independent Test**: a quote is issued, the family sees that exact amount, pays,
and the booking exists.

**Acceptance Scenarios**:

1. **Given** the coach has quoted an amount for a trip, **When** the family opens
   the link, **Then** the amount shown is the quoted amount, complete, before any
   payment field appears.
2. **Given** the family pays, **When** the payment settles, **Then** the booking
   is theirs and both sides can see it.
3. **Given** the family has not paid, **When** the link is opened again, **Then**
   nothing is booked and nothing is held against them.
4. **Given** a quote below the floor, **When** the coach tries to issue it,
   **Then** it is refused.

---

### User Story 2 - The coach quotes a trip, and the app does not quote it for him (Priority: P1)

The coach decides what a trip costs. He writes the quote; the app records it,
refuses one below the floor, and shows it to the family unchanged.

**Why this priority**: principle IV. Quoting travel is his judgement, not a formula
the app invents.

**Independent Test**: the coach writes a quote and sees exactly what the family
will see.

**Acceptance Scenarios**:

1. **Given** the coach writes a quote, **When** he looks at it, **Then** he sees
   the amount the family will be shown, character for character.
2. **Given** a quote exists, **When** nobody has paid it, **Then** he can withdraw
   or change it.
3. **Given** a quote has been paid, **When** he tries to change the amount,
   **Then** it is refused: the price of a thing already bought does not move.

---

### User Story 3 - A session that does not happen (Priority: P2)

Something falls through — weather, illness, a trip that cannot be made.

**Why this priority**: it involves money already taken, and it is the one thing
that cannot be decided by a default. See **D2**.

**Acceptance Scenarios**:

1. **Given** a paid session, **When** it does not happen, **Then** what becomes of
   the money follows a rule the family was told **before** paying.
2. **Given** that rule, **When** a family reads it, **Then** it is in the same
   place as the price and not somewhere else.

---

### Edge Cases

- A quote issued and never paid: it expires, and expiry does not create a debt.
- Two families paying the same quote: a quote is for one booking; the second
  payment must not create a second booking against the same slot.
- A paid session the coach has to move: moving is not refunding, and the two must
  not be confused.
- A quote written below the floor, or at zero: refused.
- A family whose subscription lapsed: **this is a purchase, not an entitlement**,
  so lapsing changes nothing about it. A session already bought is already bought.
- A quote shown in one currency and charged in another: not possible here, and the
  spec says so rather than leaving it implied.

---

## Requirements *(mandatory)*

### What is built at all — see D1

- **FR-001**: The scope of this feature MUST be decided before any of the
  following is built. The defensible answers are a document-only outcome, a
  minimum that records the quote and the booking, or the full path including
  payment from inside the app. **D1.**

### The quote

- **FR-002**: An in-person session MUST carry an amount quoted for that booking,
  not taken from a tier.
- **FR-003**: The quoted amount MUST be written on the server side by the coach.
  **A payer MUST NOT be able to influence it.**
- **FR-004**: A quote MUST NOT be below the floor, and the floor MUST come from
  the single source of truth.
- **FR-005**: The floor MUST NOT be shown as if it were the price.
- **FR-006**: The coach MUST be able to see the quote exactly as the family will
  see it, before the family is asked to pay.
- **FR-007**: A quote that has been paid MUST NOT have its amount changed.

### What the family is told

- **FR-008**: The complete amount MUST be shown before any payment detail is
  requested.
- **FR-009**: What happens if the session does not take place MUST be stated in the
  same place as the price, before payment. **D2 decides the rule itself.**
- **FR-010**: No countdown, no invented scarcity, and no pre-ticked box.

### The booking

- **FR-011**: A paid session MUST produce exactly one booking.
- **FR-012**: A booking MUST be visible to the family and to the coach, and to
  nobody else.
- **FR-013**: An unpaid quote MUST NOT hold anything and MUST NOT create a debt.
- **FR-014**: Letting a subscription lapse MUST NOT affect a session already
  bought.

### What is not kept

- **FR-015**: The product MUST NOT store a meeting place unless **D3** decides
  otherwise, and if it does, the consent scope that covers it MUST be named.
- **FR-016**: No name, address, place or identifier may appear in logs or
  analytics.
- **FR-017**: No card data anywhere in the repository or in Firestore, and no key
  that can charge on the client.

---

## Key Entities

- **Quote** — an amount for one trip, written by the coach, with a floor it cannot
  go below and a life that ends if nobody pays it.
- **In-person booking** — what a paid quote becomes. Not an entitlement, not a
  quota: a thing bought.

---

## Success Criteria *(mandatory)*

- **SC-001**: A family can see the complete price of an in-person session before
  being asked for any payment detail, in every case.
- **SC-002**: No family is ever shown a figure lower than what they are charged.
- **SC-003**: A quote cannot be paid for less than the coach wrote, under any
  input a payer controls.
- **SC-004**: A session already bought survives a lapsed subscription.
- **SC-005**: An unpaid quote leaves no obligation behind when it expires.
- **SC-006**: The rule for a session that does not happen is readable before
  payment, not after.
- **SC-007**: Nothing about where a swimmer will be is recorded beyond what D3
  allows, and a lock fails if that changes.

---

## Assumptions

- The gateway of 020 is reused. A one-off charge is what a payment gateway does
  natively, so this should be **less** work than 020's renewal, which had to be
  built because Wompi has no native recurring charge.
- The tokenised link shape of 004 is reused: a guardian without an account pays.
- The floor is a product-wide figure and belongs in the single source of truth; the
  figure itself is the coach's and is not written into this document, because
  pesos in a spec would be a second place for a price to live.
- The booking shape of 021 may be reused if it is merged first; nothing here
  depends on its quota machinery.

---

## The decisions still open

### D1 — Does this feature build anything, and if so what is the minimum?

**Open, and it is the first question rather than the last.** The roadmap says this
can run outside the app entirely until there is demand. Three answers are
defensible:

- **Nothing in code.** The coach quotes by message and settles with a payment link
  he sends himself. Costs nothing, and the roadmap's own text supports it. The
  price is that nothing is recorded, so nothing can be shown, counted or audited
  later.
- **The minimum.** Record the quote and the booking; payment stays outside. The
  family sees the price in the app and pays by a link he sends. Honest, small, and
  leaves a trail.
- **The whole path.** Payment from inside the app. This is where the work is,
  because `iniciarElPago` would have to learn an amount that does not come from a
  tier — and FR-003 says that amount can only ever be written server-side.

### D2 — What happens to money already paid when the session does not happen?

**Open, and it cannot be defaulted.** It involves money, so the honest answers all
differ in who carries the loss:

- Refund in full, always. Simplest to say, and the coach absorbs a trip he may
  already have committed to.
- A deadline, like 021's twelve hours: beyond it the money is spent. This needs no
  arbiter, which is the reason D2 of 021 was chosen.
- Reschedule rather than refund. Avoids moving money, and risks becoming an
  obligation with no end.

Whatever is chosen, **FR-009 requires it be stated before payment**, in the same
place as the price. A rule a family meets only after it has cost them something is
the pattern principle VI forbids.

### D3 — Is the meeting place stored?

**Open.** The starting position is no, on 004's precedent: needed once, dangerous
to accumulate, and `Alcance` has no value named for a location.

Storing it would need a named scope, and a third scope means going back to every
family — the cost 004 moved early to avoid and 019b paid anyway. Not storing it
means the place lives in the message that arranges it and the product cannot show
it later.

---

## The walkthrough

**Decided here, with its reason.** 022 falls inside the bounded exception: the
coach decided on 2026-12-22 to go straight through 019–022 and do one detailed
walkthrough at the end, and has confirmed it twice since.

**One exception, and it depends on D1.** If this feature ends up charging real
money from inside the app, that is **the project's first real charge**, and the
coach already said the first real charge gets reviewed separately alongside Resend.
That is not a walkthrough deferred — it is a different check, and D1 decides
whether it is needed at all.

---

## Out of scope

- The missing enrolment gate — no coach screen enrols a swimmer, measured again
  today, and the coach will kill it after this spec.
- The consent link that does not read its fragment token.
- The derivation that loses a week (017's finding 3).
- Anything about subscriptions, tiers, quotas or caps.
- Rebuilding the video path, its retention or its destruction.
- Reopening D1 of 019, D1–D3 of 019b, or D1–D4 of 021.
- The two 021 screens that the screen bank does not reach — reported NOT MEASURED
  with their reason, and theirs to fix, not this feature's.

---

## Starting state

Measured on `main` (`1a94daa`): `flutter analyze` clean, `flutter test` 3989
passing and 1 skipped, rules 345 (Firestore 328, Storage 17), functions 191.

**With 021 merged this becomes 4057 + 1 skipped, Firestore 352, Storage 17,
functions 191.** If this feature is implemented after that merge — which it should
be, since PR 41 is open — **that is its baseline and not the figures above.**
