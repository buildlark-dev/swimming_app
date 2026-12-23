# Feature Specification: Video

**Feature Branch**: `019-video`

**Created**: 2026-12-22

**Status**: Draft

**Input**: User description: "Video: uploading, watching and retention, on the consent scope modelled since feature 004."

---

## Two premises were measured before this spec was written, and both were wrong

Features 025, 026 and 027 each found that the sentence describing the defect was
not the defect. This spec starts by stating what measuring found, because both
corrections change what this feature is.

### Premise 1 — the video scope is NOT already consented

The roadmap says this feature "removes two refusals and activates a scope that
is already consented; it does not go back to the families." **The second half is
false**, measured on 2026-12-22:

| Where | What it does |
|---|---|
| `lib/dominio/consentimiento/consentimiento.dart` | `Alcance` has two values, `datosDeEntrenamiento` and `video`, and granting one does not grant the other (FR-023 of feature 004) |
| `firebase/functions/src/consentimiento.ts:206` | `emitirSolicitud` accepts `alcances` and falls back to `['datosDeEntrenamiento']` |
| `lib/datos/servidor/operaciones.dart:425` | `pedirConsentimiento` has the same default |
| `lib/ui/alta/estado_alta.dart:394` | the **only** place the app ever requests consent, and it passes no `alcances` |

So **no family has ever consented to video**. Every live consent covers training
data alone.

**What feature 004 actually bought, and it is not nothing.** Its comment warned
that discovering later that video needs a scope of its own would mean going back
to every family — meaning re-asking for *everything*, invalidating consents
already given. Modelling the scope early made the data *shape* ready, so adding
`video` to an existing consent neither re-issues the training-data consent nor
invalidates it. What was avoided was re-asking for all of it. What was never
avoidable is asking for the new one.

**Consequence for scope**: this feature includes asking each family for the
video scope, as an addition to a consent that stands. That is a user journey,
not a flag, and it is US1 below.

### Premise 2 — "a feedback video" has no sender today

The paid tiers sell "un video de retroalimentación al mes" (Basic) and "tres
videos de análisis y retroalimentación al mes" (Premium). A feedback video is
something the **coach** sends back.

But `lib/dominio/analisis/peticion_de_feedback.dart` says, in its own words:
**"No hay respuesta escrita"** — the coach marks the request seen and answers at
the pool. That was clarification Q2 of feature 010, decided deliberately: *"una
app que ofreciera un campo de respuesta prometería un canal que nadie va a
atender a las once de la noche, y un canal prometido y desatendido es peor que
no tenerlo."*

And the `video` field that exists today hangs on `PeticionDeFeedback` — on **her
request**, not on his reply. The shape that exists supports her sending; the
price implies him sending.

**Decided by the coach on 2026-12-22: she uploads, he answers at the pool.**
Feature 010's decision stands, untouched — no reply channel is created, and
nothing is promised that nobody attends.

That settles what the tier actually sells, and it is worth writing plainly
because feature 020 will have to count it: "un video de retroalimentación al
mes" names **her** video, and what Basic sells is *"he watches one video of
yours a month"*. The unit 020 counts is an upload of hers that he watched, not a
reply of his. If 020 ever counts replies it will be counting something this
feature does not build.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The family is asked for the video scope, once (Priority: P1)

A guardian who already authorised training data receives a second, separate
request: may her daughter's swimming be recorded and stored. She can say yes to
this without touching what she already agreed to, and she can say no and lose
nothing she has.

**Why this priority**: nothing else in this feature may exist without it. Under
principle V, no video may be uploaded for a minor without verifiable guardian
consent, recorded with a date. This is also the story that corrects premise 1 —
without it the feature would silently rely on a grant nobody gave.

**Independent Test**: request the video scope for a swimmer whose training-data
consent is already live; confirm the guardian receives a request naming video
specifically, that granting it leaves the earlier consent untouched and dated as
it was, and that refusing it leaves training data working exactly as before.

**Acceptance Scenarios**:

1. **Given** a swimmer whose guardian granted `datosDeEntrenamiento` on a past
   date, **When** the video scope is requested and the guardian grants it,
   **Then** her consent record carries both scopes, each with its own date, and
   the training-data grant keeps its original date.
2. **Given** the same swimmer, **When** the guardian ignores or refuses the video
   request, **Then** training data continues to work unchanged and no video may
   be uploaded for her.
3. **Given** a swimmer of adult age, **When** the video scope is requested,
   **Then** she grants it herself, with no guardian involved.
