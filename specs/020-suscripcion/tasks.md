---

description: "Tasks for feature 020 — Subscription and payment"
---

# Tasks: Subscription and payment

**Input**: `/specs/020-suscripcion/` — spec.md, plan.md, research.md,
data-model.md, contracts/pagos.md, contracts/ui.md, quickstart.md

**Tests**: required. Every behaviour here is either money or a promise about
money, and this feature has no walkthrough to catch what the tests miss.

**Organization**: by user story, so each is independently testable.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on unfinished work
- **[Story]**: US1–US4, mapping to spec.md's four stories

---

## What no task may do

Ten prohibitions, at the top because that is where they get read.

1. **No peso figure in the constitution.** It forbids them itself, to avoid
   creating the second source of truth that the same rule forbids.
2. **No key that can charge reaches the client**, in the repository or in
   anything the client is served (FR-010).
3. **No card data stored**, here or in Firestore (FR-011).
4. **No rule lets a client grant itself a tier.** It is the most valuable write
   in the system (I3).
5. **`comunidadId` never changes on lapse** (I2, FR-026). Membership has one
   home and feature 012 owns it.
6. **The paywall never blocks access to what someone generated**, to their
   history, or to their export (FR-025).
7. **No hidden cancel, pre-ticked box, false countdown or invented scarcity**
   (FR-008). And no active subscriber ejected when the cap drops (I12).
8. **No second scheduled job**, and **the quota never depends on anything
   running** (D2, D4). One job, carrying the charge and the warning.
9. **The count never reads the bucket** (I9). Firestore is the only authority
   on whether a video exists — feature 019's rule, unchanged.
10. **Out of scope, named so it is not drifted into**: 021's calendar; 022's
    session as a quota; anything about how a video is stored, watched, expires
    or is destroyed (019, merged); reopening 019's D1; what membership means;
    and the missing enrolment door — no coach screen enrols a swimmer, recorded
    in `docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md` §1 and in
    both 027's and 019's research. **Out of scope here, as in both of those.**

### The three test traps this feature is most likely to fall into

- **An assertion conditioned on the same thing it guards passes in a vacuum.**
  It hollowed out 025's T038, 026's first gate and 027's control 10.
- **A table with two axes needs both to vary.** One axis moving measures
  nothing. Both of data-model.md's tables are at risk.
- **A control that does not fire is usually a blind test, not sound code.**
  Three of feature 019's twelve were, and the worst was a rule distinction
  written, commented since feature 010 and carried through a refusal being
  lifted, which collapsed with 301 tests still green because nothing had ever
  sent the document shape it guarded against. **Nine features, never measured.**

### Helpers that already exist — reuse, do not rebuild

| Need | Already there |
|---|---|
| Server time, not the device's | `FieldValue.serverTimestamp()`, with its lock at `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` |
| Two-writes-or-none | `db.runTransaction` at `firebase/functions/src/demostracion.ts:262`, tested in `firebase/functions/test/demostracion_transaccion.test.js` |
| Who may read a swimmer | `esDeMiComunidad(nadadorId)`, `firebase/firestore.rules:83`, already used by six collections — **no seventh way of asking** |
| Someone without an account acting for a swimmer | `canjear` in `firebase/functions/src/consentimiento.ts` (feature 004) |
| UI mounting | `test/ui/analisis/ayuda_analisis.dart` — `montarAnalisis`, `montarLectura`, `hoyDePrueba`, `ana()`, `conPantallaAlta` |
| A quiet synchronizer | `sincronizadorQuieto()` in `test/ui/nadador/ayuda_demostracion_ui.dart`, which feature 019 reused rather than building one |
| Plan and session doubles | `mesociclo(id:, sesiones:)` and `sesionDe(id:, fecha:)` in `test/dominio/analisis/dobles_de_analisis.dart` |

