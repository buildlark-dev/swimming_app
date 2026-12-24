# Feature Specification: Subscription and payment

**Feature Branch**: `020-suscripcion`

**Created**: 2026-12-23

**Status**: Draft

**Input**: Feature 020 of the roadmap — the free tier, the two paid tiers, the
gateway, and cancelling as easily as subscribing. This feature builds principle
VI of the constitution in full.

---

## Three things were measured before this spec was written

Two of them change what this feature is.

### 1. The single source of truth is born with the project's recurring defect inside it

The constitution requires that "the free tier's limits, the prices (in COP),
each tier's monthly quotas **and the caps** are defined in **one single source
of truth** in code."

The free tier's limits **already exist, and already live in three files**, put
there by feature 013:

| Constant | File | Value |
|---|---|---|
| `estructurasQueHacenFalta` | `lib/dominio/demostracion/catalogo_de_demostracion.dart:19` | 3 |
| `diasDeUnMesDeDemostracion` | `lib/dominio/demostracion/mes_de_demostracion.dart:24` | 28 |
| `diasDeAvisoAntesDeVencer` | `lib/dominio/demostracion/mes_de_demostracion.dart:27` | 7 |
| `microciclosDeUnMes` | `lib/dominio/demostracion/armar_el_mes.dart:56` | derived from the first |

Those four numbers **are** free-tier limits. So on the day this feature's single
source of truth is created it either absorbs them or **it is a lie from its
first commit**: there would be two places where "how much the free tier gives"
lives.

That is this project's recurring defect — a fact with two homes — pre-loaded
before a line is written, and it is the same shape as the defect features 009,
025, 026 and 027 each paid for in a different place. Deciding what happens to
those four constants is this feature's work, and moving a constant that feature
013 uses in production is not a detail.

### 2. Two of the roadmap's three open questions were already settled, by the constitution, after the roadmap was written

The roadmap's 020 section says this feature "still has to decide: what a lapsed
account may still see of a plan it paid for, whether a tier change takes effect
at once or at renewal, and what happens to an unused video at the end of a
month in which the swimmer was charged."

Constitution v2.1.0 settled the first and the third:

- **What a lapsed account sees**: "The paywall NEVER blocks a user's access to
  the data they generated themselves, to their history, or to its export. When
  a subscription lapses the content becomes **read-only**; it is not deleted or
  held hostage."
- **An unused video at the end of a charged month**: "Monthly quotas **do NOT
  roll over**: a video or a meeting not used does not pass to the next month.
  This is said before charging, not after."

Only the second — when a tier change takes effect — is genuinely open, and it
is coupled to how payment is actually taken (see Q2).

This spec records the roadmap's line as stale rather than treating it as three
open questions, and the roadmap is corrected as part of this feature.

### 3. No billing code exists anywhere

Not a tier type, a subscription, a price, a cap or a gateway, in `lib/` or in
`firebase/functions/src`. The only match for "suscripcion" is a
`StreamSubscription<EstadoDeCuenta>` in `lib/ui/acceso/estado_sesion.dart`,
which is unrelated. This feature builds principle VI from nothing.

---

## What this feature inherits and does not rebuild

- **The unit it sells is already built.** Feature 019 merged on 2026-12-23. A
  video is an upload of hers that the coach watched, and `vistoEn` on the video
  document is the seam — written once and never rewritten (invariant I4), whose
  reason in the code is literally this feature: if it could be written twice,
  020 would count the same video twice against a month's quota. This feature
  **counts and charges**; it does not touch how a video is stored or watched.
- **The guardian has no account, and that was solved once already.** `canjear`
  is public in `firebase/functions/src/consentimiento.ts` precisely because the
  person consenting is not a user (feature 004). Payment takes the same shape.
  **A reuse, not an invention.**
- **Membership belongs to feature 012** and this feature does not touch what it
  means or how it is granted.
