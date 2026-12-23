# Contract: storage and its two gates

## Paths

```
videos/{nadadorId}/{videoId}
```

Legible on purpose. The path is **not** a secret and is not claimed as a
security mechanism — the rule checks the reader on every request (D4).

## Who may do what

| Actor | Write | Read | Delete |
|---|---|---|---|
| The swimmer, her own video | yes, if her live consent includes `video` and the size is within the cap | yes, while it is live | yes — destroys |
| Her guardian | no | yes, while it is live | yes — destroys |
| Her coach (same community) | no | yes, while it is live | no |
| Any other coach | no | **no** | no |
| Anyone else | no | no | no |
| The server (`suprimirMisDatos`, revocation) | no | no | yes — destroys |

"Live" means the request time is before the video's `terminaEn`. Past it, every
row above reads **no**, including hers.

## The cross-service budget, and why it is exactly full

A Storage rule may make **at most two** `firestore.get()`/`exists()` calls per
request. The design uses both and has nothing spare:

| Reader | Call 1 | Call 2 | Community from |
|---|---|---|---|
| Her coach | the video document | the swimmer document | his auth claim (free) |
| Her, or her guardian | the video document | — | — |

A requirement that needs a third lookup **cannot be answered in the Storage
rule**. It would have to move somewhere else, and that is a design change, not a
tweak.

## What the rules must refuse, as negative tests

Principle III requires negative cases by name. At minimum:

1. A coach of another community reading the file directly by its path.
2. The same coach listing the swimmer's videos.
3. A swimmer reading another swimmer's video.
4. Any read of a video past its `terminaEn`, including by the swimmer herself.
5. A write by a swimmer whose live consent does not include `video`.
6. A write over the size cap.
7. A write to another swimmer's path.
8. Any attempt to write a `terminaEn` later than the one already stored.

## Outside this repository, and therefore at risk of drift

Two things this feature depends on do not live in the repo. They are listed here
so they are configured deliberately and re-checked, not assumed:

- **The bucket's object lifecycle rule** that destroys past the retention age.
  Must match the period held in code.
- **The IAM permission** that lets Storage rules read Firestore. Without it,
  every video request fails — not silently, but not in any test either.

The code-side guard can assert the constant and the documented step. **It cannot
reach the bucket, and it says so.**
