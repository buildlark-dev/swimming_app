# Implementation Plan: The appointment that cannot be paid for

**Branch**: `029-la-cita` | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/029-la-cita-que-no-se-paga/spec.md`

---

## Summary

**This is 022 finishing, not a new idea**, and the plan says it in those words
because calling it a new feature would hide that 022 was called done without
being done. It is **019b's shape a second time** — a mechanism with one end
built and the tests for that end green — and the difference is not in its
favour: 019b's missing half meant no family could upload a video; **this one's
means a family can be charged and get nothing.**

The server half that exists is correct and is not reworked: `iniciarElPago`
reads `horaId` **from the payment request and never from the input**, applies the
floor and binds the token, exactly as 022's FR-008 asks. What is missing is who
writes that hour into the request, and who recognises it afterwards.

**Measuring to plan it turned up a sixth end that no artifact had recorded, and
it resizes the work** (research F2): `citasPresenciales` create and the
client-side confirm of an hour **tie to no payment at all**, and
`reglas_presencial_firestore.test.js:386` asserts that a plain client may create
her own appointment with any figure she likes. **An appointment is free today,
through rules that are green.** So the feature is not only "add the missing
client end" — it is **move confirmation to the server and close the free door**.
Adding the paid path while leaving that one open would be worse than today,
because today the appointment at least cannot be reached.

**And the gap has a one-line statement that measuring also turned up** (F10):
the button keyed `pagar-la-cita` is labelled **«Pagar y reservar esta hora»**
and its handler only holds the hour. **The app shows a family a sentence that is
not true of what the button does.** A UI test asserting that button exists passes
over the whole defect — the 020 lesson again.

---

## Technical Context

**Language/Version**: Dart 3 / Flutter (app), TypeScript on Node (Cloud
Functions), Firestore security rules

**Primary Dependencies**: **none added.** `pubspec.yaml` is not touched —
principle VII's box is **explicitly empty, not blank**

**Storage**: Firestore. Collections this feature touches: `horasAbiertas`,
`citasPresenciales`, `solicitudesDePago` (server-only), `transaccionesDePago`,
and one new record for a refund request

**Testing**: `flutter test` (Dart), `npm --prefix firebase test` (rules),
`npm --prefix firebase/functions test` (functions) — **both JS suites print TAP,
not mocha**, so counts are read with `grep -aE "^# (pass|fail|tests)"`

**Target Platform**: Flutter web (canvas) and Android; Cloud Functions in
`us-central1` under the existing instance ceiling, **which is not touched**

**Project Type**: mobile/web app with a Firebase backend — hexagonal, ports in
`lib/dominio/`, adapters in `lib/datos/`, screens in `lib/ui/`

**Performance Goals**: not a performance feature. The one timing fact that
matters is behavioural: **the hold is 30 minutes** and a bank transfer can settle
later

**Constraints**: rules deny by default; no API key in the client; **no card,
bank or payout data in the repository or in Firestore, and this feature collects
none at all** (D5); exactly **one** scheduled job, and none added; no names,
addresses, places or identifiers in logs or analytics; an in-person session is a
loose service and belongs to no tier (principle VI); the paying guardian **may
have no account**

**Scale/Scope**: one coach, his community. Scope here is five mechanisms with one
end each, plus one open door to close

**Baseline, confirmed by running it on this branch (cut from `main` at
`76feb41`)**: `flutter analyze` **clean** · `flutter test` **4323 passing, 1
skipped** · rules **433** · functions **232** · Storage **17**

---

## Constitution Check

*GATE: must pass before Phase 0. Re-checked after Phase 1 — see the end of this
file.*

| Principle | Verdict |
|---|---|
| **I. The coach's method is the norm** | **Untouched.** This feature moves money and shows an appointment; it writes no plan and models no swimmer. |
| **II. Pure, verifiable Dart domain** | **Holds.** The port's ninth member is domain-side and returns a domain entity; no Firestore type crosses into `lib/dominio/`. |
| **III. Tests of the rules that reach the swimmer (NON-NEGOTIABLE)** | **The centre of this feature.** Three rules change and every one gets its suite, including **the negative that another family cannot read her appointment** — and the positive behind it, because against a collection with no rule every denial passes for the wrong reason. |
| **IV. The coach's judgement is not delegated** | **Holds, and D2 strengthened it.** The refund is his decision and his hand; the app never refunds and never suggests. |
| **V. Athlete data: minimal, protected, portable** | **Holds, and narrows.** D5 means the app **never asks for or holds a payment destination**; FR-003a removes cash so no family ever hands over account details. Nothing identifying goes in logs. |
| **VI. Honest freemium** | **Holds.** The in-person session stays a loose service quoted by travel, in no tier. The floor is already enforced server-side and is not re-tuned. |
| **VII. Vertical slices and simplicity** | **Holds. No dependency is added — the box is explicitly empty.** The slice is end to end: hour → payment → appointment → two places she sees it. |
| **VIII. Internal load control** | **Untouched.** |

**No violations. Complexity Tracking stays empty.**

---

## The design, decision by decision

### 1. What was bought, decided before anything acts (F1)

The webhook reads **`partes[1]`** of the reference to decide the purchase, before
calling anything. `cita` takes the appointment branch; anything the system does
not recognise is **recorded and surfaced**, never thrown into the gateway's retry
loop — because the transaction is already stamped `APPROVED` by then, so a throw
makes it unrecoverable forever.

**Why the subscription branch cannot break**: its reference has no `cita` in
`partes[1]`, so the existing path is reached by the same decode it always used,
with the new branch beside it. **FR-020 is verified mechanically** — `git diff
--stat` over the existing subscription suites must come out **empty** at the end.
An exigency nobody checks does not exist.

### 2. Who may ask to pay for an hour (F3)

A **new** server callable, not a second mode of `emitirSolicitudDePago`. That one
is coach-only for a stated reason — a swimmer billing her own family is not a
path that needs to exist — and **the reason does not reach an appointment**: she
is paying for **an hour she herself holds**, and the hold is the authorization.

Its gate is therefore **a different question**: not "are you the coach" but "do
you hold this hour, and is the hold still alive". Folding two different
permission questions into one callable whose check depends on its payload is how
028's origin-versus-caller defect was born.

It writes `horaId` into the request — which the client cannot do, correctly:
`solicitudesDePago` is `allow create: if false`, because whoever could write
there would mint their own token summary.

### 3. Confirmation moves to the server, and the free door closes (F2)

The webhook, on an approved appointment payment, creates the appointment and
marks the hour reserved — through the admin SDK, which does not pass through
rules. **Both client-side paths close**: `citasPresenciales` create, and
`horasAbiertas` update branch 2.

This also ends `confirmarLaCita`'s client-side implementation. **The plan removes
its path rather than leaving a dead one that looks alive**, which is the
condition that produced this whole feature.

### 4. In flight lives on the payment request, not on the appointment (F6)

An appointment that is not confirmed **must not exist** (FR-012), so the
in-flight state is not a field on it. It is the request's own state — the request
already carries `horaPedida`, written and until now never read. She is told "the
payment is on its way" when a request of hers names an hour and no settled
transaction answers it yet.

### 5. The hour blocks at approval, and the second payer is refused (D2)

`reservadaPor` present is already what every other rule treats as "paid, do not
touch" — delete refuses it, the coach's own edit refuses it, releasing refuses
it. Blocking is therefore **not a new concept**: it is the existing one, reached
at the moment the payment lands instead of never. The second payer is refused
**before** the payment form, which is why FR-014b can promise they are not
charged.

### 6. The race, its two ways out, and where the request lives (D2, F5)

The refund request is **its own record**, not a field on an appointment —
because in this race **no appointment was ever created**, so there is nothing to
hang it on. Forcing it through `devolverElDinero`, which keys on `citaId`, would
mean writing a phantom appointment that claims a session was bought for a session
that never existed.

`devolverElDinero` still **gains its first caller**, for 022's own D2 case: a
refund on an appointment that does exist. It stamps `devueltaEn` and moves no
money (F5) — the money moves in the gateway's console, by his hand (D5).

"Book another time" must not charge twice (FR-015b): the money already paid is
carried by **the transaction that was approved**, which the new hour's
appointment cites instead of demanding a second payment.

### 7. Two surfaces, one source, and something that fails on divergence (D4, F7)

Both read **the same field of `EstadoNadador`**. A source-walking test asserts
the notice does not own a second reader. **FR-011 requires a mechanism, not
care** — 021's defect was two layers agreeing by hand.

---

## Project Structure

### Documentation (this feature)

```text
specs/029-la-cita-que-no-se-paga/
├── spec.md
├── plan.md              # This file
├── research.md          # Phase 0 — nine measured findings
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1 — the controls, with their predictions
├── contracts/
│   ├── puertos.md       # Phase 1 — the port and the server calls
│   └── ui.md            # Phase 1 — the keys, which are contract
├── checklists/
│   └── requirements.md  # 15 of 16
└── tasks.md             # Phase 2 — NOT created here
```

### Source Code (repository root)

```text
lib/
├── dominio/presencial/      # the port's ninth member; the race's two ways out
├── datos/presencial/        # its adapter; the client-side confirm path removed
├── datos/servidor/          # the port gains the appointment-payment call
└── ui/
    ├── presencial/          # the calendar, already built, finally reached
    ├── nadador/             # the day's session screen, its host
    └── hub/                 # where the calls live — no screen calls a port here

