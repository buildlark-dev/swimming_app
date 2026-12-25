# Feature Specification: The Coach Enrols a Swimmer (028)

**Feature Branch**: `028-inscribir`

**Created**: 2026-12-24

**Status**: Draft

**Input**: The one direction that does not exist. Today she asks to join and he
accepts; he cannot invite. Measured 2026-12-24: zero `inscribir` anywhere in
`lib/`.

---

## Why this spec is not what the roadmap row says it is

The roadmap row calls this "the one direction that does not exist" and lists four
decisions nobody has answered. Both halves are still true. But measuring before
writing turned up something the row does not say, and it changes what this
feature is:

**This direction was specified two years of features ago, and the access rules
make it impossible.**

Feature 012's **FR-013** reads, in full:

> A profile the coach creates himself MUST belong to him from the moment it is
> created, with no request.

That requirement is merged. It is also unenforceable as the system stands, and
the reason is in three lines of `firebase/firestore.rules`:

- A coach **may** create a swimmer profile — but only when it carries **no**
  `comunidadId`.
- Membership **is** `comunidadId` on that profile.
- His list of swimmers is a query for `comunidadId == his own`.

So a profile the coach creates is, by rule, guaranteed to be invisible to him —
the exact opposite of FR-013. And he cannot attach the membership afterwards
either: the update rule requires the profile **already** carry his community, so
a profile without one can never acquire one by any client path.

The walk of 2026-12-20 recorded this from the outside without knowing the cause,
in one line that was left untouched at the time: *a swimmer the coach creates
never enters his own list.*

**Why no test caught it, which is the part worth keeping.** One test covers the
coach creating a profile. It writes `{ nombre: 'Ana' }` — no `comunidadId` — and
asserts success. It passes precisely because it never attempts the thing FR-013
requires. Every test that needs a swimmer to belong to him seeds `comunidadId`
through the **admin** path, which does not pass through rules at all. So no test
has ever exercised a coach attaching a membership, and the suite has been green
over a merged requirement that cannot be satisfied.

That is the same shape as the two the walk of 2026-12-24 closed, and it is now
the third time: **a suite can be green because nothing in it ever builds the
thing the way the product would need to build it.**

So this feature has two halves, and only the second one is new:

1. **Repair**: make FR-013 of 012 true, or retire it in writing. It cannot stay
   merged and impossible.
2. **Build**: the invitation itself — reaching a person who is not yet here.

---

## What 004 assumed, and why it was abandoned

This is not a new idea being bolted on. It is the model the project started with.
`firebase/functions/src/perfil.ts` says so in its own words:

> Feature 004 assumed a closed club: the coach enrols somebody and then asks for
> their guardian's consent. This app is open to anyone, in or out of a club, so
> the person arrives before any enrolment — and the whole consent mechanism is
> keyed by `nadadorId`. Without one, the request was rejected and no email was
> ever sent.

Two things follow, and the spec is built on them:

- **The abandonment was correct and is not being reversed.** Anyone can still
  arrive on their own, without a coach, and that stays the primary path. This
  feature adds a second door, it does not restore a closed club.
- **The reason it was abandoned is this feature's central constraint.** Consent
  is keyed by the profile id. An invitation that reaches someone before any
  profile exists has nothing to key consent to; an invitation that creates a
  profile first has created a minor's data before anyone consented. The spec
  must choose which, and say what it costs.

---

## The identity trap, named up front

The walk of 2026-12-24 found a defect that spanned two whole features: the app
wrote the **profile** id where the rule compares `request.auth.uid`, so the
family's booking button was dead in both 021 and 022, and 4175 Dart tests plus
410 rules tests were green over it. Every test passed the account id in the slot
where the app passes the profile id, so the two were never distinguishable.

**This feature lives in exactly that zone**, and the collision is not
hypothetical:

- For someone who signs herself up, the profile id **is** her account uid.
- A profile the coach creates exists **before** any account, so its id **cannot**
  be her future uid.
- The link between the two is `usuarios/{uid}.nadadorId`, and it already has a
  branch for a profile that predates the account — a new account keeps an
  existing `nadadorId` rather than minting one.