4. **Given** a guardian who granted video and later revokes it, **When** the
   **Then** no new video may be uploaded for that swimmer, **and** the videos
   already stored for her are destroyed (see FR-017a).

---

### User Story 2 - She records a session and asks him to look at it (Priority: P2)

She attaches a video to the feedback request she can already make about one
session she has swum. He opens it, watches it, and marks it seen.

**Why this priority**: this is the journey the existing data shape was built for
— `PeticionDeFeedback` already carries a `video` field and `ReferenciaDeVideo`
already exists. It is the smallest thing that makes video real, and it does not
is the journey decision D1 confirmed: she sends, and he answers at the pool.

**Independent Test**: with the video scope granted, attach a video to a feedback
request, confirm the coach of her community can watch it, and confirm a coach of
another community cannot — neither in a listing nor by direct reference.

**Acceptance Scenarios**:

1. **Given** a swimmer with the video scope granted, **When** she attaches a
   video to a feedback request, **Then** the request is accepted and the video is
   stored privately.
2. **Given** a swimmer **without** the video scope, **When** she attempts to
   attach a video, **Then** the attempt is refused and she is told that her
   family has not authorised recording — not that something went wrong.
3. **Given** a stored video, **When** her own coach opens the request, **Then** he
   can watch it.
4. **Given** the same video, **When** a coach of a different community attempts to
   reach it, **Then** he is refused — the listing does not show it and a direct
   reference does not serve it.
5. **Given** a stored video, **When** she opens her own request, **Then** she can
   watch her own video.
6. **Given** a swimmer removed from a community, **When** her former coach next
   lists or opens her videos, **Then** he is refused, without any sweep having
   run over the stored files.

---

### User Story 3 - A video does not live forever (Priority: P3)

Every stored video carries a declared retention period. When it expires the
video stops being reachable, and what the swimmer is shown says so rather than
failing.

**Why this priority**: principle V requires that *todo video tiene plazo de
retención declarado*. It is P3 only because it cannot be built before there is a
video to retain, not because it is optional — a video stored with no declared
end is a constitutional violation the moment the first one is uploaded.

**Independent Test**: store a video with a retention period, move the clock past
it, and confirm the video is no longer reachable by anyone — swimmer, guardian
or coach — and that each of them sees a stated reason rather than an error.

**Acceptance Scenarios**:

1. **Given** a video within its retention period, **When** anyone entitled opens
   it, **Then** it plays.
2. **Given** a video past its retention period, **When** her coach opens the
   request it belonged to, **Then** the request is still there, still shows her
   question, and says the video is no longer kept.
3. **Given** a video past its retention period, **When** she opens her own
   request, **Then** she sees the same thing he does: the question survives, the
   video does not.
4. **Given** a swimmer who asks for her data, **When** the export is produced,
   **Then** it lists the videos that exist and does not claim ones that have
   expired.

---

### Edge Cases

- **A guardian grants video but the swimmer is no longer in any community.** The
  file may exist; nobody but she and her guardian may watch it. Membership
  decides who watches, not whether it exists.
- **A video uploaded while consent was live, after consent is revoked.**
  Revocation withdraws the legal basis under which the file was stored, so the
  video goes the same way a deletion does: destroyed. **This is a reading drawn
  from the coach's answer on deletion, not an answer he gave about revocation**
  — it is written here so that it can be corrected rather than assumed.
- **A video whose upload did not finish.** A partial file is not a video. It must
  not appear in any listing, and it must not consume retention as if it were
  complete.
- **The same session asked about twice.** `PeticionDeFeedback` already derives a
  deterministic id from swimmer, plan and session, so a second request about the
  same session is the same request. Whether attaching a second video replaces the
  first or is refused must be decided; refusing is the safer default, since
  silently replacing destroys something she sent.
- **A video larger than the app can carry on a phone connection.** The upload has
  to survive a dropped connection or say plainly that it did not, in keeping with
  feature 011's retrying send; it must not report success for a file that is not
  there.
- **Retention expiring while the coach is watching.** Expiry must not be
  something a reader can extend by holding a session open.
- **An adult swimmer with no guardian.** She grants the scope herself; there is no
  second party to ask and nothing may block waiting for one.

---

## Requirements *(mandatory)*

### Functional Requirements

**Consent**

- **FR-001**: The system MUST request the `video` consent scope as a request of
  its own, separate from `datosDeEntrenamiento`, and MUST NOT re-request or
  invalidate a training-data consent that is already live.
