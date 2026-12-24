# Feature Specification: Video That Actually Arrives

**Feature Branch**: `019b-video`

**Created**: 2026-12-24

**Status**: Draft

**Input**: Complete the half of feature 019 that was never reachable: uploading
a video, asking a family to authorise it, watching it, and marking it seen.

## Why this is 019b and not 023

Feature 019 is merged. It shipped the entity, the storage adapter, the retention
rule, the consent scope and — after feature 020 found the collection had no
Firestore rule at all — the rules that protect it. What it did not ship is
anybody who can use any of it.

Numbering this 023 would record that 019 was finished. It was not, and the
pattern that produced it is the one this project has been paying for across
three features: **something built that reaches only one of its two ends**. Naming
it 019b keeps the debt attached to the feature that incurred it.

## This is a principle VII violation, not only a gap

Principle VII's first sentence is not about dependencies. It reads: every
feature MUST deliver a vertical slice a real person can use end to end — *dato →
regla → pantalla*. Feature 019 delivered the first two and not the third, and
nothing in the project measures that.

That reframes this feature. The locks it adds are not method hygiene borrowed
from feature 020's lesson; they are **the first enforcement principle VII has
ever had**. A test that walks the code and demands both ends of a built
mechanism is how "vertical slice" stops being an intention.

## Four loose ends, measured on main (e7775b0) on 2026-12-24

Each of the four appears **exactly once** in `lib/` — its own declaration and
nothing else.

| # | What was built | Where it is declared | Who uses it |
|---|---|---|---|
| 1 | The upload use case, with its three gates in order | `lib/dominio/video/guardar_un_video.dart:128` | **nobody** |
| 1 | The storage adapter that writes bytes and document | `lib/datos/video/video_en_storage.dart:17` | **nobody constructs it** |
| 2 | Asking a family for the `video` scope | `lib/ui/nadador/estado_nadador.dart:607` | **no screen calls it** |
| 3 | Listing or watching a swimmer's videos | — | **there is no read path at all** |
| 4 | Marking a video seen | `vistoEn`, written only on save | **never transitions from null to a time** |

The fourth is the sharpest. Invariant I4 of feature 019 protects a transition
from null to a time, happening once, and the reason written beside it in the
code names feature 020: if it could be written twice, the same video would be
counted twice against the month's quota. **The invariant was built to protect a
transition nobody can cause.**

The second means something plainer: no family has ever been able to authorise
video for their daughter. Feature 019's own merged comment says it — what did
not exist was somebody to ask.

## What already works and MUST NOT be rebuilt

- The quota count. `contarMesesGastados` is its only home and the adapter
  delegates to it. This feature does not give that fact a second home.
- `cuotaDelMes` and the `cuota-del-mes` / `cuota-del-mes-agotada` screens.
- The Firestore rules for `videos` (added by 020 with 14 tests) and the 17
  Storage rules.
- Retention: `diasQueSeGuardaUnVideo`, one period for everyone.
- The duration cap, `segundosQuePuedeDurarUnVideo = 120`.
- The three gates `guardarElVideo` already checks, **in order, before a single
  byte is sent**: consent, then the tier's quota, then duration. The reason is
  written there and this feature keeps it: a refusal that arrives after the
  upload is a long wait on a phone connection that ends in a no.

## Law 1581 weighs more here than anywhere else in the product

A video is a minor's image. Everything else this app stores about her is
training data she produced; this is her face in the water.

So verifiable guardian consent is not a formality that precedes the feature — it
is the first of the three gates, and feature 004 modelled `Alcance.video`
separately years ahead precisely so that this day would not require going back
to every family for everything. The comment 004 left beside the scopes says so.

This spec therefore requires more than "the gate is checked". It requires that
**no upload path can exist that does not pass it**, proved by walking the code
rather than by testing the one path somebody remembered to test. A second upload
path added in six months, by someone who does not know why the gate is there,
must fail a test rather than ship.

## Clarifications

### Session 2026-12-24

- Q: Who asks a swimmer's family for permission to record her — her coach, she
  herself, or the family on their own initiative? (D3) → A: The coach asks, from
  the swimmer's card, as a separate request.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A family is asked whether their daughter may be recorded (Priority: P1)

A guardian who already authorised training data receives a second, separate
request naming video specifically. She grants it or refuses it, and either way
what she already agreed to is untouched and keeps its original date.