**What bit feature 019**: `mesociclo` requires **both** `id` and `sesiones`;
`Plan` requires `categoria` and `estiloObjetivo`, so use the double rather than
constructing one; flutter_test's default 800×600 window does **not** build what
falls below the fold, so assert on the domain whatever can be asserted there;
and `expect` outside a test throws `OutsideTestException`, so read files inside
each test rather than in a helper's body.

---

## Phase 1: Setup

**Purpose**: the single source of truth exists, empty of behaviour, and the new
suites can run.

- [X] T001 Record the baseline by **running it**, not from memory: `flutter analyze`, `flutter test`, `npm test` in `firebase/`, `npm test` in `firebase/functions/`. Expected: clean, 3793 passing and 1 skipped, rules 304 (Firestore 287 + Storage 17), functions 125. Write it at the top of `specs/020-suscripcion/research.md` under the existing Baseline table if it differs.
- [X] T002 Create `lib/dominio/suscripcion/niveles.dart` as the single source of truth, declaring **only** the paid tiers' figures for now — Basic 39900/399000 with 1 video a month; Premium 129900/1299000 with 3 videos and 1 meeting a month and **50 places**. The free tier's limits arrive in T013. No behaviour, no screens.
- [X] T003 [P] Create `lib/dominio/suscripcion/suscripcion.dart` with the `Suscripcion` entity's shape per data-model.md: swimmer, tier, period start and end, billing cycle (monthly or yearly — **what bills, not what meters**), cancelled-at, payment source id. **Never card data.**
- [X] T004 [P] Create `firebase/functions/src/suscripcion.ts` with the module skeleton and nothing exported yet, so the functions suite has a file to grow into.
- [X] T005 Create `firebase/functions/test/suscripcion.test.js` with a marker that **fails on purpose**, to prove the runner picks the new file up. A new suite that is green from its first second does not demonstrate it is running. T073 removes the marker.
- [X] T006 Confirm **no new `pubspec.yaml` dependency is needed**: charging is server-side HTTP from Cloud Functions, the client never speaks to Wompi (FR-010), and feature 019 already spent principle VII's exception once on `firebase_storage`. If implementation believes one is needed, name the concrete problem in `plan.md` or do not add it.

---

## Phase 2: The gate ⚠️

**This feature ADDS, so there is no defect to reproduce** — the same shape as
feature 019, and the gate is a different shape because of it.

**A test that fails because a file is missing measures nothing**: it is a
compile error dressed as a test, and feature 027 paid for that once. So the
gate asserts something about the system **as it stands, inside code that
already exists**, and fails on its own assertion.

- [X] T007 Write the prediction as a comment **before** writing the assertion, in `test/dominio/suscripcion/los_limites_del_gratuito_tienen_una_casa_test.dart`: today the free tier's limits are declared in three files, so an assertion that there is exactly one declaration site will fail with three found where one is asserted.
- [X] T008 Implement that gate: walk `lib/`, find every declaration of a free-tier limit, and assert exactly one declaration site. Assert first that it **read more than 100 files**, so the test cannot pass by finding nothing — the anti-vacuum guard feature 019 used.
- [X] T009 Run it. It **must fail on its assertion** — three declarations where one is asserted — and not on a missing import. Record in `research.md` that it failed and on what.
- [X] T010 **If it passes before any change, STOP.** The limits are not where research.md's Finding 2 says. Find where they are and write that in `research.md` before touching production code.

**Checkpoint**: the gate is red for the right reason.

---

## Phase 3: User Story 1 — What it costs, whole, before anything is asked (P1) 🎯 MVP

**Goal**: every tier's price and included quotas, from one place, shown before
any payment detail is requested.

**Independent Test**: open the tiers screen with no session and no payment
method and read every figure. Nothing charged.