So the mechanism for binding an account to a profile it did not create exists.
What has never happened is anything writing that field for a profile a coach
made. **Every requirement below that writes an identifier says which of the two
it is, and the plan is required to carry that through.**

---

## What already exists, measured on `main` (cf33b47) on 2026-12-24

| What | Where | State |
|---|---|---|
| She asks to join | `solicitudesDeIngreso` | Complete |
| He accepts or declines | `hub.dart:273` / `:279` → `aceptarIngreso` / `rechazarIngreso` | Complete and wired |
| Server grants membership | `comunidad.ts:78` `aceptarIngresoDe` | Complete |
| He invites | — | **Does not exist. Zero `inscribir` in `lib/`.** |
| Coach creates a profile | rule allows, **only without `comunidadId`** | Exists and is useless |
| Someone without an account acts via a link | `canjear`, public on purpose | Complete, reusable shape |
| Account bound to a pre-existing profile | `usuarios/{uid}.nadadorId`, `perfil.ts` | Mechanism exists, never used |

**And the gap that decides the design**: `aceptarIngresoDe` opens a transaction,
reads `solicitudesDeIngreso/{nadadorId}|{comunidadId}`, and **throws `not-found`
when it is absent** — "Esa solicitud no existe, o no es de tu comunidad." The
membership grant that already exists therefore **cannot be reused as-is for an
invitation**, because its first gate is that she asked first.

That leaves exactly two shapes, and D1 below asks which:

- **The invitation writes her request for her**, so the existing grant runs
  unchanged. Cheapest in code, and it means the product records that she asked
  for something she never sent. The constitution forbids pretending something was
  requested when it was not, so this shape is only defensible if the record is
  honestly labelled as an invitation she accepted, not a request she made.
- **A path of its own**, where his invitation and her acceptance are their own
  thing and membership is granted by that. More to build, nothing is faked, and
  it is the only shape in which "he invited, she accepted" and "she asked, he
  accepted" stay distinguishable afterwards.

### Starting state

`flutter analyze` clean. `flutter test` **4188 passing and 1 skipped**. Firestore
rules **410 passing, 0 failing**. Functions **200 passing, 0 failing**. The
implementation re-runs these rather than trusting them.

---

## Law 1581 here, and it weighs more than in 022

Most swimmers are minors. An invitation that he initiates arrives **before anyone
has consented to anything** — that is what makes this different from every path
built so far, where she or her guardian acted first.

Feature 004 built verifiable guardian consent for precisely this situation, and
019 learned that a scope modelled but never requested is a scope nobody granted.

**The starting position, which the requirements below hold to**: an invitation
creates no data about the minor until somebody entitled to consent has done so.
What the coach types to send an invitation is **his** record of who he means to
train, not her profile. Whether that is tenable depends on D2, because an
invitation that must carry a profile to be keyable to consent is an invitation
that creates her data first.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A profile he creates is his (Priority: P1)

The coach adds someone he already trains — a swimmer who may never open the app
at all — and she appears in his list, where he can plan for her. Today he can
create the profile and it vanishes: no rule allows it to carry his community, no
screen shows it, and his own list cannot see it.

**Why this priority**: it is a merged requirement (012 FR-013) that the system
makes impossible, and it is the smaller half. It delivers value with no
invitation, no email and no second person involved: a coach with swimmers he
coaches off-app can plan for them. It is also the half that must be right before
any invitation can land anywhere.

**Independent Test**: create a profile as the coach and query his own list the
way the app queries it. Today the profile is absent. Done means it is present,
and that a second coach's list does not contain it.

**Acceptance Scenarios**:

1. **Given** a coach with a named community, **When** he creates a swimmer
   profile, **Then** it belongs to his community from that moment, with no
   request, and appears in his list.
2. **Given** that profile, **When** a different coach queries his own list,
   **Then** it is absent, and a direct read of it is refused.
3. **Given** that profile, **When** nobody has consented for the person it names,
   **Then** nothing is stored about her beyond what he typed, and the product
   says plainly that this profile has no account and no consent behind it.