**Why this priority**: nothing else in this feature may exist without it, and
nothing else in it is a legal obligation. Feature 019 wrote this story, built
the mechanism and shipped no way to invoke it, so the answer today for every
family in the system is "never asked". It is also the only story here that can
be completed without resolving the dependency question in Q1.

**Independent Test**: request the video scope for a swimmer whose training-data
consent is live; confirm the guardian receives a request naming video, that
granting it leaves the earlier grant's date untouched, and that refusing it
leaves training data working exactly as before.

**Acceptance Scenarios**:

1. **Given** a swimmer whose guardian granted `datosDeEntrenamiento` on a past
   date, **When** her coach asks the family for the video scope and the guardian
   grants it, **Then** the consent record carries both scopes, each with its own
   date, and the training-data date is unchanged.
2. **Given** the same swimmer, **When** the guardian refuses or ignores it,
   **Then** training data keeps working and no video may be uploaded for her.
3. **Given** a swimmer whose family has not been asked, **When** anyone reaches
   the upload path, **Then** it is refused and she is told her family has not
   authorised recording — not that something went wrong.
4. **Given** a granted scope later revoked, **When** revocation takes effect,
   **Then** no new upload is accepted and the videos already stored are
   destroyed, exactly as merged feature 019 already does.

---

### User Story 2 - She records a session and sends it (Priority: P2)

With the scope granted, she picks a video of a session she has swum and sends it
to her coach. If her tier has no video, or this month's are spent, or it runs
too long, she is told **before** anything is uploaded.

**Why this priority**: this is what Premium sells and what the free tier does
not have. Until it exists, a family can pay for three videos a month and spend
none of them. It depends on Q1.

**Independent Test**: with the scope granted and quota available, send a video
and confirm it is stored privately and counts one month-spent record written in
the same transaction; then confirm each of the three gates refuses before any
upload begins.

**Acceptance Scenarios**:

1. **Given** the scope granted and quota left, **When** she sends a video of
   under two minutes, **Then** it is stored privately, the month-spent record is
   written in the same transaction, and the quota she sees drops by one.
2. **Given** a swimmer on the free tier, **When** she reaches the upload path,
   **Then** she is told her tier does not include video, and no bytes travel.
3. **Given** a subscriber whose month is spent, **When** she tries again,
   **Then** she is told when the next month starts, and no bytes travel.
4. **Given** a video longer than the cap, **When** she picks it, **Then** she is
   told the limit before the upload starts, not after it finishes.
5. **Given** an upload that fails part-way, **When** it fails, **Then** no video
   appears in any listing and no month is counted as spent.

---

### User Story 3 - He watches it and marks it seen (Priority: P3)

Her coach sees that a video is waiting, watches it, and marks it seen. She can
watch her own. A coach of another community cannot reach it, in a listing or by
direct reference.

**Why this priority**: it completes the loop and it is the only story that makes
invariant I4 reachable, but a video that can be sent and not watched is still
worth more than one that cannot be sent at all. It depends on Q1.

**Independent Test**: list a swimmer's videos as her own coach and confirm they
appear; as a coach of another community and confirm they do not; mark one seen
and confirm the time is written once and a second attempt changes nothing.

**Acceptance Scenarios**:

1. **Given** a stored video, **When** her own coach lists her videos, **Then** it
   appears, and he can watch it.
2. **Given** the same video, **When** a coach of another community lists or
   requests it directly, **Then** he is refused both ways.
3. **Given** a video not yet seen, **When** he marks it seen, **Then** the time
   is recorded once.
4. **Given** a video already seen, **When** anything attempts to mark it again,
   **Then** the stored time does not change, and the month's quota is not
   counted a second time.
5. **Given** a swimmer whose membership ended, **When** her former coach lists or
   opens her videos, **Then** he is refused, with no sweep having run.
6. **Given** a video past its retention date, **When** anyone lists or opens it,
   **Then** it is gone, and what carried it says so rather than showing a broken
   player.

---

### Edge Cases

- What happens when the family revokes the scope while an upload is in flight?
  The merged destruction path already handles stored videos; this spec requires
  that the in-flight one cannot land afterwards as an orphan.
- What happens when she picks a file that is not a video at all, or one the
  device cannot read the duration of? The duration gate needs a number; a file
  whose duration cannot be determined MUST be refused rather than waved through
  with a guessed value.
- What happens when the same video is sent twice? Each send spends a month, so a
  double tap must not spend two.
- What happens when she sends a video and her subscription lapses before he
  watches it? Feature 020 settled this: the period is taken from the upload, not
  the viewing, so the video stays watchable and nothing is recounted.
