# Implementation Plan: Subscription and payment

**Feature**: 020 · **Branch**: `020-suscripcion` · **Date**: 2026-12-23
**Spec**: [spec.md](./spec.md) · **Research**: [research.md](./research.md)

## Summary

Build principle VI in full, on a gateway that turns out not to do the one thing
the spec assumed it did. The free tier's limits stop having three homes, the
monthly quota is derived rather than reset, a spent month is recorded so that
destroying a video cannot hand it back, and the project gets its first
scheduled job — because Wompi does not charge on a schedule and nothing that
compares dates can move money.

## Technical Context

**Language**: Dart (Flutter) for app and domain; TypeScript for Cloud
Functions; Firestore security rules.

**Storage**: Firestore. New collections: `suscripciones`, the spent-month
records, and the cap counter.

**Gateway**: Wompi Colombia. Sandbox at `https://sandbox.wompi.co/v1`.

**Testing**: `flutter test` for domain, data and UI; `npm test` in `firebase/`
for rules against the emulator; `npm test` in `firebase/functions/` for
functions against the emulator.

**New dependency**: **none expected.** Charges are server-side HTTP calls from
Cloud Functions, which `node:fetch` already covers; the client never speaks to
Wompi, because a key that can charge a card never reaches it (FR-010). Feature
019 spent principle VII's exception once on `firebase_storage` with a concrete
argument; this feature has no equivalent argument and so adds nothing. If
implementation finds one, the task that needs it states the concrete problem,
or it is not added.

**Unknowns**: none remaining. The three the spec carried were answered on
2026-12-23; the two that research opened are recorded as gaps to work around
rather than questions to resolve (research Finding 1).

## Constitution Check

| Principle | Status | Note |
|---|---|---|
| II — domain is pure | PASS | Tiers, quotas and periods are domain types; Wompi lives only in Cloud Functions, and the client never touches it |
| III — rules tested against the emulator, negatives included | PASS | `suscripciones` gets its own negative cases, including the one that matters most: no client may grant itself a tier |
| IV — methodology is the coach's | PASS | Nothing here touches plan content |
| V — her record is hers | PASS | FR-025: a lapse is read-only, never withheld. Export untouched |
| VI — honest freemium | **This feature** | Built in full. Prices, quotas, caps and the free limit in one place; price whole before payment; warning before renewal; cancelling no harder than subscribing |
| VII — vertical slices, justify dependencies | PASS | No new dependency expected, with the reason stated above |
| VIII — external and internal load stay apart | PASS | Not touched |

**No violation to justify.** The one thing that breaks with precedent — the
first scheduled job — breaks with a *practice*, not a principle, and D4 carries
the argument.

## The gate (Phase 2)

This feature **adds**, like 019, so there is no defect to reproduce. A test
that fails because a file is missing measures nothing: it is a compile error
dressed as a test, and feature 027 paid for that once.

So the gate asserts something about the system **as it stands, inside code that
already exists**, and fails on its own assertion:

> **The free tier's limits come from one place.**

Today they come from four constants in three files (research Finding 2). A test
that walks `lib/` and asserts exactly one declaration site for free-tier limits
**fails today on that assertion**, not on a missing import — every file it
reads exists, and what it finds is three declarations where it asserts one.

**The prediction is written in the file before the test is run.** If it passes
before the change, the limits are not where Finding 2 says: stop, find out
where, and write it in research.md before touching production code.

## Phase order

1. **Setup** — the single source of truth exists, empty of behaviour.
2. **Gate** — the assertion above, failing, prediction written first.
3. **US1** — the single source absorbs the four constants and every screen
   reads prices, quotas and caps from it. Gate turns green here.
4. **US2** — paying: the public callable in `canjear`'s shape, the Wompi
   charge, the webhook with signature verification and transaction-keyed
   idempotency, the cap under a transaction.
5. **US3** — the monthly quota: derived, with a spent month recorded in the
   same transaction as the video document.
6. **US4** — cancelling, the pre-renewal warning, lapsing to read-only with
   `comunidadId` untouched.
7. **Cross-cutting** — the locks: one place for every figure, no client write
   to a tier, no secret reachable from the client, nothing in logs.
8. **Measurement** — the controls, each measured.
9. **Closing** — counts accounted for, roadmap row and its stale line.

## Key design decisions

Each is argued in [research.md](./research.md); named here so tasks cannot
reopen them.

- **D1** The four free-tier constants **move**; 013's files import them. An
  index that re-exports three declarations is still three truths.
- **D2** The quota is **derived at the moment of asking**, never reset. No job.
  Server time, through the mechanism the project already has.
- **D3** A spent month is **its own record**, written in the same transaction as
  the video document. Deriving it would hand back a quota when a watched video
  is destroyed — one deletion, one free video, repeatable.
- **D4** Automatic renewal needs **the project's first scheduled job**, and it
  is unavoidable: Wompi does not charge on a schedule, and comparing dates
  cannot move money. One job, carrying the renewal warning too.
- **D5** Idempotency keys on **transaction id plus status**, because Wompi
  documents no event id and retries three times over 24 hours.
- **D6** The signature is verified from **each event's own
  `signature.properties`**, because the docs warn the list changes. Events
  secret, constant-time comparison, server-side only.
- **D7** The cap is a **counter under a transaction**, standing not per month,
  with 50 appearing exactly once. Lowering it never ejects anyone.
- **D8** `suscripciones/{nadadorId}`, read by her and her coach through the
  existing `esDeMiComunidad`, **written by no client at all**.
- **D9** The guardian pays through a **public callable in `canjear`'s shape**.
- **D10** The seam with 021 is the meeting quota and the cap, already in the
  single source.

## What no part of this plan may do

A peso figure in the constitution · a key that can charge reaching the client ·
card data stored anywhere here · a rule that lets a client grant itself a tier ·
`comunidadId` changing on lapse · the paywall blocking anyone's access to what
they generated, their history or their export · a hidden cancel, a pre-ticked
box, a false countdown or invented scarcity · ejecting an active subscriber when
the cap drops · building 021's calendar · modelling 022's session as a quota ·
touching how a video is stored, watched, expires or is destroyed (019, merged) ·
reopening 019's D1 · touching what membership means · fixing the missing
enrolment door, which stays out of scope as in the two features before this.

## Rules will move on purpose

Firestore rises from 287, for the three reasons listed in research.md and no
others. A movement for any other reason is a reason to stop and find out.

## No walkthrough

By the coach's decision of 2026-12-22, deferred to the shared walkthrough of
019–022 — a bounded exception to those four, not the new method. Two things are
named as unprovable here and deferred to it: that a stored payment source can
actually be charged again, and that the scheduled job runs on time.