- [X] T011 [US1] Move `estructurasQueHacenFalta` (value **3**) from `lib/dominio/demostracion/catalogo_de_demostracion.dart:19` into `lib/dominio/suscripcion/niveles.dart`, and have the demo catalogue import it. **This edits production code of a merged feature** for a reason that is not about that feature; feature 013's tests are the net.
- [X] T012 [US1] Move `diasDeUnMesDeDemostracion` (value **28**) and `diasDeAvisoAntesDeVencer` (value **7**) from `lib/dominio/demostracion/mes_de_demostracion.dart:24` and `:27` into the single source, and have that file import them. **Leave a comment at the new site recording that `diasDeUnMesDeDemostracion` is ambiguous** — it is both a free-tier limit and a fact about how a demo month is built — so nobody moves it back "where it belongs" in six months.
- [X] T013 [US1] Confirm `microciclosDeUnMes` at `lib/dominio/demostracion/armar_el_mes.dart:56` still derives from the month's length at its new home, and that no second literal appeared.
- [X] T014 [US1] Run `flutter test` and account for **every** feature 013 test that moved. A test that changed meaning gets its reason written; none is weakened to pass.
- [X] T015 [US1] Re-run the gate from T008. It **must now pass**, and `research.md` records that it went from failing on its assertion to passing.
- [X] T016 [P] [US1] Assert I1: a tier's figures are **never literals anywhere else**. Walk `lib/` and fail on any price, quota or cap outside the single source. **The fifty must appear exactly once** — no screen, rule, count or fixture may carry it.
- [X] T017 [US1] Build the tiers screen with key `niveles`, and within it `precio-$nivel` and `cuota-de-video-$nivel` per contracts/ui.md, reading every figure from the single source.
- [X] T018 [US1] Show `no-se-acumula` wherever a quota is offered — that an unused video does not carry over, **stated before any charge** and not only in terms accepted afterwards (FR-006).
- [X] T019 [P] [US1] Show `cupo-lleno-$nivel` when a capped tier has no places, with the **real remaining capacity** (FR-007). An invented cap is invented scarcity, which the constitution forbids.
- [X] T020 [P] [US1] Assert the tiers screen requests **no payment detail** (FR-005). Assert first that the screen mounted — feature 017's lesson.
- [X] T021 [US1] Assert SC-002: change a price, a quota and the cap in the single source and find **every** screen showing them changed, with none left behind.
- [X] T022 [US1] Assert SC-008, which is T021's counterpart: remove the single source and find **nothing still displaying a figure**. T021 alone would pass over a hardcoded screen that happens to agree today.
- [X] T023 [P] [US1] Compare every money and quota string **character by character**, not `findsOneWidget`. Flutter truncates in silence — that is why 027's control 10 did not fire — and a silently truncated price is a price the app got wrong.
- [X] T024 [US1] Show `plazas-libres` to the coach (FR-031): it is his week the cap measures.

**Checkpoint**: prices and quotas are honest and come from one place. This is a
viable MVP on its own — nothing is charged, and someone can see truthfully what
things cost.

---

## Phase 4: User Story 2 — A guardian pays and the tier takes effect (P2)

**Goal**: a guardian with no account pays, and the swimmer's tier is active.

**Independent Test**: against Wompi Sandbox with its published test cards —
4242 4242 4242 4242 approves, 4111 1111 1111 1111 declines — a guardian with no
account completes payment and the tier changes. No real money.

### The data and its rules

- [ ] T025 [US2] Add `suscripciones/{nadadorId}` to `firebase/firestore.rules`: readable by her, readable by her coach **through the existing `esDeMiComunidad`** (`firestore.rules:83`) — no seventh way of asking — and **`allow write: if false` for every client on every path** (I3).
- [ ] T026 [US2] Negative case: a swimmer cannot write her own subscription. **This is the single most valuable write in the system**, so it gets its own assertion rather than riding on a general one.
- [ ] T027 [P] [US2] Negative case: a coach cannot write a subscription either — not his own community's, not anyone's.
- [ ] T028 [P] [US2] Negative case: a swimmer cannot read another swimmer's subscription, and a coach cannot read one outside his community.
- [ ] T029 [US2] Positive counterparts for T026–T028: she reads her own, her coach reads hers. **Without these, every negative above passes against a file that denies everything** — feature 019's rule for its Storage suite, applied here.
- [ ] T030 [US2] Assert I2: the subscription document **never carries `comunidadId`**. Read the rules and the writer, and fail if it appears. Copying it would be the second home feature 019 paid to avoid, and lapsing would then need a sweep.
- [ ] T031 [P] [US2] Add the cap counter and the spent-month collection to the rules: readable by the people who need them, **never client-writable**.