- **FR-002**: The system MUST NOT accept a video for a swimmer whose live consent
  does not include the `video` scope.
- **FR-003**: When a video is refused for lack of consent, the system MUST say
  that recording has not been authorised. It MUST NOT present this as a failure,
  and MUST NOT offer a way to proceed without the grant.
- **FR-004**: A consent record MUST carry each scope with its own grant date, so
  that when video was authorised is answerable separately from when training data
  was.
- **FR-005**: Revoking the `video` scope MUST stop new uploads for that swimmer
  from the next attempt onward, with no sweep required for it to take effect.

**Who may watch**

- **FR-006**: Only the swimmer, her guardian and her coach may watch a video
  (principle V). The system MUST deny every other reader by default.
- **FR-007**: "Her coach" MUST be decided by the single existing community
  predicate, which six collections already use. This feature MUST NOT introduce a
  second way of asking who may read a swimmer's data.
- **FR-008**: A listing of a swimmer's videos MUST be constrained by her
  identifier, so that what it may return is provable from the request itself and
  not from what the reader is trusted to filter.
- **FR-009**: Losing membership MUST end a former coach's access at the next read.
  Access MUST NOT depend on any stored copy of who the coach was.
- **FR-010**: Consent and membership MUST compose, not substitute: consent decides
  whether the file may exist, membership decides who may watch one that may.
  Satisfying one MUST NOT satisfy the other.

**Uploading and watching**

- **FR-011**: A swimmer MUST be able to attach a video to a feedback request about
  one session she has swum.
- **FR-012**: An upload that does not complete MUST NOT appear as a video, in any
  listing or in any export.
- **FR-013**: The system MUST NOT report an upload as succeeded unless the file is
  retrievable.
- **FR-014**: A video MUST be private by default. It MUST NOT be reachable by
  anyone holding only its location, without the reader's entitlement being
  checked.

**Retention and deletion**

- **FR-015**: Every stored video MUST carry a declared end date, computed when it
  is stored from **one** retention period that is the same for every swimmer and
  held in a single place (D2). A video with no declared end MUST NOT be storable,
  and no path MUST exist that extends an end date once set.
- **FR-016**: Once a video's retention has expired it MUST stop being reachable by
  every reader, including the swimmer herself.
- **FR-017**: When a video is gone — expired or deleted — what carried it MUST
  survive and say so. The feedback request, its question and its date MUST remain;
  only the video goes.
- **FR-017a**: Deleting a video MUST destroy the file (D3). What survives MUST be
  only that a video existed and when it went — enough to answer a family honestly,
  and nothing that is a video. Setting it aside and calling it deleted MUST NOT
  satisfy this.
- **FR-017b**: Revoking the `video` scope MUST destroy the videos already stored
  for that swimmer, by the same route as FR-017a. The grant was the basis on which
  they were kept.
- **FR-018**: A swimmer MUST be able to request deletion of her own video before
  its retention expires, and the system MUST honour it by destroying it.
- **FR-019**: A data export MUST list the videos that exist and MUST NOT claim
  ones that have expired or been deleted.

**What this feature must not do**

- **FR-020**: The system MUST NOT use a video for promotion, for training models,
  or share it outside the app, without an additional, specific and revocable
  consent that this feature does not request (principle V).
- **FR-021**: Logs and analytics MUST NOT contain videos, names, marks or swimmer
  identifiers.
- **FR-022**: This feature MUST NOT count videos per month, price them, or model
  tiers. The monthly allowance that does not roll over belongs to feature 020.
- **FR-023**: This feature MUST NOT alter what membership means or how it is
  granted. The missing coach-side enrolment door is out of scope.

**The three refusals this feature lifts**

- **FR-024**: The refusal in the feedback-request constructor, the server rule
  that rejects a request carrying a `video` key, and the interface lock asserting
  that no screen mentions video MUST each be lifted deliberately, with the test
  that guarded it changed in meaning and the reason recorded. None may be deleted
  silently, and none may be weakened to pass.
- **FR-025**: The server rule MUST continue to distinguish a request that carries
  no `video` key from one carrying `video: null`, which is the distinction its
  current comment was written to preserve.

### Key Entities

- **Video**: a recording belonging to one swimmer. Carries where it lives, when it
  was stored, and when its retention ends. Private by default.
- **Consent scope `video`**: already modelled since feature 004, granted
  separately from training data, each with its own date, revocable.
- **Feedback request**: exists today, derives a deterministic id from swimmer,
  plan and session, and already carries a video field that nothing has ever
  filled. It survives the video it carried.
