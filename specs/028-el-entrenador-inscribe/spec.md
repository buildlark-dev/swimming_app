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

## Clarifications

### Session 2026-12-24

- Q: When the coach invites somebody, what does the product record, and what
  grants the membership? (D1) → A: **Reuse the existing collection, mark the
  origin, and let her acceptance trigger the grant.** An invitation is written
  into `solicitudesDeIngreso` carrying that it is an invitation and who issued
  it; the grant transaction and the rule shape are reused rather than
  duplicated; what changes is **who may trigger the grant** — for a request it
  is the coach, for an invitation it is her.
- Q: How does the invitation travel, and may it arrive before she has an
  account? (D2) → A: **Both channels, with a code handed over as the default.**
  A code he reads out needs no address of hers; email reaches someone who is not
  in front of him. Either may precede her account.
- Q: Does an unanswered invitation expire by itself? (D3) → A: **Yes, on its own
  figure from the single source of truth** — its own number with its reason
  beside it, never `DIAS_DE_VIGENCIA`.
- Q: When she never answers, what becomes of the invitation and of the profile
  he created? (D4) → A: **The invitation lapses silently; the profile stays.**
  The profile is his work and survives; the invitation simply ends.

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
  record of a real person who never arrived. **This is now the expected end
  state of an unanswered invitation**, not a failure.
- A code **read out wrong** at the pool, and the same code **typed by the wrong
  person**. A code that identifies nobody until redeemed is redeemed by whoever
  holds it.
- The **same invitation issued twice by different channels** — a code and an
  email for one person — and one of the two redeemed.
- An invitation that **expires between her opening it and accepting it**.
- An email invitation that expires while the address is still stored: the
  address must be gone, and something must have actually removed it.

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
- **FR-007**: An invitation MUST record that **he** invited, carrying its origin
  and who issued it, and MUST be stored alongside requests rather than in a
  collection of its own. The product MUST NOT record that she asked for
  something she did not send, and the two origins MUST remain distinguishable
  for as long as either record exists.
- **FR-008**: Acceptance by the invited party MUST be the only thing that turns
  an invitation into a membership, and it MUST be as deliberate an act as the
  coach's acceptance is on the other path. **The grant MUST therefore accept a
  different caller depending on origin** — the coach for a request, the invited
  party for an invitation — and MUST refuse the other way round in each case.
- **FR-008a**: There MUST remain exactly **one** place where a membership is
  granted. Two origins MUST NOT become two grants. 026 measured what the second
  copy costs: a locally rewritten copy of a shared rule left every test passing,
  and a duplicate that is right today is still a duplicate.
- **FR-008b**: The existing request path MUST keep working unchanged, and its
  tests MUST pass without being edited to accommodate this feature. Changing the
  single grant is changing load-bearing code; an edit to those tests is a signal
  that the change went further than it should.
- **FR-009**: Before acceptance, the coach MUST read nothing of the invited
  person's beyond what the invitation itself carries, enforced where a screen
  cannot bypass it.
- **FR-009a**: An invitation MUST be issuable in two ways: a **code he hands
  over**, which is the default, and **email**. Both MUST be able to precede the
  invited person having an account.
- **FR-009b**: The code path MUST store no contact detail of the invited person
  at all. A code MUST NOT identify anybody until it is redeemed.
- **FR-009c**: Where email is used, the address MUST be stored **only for the
  life of that invitation**, MUST NOT be reused for a later one, MUST NOT reach
  any profile, and MUST be **removed** when the invitation is accepted,
  withdrawn or expires. It MUST NOT merely be treated as expired while remaining
  stored: a stale appointment hold is a harmless field, a stale contact address
  of a minor is the data still being there.
- **FR-010**: The coach MUST be able to see his outstanding invitations, each
  with the date it was issued, and withdraw one; withdrawal MUST make it
  unacceptable from that moment.