firebase/
├── firestore.rules          # three changes: one opens, two close
├── functions/src/
│   └── suscripcion.ts       # what was bought; the appointment branch; the callable
├── test/                    # rules suites
└── functions/test/          # functions suites

test/
├── arquitectura/            # the gate: five mechanisms, both ends each
├── dominio/presencial/      # the ninth member, the two ways out
├── datos/presencial/        # the adapter
└── ui/                      # the two surfaces, and the bench at 35 → more
```

**Structure Decision**: the existing hexagonal layout is kept exactly. **No new
architectural layer and no state manager** — principle VII's default is not to
add, and nothing here names a problem that would need one. The one structural
addition is the port's ninth member, and it is **the first that reads rather
than writes**, which is the honest cost D3 accepted.

---

## Complexity Tracking

> Empty on purpose. The Constitution Check above has no violations, and the one
> thing that could have been one — a dependency — is not added.

---

## What the gate has to reproduce (Phase 2 of the work)

**This feature's gate has real work, because there are five mechanisms with one
end each** — and that is what 019b invented it for. It reproduces that an
appointment cannot be paid for and cannot be re-read, and it must fail **for
that reason and no other**.

- **The prediction is written as a comment in the file before it is run.**
- **Anti-emptiness guard of more than 100 files**: a test that fails because a
  file is missing **measures nothing** — it is a compile error dressed as a test,
  and 027 paid for that.
- **If the gate passes before the change: STOP**, find where the end actually
  lives, and write it in `research.md` before touching production. In this
  project **no screen calls a port** — the calls live in `hub.dart` — which is
  exactly the wrong-file mistake 028 made.

---

## What is expected to move, predicted with its reasons

| Suite | Baseline | Prediction |
|---|---|---|
| `flutter analyze` | clean | **stays clean**; suppressing a lint needs a written reason |
| `flutter test` | 4323 + 1 skipped | **rises** — the gate, the ninth member, two surfaces, two ways out |
| Firestore rules | **433** | **rises, for three reasons only**: her own appointment readable with its negative; the client create **closing**; the client confirm **closing** |
| Functions | **232** | **rises, for four reasons only**: deciding what was bought; creating the appointment on approval; the new callable with its hold gate; idempotency — one approval, one appointment |
| Storage | **17** | **does not move.** This feature does not touch the bucket |
| `onSchedule(` in the server | **1** | **stays 1.** The lock at `cancelar_y_vencer_test.dart:290` asserts `hasLength(1)` and is **not edited** |

**A move for a reason not predicted here is a stop-and-find-out, not a number to
write down.** Two counts rising is normal; a *Storage* move, or a fifth reason in
functions, is not.

The instance ceiling in `firebase/functions/src/index.ts` is **not touched**: a
020 deploy failed with "Quota exceeded for total allowable CPU per project per
region" and took **eight** functions down, the payment webhook among them, and
the symptom looked nothing like its cause.

---

## The walkthrough

**This feature carries its own**, and the plan keeps the separation the spec
already made:

- **Walkable without charging anyone**, on the gateway's sandbox: the hold
  lapsing, the refusal before paying, the appointment surviving a reload, the two
  surfaces agreeing, and a duplicate report producing **one** appointment.
- **Not walkable**: that real money moves, once, for the right amount. That joins
  the separate first-real-charge review in
  `docs/recorridos/2026-12-24-el-primer-cobro-real.md`.
- **And what no suite can reach because it is now a person's job**: that he
  actually settles a refund he was asked for. D2 put a human in that path on
  purpose, so the walk covers that the request reaches him and stays in front of
  him — never that the money came back.

---

## Constitution Check — re-evaluated after Phase 1 design

**Still no violations, and the design strengthened two principles rather than
straining them.**

- **III** gains the most: three rule changes, each with its suite, and the one
  that *closes* a door is the one with no test today asserting it should be
  closed — `reglas_presencial_firestore.test.js:386` asserts the opposite, and
  **that assertion inverts in this feature**. That is a test changing because the
  product was wrong, not because the test was inconvenient, and the plan says so
  explicitly so the diff is not mistaken for FR-020's prohibition. **FR-020
  covers the subscription suites; this is the appointment suite, and it is the
  one place an existing assertion must flip.**
- **V** narrows: D5 and FR-003a together mean the app never asks for or holds a
  payment destination at all.
- **VII** holds with its box empty: no dependency, no layer, no state manager.
