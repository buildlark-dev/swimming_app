# Contract: the keys the screens must carry

**Date**: 2026-12-24

Keys are a contract and are used **literally**. Controls are found by key or by
type and **never by their text** — the lesson from 023's phase 10. Every UI test
asserts first that what it is about to look at exists — the lesson from 017.

## Asking the family for the scope (US1)

On the swimmer's card, in `lib/ui/nadadores/pantalla_perfiles.dart`, beside the
payment-link control built by 020.

| Key | What it is |
|---|---|
| `pedir-alcance-de-video-$nadadorId` | The button that sends the request |
| `correo-para-el-alcance-$nadadorId` | Where the guardian's address is typed |
| `alcance-de-video-pedido-$nadadorId` | Said when it was sent |
| `alcance-de-video-no-se-pidio-$nadadorId` | Said when it was not |

**It is a separate request from the payment one** (D3), so these keys are distinct
from `pedir-el-pago-$id` and the two controls never share a submit.

## Sending a video (US2)

| Key | What it is |
|---|---|
| `elegir-un-video` | Opens the picker |
| `mandar-el-video` | Sends what was chosen |
| `video-sin-consentimiento` | Refused: her family has not authorised recording |
| `video-sin-cuota-del-nivel` | Refused: her tier includes no video |
| `video-sin-cuota-este-mes` | Refused: this month's are spent, and when the next starts |
| `video-demasiado-largo` | Refused: over the cap |
| `video-sin-duracion-legible` | Refused: the length could not be read |

**`video-sin-duracion-legible` is its own message and not a reuse of
`video-demasiado-largo`.** Telling her a video is too long when the truth is that
its length could not be read is a false refusal, and feature 019's rule is that a
refusal says what is actually wrong.

**The five refusals are mutually exclusive and are asserted together**: presence
of one with absence of the other four. The gates run in order, so a swimmer with
neither consent nor quota hears about consent.

**Cancelling the picker shows nothing.** There is no key for it, because where
there is nothing to say there is no marker.

## Watching and marking (US3)

| Key | What it is |
|---|---|
| `videos-de-$nadadorId` | The listing |
| `ver-el-video-$videoId` | Opens one |
| `marcar-como-visto-$videoId` | The button he presses (D2) |
| `video-ya-visto-$videoId` | Shown when it carries a time |
| `video-vencido-$videoId` | Shown when retention has elapsed |
| `sin-videos-todavia` | The empty state |

`marcar-como-visto-$videoId` and `video-ya-visto-$videoId` are **mutually
exclusive and asserted together**. A video cannot offer to be marked and claim to
be marked at once, and I4 makes the first state unrecoverable.

**The button is removed, not disabled, once the video is seen.** A disabled
control as a decoy is forbidden (H12, feature 007), and here it would be worse than
a decoy: it would invite a press that the rule will always refuse.

## Rules that carry over

- No figure, quota, cap or price is a literal in a widget. They come from the
  single source of truth.
- Where there is nothing to say there is no marker: a free-tier swimmer sees no
  spent-quota notice, because she has no quota to spend.
- Nothing says a swimmer left a community.
- Every new screen goes into the screen bank, which measures tap targets and 200%
  text. It found a 68-pixel overflow in 020 that no other test saw.
- Text assertions compare **character by character**. Flutter truncates silently,
  which is why 027's control 10 did not fire.