- **Community membership**: exists today, lives in one place on the swimmer's own
  profile, and is the sole answer to who may watch.

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A guardian who granted training data can grant video in a separate
  decision, and refusing video leaves every training-data capability working.
- **SC-002**: No video can be stored for a swimmer whose family has not authorised
  recording — demonstrated by attempting it and being refused, not by inspecting
  code.
- **SC-003**: A coach of another community cannot reach a swimmer's video by any
  route: not a listing, not a direct reference. Demonstrated by attempting both.
- **SC-004**: Removing a swimmer from a community ends her former coach's access
  at his next read, with no cleanup step having run.
- **SC-005**: Every stored video has a declared end, and after that end no
  entitled reader can reach it. No path extends an end once set.
- **SC-005a**: After a deletion or a revocation, the file is gone — demonstrated by
  attempting to fetch it by its own stored location and being unable to, not by
  observing that a listing no longer shows it.
- **SC-006**: When a video is gone, the request that carried it still shows her
  question and says the video is not kept — it does not fail and does not vanish.
- **SC-007**: Removing any one of the three refusals' replacements causes a named
  test to fail. A guard that fires nothing is reported NOT MEASURED with its
  reason, never marked done.
- **SC-008**: The rules suite moves from 284 deliberately, with each added or
  changed rule accounted for. A count that moves without explanation is a
  stop-and-find-out, not a number to record.

---

## Assumptions

- **Validation is deferred to one common walk.** The coach decided on 2026-12-22
  to build 019, 020, 021 and 022 straight through and walk them together once all
  four are ready. This feature therefore assumes no walk of its own at closing
  time.
- **The video scope is requested through the path that already exists.** The
  consent request already accepts a set of scopes and already defaults to training
  data; asking for video reuses that path rather than building a second one.
- **The guardian has no account.** Feature 004 settled this once: the person
  consenting is not a user, which is why redemption is public. The video scope
  request takes the same shape rather than inventing a new one.
- **Retention is one fixed period for everyone, held in one place in code**
  (coach's decision, 2026-12-22). Nobody can quietly extend it, and a family can
  be told the answer without a lookup. Each stored video still carries its own
  end date, computed from that one period, so a video's end is answerable from
  the video itself.
- **The length of that period is the coach's to set and is not yet set.** The
  spec proposes **90 days** as a working default — long enough to compare one
  mesocycle against the next, short enough to defend to a family — and treats it
  as a value he changes with a single edit, not a constant to be scattered. No
  requirement here depends on the number; they depend on there being one
  declared period and on it being honoured.
- **This feature will change `firestore.rules`, and the 284 rule tests will move
  on purpose.** It lifts the refusal that rejects a request carrying a video key
  and adds the rules governing who may read a video. The count moving is expected
  here; it is stated in advance so that a move is not mistaken for an accident.
- **Where the files live and who pays for them is a planning decision, not a
  specification one.** It is named here as out of scope for the spec so that the
  plan has to decide it and record the cost, rather than inheriting it silently.
- **Only the three parties in principle V may watch.** The constitution settles
  this, so it is a requirement rather than a question.

---

## Decisions taken, 2026-12-22

Three questions were put to the coach before planning. All three were answered,
and **none of them reverses a decision already taken**.

### D1 — She uploads; he answers at the pool

Feature 010's "no written reply" stands. The channel it refused to promise is
still not promised.

**What follows**: the paid tiers' "video de retroalimentación" names *her*
video. What Basic sells is that he watches one of her videos a month. Feature
020 counts uploads-of-hers-that-he-watched; there is no reply of his to count,
because this feature does not build one.

### D2 — One fixed retention period for everyone, held in one place in code

Not per swimmer, not per family. Nobody can extend it quietly, and the answer to
"how long do you keep it?" is the same sentence for every family.

**Still to set**: the length itself. The spec proposes 90 days as a working
default and makes no requirement depend on the number — only on there being one,
declared, and honoured.

### D3 — Deleting destroys the file

Not setting aside. Feature 027 chose to set the demo month aside rather than
delete it, and that decision is not disturbed here: a month of training is hers
to keep, and a video of a minor whose family withdrew consent is not the same
thing. What survives a destruction is that a video existed and when it went —
enough to answer a family honestly, and nothing that is a video.

**The consequence drawn, for correction if wrong**: revoking the video scope
withdraws the basis on which the file was stored, so revocation destroys stored
videos by the same route. The coach answered about deletion, not revocation; this
reading is recorded as a reading.
