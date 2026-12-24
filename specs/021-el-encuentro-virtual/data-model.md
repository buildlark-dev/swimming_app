# Data Model: The Virtual Meeting (021)

## What this feature adds, and what it refuses to add

**Adds**: a slot, the booking that lives on it, and a record of a meeting spent.

**Refuses to add**: a new consent scope (D3), a second home for any count
(research Finding 4), a recording of any kind (FR-024), and the guardian's channel
— 004 decided it travels with each request and is not stored, and nothing here
changes that.

## `PlazaDeEncuentro` — the slot

A half hour the coach has made available, carrying the link he pasted.

| Field | Rule |
|---|---|
| `id` | Non-empty. A slot without one has no path to live at. |
| `empiezaEn` | The half hour's start. **This is what decides the month the meeting spends** (FR-011) — not when it was booked. |
| `enlace` | The coach's own meeting link. **Required**: a slot without one is never offered (FR-019). The app checks it is present and shaped like a link and **cannot** know the room exists. |
| `reservadaPor` | **Absent** while free; a swimmer's identifier once held. Absent, not null — see the invariant below. |
| `reservadaEn` | Server stamp, written with the booking. The only time the count trusts. |
| `soltadaEn` | Server stamp, if she released it. Present means the slot is free again **and** records that it once was not. |

**Duration is not a field.** Half an hour is a product-wide constant in the single
source of truth, because 020's capacity arithmetic rests on it: fifty places is
fifty meetings and 150 videos, roughly 37 hours a month. Putting it on the slot
would let two slots disagree and would quietly invalidate the cap.

## `EncuentroGastado` — the record that spends the month

| Field | Rule |
|---|---|
| `nadadorId` | Whose month is spent. |
| `plazaId` | Which slot spent it. **This is what makes the month unspendable twice** by the same meeting — the shape `mesesGastados` already uses for videos. |
| `gastadoEn` | **Server stamp, and the only thing the count reads.** `periodo` and any device-written time are an annotation; a fast clock would put them wherever it liked (FR-022 of 020). |

Its own collection, not `mesesGastados`: a meeting is not a spent month of video
quota, and sharing would make `contarMesesGastados` answer two questions.

## Entitlement — derived, never stored

`encuentrosAlMes` from the single source of truth, minus what the month has spent.
Derived **on asking**, which is D2 of 020: a scheduled job that fails to run must
not grant or deny anybody anything.

---

## Invariants

### Inherited, and not touched

- **I4** — `vistoEn` goes from absent to a time, once. Untouched; cited because
  the slot's booking is the same transition and the same rule shape.
- **I8** — the video period comes from the **upload**. Untouched. The meeting's
  month is decided separately and the reason is in research Finding 5: both ends
  of a meeting are hers, so I8's reason does not transfer.
- **I9** — the count never reads the bucket. Untouched.
- **FR-015 of 020** — reaching a cap never affects anyone already subscribed,
  including at renewal. Enforced today by the `!renueva` branch in
  `suscripcion.ts`, and this feature does not go near it.

### New

- **I17 — a slot is held by exactly one swimmer, ever, per holding.**
  Enforced by the rule asking `!('reservadaPor' in resource.data)`, **not**
  `== null`. A document carrying the key with a null value *has* the key, so
  asking for null would let a second booking through — the distinction 019b
  measured and closed on 2026-12-24 after it had sat unexercised for nine
  features. Proved with real concurrency, because two `await`s in one process
  serialise.

- **I18 — a month's entitlement is spent at most once.**
  One `EncuentroGastado` per slot per swimmer, with the server stamp as the only
  time the count reads.

- **I19 — the product records nothing and keeps nothing of a meeting.**
  This is the whole ground D3 stands on, so it is a property to enforce rather
  than an assumption that happens to hold: a source-walking lock fails if any file
  introduces a recording, a stored stream, or a control that produces one. **Its
  reach is bounded and the lock says so in its own failure message**: D1 put the
  room in the coach's own tool, which has a record button the app cannot see. The
  product can guarantee what *it* does, not what he does — the same honesty 019's
  guard used for the two things outside its repository.

- **I20 — a booking belongs to the month of the slot's time.**
  Booking in advance must not spend the entitlement of the month she books *in*
  for a meeting she receives in another.

---

## The two four-cell tables

Both axes move in every cell. A test that moves one axis passes without measuring
anything — the trap that hollowed out 025's T038, 026's gate on its first pass and
027's control 10.

### Table 1 — tier includes a meeting × month already spent

| | **Month unspent** | **Month spent** |
|---|---|---|
| **Tier includes one** | Books. | Refused: *this month's meeting is used*. |
| **Tier includes none** | Refused: *the tier includes no meeting* | **Refused for the TIER, not the month.** |

**The bottom-right cell is the one that measures something.** The gates run in
order, so the first wins. Telling a Basic swimmer her month is spent would imply
she had one to spend. She did not.

### Table 2 — who asks × whose booking

| | **Her own slot** | **Another swimmer's slot** |
|---|---|---|
| **The swimmer** | Reads it, releases it. | **Refused, and not listed.** |
| **The coach** | Reads it; may withdraw the slot. | Reads it — they are all his slots. |

The crossed cells are what prove the query's filter and the rule's predicate do
different jobs: the filter decides what is asked for, the rule decides whether it
may be had. A rule does not filter — it refuses.

---

## State of a slot, end to end

```
offered (enlace, no reservadaPor)
   │  she books ──────────► held (reservadaPor, reservadaEn)
   │                           │
   │                           ├─ she releases ≥12 h before
   │                           │     → offered again, entitlement intact
   │                           │
   │                           ├─ she releases <12 h before
   │                           │     → offered again, month SPENT
   │                           │
   │                           └─ the time passes, nobody joined
   │                                 → month SPENT (she was told first, FR-023)
   │
   └─ he withdraws it ──────► gone (and if it was held, she is told, FR-009)
```

The 12 hours come from the single source of truth. The coach chose 12 over the
recommended 24 and accepted the cost in writing: a slot freed late at night is
unlikely to be retaken, so the half hour is lost to him though not charged to her.