- **FR-010a**: An invitation MUST expire. The window MUST be its own figure in
  the single source of truth with its reason written beside it, and MUST NOT be
  `DIAS_DE_VIGENCIA` nor any figure borrowed from another feature.
- **FR-010b**: Expiry MUST lapse the invitation **silently** — nothing is sent to
  anyone — and MUST leave any profile the coach created untouched. His work
  survives an invitation nobody answered.
- **FR-010c**: An expired invitation MUST be unacceptable, and the person
  presenting it MUST be told it has expired rather than that it is invalid. The
  three reasons an invitation can fail — expired, withdrawn, never existed —
  MUST NOT be collapsed into one message where doing so would mislead the person
  holding it.
- **FR-010d**: Enforcing expiry MUST NOT add a second scheduled job. The project
  has exactly one and a lock fails on a second; a window measured in days can be
  served by the daily job that already exists, which is why the refusal 022
  recorded does not apply here.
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

## The decisions, answered

Four, named by the roadmap on 2026-12-24 when the coach said this needs a spec
and not a patch. **All four are answered**, on 2026-12-24, and each is recorded
below with what it rules out and what it costs.

**Answering them in order changed two of them.** D1 produced a third shape that
neither of the two the roadmap imagined had reached: reuse the record and the
grant, distinguish the origin, and move the trigger. And D2's answer gave D3 the
reason it was missing — the window stops being about scarcity, which an
invitation has none of, and becomes a bound on how long a minor's contact
address may be held. **A question that looked arbitrary got a defensible figure
by answering a different one first.**

### D1 — ANSWERED: the collection is reused, the origin is recorded, and she grants

**One record, two origins, and the trigger moves with the origin.**

An invitation is written into the collection that already exists, carrying that
it **is** an invitation and who issued it. The grant transaction, its rule and
its concurrency shape are reused rather than duplicated. What changes is who may
trigger the grant: for a request it stays the coach, and **for an invitation it
is her acceptance**.

This was chosen over the two obvious alternatives for reasons worth keeping:

- **Over "he writes her request and accepts it"**: that is by far the cheapest
  code — nothing on the existing path is touched — and it fails twice. The
  product would record that she asked for something she never sent, which the
  constitution forbids; and because he would write and accept in one act, **she
  would never act at all**, leaving FR-008 without the deliberate acceptance it
  requires. It would have forced FR-007 and FR-008 to be rewritten to match the
  implementation, which is the wrong direction.
- **Over a separate collection of its own**: cleanest on paper and the most
  expensive, because it produces **a second place where a membership is
  granted**. 026 measured exactly that cost — a locally rewritten copy of a
  shared rule left every test passing, and the finding was recorded as «a
  duplicate that is right today is still a duplicate». One grant with two
  origins is the shape that does not create one.

**What this answer costs, stated plainly**: `aceptarIngresoDe` today admits only
the coach as caller and refuses when no request document exists. Both change.
That function is the single place a membership is granted, so changing it is
changing load-bearing code, and the suite covering the existing path must keep
passing untouched — that is a requirement below, not a hope.

### D2 — ANSWERED: both channels, with the handed-over code as the default

A code he reads out at the pool is the ordinary way, and email is there for
reaching someone who is not in front of him. Either may arrive before she has an
account; a code points at nobody until it is redeemed.

**The default matters and is not decoration.** The code path stores no address
of hers at all, which is what principle V's minimisation asks for and what keeps
FR-014 whole: inviting, by that path, creates no datum of the minor whatsoever.

**And the email path's cost is real, so the spec carries it rather than hiding
it**: the product will hold a way to contact a person who has consented to
nothing. That is only acceptable if the address is bounded, which is exactly
what D3 turned out to provide.

### D3 — ANSWERED: it expires, on its own figure from the single source of truth

Its own number, with its reason written beside it, and **never**
`DIAS_DE_VIGENCIA` — 022 measured that borrowing those seven days by reflex was
wrong, and the lesson is the reflex, not the number.