---

### User Story 2 - He invites someone to join him (Priority: P1)

The coach invites a person who is not in the app. She — or her guardian —
receives the invitation, and accepting it makes her part of his community
without her having to find him and ask.

**Why this priority**: it is the direction the roadmap names and the one the
coach asked for. It is independently testable and deliverable on top of story 1.

**Independent Test**: issue an invitation, accept it as the invited party, and
confirm the membership exists and is distinguishable from one created by a
request she made.

**Acceptance Scenarios**:

1. **Given** a coach with a named community, **When** he issues an invitation,
   **Then** the product records that **he** invited, never that she asked.
2. **Given** an outstanding invitation, **When** the invited party accepts,
   **Then** the membership begins and he can read her from that moment and not
   before.
3. **Given** an outstanding invitation for a minor, **When** it is accepted
   without a guardian's consent in place, **Then** the membership does not begin
   and the reason says which of the two is missing.
4. **Given** an invitation she declines or ignores, **When** he looks, **Then**
   he can tell the difference between declined, ignored and not yet delivered.

---

### User Story 3 - She is never ambushed by it (Priority: P2)

Being invited is not being enrolled. Nothing of hers becomes readable, and no
membership exists, until she or her guardian acts.

**Why this priority**: it is what keeps story 2 from being a back door into the
consent gate. It is lower only because it is a property of story 2 rather than a
journey of its own.

**Independent Test**: with an invitation outstanding and unaccepted, run the
coach's reads against her. Every one is refused.

**Acceptance Scenarios**:

1. **Given** an outstanding, unaccepted invitation, **When** the coach queries
   anything of hers, **Then** he reads nothing beyond what the invitation itself
   carries.
2. **Given** she already belongs to another community, **When** an invitation
   reaches her, **Then** accepting it does not silently move her, and she is told
   what accepting would mean.
3. **Given** she accepts, **When** she later leaves, **Then** leaving works
   exactly as it does for a membership she requested.

---

### Edge Cases

- He invites someone who **already has an account** in the app, with or without a
  community. Does the invitation find her account, or create a second profile
  beside it? Two profiles for one person is the identity trap above, arriving by
  the front door.
- He invites someone who **already asked to join him** — a request and an
  invitation crossing in flight, both outstanding, pointing the same way.
- He invites the **same person twice**, by two channels.
- The invited party accepts **after** he has deleted the profile, left, or renamed
  the community.
- A profile he created is later **claimed** by a real account: which identifier
  survives, his profile's or her uid.
- An invitation reaches a **guardian**, who consents, for a minor who then never
  signs in at all.
- He invites himself. `Cuenta` already refuses to let a coach be a swimmer of his
  own community; an invitation must not be the way around it.
- A profile he created, never claimed, with plans written against it. It is his
  record of a real person who never arrived.

---

## Requirements *(mandatory)*

### The repair: a profile he creates is his

- **FR-001**: A swimmer profile created by a coach MUST belong to his community
  from the moment it is created, with no request, satisfying 012's FR-013.
- **FR-002**: That profile MUST appear in the list the coach's own screens query,
  and MUST NOT appear in any other coach's.
- **FR-003**: The access rules MUST permit exactly this and nothing wider: a coach
  may attach **his own** community to a profile he creates, and no client may
  attach a community that is not its own, nor change the community on a profile
  that already has one.
- **FR-004**: If the project decides instead that 012's FR-013 was wrong, the
  spec that decides it MUST say so in writing and FR-013 MUST be retired
  explicitly. **A merged requirement that the system forbids may not simply
  remain.**
- **FR-005**: The suite MUST contain a test that attaches a membership through
  the path a client actually uses, not through the admin seeder. The absence of
  that test is why this was invisible, and restoring the defect MUST break it.

### The invitation

- **FR-006**: A coach MUST be able to invite a specific person to his community.
  Nothing about who to invite may be suggested, ranked or automated by the
  product (principle IV).
- **FR-007**: An invitation MUST record that **he** invited. The product MUST NOT
  record that she asked for something she did not send.