- What happens on a device where picking a file is not possible at all? That is
  the whole of Q1, and the answer determines whether this is a message or a
  missing feature.

## Requirements *(mandatory)*

### Functional Requirements

**The gate that is a legal obligation**

- **FR-001**: The coach MUST be able to ask a swimmer's family for the `video`
  consent scope from her card, and that request MUST name video specifically and
  leave every other granted scope untouched with its original date.
- **FR-001a**: The video scope MUST be requested as its own request, carrying
  that scope alone. A request MUST NOT bundle it with another scope, and MUST
  NOT be combined with the request to pay (D3).
- **FR-001b**: A request that was never sent MUST NOT be presented as sent, and
  a swimmer with no address to send to MUST NOT be counted as asked.
- **FR-002**: No upload path MAY exist that does not pass the consent gate. This
  MUST be proved by walking the source rather than by exercising one path.
- **FR-003**: A refusal for lack of consent MUST say that the family has not
  authorised recording, and MUST NOT present itself as an error.

**The upload**

- **FR-004**: A swimmer MUST be able to send a video of a session she has swum.
- **FR-005**: The three gates MUST be checked in their existing order —
  consent, quota, duration — and all three MUST refuse before any byte is sent.
- **FR-006**: A file whose duration cannot be determined MUST be refused.
- **FR-007**: A send that is already in flight MUST NOT be startable a second
  time from the same screen.
- **FR-008**: An upload that does not complete MUST NOT appear as a video and
  MUST NOT spend a month.

**The read path, which does not exist today**

- **FR-009**: A swimmer's videos MUST be listable by her, her guardian and her
  coach, and the listing MUST be constrained by her identifier.
- **FR-010**: A video MUST be watchable by those three and by nobody else,
  neither through a listing nor by direct reference.
- **FR-011**: A video past its retention date MUST be absent from listings, and
  whatever carried it MUST say it is gone rather than fail silently.

**Marking it seen**

- **FR-012**: The coach MUST be able to mark a video seen, and that MUST write
  the time once.
- **FR-013**: A second attempt to mark the same video MUST change nothing —
  neither the stored time nor the month's quota.

**What this feature must not touch**

- **FR-014**: The quota count MUST keep its single home and MUST NOT be given a
  second one, and counting MUST NOT read the bucket.
- **FR-015**: No rule MAY let a client grant itself a tier or read another
  swimmer's video.
- **FR-016**: This feature MUST NOT alter what membership means or how it is
  granted.
- **FR-017**: Logs and analytics MUST NOT carry videos, names, marks or swimmer
  identifiers.
- **FR-018**: No dependency MAY be added without naming the concrete problem it
  solves, per principle VII.

**The enforcement principle VII never had**

- **FR-019**: For every mechanism this feature completes, a test MUST walk
  `lib/` and fail if either end is missing — the use case with no caller, or the
  screen with nothing behind it. This is what makes the vertical slice
  measurable rather than intended.
- **FR-020**: That test MUST carry an anti-vacuum guard asserting it read a
  plausible number of files, so that a change to the code's shape makes it fail
  loudly rather than quietly inspect nothing.

### Key Entities

- **Video**: already modelled by feature 019. Carries its retention end date and
  `vistoEn`, which this feature finally makes transition.
- **Consent record**: already modelled by feature 004, carrying each scope with
  its own grant date. This feature adds no field; it adds the asking.
- **Month-spent record**: already modelled by feature 020, written in the same
  transaction as the video document. Untouched here.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A family can authorise video for their daughter, which no family
  has been able to do since the scope was modelled.
- **SC-002**: A Premium subscriber can spend all three of her monthly videos,
  and a Basic subscriber one — the quotas the product is sold on, deliverable
  for the first time.
- **SC-003**: Every refusal a swimmer can meet — no consent, no tier, spent
  month, too long — reaches her **before** her connection has carried the file.
- **SC-004**: A coach can watch a video and mark it seen, and marking it twice
  changes nothing.
- **SC-005**: A coach of another community is refused both by listing and by
  direct reference.
- **SC-006**: Removing either end of any mechanism this feature completes makes
  a named test fail, measured by removing it.
- **SC-007**: No figure, limit or quota appears outside the single source of
  truth.

## Assumptions

- The merged behaviour of feature 019 is correct where it is reachable. This
  feature adds the ends it lacked and changes neither the entity, the retention
  rule, the destruction path nor the rules.
- Decision D1 of feature 019 stands and is not reopened: she sends, he answers
  at the pool. There is no written reply channel, so "marks it seen" is the
  whole of his answer inside the app.
