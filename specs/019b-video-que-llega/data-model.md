# Data Model: Video That Actually Arrives (019b)

**Date**: 2026-12-24

## This feature adds no entity and no field

That is worth stating first, because it is unusual and it bounds the work. Every
entity this feature needs already exists and is merged. What is missing is not
shape; it is reach.

| Entity | Where it lives | This feature's effect |
|---|---|---|
| `Video` | `lib/dominio/video/video.dart` (019) | None. Carries `vistoEn`, which finally transitions |
| Consent record | 004 | None. Each scope keeps its own grant date |
| Month-spent record | 020 | None. Written in the video's transaction, counted by `contarMesesGastados` |
| Subscription | 020 | Read only, to know the tier's quota |

## The one transition this feature makes possible

`vistoEn`: **absent → a timestamp, once.**

Not `null → timestamp`. The distinction is the whole of invariant I4 and it is
load-bearing in three places:

- **Creation** forbids the key entirely, so a video is born without it rather
  than with a null.
- **The update rule** asks `!('vistoEn' in resource.data)`. A document carrying
  `vistoEn: null` **has** the key, so asking "is it null" would let a second
  write through disguised as a first.
- **The quota** is what a second write would corrupt: feature 020 would count the
  same video twice against the month.

Today nothing can cause this transition at all, which means the invariant has
been protecting something unreachable since it was written.

## Invariants this feature must not break

Carried from 019 and 020, restated because this feature is the first code to
exercise them.

| # | Invariant | Where enforced | Status |
|---|---|---|---|
| I4 | `vistoEn` goes absent → timestamp, once | `firebase/firestore.rules:973` | Enforced, **and its null-key case untested** (research Finding 8) |
| I6 | The month-spent record survives the video's destruction | 020 | Untouched |
| I7 | The record is written in the video document's transaction | `anotarQueExiste` | Untouched |
| I8 | A video counts in the period it was **uploaded** in, not watched | 020, FR-018 | Untouched; D2's deliberate marking does not change it |
| I9 | Counting never reads the bucket | `contarMesesGastados` | Untouched |

## New invariants this feature introduces

| # | Invariant | Why |
|---|---|---|
| **I14** | An unmeasurable duration is a refusal, never a number | A duration of `Duration(milliseconds: -9007199254740990)` or null passes `> cap`. Research Finding 6 |
| **I15** | No upload path may exist that does not pass the consent gate | FR-002. Proved by walking the source, not by exercising one path |
| **I16** | Every mechanism this feature completes has both ends, provably | FR-019. The first enforcement principle VII has had |

## The two four-cell tables

These are what stop everything else passing in a vacuum. **Both axes must vary in
each**, which is the trap that hollowed out 025's T038, 026's gate and 027's
control 10.

### Table 1 — consent × quota, at the moment of sending

| | Quota available | Quota spent or absent |
|---|---|---|
| **Scope granted** | Accepted; one month counted | Refused, naming the quota, **no bytes sent** |
| **Scope not granted** | Refused, naming consent, **no bytes sent** | Refused, naming **consent** — the first gate wins, and the message must not mention the quota |

The bottom-right cell is the one that matters and the one a lazy test skips. The
gates run in order, so a swimmer with neither must hear about consent: telling her
family's authorisation is missing is the truth, and telling her the month is spent
would imply authorisation exists.

### Table 2 — who is asking × whose video

| | Her own video | Another swimmer's video |
|---|---|---|
| **Her, or her coach** | Listed and watchable | Refused: absent from the listing **and** refused by direct reference |
| **A coach of another community** | Refused both ways | Refused both ways |

The top-right and bottom-left cells are the two that prove the filter and the
predicate are doing separate jobs. A test that only varies the viewer, or only
varies the video, measures nothing.

## State of a video, end to end

```
(nothing)
   │  she picks a file            → ElegirUnVideo
   │  its duration is measured    → MedirUnVideo   ← refuses if unmeasurable (I14)
   │  three gates, in order       → guardarElVideo ← consent, quota, duration
   ├─ refused ─────────────────────► nothing stored, no month counted, no bytes sent
   │  bytes, then document+month  → GuardarUnVideo (one transaction for the latter two)
stored, unseen
   │  her coach presses the button
seen  (vistoEn set, once — I4)
   │  retention elapses
gone  (what carried it says so — FR-011)
```

The month is counted at **stored**, not at **seen**. That is I8, and D2 does not
move it: marking is his answer, not her cost.
