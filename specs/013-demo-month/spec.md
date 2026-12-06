# Feature Specification: The demo month

**Feature Branch**: `013-demo-month`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "para la 013" — the feature's content comes from the roadmap
entry written in the same session (`docs/ROADMAP.md`, section `### 013 — The demo month`)
and from principle VI of the constitution as amended to v2.1.0, which this feature is the
first to implement.

## Why this feature exists

**The app has no door.** A swimmer who installs it today belongs to no community, so
`DondeEsta` answers `NoHaPedido` and every screen that would hold a plan tells her she has
not joined a coach. That is correct, and it is also the entire product, withheld.

The app is independent of any club — anyone who likes to swim can use it — and that
sentence is not true while the only way in is knowing a coach personally. Principle VI
says it in the form this feature has to satisfy: a free tier from which nothing can be
asked is not a tier, it is a waiting room.

## Two decisions this spec makes rather than inherits

**1. A demo month is a mesocycle, not a macrocycle.** A `Macrociclo` is counted backwards
from a competition date — that is the whole of `esqueletoParaMacrociclo`, and the date is
its anchor, not an optional field. A new swimmer has no competition. Giving her one would
be the app filling a gap with a supposition, which rule R3 forbids in that same file. What
the product already has for one month of training is a `Plan`: one ATR phase, several
microcycles, its own lifecycle, audit, version lineage and methodology stamp. The demo
month is one of those.

**2. The demo plan does not carry a model of this swimmer, and must not pretend to.**
`EstructuraConfirmada` carries `modeloDeLaPrueba` and `modeloDelNadador` — steps 2 and 3
of section 4, which principle IV reserves for the coach. A structure confirmed before she
existed cannot contain a model of her. So the demo plan is a plan **for her category**,
and her screen has to say so. A demo that presented itself as designed for her would be
the software signing the coach's name.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The coach confirms what may be offered (Priority: P1)

The coach decides, once per category, which structures a stranger may receive as a demo
month. He reads each one, changes it if he wants, and confirms it. Nothing is offered that
he has not confirmed.

**Why this priority**: It blocks User Story 2 entirely — there is nothing to offer until
it exists — and it is where principle IV lives in this feature. The decision a demo month
embodies is his, given in advance on the structure, which is exactly what the v2.0.0
amendment permits for a deterministic engine.

**Independent Test**: Confirm structures for one category and verify the catalogue reports
three confirmed structures for it and none for the others; verify an unconfirmed structure
is never offered.

**Acceptance Scenarios**:

1. **Given** no structure has been confirmed for any category, **When** the coach opens
   the demo catalogue, **Then** every category reports that it has nothing to offer yet,
   and no swimmer is offered a demo month.
2. **Given** the coach is reviewing a proposed structure, **When** he changes it and
   confirms, **Then** what is offered is what he confirmed, not what was proposed.
3. **Given** a structure is confirmed, **When** he edits it, **Then** a new version is
   created and a demo month already generated from the previous version is unchanged.
4. **Given** only two structures are confirmed for a category, **When** a swimmer of that
   category asks for a demo month, **Then** the demo is not offered for her category and
   she is told so plainly — she is not shown a chooser with two options, nor an empty one.

---

### User Story 2 - A swimmer with no coach receives her demo month (Priority: P1)

A person installs the app, creates her account, and belongs to no community. Where her
plan would be, she is offered a month of training: three structures for her category, of
which she chooses one. She chooses, and she has a month of sessions she can do.

**Why this priority**: It is the feature. Everything else on this list protects it.

**Independent Test**: With a catalogue confirmed for one category, create an account in
that category, choose one structure, and verify a month of sessions is available and
doable without any payment detail being requested.

**Acceptance Scenarios**:

1. **Given** she belongs to no community and her category has three confirmed structures,
   **When** she opens the screen that today says she has not joined a coach, **Then** she
   is offered the demo month.
2. **Given** she is choosing, **When** she reads the three options, **Then** she can tell
   what each one is for and how it differs from the other two before opening any of them.
3. **Given** she is choosing, **When** she reads the offer, **Then** she is told how long
   the month lasts and what happens when it ends, before she chooses.