### Paying

- [ ] T032 [US2] Implement the public callable in `canjear`'s shape in `firebase/functions/src/suscripcion.ts` (D9): reached with a single-use token sent to the guardian, because the payer has no account — settled by feature 004 and **reused, not settled again**. It takes the token, the tier and the billing cycle, and **never card data**.
- [ ] T033 [US2] Make its refusals **distinguishable by kind, not by message**: cap full, invalid or spent token, and failure are three different answers. Collapsing them would tell a guardian the app broke when the cap is simply full.
- [ ] T034 [US2] Implement the Wompi client: tokenise with the public key, create a payment source from the server with the private key, create a transaction against `payment_source_id`. **Three steps, none of them a subscription** — research.md Finding 1. Do not look for a subscription object; Wompi has none.
- [ ] T035 [US2] Assert FR-010 by reading what the client is served: **no key that can charge** appears anywhere in it. The events secret, the private key and the integrity secret are all server-side.
- [ ] T036 [P] [US2] Assert FR-011: no card number, CVC or replayable credential is written to Firestore or committed to this repository.

### The webhook

- [ ] T037 [US2] Implement the webhook endpoint with signature verification (D6): SHA-256 of the values named in **each event's own `signature.properties`**, read from `data` in the given order, then the integer `timestamp`, then the **events secret** — which is a different secret from the private key and from the integrity secret. Header `X-Event-Checksum`. Constant-time comparison. **Never a hardcoded property list**: the documentation warns it changes.
- [ ] T038 [US2] Assert a **forged event is ignored**: construct a well-formed `transaction.updated` with a wrong checksum, post it, and assert no subscription was granted. Until the checksum matches it is an untrusted request — anyone can post to a public endpoint claiming a payment succeeded, and this comparison is the whole difference between a paid subscription and a free one.
- [ ] T039 [US2] Assert a **correctly signed event is accepted** — T038's counterpart, without which a handler that rejected everything would pass it.
- [ ] T040 [US2] Implement idempotency keyed on **transaction id plus status** (D5), because Wompi publishes no event id. Re-processing is a no-op that **still answers 200** (I13): answering anything else makes Wompi retry an event handled correctly, and it retries at ~30 minutes, ~3 hours and ~24 hours.
- [ ] T041 [US2] Assert a **repeated event grants exactly one period**: post the same signed event twice and assert one period and a 200 both times. A double credit would hand out up to four periods for one payment, the second arriving half an hour after anyone was watching.
- [ ] T042 [US2] Assert **out-of-order arrival**: a later status is not overwritten by an earlier one arriving late. Normal, not an edge case.

### The cap

- [ ] T043 [US2] Implement the cap as a counter read and written **in one `runTransaction`** together with the subscription (D7, I11) — the feature 013 shape at `demostracion.ts:262`. **Standing, not per month**: it counts places taken, so a place frees when a subscription ends, not when a month turns (I10).
- [ ] T044 [US2] Demonstrate **all four cells** of data-model.md's second table, with **both axes varying**: places free × cap full, by new subscriber × active subscriber. **The cell that matters most is that an active subscriber renews even when the cap is full** (FR-015, I12) — the coach lowered the cap from 100 to 50 within a day of setting it, and the next change must not cost anyone their place.

**Checkpoint**: someone can pay, and nobody can grant themselves a tier.

---

## Phase 5: User Story 3 — One video a month means one (P3)

**Goal**: the quota counted against feature 019's videos, honoured, and never
carried over.