- Feature 020's decision stands: a video counts in the period it was uploaded in,
  not the one it was watched in.
- The enrollment door that no coach screen provides remains **out of scope**, as
  it was in 019, 020 and 027.
- The consent link not reading its token from the URL fragment remains out of
  scope: it is reported and belongs to merged code.
- The virtual meeting (021) and the in-person session (022) are not modelled
  here.

## The walkthrough: this feature needs its own

The coach decided on 2026-12-22 to run 019 through 022 straight and do one
detailed walkthrough at the end. This spec does not assume that covers 019b, and
it does not assume the opposite either. It decides: **019b needs its own
walkthrough, before the shared one.**

Two reasons, and neither is a preference.

First, every other feature in that group can be verified by reading what it
wrote. This one cannot. Whether a file can be picked, whether its duration can
be read, and whether it plays back are **properties of the device**, not of the
code, and the deferred-walkthrough exception was granted for features whose risk
was in logic. A video feature verified only by tests is a feature verified
nowhere.

Second, this is the only feature in the product that handles a minor's image. A
consent gate that works in tests and fails on a phone is worse than no feature,
because the family was asked and told yes meant something.

The shared walkthrough for 019–022 still happens. This one is additional, it is
short, and it is on the Pixel 7.

## The decisions, taken 2026-12-24

### D1 — Cross-platform, and that costs two dependencies

Picking the file, reading its duration and playing it back are three capabilities
`pubspec.yaml` has none of. The alternative was to use what is already there:
the app is served as a PWA and `package:web` is a dependency, so the browser's
own file input and video element could have covered all three for free.

**The coach chose cross-platform.** Video has to work on the phone app, not only
in the browser, so the figure that matters is not the dependency count: it is
that a feature which exists in one of the two places the product is used is the
same half-delivered shape this whole feature exists to correct.

So two dependencies are added, and principle VII requires each to name its
concrete problem in `plan.md` rather than here. The problems are: **nothing can
choose a video file from a device**, and **nothing can determine a video's
duration or play it back**. The duration one is not cosmetic — `guardarElVideo`
requires a number before it will send a byte, and feature 019's reason for
checking it there is that a refusal after the upload is a long wait on a phone
connection ending in a no. Without a way to measure duration, that gate cannot
be satisfied at all and the whole ordering collapses.

Feature 019 already spent this exception once on `firebase_storage`. The plan
names these two the same way or they are not added.

### D2 — Seen is a button he presses

Marking a video seen is an explicit act, not something implied by opening it.

The cost is known and accepted: some videos he has in fact watched will sit
unmarked in the data. The alternative was worse in a way that is hard to undo —
an accidental tap, a listing that previews, or any future screen that opens a
video for its own reasons would spend the mark, and invariant I4 makes it
unspendable twice. A mark that cannot be corrected must not be given away by
something the coach did not mean to do.

It also keeps feature 019's D1 honest. He answers at the pool; "seen" is his only
answer inside the app, so it should be something he says rather than something
the software infers.

### D3 — The coach asks, from the swimmer's card, as a separate request

The merged mechanism takes the channel as a parameter and never said who
supplies it, which is part of why nobody ever called it. It also lives in
`estado_nadador.dart` — *her* state, not his — so the code's own shape suggested
she would ask her family. **She does not.** Putting a minor in charge of
obtaining consent to her own recording inverts who the protection is for.

The coach asks, from her card, in the same place and the same shape as asking
her family to pay. That shape was built and verified under feature 020 on
2026-12-24: it asks for the address because feature 004 decided the channel
travels with each request and is never stored, and it says plainly what the
family will receive.

**It is a separate request, and that is the part worth defending.** One request
can carry several scopes — the merged callable already accepts a list — so a
single email asking for training data and video together was available and was
rejected. Three reasons:

1. A family that already granted training data would be asked for it again. The
   grant it already gave has a date, and feature 019's own story requires that
   date to survive untouched.
2. One email that asks for two different things gets one answer. Verifiable
   consent under Law 1581 means being able to show *what* was granted and
   *when*; a combined yes cannot distinguish the scope she cared about from the
   one she skimmed past.
3. Each link is single-use, and two things behind one link means one of them
   silently cannot be revisited.

So a family who needs both will receive two emails from him. That is the cost,
and it is the right one: each does one thing, each carries its own date, and
each can be answered on its own. Asking to pay and asking for permission to film
a child are not the same request and must not arrive as one.