4. **Given** she chooses one structure, **When** the month is generated, **Then** she has
   a plan she can act on: today's session, marking it done, RPE, observations, and
   discomfort recorded apart — exactly as a swimmer with a coach has.
5. **Given** she has chosen one structure, **When** she returns to the offer, **Then** she
   cannot choose a second one, and the refusal says why.
6. **Given** she reads her demo plan, **When** she looks at what it is, **Then** it says
   it is a plan for her category and was not designed for her in particular.
7. **Given** she is anywhere in this flow, **When** she goes through every step, **Then**
   no screen asks for a payment detail.

---

### User Story 3 - The month ends and nothing of hers is lost (Priority: P2)

Her demo month finishes. The plan and everything she recorded against it stay readable and
exportable. What stops is getting new training, not reaching her own past.

**Why this priority**: It is the half of principle VI that is easy to get wrong and
expensive to get wrong: *"el muro de pago NUNCA bloquea el acceso del usuario a los datos
que él mismo generó"*. A demo that took her records with it would cost more trust than the
demo earns.

**Independent Test**: Generate a demo month, record against it, advance past its end, and
verify the plan and every record are still readable and exportable, and that her
membership is untouched.

**Acceptance Scenarios**:

1. **Given** her demo month has ended, **When** she opens her progress, **Then** every
   session she marked, every RPE and every observation is still there.
2. **Given** her demo month has ended, **When** she asks to export her data, **Then** the
   export contains everything it contained the day before it ended.
3. **Given** her demo month has ended, **When** she opens the app, **Then** she is told
   that it ended and what her options are — she does not find a screen that has quietly
   stopped working.
4. **Given** her demo month is about to end, **When** she opens the app, **Then** she is
   told before it happens, not after.
5. **Given** her demo month has ended, **When** the system looks at where she belongs,
   **Then** her community is exactly what it was: expiry NEVER changes it.

---

### User Story 4 - She joins a coach while the demo is running (Priority: P3)

Halfway through her demo month she asks to join a coach, and he accepts. His plan is what
she trains with from then on. The demo is not deleted and not hidden.

**Why this priority**: It is the path the product wants her to take, so it must not punish
her for taking it mid-month. It is P3 because it presupposes both of the above.

**Independent Test**: Start a demo month, join a community, have a plan published for her,
and verify which plan the app treats as current and that the demo is still readable.

**Acceptance Scenarios**:

1. **Given** she has an active demo month, **When** a coach accepts her and publishes a
   plan for her, **Then** the coach's plan is the one she is shown as current.
2. **Given** her coach's plan and her demo month overlap in time, **When** the app decides
   which plan is current, **Then** the answer is unambiguous and the same every time it is
   asked.
3. **Given** she joined a coach mid-demo, **When** she looks for her demo month, **Then**
   it is still readable, with her records against it.
4. **Given** she joined a coach and then left the community, **When** she looks at her
   screens, **Then** she is not offered a second demo month.

---

### Edge Cases

- **Her category has no catalogue.** She is told the demo is not available for her
  category yet. She is never shown an empty chooser, and the two states are
  distinguishable on screen.
- **The catalogue could not be read.** This MUST NOT look like "no demo available". It is
  the defect this project has now paid for four times — `alVolverLaRed`, `sinContestar`,
  `molestias_firestore` and the pending list — and the rule is settled: a list that could
  not be read is not an empty list.
- **She is a minor and her guardian has not consented yet.** The demo does not bypass the
  consent gate. Feature 004's answer applies unchanged: her data stays on the device until
  a guardian authorises.
- **She changes her category after choosing.** She does not get a new demo month. What
  happens to the one she holds is settled by the counting rule.
- **She is offline when she chooses.** What hangs on the network gets a deadline; a demo
  that spins forever is the defect features 003 and 011 already closed.
- **She deletes her account and creates another.** She is offered a demo month again. The
  count is per account, and the only way to stop this would be a counter that outlives a
  deletion — which would make deleting not deleting.
- **The coach edits a structure while her month is running.** Her month is unaffected: an
  approved plan is immutable and editing creates a version.