**Independent Test**: with a subscribed swimmer and the clock controlled,
upload and have videos watched up to the quota and past it, and cross a period
boundary.

- [ ] T045 [US3] Implement the spent-month record per data-model.md: the swimmer, the period, and the video's id. **Written separately rather than derived** (D3) — deriving from video documents would hand back a quota already spent every time a watched video was destroyed: one deletion, one free video, repeatable.
- [ ] T046 [US3] Write it **in the same transaction as feature 019's video document** (I7). Both are Firestore, so atomicity is available; if either fails neither exists, and 019's FR-013 already forbids calling that upload a success.
- [ ] T047 [US3] Assert I6, which is the whole reason the record exists: **destroy a watched video and the spent month survives**. The quota is not returned.
- [ ] T048 [US3] Assert I8: the period a video counts against comes from the **upload**, not the watch (FR-018). Uploading is hers, watching is his, and metering her quota by his timing would let a late viewing cost her a video.
- [ ] T049 [P] [US3] Assert I9: the count **never reads the bucket**. Read the source and fail if it does.
- [ ] T050 [US3] Derive the remaining quota at the moment of asking (D2, FR-016): the tier's quota minus what has been counted inside the current period. **Nothing resets**, the way 019's expiry closes with nothing running.
- [ ] T051 [US3] Assert FR-022 through the mechanism the project already has: all comparisons use server time via `FieldValue.serverTimestamp()`, so changing a phone's date changes nothing. Do not invent a second mechanism — see `las_fechas_del_servidor_se_normalizan_test.dart` for how this was already solved.
- [ ] T052 [US3] Show `cuota-del-mes` and `cuota-del-mes-agotada` per contracts/ui.md, with the second naming **when the next period begins** (FR-020) rather than reporting an error.
- [ ] T053 [US3] Assert the two keys are **mutually exclusive**: presence of one together with absence of the other, in the same assertion. Asserting them separately passes over the case that matters — both at once.
- [ ] T054 [P] [US3] Assert that a swimmer on the **free tier sees neither key** (FR-021): where there is nothing to spend there is no mark, and she is told what a paid tier includes rather than shown a failure.
- [ ] T055 [US3] Demonstrate **all four cells** of data-model.md's first table, **both axes varying**: subscription active × lapsed, by within quota × over quota.
- [ ] T056 [US3] Assert a video counts **exactly once** however many times the coach opens it (FR-017) — which is what feature 019's invariant I4 exists for, and whose comment in `lib/dominio/video/video.dart` names this feature by number.

**Checkpoint**: the tier's actual content is delivered and metered honestly.

---

## Phase 6: User Story 4 — Cancelling, lapsing, and keeping what is hers (P4)

**Goal**: cancelling no harder than subscribing, a warning before each renewal,
and a lapse that takes nothing away.

**Independent Test**: with an active subscription and the clock controlled,
cancel, pass the renewal date, and read every screen she and the coach see.

- [ ] T057 [US4] Implement cancelling: it sets cancelled-at **and nothing else** (I4). The period runs to its end (FR-028) — on a yearly plan that can be eleven months, every one of them with its video.
- [ ] T058 [US4] Place `cancelar-suscripcion` **no deeper than `suscribirse-$nivel`**, and **count the steps** rather than asserting they are equal (FR-023). A count is checkable; an assertion that they are "equally easy" is not.
- [ ] T059 [US4] Implement the scheduled job (D4) — **the project's first, and the only one**. It carries both the renewal charge and the warning before it, because both need the same property: nobody is present. Research.md Finding 1 is why a date comparison cannot do this: Wompi does not charge on a schedule, and comparing dates cannot move money.
- [ ] T060 [US4] Show `aviso-de-renovacion` with **the amount**, before the charge (FR-024). A warning computed only when she opens the app is a sign seen by whoever was already looking.
- [ ] T061 [US4] Assert no **second** scheduled job was introduced: read `firebase/functions/src` and fail on more than one scheduled trigger. The project had none before this feature and must have exactly one after it.
- [ ] T062 [US4] Implement the lapse: past the period's end, **new plans stop and nothing else** (FR-027, I5).
- [ ] T063 [US4] Assert FR-025: everything she generated stays readable and her export still works. **100% of it**, with nothing withheld (SC-005).
- [ ] T064 [US4] Assert FR-026 on **both** screens: nothing on hers or the coach's says she left a community, and no date suggests it. Compare the text **character by character** — this is the assertion most likely to pass over a silent truncation.
- [ ] T065 [P] [US4] Show `solo-lectura-por-vencimiento`, and assert FR-029: a lapse does not delete, shorten or hide any video inside feature 019's retention period. **A lapse is not a deletion.**
- [ ] T066 [US4] Assert the edge cases from spec.md that belong here: a tier downgraded with this period's quota already spent, and a guardian who cancels a yearly plan in January still having Premium in November.

