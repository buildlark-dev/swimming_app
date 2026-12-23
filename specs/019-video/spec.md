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

These cannot both be satisfied without a decision. It is **Q1** below, and it is
the coach's to make, because answering "his reply carries video" reverses a
decision he took for a stated reason.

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
   revocation lands, **Then** no new video may be uploaded for that swimmer.
   (What happens to videos already stored is **Q3**.)

---

### User Story 2 - She records a session and asks him to look at it (Priority: P2)

She attaches a video to the feedback request she can already make about one
session she has swum. He opens it, watches it, and marks it seen.

**Why this priority**: this is the journey the existing data shape was built for
— `PeticionDeFeedback` already carries a `video` field and `ReferenciaDeVideo`
already exists. It is the smallest thing that makes video real, and it does not
depend on Q1's answer: whichever way Q1 goes, she still sends.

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
- **A video uploaded while consent was live, after consent is revoked.** This is
  **Q3**: whether revocation sets videos aside or destroys them.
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

- **FR-015**: Every stored video MUST carry a declared retention period, set when
  it is stored. A video with no declared end MUST NOT be storable.
- **FR-016**: Once a video's retention has expired it MUST stop being reachable by
  every reader, including the swimmer herself.
- **FR-017**: When a video is gone — expired or deleted — what carried it MUST
  survive and say so. The feedback request, its question and its date MUST remain;
  only the video goes.
- **FR-018**: A swimmer MUST be able to request deletion of her own video before
  its retention expires, and the system MUST honour it.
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
  entitled reader can reach it.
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
- **Retention is declared per video, not per account.** Declaring it where the
  video is stored keeps the answer with the thing it governs. Whether the length
  is fixed or chosen is **Q2**.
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

## Open questions for the coach

Three, and each changes the shape of the work rather than a detail of it.

### Q1 — What does the subscription sell: her upload, or his reply?

**Context**: the tiers sell "un video de retroalimentación al mes". The video
field that exists hangs on **her** request. And feature 010 decided deliberately
that there is **no written reply** — he marks it seen and answers at the pool,
because "un canal prometido y desatendido es peor que no tenerlo."

| Option | Answer | Implications |
|--------|--------|--------------|
| A | She sends; he watches and answers at the pool as today | Smallest build, nothing reversed. But "feedback video" then names *her* video, and the thing the tier sells is really "he will watch one video a month" |
| B | She sends; he replies with a video of his own | Reverses 010's Q2 decision, and creates exactly the channel he said he would not attend. Needs a story about what happens when he does not reply |
| C | He sends only; she never uploads | Contradicts the existing data shape, where the video hangs on her request |

### Q2 — How long is a minor's video kept, and who decides?

**Context**: principle V requires a declared retention period for every video but
does not give a length. A video is a biometric identifier in practice, and the
swimmer is usually a minor.

| Option | Answer | Implications |
|--------|--------|--------------|
| A | A single fixed period for everyone, set in code | Simplest to honour and to explain to a family. Nobody can quietly extend it |
| B | The coach chooses per swimmer or per video | Flexible, but it makes him responsible for a retention promise per family, and makes "what did we promise her?" a lookup |
| C | The family chooses when granting the scope | Most honest to habeas data, most work: the grant has to carry the period and the storage has to honour it |

### Q3 — What does deleting a video mean?

**Context**: feature 027 decided that for the demo month, "clean up" means **set
aside, not destroy**. A video is different: it occupies space and costs money, and
a family revoking consent is making a legal request under Ley 1581, not tidying.

| Option | Answer | Implications |
|--------|--------|--------------|
| A | Truly destroy the file; keep only that it existed and when it went | Honours a revocation plainly. Irreversible — a mistaken deletion cannot be undone |
| B | Set aside as 027 did: unreachable, retained | Consistent with the 027 decision, and recoverable. But it means a family who revoked consent still has a video of their daughter stored, which is hard to defend |
| C | Set aside briefly, then destroy | A grace period against mistakes, honest at the end. Two mechanisms instead of one |