- **Her category does not use ATR phases** (`iniciacion`, `tecnificacion`). The engine
  forbids ATR phases there, and it changes nothing: the three structures differ by accented
  component, which is the axis in every category.
- **A category with a very high session frequency** (`altoRendimiento`, ten sessions a
  week). A demo month is then forty sessions. That is what the methodology publishes for
  that category, and the demo does not quietly reduce it.

## Clarifications

### Session 2026-12-01

- Q: What distinguishes the three structures of a category, given that two categories
  forbid ATR phases? → A: The accented training component (technique, aerobic base,
  speed). It is an input the generator already accepts, so the rule holds in all five
  categories with no exception; in the ATR categories a phase may accompany it but does
  not replace it.
- Q: Whose catalogue does a swimmer with no coach receive? → A: The catalogue of the coach
  who runs the app's own community, attributed to him by name. The demo month is his
  design, given away deliberately as the product's shop window.
- Q: Is the demo month counted per account or per person? → A: Per account, and nothing
  that counts it may survive the deletion of an account. Deleting stays deleting, so
  re-registering yields another demo month and that is accepted.

## Requirements *(mandatory)*

### The catalogue — what may be offered

- **FR-001**: The coach MUST be able to confirm, per category, the structures offered as a
  demo month. A structure becomes offerable only by his explicit confirmation.
- **FR-002**: Each structure MUST be readable and editable before he confirms it. A
  proposal that cannot be seen or corrected is not a proposal, it is a decision — the same
  bar `esqueletoParaMacrociclo` and `faseParaCompetencia` already set.
- **FR-003**: The system MUST offer exactly three confirmed structures for a category, or
  none at all. A category with fewer than three MUST NOT offer a demo month.
- **FR-004**: A category that cannot offer a demo month MUST say so to the swimmer in
  words. The system MUST NOT present an empty or short chooser.
- **FR-005**: The system MUST distinguish, on screen, "this category has no catalogue"
  from "the catalogue could not be read".
- **FR-006**: A confirmed structure MUST be immutable. Editing one MUST create a new
  version and MUST NOT alter any demo month already generated from it.
- **FR-007**: Each confirmed structure MUST carry text, written for the swimmer, saying
  what it is for and how it differs from the others in its category.
- **FR-008**: The three structures of a category MUST differ by **accented training
  component** — the component the month emphasises, such as technique, aerobic base or
  speed. The accented component is the axis in all five categories, including the two
  where the engine forbids ATR phases, so the rule has no exception by category.
- **FR-008a**: Each confirmed structure MUST state its accented component, and the three
  of a category MUST NOT share one. Two structures with the same accent are not a choice.
- **FR-008b**: In the categories that use ATR phases, a structure MUST carry a phase, and
  in the two that do not it MUST NOT carry one. The accented component remains what
  distinguishes the three.

  > **Corrected 2026-12-06, during implementation.** This requirement said "MAY also carry
  > a phase". The engine does not allow that choice: `ValidacionPeticion` adds an
  > impediment both for a phase where `usaAtr` is false **and for a missing phase where it
  > is true**. A structure without a phase in `precompetitivo`, `competitivo` or
  > `altoRendimiento` could never generate anything.
- **FR-009**: The structures a swimmer with no coach is offered MUST come from the
  catalogue of the coach who runs the app's own community, and MUST be attributed to him
  by name on the screens where she reads and chooses them. A demo month is his design,
  given away on purpose as the product's shop window.
- **FR-009a**: Attribution MUST name the coach, never an identifier, and MUST survive into
  the demo month she ends up holding, so she can see later whose plan she is following.
- **FR-009b**: A confirmed structure MUST carry its own target stroke and target event, and
  the demo month MUST take them from the structure and never from the swimmer's profile.

  > **Added 2026-12-06, during implementation.** A stranger who has just installed the app
  > has no target stroke and no target event, and the engine refuses a request whose target
  > event is empty — so the demo month could not be generated at all. Taking them from her
  > profile would also make two swimmers who choose the same structure receive different
  > plans, which FR-015 confines to pool length. A declared focus is part of what the coach
  > confirmed; it is not a model of her, so FR-013 is untouched.