- **There is no written-answer channel** (feature 019's D1). Nothing here
  reopens it.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - What it costs, whole, before anything is asked (Priority: P1)

A guardian opens the app and sees exactly what each tier costs and exactly what
it includes — the monthly price, the yearly price, how many videos a month, and
whether a meeting is included — before being asked for a single payment detail.

**Why this priority**: It is the whole of honest freemium and it needs no
gateway, no account and no charge. On its own it turns four numbers that today
live only in a chat log into something the app can state. A tier whose price is
revealed after a payment form is the dark pattern the constitution forbids, and
nothing below can be built honestly on top of an unclear price.

**Independent Test**: Open the tiers screen with no session and no payment
method on file and read every figure and every included quota. Fully testable
with nothing charged.

**Acceptance Scenarios**:

1. **Given** a visitor with no account, **When** they open the tiers screen,
   **Then** each tier shows its monthly price, its yearly price and its monthly
   quotas, and no payment detail has been requested.
2. **Given** the tiers screen, **When** a price or quota is displayed anywhere
   in the app, **Then** it comes from the single source of truth and nowhere
   else.
3. **Given** a tier whose delivery consumes the coach's hours, **When** its cap
   is displayed, **Then** the number shown is the real remaining capacity and
   not a figure chosen to create urgency.
4. **Given** the free tier, **When** its limits are displayed, **Then** they
   come from the same single source of truth as the paid tiers' — not from a
   second place.

---

### User Story 2 - A guardian pays and the swimmer's tier takes effect (Priority: P2)

A guardian who has no account in the app pays for a tier, and the swimmer whose
guardian they are gets that tier. The guardian never needs an account to do it.

**Why this priority**: Nothing is earned until someone can actually pay, but it
depends on P1: a price shown after the fact is not a price. It carries the
hardest constraint in the feature — the payer is not a user — and that shape is
already proven by `canjear`.

**Independent Test**: With the app's own test credentials against the payment
provider's test mode, a guardian with no account completes a payment and the
swimmer's tier changes. Verifiable without any real money.

**Acceptance Scenarios**:

1. **Given** a guardian with no account in the app, **When** they complete a
   payment for a swimmer, **Then** that swimmer's tier becomes active and the
   guardian was never required to create an account.
2. **Given** a payment that does not complete, **When** the guardian returns to
   the app, **Then** the tier has not changed and nothing says it did.
3. **Given** an active subscription, **When** anything in the app asks which
   tier a swimmer is on, **Then** the answer comes from one place and agrees
   everywhere it is shown.
4. **Given** any payment flow, **When** the app communicates with the payment
   provider, **Then** no secret that could charge a card exists anywhere the
   client can read.
5. **Given** a tier with a cap, **When** the cap is full, **Then** that tier
   cannot be bought, the reason says the cap is full rather than that something
   failed, and the other tier remains buyable.

---

### User Story 3 - One video a month means one, and it does not roll over (Priority: P3)

A swimmer on Basic has one feedback video a month and on Premium three. She can
see how many are left this month. An unused one does not carry forward, and she
was told so before anyone was charged.

**Why this priority**: It is the tier's actual content, and it is what makes the
019 seam pay for itself. It comes after P2 because a quota on a subscription
nobody can buy counts nothing — but it is where the constitution's "said before
charging, not after" either holds or does not.

**Independent Test**: With a subscribed swimmer and the clock controlled,
upload and have videos watched up to the quota and past it, and cross a month
boundary. Fully testable against the already-merged video feature.

**Acceptance Scenarios**:

1. **Given** a swimmer on Basic who has had no video watched this month,
   **When** she looks, **Then** she sees one video available this month.
2. **Given** a swimmer whose video the coach has watched this month, **When**
   she looks, **Then** the count has gone down by exactly one, however many
   times the coach opened it.
3. **Given** a swimmer who has used her quota, **When** she tries to have
   another video counted, **Then** she is told the month's quota is used and
   when the next one begins — not that something failed.
4. **Given** a swimmer with an unused video, **When** a new month begins,
   **Then** she has that month's quota and not that month's plus the unused
   one.
5. **Given** any screen that offers the quota, **When** it is shown, **Then**
   the fact that quotas do not roll over is stated there, before any charge,
   and not only in terms accepted afterwards.
6. **Given** the free tier, **When** a video would be counted, **Then** there
   is no quota to count against and she is told what a paid tier includes
   rather than shown an error.

---

### User Story 4 - Cancelling, lapsing, and keeping what is hers (Priority: P4)

A guardian cancels in no more taps than it took to subscribe. Before each
renewal they are warned. When a subscription lapses the swimmer keeps
everything she generated, read-only, and she is still in her community.

**Why this priority**: It is what makes the whole thing trustworthy rather than
merely functional, and it is last only because it needs something to cancel. It
carries the requirement the constitution states most forcefully, and the one
whose violation would be invisible from the paying side.

**Independent Test**: With an active subscription and the clock controlled,
cancel it, pass the renewal date, and read every screen the swimmer and the
coach see. Testable without a second charge.

**Acceptance Scenarios**:

1. **Given** an active subscription, **When** the guardian cancels, **Then** it
   takes no more steps than subscribing took, and the cancel control is not
   hidden behind anything subscribing was not behind.
2. **Given** a subscription about to renew, **When** the renewal date
   approaches, **Then** the guardian is warned before being charged, with the
   amount.
3. **Given** a lapsed subscription, **When** the swimmer opens the app,
   **Then** every plan, record and session she generated is still there and
   readable, and her export still works.
4. **Given** a lapsed subscription, **When** anything asks which community the
   swimmer belongs to, **Then** the answer has not changed, and neither her
   screen nor the coach's says she left.
5. **Given** a lapsed subscription, **When** a new plan would be delivered,
   **Then** that is what stops — and only that.
6. **Given** a cancelled subscription inside a period already paid for,
   **When** the swimmer uses the app, **Then** she keeps what she paid for
   until the period ends.

---

### Edge Cases

- **A payment arrives for a swimmer who has since been deleted** (feature 004's
  erasure). There is no account to grant a tier to, and the money is real.
- **A guardian pays twice** — two payment attempts that both succeed, or a
  retry after a timeout that already went through.
- **A swimmer's guardian changes.** The consent record carries who consented;
  a subscription paid by one guardian and cancelled by another is a real case
  in a family.
- **A tier is bought while its cap fills.** Two guardians pay for the last
  Premium place within seconds of each other.
- **The month boundary lands inside a video's life.** A video uploaded on the
  28th and watched on the 2nd — which month's quota does it consume? It must be
  one, and only one, and it cannot depend on when the coach happened to open it
  (see FR-018).
- **A tier is downgraded while this month's quota is already spent.**
- **The clock disagrees.** The device's clock is not the server's, and a quota
  that can be reset by changing a phone's date is not a quota.
- **A subscription lapses while a video is still inside its retention period.**
  The video is hers and 019 decided how long it is kept; lapsing is not
  deletion.
- **The coach's cap is full and an existing Premium subscriber renews.** A cap
  on new sales that silently ejects an existing subscriber would be worse than
  no cap.

---

## Requirements *(mandatory)*

### Functional Requirements

**The single source of truth**

- **FR-001**: The system MUST define the free tier's limits, every price in
  COP, every tier's monthly quotas and every cap in **one** place, and every
  screen that shows any of them MUST read it from there.
- **FR-002**: The free tier's limits that today live in feature 013's
  constants — the number of offered structures, the month's length in days,
  and the notice period before it expires — MUST resolve to that same single
  place, so that "how much the free tier gives" has exactly one answer.
- **FR-003**: The constitution MUST NOT contain any figure in pesos. Writing
  one there would create the second source of truth that the same rule forbids.
- **FR-004**: No price, quota or cap may be stated in the interface as a
  literal; a test MUST be able to change the single source of truth and see
  every screen change with it.

**Showing it honestly**

- **FR-005**: Every tier's full price MUST be shown before any payment detail
  is requested.
- **FR-006**: Every tier's monthly quotas MUST be shown alongside its price,
  and the fact that quotas do not roll over MUST be stated before any charge.
- **FR-007**: A displayed cap MUST reflect real remaining capacity. An invented
  cap is invented scarcity, which the constitution forbids.
- **FR-008**: The system MUST NOT use false countdowns, invented scarcity,
  hidden cancellation controls, or pre-ticked boxes.

**Paying**

- **FR-009**: A guardian MUST be able to pay without having an account in the
  app, in the same shape feature 004 established for consent.
- **FR-010**: No secret capable of charging a card may be reachable by the
  client, in the repository, or in any document the client can read.
- **FR-011**: Card data MUST NOT be stored in this repository or in the
  project's database.
- **FR-012**: A payment that does not complete MUST leave the tier unchanged,
  and nothing may report success that is not known to have succeeded.
- **FR-013**: A payment that succeeds MUST produce exactly one subscription
  period, however many times the request was retried.
- **FR-014**: A tier at its cap MUST NOT be purchasable, and the refusal MUST
  say the cap is full rather than presenting a failure.
- **FR-015**: Reaching a cap MUST NOT affect anyone whose subscription to that
  tier is already active, including at renewal.

**Counting the month**

- **FR-016**: A swimmer's remaining videos for the current month MUST be
  derivable at the moment of asking, from her tier and from what has already
  been counted.
- **FR-017**: A video MUST count against the quota exactly once, no matter how
  many times the coach opens it. This is what invariant I4 of feature 019
  exists for.
- **FR-018**: Which month a video counts against MUST be decided by a single
  stated rule that does not depend on when the coach happened to watch it, and
  that rule MUST be stated where a swimmer can read it.
- **FR-019**: An unused video MUST NOT carry into the following month.
- **FR-020**: A swimmer who has used her quota MUST be told that, and when the
  next month's begins — not shown an error.
- **FR-021**: A swimmer on the free tier MUST be told what a paid tier includes
  rather than shown a failure when a video would be counted.
- **FR-022**: A quota MUST NOT be resettable by changing the device's clock.

**Cancelling and lapsing**

- **FR-023**: Cancelling MUST take no more steps than subscribing took, and its
  control MUST NOT be placed behind anything that subscribing was not.
- **FR-024**: The guardian MUST be warned before each renewal, with the amount,
  before being charged.
- **FR-025**: A lapsed subscription MUST leave every plan, record, session and
  export the swimmer generated readable. It is read-only, never deleted or
  withheld.
- **FR-026**: A lapsed subscription MUST NOT change the swimmer's
  `comunidadId`, and neither her screen nor the coach's may say she left a
  community nobody removed her from.
- **FR-027**: A lapse MUST stop the delivery of new plans, and nothing else.
- **FR-028**: A cancelled subscription MUST keep its tier until the end of the
  period already paid for.
- **FR-029**: A lapse MUST NOT delete, shorten or hide any video within its
  retention period.

**What the swimmer and the coach can see**

- **FR-030**: A swimmer MUST be able to see her own tier, what it includes, and
  what remains of this month.
- **FR-031**: The coach MUST be able to see how much of a capped tier's
  capacity remains, because it is his week that the cap measures.
- **FR-032**: No price, tier, cap or payment identifier may appear in logs or
  analytics alongside a name, a time or any identifier of a swimmer.

### Key Entities

- **Tier**: What a subscription grants — a name the app shows in Spanish, a
  monthly and a yearly price, a monthly video quota, whether a virtual meeting
  is included, and whether it is capped. The free tier is one of these, so that
  "what a tier gives" has one shape rather than two.
- **Subscription**: A swimmer, a tier, when the current period started and when
  it ends, and whether it has been cancelled. It never carries the community
  she belongs to — that lives in `nadadores/{id}` and feature 012 owns it.
- **Counted video**: That a particular video of feature 019's consumed a
  particular month's quota, recorded once. It is the join between the unit 019
  built and the quota this feature sells.
- **Capacity**: How many places a capped tier has and how many are taken. It is
  about the coach's week, not about the database.

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A guardian can see every tier's complete price and included
  quotas without providing any payment detail, in under one minute from opening
  the app.
- **SC-002**: Changing a price, quota or cap in one place changes it on every
  screen that shows it, with no screen left behind — demonstrated by changing
  each and finding the change everywhere.
- **SC-003**: A guardian with no account in the app completes a payment and the
  swimmer's tier is active, in under five minutes.
- **SC-004**: Cancelling takes no more steps than subscribing, counted and
  compared.
- **SC-005**: A swimmer whose subscription has lapsed can still open, read and
  export everything she generated — 100% of it, with nothing withheld.
- **SC-006**: A swimmer whose subscription has lapsed is still in her
  community, on both her screen and the coach's, with no date suggesting
  otherwise.
- **SC-007**: A video counts against exactly one month's quota, and opening it
  repeatedly changes no count.
- **SC-008**: No price, quota or cap appears anywhere in the interface that did
  not come from the single source of truth, demonstrated by removing that
  source and finding nothing still displaying a figure.
- **SC-009**: No secret capable of charging a card is reachable from the
  client, demonstrated by searching everything the client is served.

---

## Assumptions

Reasonable defaults taken where the description did not specify, each
documented so it can be overturned cheaply:

- **Prices are the coach's figures of 2026-12-01**: free $0; Basic $39.900 a
  month or $399.000 a year; Premium $129.900 a month or $1.299.000 a year. They
  go into code in this feature. The in-person session's floor of $80.000 is
  recorded but belongs to feature 022.
- **A month means the subscription's own period**, not the calendar month. A
  subscription that starts on the 12th gives its video between the 12th and the
  11th. A calendar month would charge on one cycle and meter on another, and
  the difference would show up as a swimmer losing a video she paid for.
- **A video counts in the period it was uploaded in**, not the one it was
  watched in (FR-018). Uploading is hers and watching is his; metering her
  quota by his timing would let a late viewing cost her a video.
- **Upgrading takes effect at once and downgrading at renewal** — the usual
  shape, and the one that never takes away something already paid for. This is
  the roadmap's one genuinely open question and it is coupled to Q2.
- **The yearly price is settled yearly and meters monthly** — twelve months of
  one video, not twelve videos at once. Subject to Q3.
- **A lapse is not a deletion**, so retention periods, consent records and the
  consent history are all untouched by it.
- **The coach grants nothing about tiers by hand**: a tier follows from a
  payment, so a tier that appears without one is a defect and not an
  administrative route. Granting one by hand is out of scope.
- **No scheduled job is introduced**, which is the assumption carrying the most
  weight here. The project has none — feature 019 measured it — and feature 013
  deliberately avoided depending on one. A monthly quota that resets and a
  warning before each renewal both look like scheduled work, but a quota can be
  answered by comparing dates at the moment of asking, the way 019's expiry
  closes without anything running. The planning phase decides whether the
  renewal warning can be answered the same way, and if it cannot, it says why a
  scheduled job was unavoidable rather than quietly adding the project's first.
- **Figures are displayed in COP**, the only currency, with no conversion.
- **The walkthrough is deferred.** On 2026-12-22 the coach decided to go
  straight through 019–022 and do one detailed walkthrough at the end. Feature
  019 already closed without its own. This spec assumes no walkthrough of its
  own; manual validation it needs is named and deferred to the shared one.
  **A bounded exception to these four features, not the new method.**

---

## Out of scope

- **The virtual meeting itself** (feature 021). This feature defines Premium's
  cap and its meeting quota; 021 builds the calendar with its single slot and
  the booking. The seam is the quota and the cap, both in the single source of
  truth.
- **The in-person session** (feature 022). Not a subscription, not a quota, and
  the roadmap already says it can live outside the app until there is demand.
- **Anything about how a video is stored, watched, expires or is destroyed**
  (feature 019, merged). This feature counts and charges.
- **What membership means or how it is granted** (feature 012).
- **A written feedback channel.** Feature 019's D1 closed it and feature 010
  closed it before that.
- **The missing enrolment door.** No coach screen enrols a swimmer: the save
  omits `comunidadId` on purpose and the list filters by it, so a swimmer
  created from "Nuevo perfil" never enters the list of whoever created her. It
  is recorded in `docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md`
  section 1, in feature 027's research and again in 019's. It is named here and
  **not fixed here**, as in the two features before this one.

---

## Rules will move on purpose

A subscription is new data with rules of its own, so Firestore's rules count
will rise from 287. The planning phase states in advance what is expected to
move, so a movement is not mistaken afterwards for an accident. **A movement
for any other reason is a reason to stop and find out, not a number to write
down.**

Starting state, measured on `main` at 7b2951e: `flutter analyze` clean,
`flutter test` 3793 passing and 1 skipped, rules 304 in total — Firestore 287
and feature 019's Storage suite at 17 — and functions 125.

---

## The three decisions, taken 2026-12-23

Three questions were raised and all three are answered. None reverses a
decision taken earlier; two confirm the Assumptions above and one — the cap —
was revised downward within the same day.

- **Q1 — What is Premium's cap?** The constitution requires a cap on any tier
  whose delivery consumes the coach's hours, and requires it to be **real**: an
  invented cap is invented scarcity, which the same principle forbids. So a
  comfortable number cannot be chosen here. It follows from how many hours a
  week he can actually give, and only he knows that. Premium yields roughly
  $59.000 per hour of his work against Basic's roughly $94.000, which is why
  the cap exists at all.
  **Answered 2026-12-23: 50 places, standing.**

  He first said 100 and lowered it to 50 the same day, when the arithmetic was
  put beside it. That arithmetic is recorded here because the constitution does
  not merely require a cap — it requires a cap that is **real**, and this is the
  only place where anyone checks:

  - **100 places** would have been 100 virtual meetings and 300 videos a month.
    At half an hour a meeting and five minutes a video, roughly 75 hours a
    month — about 19 a week — on top of coaching and of building this alone.
  - **50 places** is 50 meetings and 150 videos a month: roughly 37 hours a
    month, about 9 a week. Substantial, and plausible for one person.

  The number stays his, and what the implementation owes him is that changing
  it costs **one line**: the cap is one value in the single source of truth,
  and no screen, rule or count may hardcode fifty anywhere. If the first ten
  Premium subscribers show the week does not hold, lowering it again is an edit
  rather than a feature — which is exactly what happened to this answer within
  a day of giving it.

  Two things follow that the planning phase must honour. The cap is **standing,
  not per month**: it counts places taken, not sales made, so a place frees
  when a subscription ends rather than when a month turns. And FR-015 matters
  more at a cap that may later be lowered than at one that never moves —
  lowering it must never eject anyone already subscribed, only stop new sales
  until places free naturally.

- **Q2 — How is payment actually taken?** No gateway has been chosen, and
  behind the choice is the largest scope fork in the feature: a payment link
  the coach sends and reconciles by hand is a small feature; an integration
  with webhooks, retries and automatic renewal is a different one. The hard
  constraint holds either way — a key that can charge a card never reaches the
  client.
  **Answered 2026-12-23: an integrated gateway with webhooks, retries and
  automatic renewal, through Wompi.**

  This is the larger branch of the fork, and it decides the shape of most of
  this feature. What follows from it, for the planning phase to settle:

  - **Wompi's own behaviour must be read from its current documentation, not
    from memory.** Which events it sends, how it signs them, how it identifies
    a retry of an event already delivered, and what it supports for recurring
    charges are all facts about somebody else's product that change. The plan
    verifies them and records what it found, including anything Wompi does not
    support that this spec assumed.
  - **A webhook is an untrusted request until it is verified.** Anyone can post
    to a public endpoint claiming a payment succeeded. Verifying the signature
    is what separates a subscription from a free one, so it is a requirement
    and not a detail.
  - **Every event can arrive more than once, and out of order.** FR-013 already
    requires one period per payment however many times the request was retried;
    with webhooks that becomes the central property rather than an edge case.
  - **The secret that signs and the secret that charges never reach the
    client** (FR-010), which puts the webhook endpoint and the charge on the
    server side.
  - **Automatic renewal means the money moves without anyone present**, so
    FR-024's warning before each renewal is the only thing standing between a
    renewal and a surprise. Whether it can be sent without the project's first
    scheduled job is the planning phase's hardest question.

- **Q3 — How does yearly billing meter?** The agreed prices include a yearly
  figure, and that pulls in questions with no reasonable default: whether a
  yearly plan gives one video a month or twelve at once, and what happens to a
  guardian who cancels mid-year.
  **Answered 2026-12-23: a yearly plan meters monthly — one video a month, not
  twelve at once — and a mid-year cancellation is neither refunded nor
  credited; it runs to the end of the period already paid for.**

  This confirms the Assumptions above rather than reversing them, and it makes
  the metering rule the same on both billing cycles: **the period that meters
  is the month, whatever the period that bills is**. One rule for counting a
  month, two for charging.

  It also means FR-028 — a cancelled subscription keeps its tier until the paid
  period ends — carries real weight on a yearly plan, where that can be eleven
  months. Someone who cancels in January still has Premium in November, with
  every month's video, and nothing may quietly degrade it in between.