- **FR-008**: Acceptance by the invited party MUST be the only thing that turns
  an invitation into a membership, and it MUST be as deliberate an act as the
  coach's acceptance is on the other path.
- **FR-009**: Before acceptance, the coach MUST read nothing of the invited
  person's beyond what the invitation itself carries, enforced where a screen
  cannot bypass it.
- **FR-010**: The coach MUST be able to see his outstanding invitations and
  withdraw one, and withdrawal MUST make it unacceptable from that moment.
- **FR-011**: An invited person MUST be able to decline, and declining MUST NOT
  prevent her from joining later, there or elsewhere.
- **FR-012**: An invitation MUST NOT move a swimmer who already belongs to
  another community without her acting; she belongs to at most one at a time
  (012 FR-008), so she MUST be told what accepting costs before she accepts.
- **FR-013**: An invitation MUST NOT be a way for a coach to become a swimmer of
  his own community.

### Consent and a minor's data

- **FR-014**: An invitation MUST NOT create or store personal data about a minor
  before somebody entitled to consent has consented. What the coach types to
  address an invitation is his own record of intent.
- **FR-015**: Where the invited person is a minor, the membership MUST NOT begin
  until guardian consent is in place, and the refusal MUST say which of
  acceptance or consent is missing — the two MUST NOT be collapsed into one
  message.
- **FR-016**: Nothing here weakens the consent gate of 004 or the reading
  boundary of 012. Consent governs whether her data may leave the device;
  membership governs who may read it; both must be satisfied (012 FR-029).
- **FR-017**: The guardian MUST be told which community is involved (012 FR-028),
  and on this path that is always knowable, because the invitation names it.

### Identity

- **FR-018**: Every requirement that writes an identifier MUST state whether it
  writes the **account** identifier or the **profile** identifier, and the two
  MUST NOT be used interchangeably anywhere in this feature.
- **FR-019**: A person MUST end up with exactly one profile. Claiming a profile
  the coach created MUST bind it to her account rather than creating a second
  one, and the product MUST NOT produce two profiles for one person by any path
  in this feature.
- **FR-020**: Tests for this feature MUST use **distinct values** for the account
  identifier and the profile identifier. Passing one where the other belongs MUST
  break them. Both features walked on 2026-12-24 were dead in production because
  no test ever did this.

### What must not regress

- **FR-021**: Self-signup MUST keep working exactly as it does: anyone may arrive
  without a coach, state her category, and use the app with no community.
  **This feature adds a door; it does not close the open one.**
- **FR-022**: An expiring subscription MUST still not end a membership.
- **FR-023**: Visible vocabulary stays in Spanish; what is published to GitHub,
  this spec included, is in English.

---

## The decisions still open

Four, named by the roadmap on 2026-12-24 when the coach said this needs a spec
and not a patch. **This spec deliberately does not answer them** — each changes
what gets built, and the measurements above change what some of them cost. They
are for `/speckit-clarify`.

### D1 — Does the invitation write her request for her, or get its own path?

The measured constraint: `aceptarIngresoDe` refuses when no request exists, so
the grant that is already built cannot be reused unchanged. Writing her request
for her is the cheapest code and makes the product record a request she never
sent. Its own path builds more and keeps "he invited" and "she asked"
distinguishable forever after. **This is the biggest of the four**, because the
other three sit inside whichever shape wins.

### D2 — By email, or by a code he hands over? And must she have an account first?

The roadmap splits these; measuring joins them, because they answer the same
underlying question: whether the invitation travels to an address the product
holds, or to a person standing in front of him.

A code he hands over needs no email, no address of hers stored, and fits a coach
who meets his swimmers at a pool. An email reaches someone who is not there, and
means the product stores a way to contact a person who has consented to nothing —
which collides with FR-014.

Whether she needs an account first is the same question from the other side: an
invitation that can precede her account is the one `canjear`'s shape already
supports, and it is the one that forces a profile to exist before she does.

### D3 — Does an invitation expire?