### What the demo month is

- **FR-010**: A demo month MUST be one mesocycle — what the product calls a `Plan` — and
  MUST NOT be a `Macrociclo`.
- **FR-011**: The system MUST NOT invent a competition date. No field of the demo month
  may be derived from a date the swimmer did not give.
- **FR-012**: A demo month MUST carry the methodology version and the audit that every
  plan carries, and MUST record that it was generated rather than written by hand.
- **FR-013**: A demo month MUST NOT claim a model of this swimmer. Her screens MUST state
  that the plan is for her category and was not designed for her in particular.
- **FR-014**: A demo month MUST NOT enter the coach's request queue. There is no coach to
  sign it; it is chosen from what he already signed.
- **FR-015**: Generation MUST be deterministic: two swimmers of the same category who
  choose the same structure, with the same pool length and the same start date, MUST
  receive identical plans. Where two plans differ, the difference MUST be traceable to a
  named field of the swimmer's own profile.
- **FR-016**: A demo month MUST respect the session frequency and the per-session volume
  range the methodology publishes for the swimmer's category.
- **FR-017**: A demo month MUST last four weeks.

### Choosing it

- **FR-018**: A swimmer who belongs to no community MUST be offered the demo month on the
  screens that today tell her she has not joined a coach.
- **FR-019**: She MUST be able to read what each of the three structures is before
  choosing, without having to choose one to find out.
- **FR-020**: She MUST be told, before choosing, how long the demo month lasts and what
  happens when it ends.
- **FR-021**: She MUST choose one structure and only one. The system MUST refuse a second
  choice, and MUST say why it is refusing.
- **FR-022**: No screen in the demo flow may request a payment detail, and none may
  require a subscription.
- **FR-023**: Once she has her demo month, she MUST be able to act on it exactly as a
  swimmer with a coach acts on hers: today's session, marked done, RPE, observations, and
  discomfort recorded apart.
- **FR-024**: Choosing MUST have a deadline when it depends on the network, and a choice
  that did not reach the server MUST NOT look as though it had.
- **FR-025**: A swimmer who already belongs to a community MUST NOT be offered a demo
  month.

### Minors

- **FR-026**: The demo month MUST NOT bypass the consent gate. For a minor whose guardian
  has not authorised, her data stays on the device, exactly as feature 004 requires. Being
  a demo is not an exemption.
- **FR-027**: The demo month MUST NOT introduce a new consent scope, and MUST NOT require
  going back to families who have already consented.
- **FR-028**: No name, mark, identifier or category of a swimmer may appear in logs or
  analytics as a result of this feature.

### When the month ends

- **FR-029**: At the end of the month the demo month MUST become read-only. Nothing of
  hers is deleted.
- **FR-030**: After it ends she MUST still be able to read the plan, read every record she
  made against it, and export them.
- **FR-031**: The end of a demo month MUST NOT change the community she belongs to, and
  MUST NOT change any membership field.
- **FR-032**: She MUST be warned before her demo month ends, and told clearly once it has
  ended, with what she can do next.
- **FR-033**: The system MUST NOT grant a second demo month, and the refusal MUST say why.
- **FR-034**: The system MUST count a demo month **per account**, and MUST NOT hold any
  identifier that survives the deletion of an account in order to count demo months.
- **FR-034a**: Deleting an account MUST remain a deletion. No residue of this feature may
  outlive it, which means a person who deletes her account and creates another is offered
  a demo month again, and that is accepted rather than prevented.

### Meeting a coach

- **FR-035**: Joining a community MUST NOT delete, hide or stop a running demo month.
- **FR-036**: When a coach's published plan and a demo month both cover today, the system
  MUST resolve which is current unambiguously and identically on every reading, and the
  coach's plan MUST win.
- **FR-037**: Leaving a community MUST NOT grant a new demo month.

### Key Entities

- **Demo structure**: something the coach has confirmed as offerable for a category. Holds
  the training structure, the text the swimmer reads, the category it belongs to, its
  version, and the fact and moment of his confirmation. It is not a plan for anybody.
- **Demo catalogue**: the confirmed structures for one category. Has three states that
  must stay distinguishable: three confirmed, fewer than three, and unreadable.
