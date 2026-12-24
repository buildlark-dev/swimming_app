# Data model: Subscription and payment (feature 020)

Visible vocabulary is Spanish; this document is English, like everything
published.

## The single source of truth

One file. Every price, quota, cap and free-tier limit is declared here and
nowhere else, and **feature 013's four constants move into it** (D1).

| Fact | Value | Was |
|---|---|---|
| Free tier: offered structures | 3 | `estructurasQueHacenFalta`, `catalogo_de_demostracion.dart:19` |
| Free tier: demo month length in days | 28 | `diasDeUnMesDeDemostracion`, `mes_de_demostracion.dart:24` |
| Free tier: notice before it expires, in days | 7 | `diasDeAvisoAntesDeVencer`, `mes_de_demostracion.dart:27` |
| Basic: price per month / per year (COP) | 39 900 / 399 000 | new |
| Basic: videos per month | 1 | new |
| Premium: price per month / per year (COP) | 129 900 / 1 299 000 | new |
| Premium: videos per month | 3 | new |
| Premium: meetings per month | 1 | new |
| Premium: places | **50** | new |

`microciclosDeUnMes` stays derived from the month's length, wherever the length
now lives.

**Fifty appears exactly once.** No screen, rule, count or test fixture may
carry it; a lock reads `lib/` and fails if it does.

## Entities

### Tier (`Nivel`)

What a subscription grants. The free tier is one of these, so "what a tier
gives" has one shape rather than two.

| Field | Rule |
|---|---|
| name | shown in Spanish |
| price per month, per year | COP, integer; zero for the free tier |
| videos per month | integer ≥ 0 |
| meetings per month | integer ≥ 0; the seam with 021 |
| places | integer, or absent when uncapped |

**I1 — A tier's figures are never literals anywhere else.** Changing one here
changes every screen, and a test demonstrates it by changing each and finding
the change everywhere (SC-002), with its counterpart that removes the source
and finds nothing still displaying a figure (SC-008).

### Subscription (`Suscripcion`) — `suscripciones/{nadadorId}`

| Field | Rule |
|---|---|
| swimmer | the document id |
| tier | which tier |
| period start, period end | server timestamps |
| billing cycle | monthly or yearly — **what bills, not what meters** |
| cancelled at | null until cancelled; cancelling does not end the period |
| payment source | Wompi's `payment_source_id`. **Never card data** (FR-011) |

**I2 — It never carries `comunidadId`.** Membership has one home in
`nadadores/{id}` and feature 012 owns it. Copying it here would be the second
home feature 019 already paid to avoid, and lapsing would then need a sweep.

**I3 — No client writes it, ever.** The most valuable write in the system.
Rules deny every client write on every path; the server reaches it with admin
credentials, which do not pass through rules.

**I4 — Cancelling sets `cancelled at` and nothing else.** The period runs to
its end (FR-028). On a yearly plan that can be eleven months, every one of them
with its video.

**I5 — A lapse changes what is delivered, never what is kept.** Past the
period's end, new plans stop. Nothing is deleted, withheld, shortened or
hidden — not her records, not her export, not a video inside 019's retention.

### Spent month (`MesGastado`)

One document per counted video: the swimmer, the period it counted against, and
the video's id.

**I6 — It survives the video's destruction**, which is the whole reason it
exists (D3). Deriving the count from video documents would hand back a spent
quota every time a watched video was destroyed.

**I7 — It is written in the same transaction as the video document.** Both are
Firestore, so atomicity is available; if either fails neither exists, and 019's
FR-013 already forbids calling that upload a success.

**I8 — The period it counts against comes from the upload, not the watch**
(FR-018). Uploading is hers, watching is his; metering her quota by his timing
would let a late viewing cost her a video.

**I9 — The count never reads the bucket.** Firestore is the only authority on
whether a video exists — feature 019's rule, unchanged.

### Capacity (`Cupo`)

How many Premium places are taken.

**I10 — Taken places, not sales made** (spec D1). A place frees when a
subscription ends, not when a month turns.

**I11 — Read and written in one transaction with the subscription** (D7), the
feature 013 shape. Two guardians paying for the last place within seconds
cannot both get it.

**I12 — The cap gates new sales only.** An active subscription renews even when
the count stands above a newly lowered cap (FR-015). The coach lowered it from
100 to 50 within a day; the next change must not cost anyone their place.

### Processed transaction

That a Wompi transaction has been recorded at a status. Keyed on **transaction
id plus status**, because Wompi documents no event id (D5).

**I13 — Processing an already-recorded transaction-and-status is a no-op that
still answers 200.** Answering anything else makes Wompi retry an event that
was handled correctly — and it retries at 30 minutes, 3 hours and 24 hours, so
the double credit would arrive long after anyone was watching.

## The four cells that must all be demonstrated

Two axes, and **both must vary**. A test that only ever moves one passes in a
vacuum — the trap features 025, 026 and 027 each paid for in a different place.

| | Within quota | Over quota |
|---|---|---|
| **Subscription active** | counted, video proceeds | told the month is used and when the next begins |
| **Subscription lapsed** | new plans stopped; everything she generated still readable | same, and still readable |

And a second table, for the cap, with the same discipline:

| | Places free | Cap full |
|---|---|---|
| **New subscriber** | Premium purchasable | refused, saying the cap is full; Basic still purchasable |
| **Active subscriber** | renews | **renews anyway** (I12) |
