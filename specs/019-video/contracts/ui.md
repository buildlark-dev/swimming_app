# Contract: UI keys

Keys are contract. They are used literally, and controls are found by key or by
type — **never by their text**. Feature 023's phase 10 caught two tests that
measured a label and passed with the guard removed.

## New

| Key | Where | What it marks |
|---|---|---|
| `adjuntar-video` | her feedback request | the control that attaches a video |
| `video-de-$peticionId` | her request, and his reading | the player for a live video |
| `video-ya-no-se-guarda-$peticionId` | both | what is shown where a video has been closed or destroyed |
| `video-no-autorizado` | her request | shown instead of the attach control when her family has not granted the scope |
| `video-demasiado-largo` | her request | shown when the duration cap is exceeded, before anything is sent |
| `pedir-alcance-video` | consent | the request for the video scope, separate from training data |

## Rules these carry

- Where there is nothing to mark there is **no marker** — absent, not a marker
  that says "no". The same rule features 026 and 027 both held.
- `video-ya-no-se-guarda-$peticionId` and `video-de-$peticionId` are mutually
  exclusive. A request never shows both.
- The feedback request, its question and its date are present in every one of
  these states. The video is what goes; the request is not.
- Nothing in these screens may show a swimmer's name or identifier to anyone the
  rules would refuse, and nothing here reaches a log.
- Every UI test asserts first that what it is about to look at exists — the
  lesson of feature 017.

## Existing keys, unchanged

`sesion-y-respuesta-$id`, `molestias-de-$id`, and the rest of the Análisis keys
keep their meaning. This feature adds to that screen; it does not rearrange it.