**D2's answer gave this figure the reason it was missing.** The question as the
roadmap posed it was awkward, because an invitation holds nothing scarce: there
is no hour kept from anyone, so a window looked like a number defending nothing.
With email in scope the window stops being about scarcity and becomes **a data
retention bound**: it is how long the product may hold a way to contact a person
who has consented to nothing. That is a reason a figure can be defended by, and
it is the reason that goes beside it in the single source of truth.

**What that forces, and it is a requirement rather than a plan note.** 022's
hold expires *by being read*, and accepted as its cost that the stale field
survives until something overwrites it. **That is not sufficient here.** A stale
appointment hold is a harmless field; a stale contact address of a minor is the
data still being there. Expiry must therefore actually remove the address, not
merely cause it to be disregarded.

**And the constraint that blocked 022 does not block this**, which is worth
stating so the plan does not inherit a refusal that no longer applies: a sweep
was rejected there because a hold measured in hours cannot wait for a job that
runs once a day. An invitation window measured in days **can**. The project's
single scheduled job already runs daily, and giving existing work to it is not a
second job, so the lock that fails on a second one is not threatened.

### D4 — ANSWERED: the invitation lapses silently, and the profile stays

The two are separated, and separating them is what makes the answer safe: **the
profile is his work** — a real person he trains, possibly with plans written
against her — so it survives an invitation nobody answered. The invitation is
only the offer of an account, and it simply ends.

**The cost is that he is not told**, and it is recorded here rather than
discovered later: a family that meant to accept late meets a dead code, and he
has no signal that it lapsed, so he learns only by asking. He accepted that,
and the mitigation that exists for free is FR-010 — his outstanding invitations
are visible to him with the date they were issued, so the information is
available by looking even though nothing pushes it at him.

Lapsing is also what deletes the stored address on the email path, which is why
D3 and D4 answer to the same window.

---

## Key Entities

- **An invitation**: a coach offering a membership that does not exist yet,
  before the invited person has asked for anything. **It is the same record as a
  request to join, distinguished by its origin**, so there is one collection and
  one grant rather than two of each. It carries who invited, which community,
  how it travels, when it was issued and when it expires; it is outstanding,
  accepted, declined, withdrawn or expired. On the email path it also carries an
  address, which lives only as long as it does.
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
- **SC-004**: An invitation issued by the default path — a code handed over —
  leaves **no** contact detail or personal datum of the invited person anywhere
  in the product. Where email is used instead, the address exists only while
  that invitation does, and is gone once it is accepted, withdrawn or expired.
- **SC-004a**: After a membership begins, the product can still say whether it
  came from a request she made or an invitation he issued. Collapsing the two
  into one indistinguishable record is a failure of this feature.
- **SC-004b**: There is exactly one place in the system where a membership is
  granted, before this feature and after it.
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
is precisely what no suite can prove.

**D2's answer makes that two walks and not one**, because the two channels fail
in ways that have nothing in common: a code is misread, mistyped or handed to
the wrong person, while an email does not arrive, lands in spam, or arrives with
a link that the person's mail client mangles. Both must be walked by hand. The
email half also joins the short list of things this repository cannot prove
about itself, alongside the first real charge. The walk also has to cover the one thing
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
  be reused, and **D2's answer means it is**: an invitation may precede the
  invited person's account on either channel. It is a shape that exists and is
  tested, not a thing to be invented.
- The mail sender works; 019b confirmed it. **D2 put it in scope**, as the
  non-default channel.
- The screen bank reaches new screens **if they are supplied to it**. 021
  reported its two screens NOT MEASURED, 022 repaired the instrument rather than
  repeating the report, and found two real defects the moment it did. This
  feature supplies its own screens rather than repeating either.
- No new dependency. If some task believes one is needed, it names the concrete
  problem or it is not added.