**Checkpoint**: all four stories work, and the feature is trustworthy rather
than merely functional.

---

## Phase 7: Cross-cutting locks

**Purpose**: the facts that have to stay true, vigilated rather than
remembered. **Written as locks that read the source**, which is what caught
feature 019's control 2 where reasoning would not have.

- [ ] T067 Lock: every price, quota, cap and free-tier limit is declared in the single source and nowhere else. **Before trusting it, break something on purpose and confirm it fires** — a matcher that matches nothing looks exactly like a file with nothing wrong in it, and feature 026's equivalent lock needed two passes for that reason.
- [ ] T068 Lock: no rule anywhere permits a client write to `suscripciones`, the spent-month records or the cap counter. Read both rules files.
- [ ] T069 [P] Lock: FR-032 — no price, tier, cap or payment identifier appears in logs or analytics beside a name, a time or a swimmer's id.
- [ ] T070 [P] Lock: `comunidadId` appears nowhere in the subscription writer or its rules.
- [ ] T071 Write the code-side guard for **what cannot be proved in this repository**, and make it say so **in its own failure message**: (a) that a stored payment source can actually be charged again — Wompi publishes test cards for single transactions and **no card-on-file test flow** — and (b) that the scheduled job runs on time in production. A guard that admits its blind spot is worth more than one implying coverage it has not got; this is the shape feature 019's T055 took, and it worked.
- [ ] T072 Write the two deferred validations into `docs/metodologia/` in Spanish, pointing at the shared walkthrough of 019–022, the way feature 019 recorded its two out-of-repository steps.

---

## Phase 8: Measurement

**A phase of its own, not polish.** Each control removes the behaviour, runs the
named assertion, and records in `research.md` **what fell**. A control that
does not fire is reported **NOT MEASURED with its reason** — never marked done
quietly.

**And it carries more weight than usual**: until feature 027 each feature closed
with its own walkthrough and three in a row found something the tests did not.
There is no walkthrough here. What a walkthrough used to catch must be caught
below, or by nobody.

