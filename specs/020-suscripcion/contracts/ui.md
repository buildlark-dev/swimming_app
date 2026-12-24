# Contract: what she and he see (feature 020)

Keys are contract and are used **literally**. Controls are found by key or by
type, **never by their text** — the lesson feature 023's phase 10 paid for.
Every UI test asserts first that what it is about to look at exists (feature
017's lesson).

| Key | What it is |
|---|---|
| `niveles` | the tiers screen: every price and every quota, whole |
| `precio-$nivel` | one tier's price, from the single source |
| `cuota-de-video-$nivel` | how many videos a month that tier includes |
| `no-se-acumula` | that an unused video does not carry over, stated before any charge |
| `cupo-lleno-$nivel` | that tier's places are taken |
| `suscribirse-$nivel` | begin paying for that tier |
| `cancelar-suscripcion` | cancel |
| `cuota-del-mes` | how many videos remain this period |
| `cuota-del-mes-agotada` | the month's quota is used, and when the next begins |
| `aviso-de-renovacion` | the warning before a charge, with the amount |
| `solo-lectura-por-vencimiento` | the period ended; everything is still readable |
| `plazas-libres` | the coach's view of remaining Premium capacity |

## Rules that carry

- **Where there is nothing to say, there is no mark.** A swimmer on the free
  tier sees no spent-quota notice, because she has no quota to spend.
- **`cuota-del-mes` and `cuota-del-mes-agotada` are mutually exclusive.** A
  test asserts the presence of one together with the absence of the other,
  because asserting them separately passes over the case that matters.
- **`cancelar-suscripcion` sits no deeper than `suscribirse-$nivel`** (FR-023),
  and that is counted, not asserted.
- **No price, quota or cap is a literal** in any widget. A lock reads `lib/`.
- **Nothing says a swimmer left a community** on lapse — her screen or his
  (FR-026).
- **Anything stating a figure states it whole** before a payment detail is
  asked (FR-005).

## What text is compared character by character

Any statement about money or about a quota. `findsOneWidget` is not enough:
**Flutter truncates in silence**, which is why feature 027's control 10 did not
fire and why 019's UI assertions compare exact strings. A price silently
truncated is a price the app got wrong.