**Not by reflex.** 022 measured that reusing `DIAS_DE_VIGENCIA` — seven days,
borrowed from the consent link — was wrong for an appointment hold, because that
hold keeps a scarce hour out of everyone's reach. An invitation holds nothing
scarce, so the cost of a long window is different and smaller, and the cost of a
short one is a swimmer who misses her chance to join and has to be chased.

The figure, if there is one, comes from the single source of truth, and it is its
own figure with its own reason written beside it.

### D4 — What happens when she never accepts?

An invitation nobody answers is the common case, not the edge case. The choices
differ in who is left holding something: it lapses silently, it waits forever in
his list, or he is told so he can ask her in person. If D1 produces a profile
before acceptance, this question also decides what happens to **that profile**,
which may be the only record that a real person exists.

---

## Key Entities

- **An invitation**: a coach offering a membership that does not exist yet,
  before the invited person has asked for anything. It carries who invited, which
  community, how it travels and when it was issued; it is outstanding, accepted,
  declined or withdrawn. It is the mirror of a request to join, and the product
  must be able to tell the two apart after the fact.
- **A coach-created profile**: a swimmer profile that exists before any account
  does. It belongs to his community from creation (012 FR-013), has no account
  behind it, and nobody has consented for the person it names.
- **A claim**: an account taking over a profile that predates it, so one person
  ends with one profile rather than two.

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A profile the coach creates appears in his own list immediately,
  and in no other coach's. Today it appears in **nobody's**, his included.
- **SC-002**: The coach can bring a person who has never opened the app into his
  community without that person having to find him and ask first — the direction
  that is impossible today.
- **SC-003**: With an invitation outstanding and unaccepted, **every** read the
  coach attempts of the invited person is refused, with no exception reachable
  from a screen.
- **SC-004**: No minor's personal data exists in the product as a result of an
  invitation alone, before anyone entitled to consent has consented.
- **SC-005**: After the feature, a person has exactly one profile no matter which
  of the two doors she came through, and that is proved by a test in which the
  account identifier and the profile identifier hold **different** values.
- **SC-006**: Restoring each defect this feature closes breaks at least one named
  assertion. A control that does not fire is reported NOT MEASURED with its
  reason, never marked done quietly.
- **SC-007**: Self-signup is unchanged: someone can still arrive, state her
  category and use the app with no coach at all.

---

## The walkthrough

**This feature carries its own, and inherits no exception.** The bounded
exception the coach granted for 019–022 is spent: that shared walk happened on
2026-12-24, was walked twice, found ten defects and merged as PR 45.

It also has a reason of its own, and a strong one. **An invitation leaves the
product and reaches a real person** — an email, a code, a link — and whether it
arrives, is legible, and can be acted on by someone who has never seen this app
is precisely what no suite can prove. The walk also has to cover the one thing
measuring already showed is easy to get wrong: that the person who accepts ends
up as **one** swimmer and not two.

---

## Out of scope

- **The paid half of 022 and the appointment that is never shown.** Declared as
  **029** on the roadmap. Putting them here would hide them inside another
  feature.
- **Bulk enrolment, imports, rosters, or anything resembling team management.**
  One invitation at a time, deliberately.
- **Suggesting who to invite**, in any form. Principle IV reserves that judgment.
- **Reopening** 019's D1, 019b's D1–D3, 021's D1–D4 or 022's D0–D3.
- **The block of ten weeks that cannot be derived.** Open, measured, and not this.

---

## Assumptions

- The coach's community already exists and is named; 012 built that and it is
  not re-specified here.
- There is **no population to migrate**. 012 recorded that there is nobody to
  link, and nothing since contradicts it, so this is about the shape the product
  has from now on.
- The tokenised-link shape of 004 (`canjear`, public on purpose) is available to
  be reused if D2 goes that way. It is a shape that exists and is tested, not a
  thing to be invented.
- The mail sender works; 019b confirmed it. Whether an invitation uses it is D2.
- The screen bank reaches new screens **if they are supplied to it**. 021
  reported its two screens NOT MEASURED, 022 repaired the instrument rather than
  repeating the report, and found two real defects the moment it did. This
  feature supplies its own screens rather than repeating either.
- No new dependency. If some task believes one is needed, it names the concrete
  problem or it is not added.
