# UI contract: The Virtual Meeting (021)

Keys are contract and are used **literally**. Controls are found by key or by
type, **never by their text**. Every UI test asserts first that the thing it is
about to look at exists (the 017 lesson). Every assertion about text compares
**character by character**, because Flutter truncates silently.

## Hers — booking

| Key | What it is |
|---|---|
| `plazas-de-encuentro` | The list of slots on offer. Present only when there is at least one. |
| `reservar-la-plaza-$plazaId` | Books that slot. Removed, not disabled, once she has this month's meeting. |
| `mi-encuentro-$plazaId` | Her held slot, with its time. |
| `abrir-el-encuentro-$plazaId` | Opens the coach's link. Only on a held slot. |
| `soltar-la-plaza-$plazaId` | Releases it. |
| `sin-plazas-este-mes` | There are no slots left this month. |
| `sin-encuentros-todavia` | The coach has offered none at all. |

**The five refusals are mutually exclusive and are asserted TOGETHER** — one
present, the other four absent:

| Key | When |
|---|---|
| `encuentro-no-incluido` | Her tier includes no meeting. Says *tier*, never *exhausted*. |
| `encuentro-ya-gastado` | This month's meeting is used. |
| `sin-plaza-libre` | Every slot this month is taken. She still **has** a meeting. |
| `encuentro-suscripcion-vencida` | The subscription lapsed. Past meetings stay readable. |
| `encuentro-no-se-pudo-reservar` | A technical failure. Nothing was booked. |

**`sin-plaza-libre` and `encuentro-ya-gastado` are the pair most easily
confused**, and confusing them is a lie in both directions: one says she has
nothing left, the other that he has nothing left.

## What she is told before she books

| Key | What |
|---|---|
| `aviso-de-no-grabacion` | That the product keeps no recording of the meeting (FR-025). |
| `aviso-de-ausencia` | That not appearing, without releasing the slot at least 12 hours before, spends the month's meeting (FR-023). **Shown where she books, before she books** — a rule a family meets only once it has cost them something is the pattern principle VI bans. |

Neither carries a number written into the widget: the twelve comes from the
single source of truth.

## His — offering

| Key | What it is |
|---|---|
| `ofrecer-una-plaza` | Creates a slot. |
| `enlace-de-la-plaza` | Where he pastes his meeting link. Required. |
| `plaza-sin-enlace` | Refuses to offer a slot with no link (FR-019). |
| `ver-el-enlace-$plazaId` | **Shows him the link he pasted, before anyone books it** (FR-020). The app cannot validate the room exists, so what it owes him is the look. |
| `retirar-la-plaza-$plazaId` | Withdraws it. |
| `plaza-reservada-por-$plazaId` | Who holds it. |

## The cap, disclosed

| Key | What |
|---|---|
| `plazas-que-quedan-$nivel` | How many places remain, shown **before** any payment detail (FR-013). |

Nothing here hardcodes fifty, twelve, or thirty minutes. A lock reads `lib/` and
fails if any of them appears.
