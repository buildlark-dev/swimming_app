# Contract: the three new ports

**Date**: 2026-12-24

Ports live in `lib/dominio/video/`, adapters in `lib/datos/video/`. This is
feature 019's own shape (`GuardarUnVideo` / `VideoEnStorage`) and the reason is
not symmetry: `image_picker` and `video_player` need platform channels and **do
not run under `flutter test`**. A screen calling them directly would put half this
feature outside the test suite, which is how 019's half got there.

Every adapter is verified by **reading its source**, which is this project's
established answer for platform-channel code.

---

## `ElegirUnVideo` — choosing a file

```
abstract class ElegirUnVideo {
  Future<VideoElegido?> elegir();
}
```

Returns null when she cancels. **Cancelling is not an error** and must not produce
a message: feature 019's rule is that a refusal says what is actually wrong, and
nothing is wrong when someone changes their mind.

`VideoElegido` carries what the rest of the chain needs and nothing more: the
bytes (or a way to read them), a content type, and a platform-opaque reference the
measuring port can use. **It does not carry a duration** — the picker has none
(research Finding 2).

**Adapter**: `elegir_con_image_picker.dart`, over
`ImagePicker().pickVideo(source: ImageSource.gallery)`.

**What the adapter must not do**: rely on `maxDuration` to enforce the cap.
`image_picker_for_web` documents it as unsupported on the web, so a cap enforced
there would hold on the phone and silently not in the browser.

**What the adapter must do on Android**: call `retrieveLostData()` at startup.
The documentation states the activity can be destroyed while the picker is open,
and without this the video is simply lost with no error.

---

## `MedirUnVideo` — reading a duration before anything is sent

```
abstract class MedirUnVideo {
  Future<Duration?> cuantoDura(VideoElegido cual);
}
```

**Null means the duration could not be determined**, and the caller must treat
that as a refusal, never as a zero (invariant I14).

**Adapter**: `medir_con_video_player.dart`.

- On the phone: `VideoPlayerController.file`.
- **On the web: `VideoPlayerController.networkUrl` with the blob URL**, because
  `.file` throws `UnimplementedError` there. The web implementation passes the URI
  to `<video>.src` unmodified and carries a comment saying blob URIs are expected
  and must not be altered (research Finding 5).
- Duration is read after `initialize()`, which loads metadata without playing.

**The adapter MUST reject three values**, and this is the contract's sharpest
clause:

| Value from the plugin | Meaning | What the adapter returns |
|---|---|---|
| A positive finite duration | measured | that duration |
| `null` | the source reported NaN | `null` — unmeasurable |
| `Duration(milliseconds: -9007199254740990)` | the source reported Infinity | `null` — unmeasurable |

That third row is the one no documentation page mentions. It is
`jsCompatibleTimeUnset`, and **it passes a `> cap` comparison**, so letting it
reach `guardarElVideo` would mean a video of unknown length sailing through the
gate that exists to stop long uploads. Any non-positive duration is unmeasurable.

---

## `LosVideosDe` — the read path, which does not exist at all today

```
abstract class LosVideosDe {
  Future<List<Video>> suyos(String nadadorId);
  Future<void> marcarComoVisto(String videoId);
}
```

**Adapter**: `videos_en_firestore.dart`.

`suyos` **must carry her identifier as a query filter**. Feature 019's standing
rule is that a query is proved by its filters, the way the six tightened
collections are; a listing that fetches broadly and filters in Dart would be
refused by the rules in production and would pass in a test that seeds only one
swimmer.

`marcarComoVisto` writes `vistoEn` **from the client**, which is settled rather
than chosen: the `allow update` rule enforcing invariant I4 is already deployed
(`firebase/firestore.rules:973`), and a server callable would arrive with admin
credentials that **do not pass through rules at all**, discarding the enforcement
instead of adding to it.

It writes **only** that key. The rule's `affectedKeys().hasOnly(['vistoEn'])`
will refuse anything else, so an adapter that merges a wider map fails in
production and passes against a permissive fake.

---

## What no adapter may do

- Read the bucket to count anything (feature 019's rule).
- Give the quota count a second home. `contarMesesGastados` in
  `lib/datos/suscripcion/meses_gastados.dart` is its only one, and
  `VideoEnStorage.cuantosGastoEn` delegates to it.
- Store the guardian's address (settled by 004: the channel travels with each
  request).
- Put a name, a mark, a video or a swimmer identifier into a log.