- [ ] T073 Remove T005's deliberately failing marker from `firebase/functions/test/suscripcion.test.js` now that the suite has real assertions.
- [ ] T074 Control 1: delete a price from the single source → every screen showing it must fall (T021).
- [ ] T075 Control 2: re-declare a free-tier limit beside feature 013 → the one-place lock (T067) must fall.
- [ ] T076 Control 3: let a client write `suscripciones` → T026 must fall.
- [ ] T077 Control 4: remove the cap check before granting Premium → T044's cap-full cell must fall.
- [ ] T078 Control 5: remove the transaction around cap-and-subscription → the two-at-once assertion must fall. **Predicted to misbehave**: feature 013 wrote it down — *a non-atomic transaction behaves exactly like an atomic one until the day it fails halfway*. If everything stays green, the test cannot see concurrency: **seed the race**, the way 019's control 6 needed real bytes seeded before destroying could be told from unlinking. **Fix the test, not the control.**
- [ ] T079 Control 6: remove signature verification → T038 must fall. **Predicted to misbehave**: this is exactly 019's control 11 — a correct mechanism nothing ever exercises. A forged event has to be *constructed and posted*, or removing the check changes nothing observable. If it does not fire, what is missing is a test that sends the shape being guarded against.
- [ ] T080 Control 7: remove idempotency on transaction-and-status → T041 must fall. **Same predicted shape as control 6**, and the same remedy.
- [ ] T081 Control 8: remove order protection on status → T042 must fall.
- [ ] T082 Control 9: derive the count from video documents instead of recording a spent month → T047 must fall. This is the control that proves D3 was not a preference.
- [ ] T083 Control 10: remove the transaction around video-and-spent-month → the half-write assertion must fall. **Predicted to misbehave for the same reason as control 5**, with the same remedy.
- [ ] T084 Control 11: change `comunidadId` on lapse → T064 must fall.
- [ ] T085 Control 12: block access on lapse instead of making it read-only → T063 must fall. **Predicted to misbehave**: Flutter truncates in silence, which is why 027's control 10 did not fire. If it does not fire, the assertion is comparing presence rather than text — **fix the test**.

---

## Phase 9: Closing

- [ ] T086 `flutter analyze` — clean.
- [ ] T087 `flutter test` — account for the difference against **3793 passing and 1 skipped**. Name every inherited assertion that moved and **why it had to**, especially feature 013's, whose constants this feature relocated. None is weakened to pass.
- [ ] T088 Firestore rules: the count **moves up from 287 on purpose**, for three reasons and no others — the `suscripciones` collection, the spent-month records, and the cap counter. **A movement for any other reason is a reason to stop and find out, not a number to write down.**
- [ ] T089 Storage rules: confirm **17, unmoved**. This feature does not touch Storage, so a movement here is a defect.
- [ ] T090 Functions: record the count against **125**, and confirm exactly **one** scheduled trigger exists in the whole project.
- [ ] T091 Update the 019 and 020 rows in `docs/ROADMAP.md`, and **correct the stale line in its "### 020" section** which says three things remain undecided: constitution v2.1.0 settled two of them after that line was written — a lapsed account becomes read-only, and an unused video does not roll over.
- [ ] T092 **No walkthrough task, and this is why**: the coach decided on 2026-12-22 to go straight through 019–022 and walk once at the end, with all four ready. Feature 019 already closed that way. **A bounded exception to these four features, not the new method** — he said so himself. If more features appear in the roadmap afterwards, the per-feature walkthrough returns.
- [ ] T093 **Do not open the PR.** The coach says when.

---

## Dependencies & execution order

- **Setup (Phase 1)** → **Gate (Phase 2)** → **US1** → **US2** → **US3** →
  **US4** → **Locks** → **Measurement** → **Closing**.
- **US1 blocks everything**, which is unusual: the single source of truth is
  what US2, US3 and US4 all read their figures from, so it is not merely first
  by priority.
- **US3 depends on US2** for a subscription to meter, and on feature 019 for a
  video to count — already merged.
- **US4 depends on US2** for something to cancel.
- **Measurement depends on every assertion it removes behaviour against**, so
  it cannot start early.

### Parallel opportunities

- T003 and T004 (Phase 1).
- T016, T019, T020, T023 within US1 — different files.
- T027, T028, T031, T036 within US2 — rules cases and source reads.
- T049 and T054 within US3.
- T065 within US4.
- T069 and T070 in the locks phase.
- **Nothing in Phase 8 runs in parallel**: each control changes production code
  and restores it, so two at once would measure each other.

---

## Implementation strategy

**MVP is US1 alone** and it is genuinely viable: prices and quotas, honest and
from one place, with nothing charged. It is the whole of honest freemium and it
needs no gateway.

Then US2 makes it earn, US3 delivers what the tier sells, and US4 makes it
trustworthy. Each is a checkpoint worth stopping at.

**Commit after each logical group**, in English, ending with the
`Co-Authored-By` line.