- **Demo month**: the mesocycle generated when a swimmer chooses a structure. It is a plan
  belonging to her, with her records against it, plus which structure it came from, when it
  starts, when it ends, and whether it has ended.
- **Nadador** *(exists)*: gains nothing that outlives the deletion of her account. The demo
  month is counted against the account that holds it. Her `comunidadId` is not touched by
  this feature.
- **Plan** *(exists)*: a demo month is one, with the existing lifecycle, audit, methodology
  stamp and origin.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A person who installs the app, knows no coach and pays nothing can be looking
  at a session she can do within five minutes of opening it for the first time.
- **SC-002**: For each of the five categories, the app either offers three structures or
  states that the demo is not available for it yet. No category ever presents a chooser
  with fewer than three options.
- **SC-003**: On the day after a demo month ends, 100% of the sessions, RPE values and
  observations the swimmer recorded are still readable, and the export contains all of
  them.
- **SC-004**: Repeating the same choice — same category, same structure, same pool length,
  same start date — produces an identical plan on every run.
- **SC-005**: Zero screens reachable in the demo flow request a payment detail or require a
  subscription.
- **SC-006**: Zero screens present a demo month as designed for the swimmer personally.
- **SC-007**: For a minor without guardian authorisation, zero fields of her demo month
  reach the server.
- **SC-008**: In 100% of cases where the catalogue cannot be read, the screen differs from
  the screen shown when the category genuinely has no catalogue.
- **SC-009**: A swimmer's community membership is identical, field by field, before and
  after her demo month expires.
- **SC-010**: Every demo month generated respects its category's published session
  frequency and per-session volume range, with zero exceptions.

## Assumptions

- **A month means four weeks.** The methodology counts in microcycles and a calendar month
  does not divide into them. Recorded here because it is a choice, not a fact.
- **The demo month starts the day she chooses it.** Nothing in the feature asks her for a
  start date, and asking would be a question with no good answer for someone who has not
  trained yet.
- **It reuses the plan lifecycle unchanged** — `borrador → aprobado → publicado`,
  immutability on approval, version lineage. Feature 009 established that a `Plan` is
  already a mesocycle; this feature invents no second lifecycle.
- **It reuses the consent gate unchanged**, including `Alcance` as it stands. Feature 004
  left a comment saying that discovering later that something needs a scope of its own
  would mean asking every family again; this feature does not create that situation.
- **The coach confirms the catalogue himself**, as one act per category, and the product
  tolerates the catalogue being complete for some categories and absent for others.
- **Her pool length is hers** and may legitimately vary the generated plan. It is the one
  profile field expected to do so.
- **The accented component is enough of a difference to be worth choosing.** Three months
  of the same volume that accent technique, aerobic base and speed are three different
  months, and the text of FR-007 is what makes that legible to her.
- **Giving the catalogue away is intended.** Feature 012 recorded that a coach's training
  design is what still travels through `planes`; here it travels on purpose, with his name
  on it, which is what a shop window is.
- **Nothing here is a payment.** Prices, tiers, quotas and caps are feature 015. This
  feature must be complete and usable with no payment system in existence.

## Out of scope

- Payment, subscription, tiers, prices, quotas and caps — feature 015.
- Video and feedback video — feature 014.
- The virtual meeting — feature 016.
- The in-person session — feature 017.
- Any change to how a coach designs plans for swimmers who are already his.
- Any change to the community boundary built in feature 012.

## Dependencies

- **Feature 002** — the deterministic generator. FR-015 is its guarantee, borrowed.
- **Features 004 and 006** — accounts, roles and verifiable guardian consent. FR-026 and
  FR-027 are theirs, unchanged.
- **Feature 009** — a `Plan` is a mesocycle, and the plan lifecycle. FR-010 rests on it.
- **Feature 012** — `DondeEsta` and `NoHaPedido`, which is the state this feature serves,
  and the community boundary FR-031 must leave alone.
- **Constitution v2.1.0, principle VI** — the demo month, three structures per category
  confirmed in advance, one choice only, read-only on expiry, and expiry not ending a
  membership.
