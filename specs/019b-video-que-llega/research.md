# Research: Video That Actually Arrives (019b)

**Date**: 2026-12-24
**Branch**: `019b-video` (note: the Spec Kit scripts report `019b-video-que-llega`,
derived from `.specify/feature.json` rather than from git)
**Baseline measured on main (e7775b0)**: `flutter analyze` clean, `flutter test`
3935 passing and 1 skipped, rules 343 (Firestore 326, Storage 17), functions 191.

---

## Finding 1 — Both packages are Flutter-team maintained and resolve against this SDK

**Measured**, not remembered. `flutter pub add --dry-run image_picker video_player`
run against the project's real SDK (Flutter 3.47.9, Dart constraint `^3.12.2`),
with `pubspec.yaml` verified unchanged afterwards.

| Package | Version resolved | Publisher |
|---|---|---|
| `image_picker` | 1.2.4 | flutter.dev (verified) |
| `video_player` | 2.14.1 | flutter.dev (verified, Flutter Favorite) |

Sources: <https://pub.dev/packages/image_picker>, <https://pub.dev/packages/video_player>

**The number principle VII actually cares about is not two.** Those two direct
dependencies pull **22 packages** in total, including `image_picker_for_web`
3.1.1, `video_player_web` 2.4.0, four `file_selector_*` platform packages,
`cross_file`, `mime`, `html` and `csslib`. The plan states this rather than
saying "two dependencies", because the cost principle VII is guarding against is
the surface area, not the line count in `pubspec.yaml`.

Note for later: **`cross_file` resolves to 0.3.5+5, not the 0.4.1 shown on
pub.dev's current docs.** The current `XFile` reference describes an abstract
base with a `uri` member and no `path`; 0.3.5 is the version with `path`, which
is what `image_picker_for_web`'s own example uses. Reading the latest docs for a
version you do not resolve is how a plan ends up designing against an API that
is not there.

## Finding 2 — `image_picker` picks video but does NOT give its duration

The methods exist: `pickVideo({required ImageSource source, CameraDevice
preferredCameraDevice, Duration? maxDuration}) -> Future<XFile?>`, plus
`pickMultiVideo` and `pickMedia`.

Source: <https://pub.dev/documentation/image_picker/latest/image_picker/ImagePicker-class.html>

**No picker returns a duration.** The return type is `XFile`, and neither the
class reference nor the README describes any duration field or method. So
`guardarElVideo`'s `duracionEnSegundos` cannot be satisfied from the picker, and
that is precisely why the second dependency is not optional. This is the central
fact of the whole dependency justification.

There is a `maxDuration` parameter on `pickVideo`, and it is **not a substitute**:

- The class reference gives it **no description and no platform list**.
- `image_picker_for_web` states plainly: *the `maxDuration` argument is not
  supported on the web.* Source:
  <https://pub.dev/packages/image_picker_for_web>

So on the platform where half this product is used, `maxDuration` does nothing.
A design that relied on it would enforce the duration cap on Android and
silently not on web.

## Finding 3 — `video_player` gives the duration, and gives it before playing

`VideoPlayerValue.duration` is documented as "The total duration of the video",
and `initialize()` is documented as loading metadata.

Sources: <https://pub.dev/documentation/video_player/latest/video_player/VideoPlayerValue-class.html>,
<https://pub.dev/documentation/video_player/latest/video_player/VideoPlayerController-class.html>

**The docs stop short of guaranteeing the timing.** Neither page says that
`value.duration` is valid as soon as `initialize()` resolves; the README's
example reads `aspectRatio` after `initialize()`, so the metadata-load point is
implied rather than stated. The source settles it — see Finding 5.

## Finding 4 — On the web, `.file` throws, and the documented path stops there

`VideoPlayerController.file(File)` takes a `dart:io` `File`. The web plugin
documents, in its own words, that *the web platform does not support `dart:io`,
so attempts to create a `VideoPlayerController.file` will throw an
`UnimplementedError`*.

Source: <https://pub.dev/packages/video_player_web>

And `image_picker_for_web` documents what a picked file is on the web: *the
returned `XFile` instance will contain a network-accessible Blob URL*, and the
bytes can be read on every platform.

Source: <https://pub.dev/packages/image_picker_for_web>

**So the documentation leaves a hole exactly where this feature needs an answer.**
One page says the picked file is a blob URL. Another says the file constructor
throws on web. **No page connects them**: nothing documents passing a blob URL to
`networkUrl`, and nothing documents how duration is obtained for such a source.

This is the finding the brief asked for by name: something D1 assumed —
that two packages cover picking, measuring and playing on both platforms — is
**not documented to work on one of the two platforms**. It was not papered over.

## Finding 5 — The source settles it, and the project's own precedent says to read it

`cloud_firestore` and `firebase_storage` need platform channels and do not run
under `flutter test`, and this project's established answer is to read the source
instead of executing. The same method answers Finding 4.

Read from `flutter/packages` at `main`:
`packages/video_player/video_player_web/lib/video_player_web.dart`,
`.../lib/src/video_player.dart`, `.../lib/src/duration_utils.dart`.

- **Blob URLs are an expected input, deliberately.** The network branch carries
  the comment *do NOT modify the incoming uri, it can be a Blob, and Safari
  doesn't like blobs that have changed*. The code performs **no scheme check, no
  validation, no fetch**: the URI goes to `_videoElement.src` unmodified.
- `file` and `contentUri` are the two sources that throw `UnimplementedError`.
  `network` is not.
- **Duration arrives without playing.** The implementation attaches
  `onCanPlay`, calls `load()` after setting `src`, and on that event reads
  `_videoElement.duration`, delivering it in the `initialized` event. Nothing
  calls `play()` during initialisation.

**Decision**: on the web, a picked video is played and measured by handing its
blob URL to `VideoPlayerController.networkUrl`. **Rationale**: the implementation
treats blob URIs as a first-class case and says so in a comment written to
protect them. **What this costs, stated plainly**: this is inference from an
implementation, not a documented guarantee, and a plugin release could change it
without breaking any documented contract. That is why the walkthrough this spec
already demanded is not optional, and why the plan budgets a lock that fails
loudly if the web adapter stops producing a usable duration.

## Finding 6 — An unmeasurable duration comes back as a large NEGATIVE number

This is the defect this research exists to have caught, and no documentation page
mentions it. From `duration_utils.dart`:

- finite → `Duration(milliseconds: (duration * 1000).round())`
- **infinite → `Duration(milliseconds: -9007199254740990)`**, a named sentinel
  (`jsCompatibleTimeUnset`, `Number.MIN_SAFE_INTEGER + 1`)
- NaN → `null`

HTML video reports `Infinity` or `NaN` for sources whose length it cannot
determine. So a video of unknown length does not arrive as zero, and does not
arrive as an error: **it arrives as a huge negative duration**.

`guardarElVideo` refuses with `duracionEnSegundos > segundosQuePuedeDurarUnVideo`.
A negative number **passes that comparison**. A video of unknown length would
sail through the duration gate that exists specifically to stop long uploads,
and nothing in the merged code would notice.

**Decision**: the adapter that measures duration MUST treat a non-positive or
null duration as *unmeasurable* and refuse, and FR-006 already requires exactly
that. **Rationale**: the gate's whole purpose is to refuse before bytes travel;
a value that defeats the comparison must not reach it. **Alternative considered**:
clamping an unmeasurable duration to the cap so it refuses as "too long". Rejected
— it would tell her the video is too long when the truth is that its length could
not be read, and feature 019's rule is that a refusal says what is actually wrong.

## Finding 7 — Who writes `vistoEn` is already answered by merged code

The brief flagged this as the decision most easily got wrong. Measuring found it
is not open: **feature 020 already deployed the rule**, at
`firebase/firestore.rules:973`.

```
allow update: if esDeMiComunidad(resource.data.get('nadadorId', ''))
              && !('vistoEn' in resource.data)
              && request.resource.data.vistoEn is timestamp
              && request.resource.data.diff(resource.data)
                   .affectedKeys().hasOnly(['vistoEn']);
```

The create rule forbids the key entirely, so a video is born without it. The
update rule permits exactly one transition, by her coach, touching only that key.

**Decision**: the client writes `vistoEn`; no new server function.
**Rationale**: the rule that enforces I4 is already written, deployed and
tested. A callable would reach Firestore with admin credentials, which **do not
pass through rules at all**, so it would discard the enforcement rather than add
to it. **Alternative considered**: a callable for symmetry with the payment path.
Rejected for that reason.

**Consequence the plan carries**: the Firestore rules are not expected to move
for `vistoEn`. If they do, that is a signal to stop and find out why.

## Finding 8 — The I4 rule's own blind spot is still open, and it is 019's control 11

`firebase/test/reglas_video_firestore.test.js` has 14 tests and does cover the
second transition: a video seeded with a timestamp, updated again, asserted to
fail.

**But no test sends a document with `vistoEn: null`.** Measured by grep: zero
occurrences.

That is exactly the shape feature 019 found at the end of its measurement phase —
the `in` versus `== null` distinction, written and commented since feature 010,
carried through a refusal being lifted, and never once exercised because nobody
had ever sent a document with the key explicitly null. Collapsing
`!('vistoEn' in resource.data)` to `resource.data.vistoEn == null` would leave all
14 green today.

The comment beside the rule names this history. The test that would catch it
still does not exist.

**Decision**: this feature adds it, and the measurement phase measures it by
collapsing the predicate. **This is the one place where the Firestore rule count
is expected to rise**, and the reason is written here in advance so a movement is
not mistaken for an accident.

## Finding 9 — Platform configuration the coach must do by hand

Not code, and therefore easy to leave out of a plan and discover during a
walkthrough.

- **Android, `image_picker`**: *No configuration required — the plugin should
  work out of the box.* `android:requestLegacyExternalStorage` is no longer
  required. On Android 13+ it uses the system Photo Picker. Two caveats matter
  for a phone: the activity can be destroyed while the picker is open, so
  `retrieveLostData()` must be called at startup on Android; and
  `launchMode: singleInstance` *will always return `RESULT_CANCELED`*.
- **Android, `video_player`**: `<uses-permission
  android:name="android.permission.INTERNET"/>` for network videos.
- **iOS**: `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription`, and
  `NSMicrophoneUsageDescription` if recording video. Not needed now — iOS is not
  a target of this walkthrough — but recorded so it is not rediscovered.
- **Web**: none documented.

Source: <https://pub.dev/packages/image_picker>, <https://pub.dev/packages/video_player>

Also documented and relevant: picked camera files land in the app's cache and
*it is your responsibility to move it* if permanence is wanted — which this
feature does not want, since the bytes go to Storage and the local copy is
disposable.

## Finding 10 — Two web behaviours that will shape the screens

From `video_player_web`:

- **Autoplay with sound is prohibited** by browsers without user interaction and
  *will cause runtime errors in JS*. Since D2 makes watching deliberate, the
  player must not start on its own.
- **Seeking restarts the video** on sources without HTTP range support, and
  Flutter web's own debug server does not support range requests.

Neither blocks the feature. Both are the kind of thing that makes a walkthrough
look like a bug when it is documented behaviour, so they are written down before
the walkthrough rather than after it.

## What was NOT verified, and would need a browser

Stated so that no later reader mistakes inference for measurement:

- Whether a browser fires `canplay` for a blob with no network request involved.
- Whether `HTMLVideoElement.duration` is finite for the MP4/MOV files a Pixel 7
  actually produces.
- Whether Safari has a blob-specific problem beyond the sensitivity its comment
  hints at.
- The exact `XFile` surface of `cross_file` 0.3.5+5, the version that resolves,
  as opposed to the 0.4.1 reference published today.

These four are what the walkthrough is for.

---

## Phase 1 and 2 record (2026-12-24)

### T001 — the baseline, confirmed by running it

| | Predicted | Measured |
|---|---|---|
| `flutter analyze` | clean | clean |
| `flutter test` | 3935 + 1 skipped | 3935 + 1 skipped |
| rules (`firebase/`) | 343 | 343 |
| functions | 191 | 191 |

Exact. Nothing had been touched, which is what the prediction depended on.

### T002 — the dependencies resolved as Finding 1 said

`image_picker` 1.2.4 and `video_player` 2.14.1. **`cross_file` resolved to
0.3.5+5**, confirming the version warning in Finding 1: that is the version whose
`XFile` carries `path`, which the web adapter needs, and not the 0.4.1 whose
reference pub.dev publishes today.

### T003 — `launchMode` checked rather than assumed

`android/app/src/main/AndroidManifest.xml` declares
`android:launchMode="singleTop"`. The documented `singleInstance` problem —
always returning `RESULT_CANCELED` from the picker — **does not apply here**. The
INTERNET permission was added with that check written beside it.

### T005 — the gate failed, on its own assertion

Run before any production code was written. It named all four:

```
«subir un vídeo» se declara en lib\dominio\video\guardar_un_video.dart y NADIE lo usa
«escribir el vídeo en Storage» se declara en lib\datos\video\video_en_storage.dart y NADIE lo usa
«pedirle a su familia el alcance de vídeo» se declara en lib\ui\nadador\estado_nadador.dart y NADIE lo usa
«leer los vídeos de una nadadora» no se declara en ninguna parte
```

Three of the four are *declared and unused*; the fourth does not exist at all.
**This is the failure mode the gate was written for** — not a missing import, not
a compile error, but the assertion itself being false about code that is merged
and deployed. Feature 027 paid for the difference.

---

## Phase 6: the measurement, run 2026-12-24

Each control was measured by removing the behaviour and naming which assertion
fell. Nothing here was reasoned about.

| # | What was removed | What fell | Fired |
|---|---|---|---|
| 1 | Unplugged the scope-request call in the hub | the reachability lock: *«nadie llama a la operación, así que ninguna familia puede autorizar nada»* | yes |
| 2 | **Added** `lib/ui/video/atajo_de_medicion.dart`, a second upload route | the I15 lock, naming the file | yes |
| 3 | `if (false && !suFamiliaLoAutorizo)` in the use case | the bottom-right cell: *«con las dos puertas cerradas gana la del consentimiento»* | yes |
| 4 | Dropped `where('nadadorId', …)` from the query | *«una regla no filtra, decide»* | yes |
| 5 | Dropped the deadline check before `getDownloadURL()` | *«pedir la URL de un vídeo vencido sería pedir la imagen de una menor…»* | yes |
| 6 | Collapsed `!('vistoEn' in resource.data)` to `== null` | rules test 15, and nothing else | yes |
| 7 | Made the seen-marker never render | *«el botón tiene que irse, no quedarse apagado»* | yes |
| 8 | Unplugged the lost-video recovery in the hub | the gate, naming `elegir_con_image_picker.dart` | yes |
| 9 | Returned `DemasiadoLargo(120)` for an unmeasurable duration | `Expected: SinDuracionLegible / Actual: DemasiadoLargo` | yes |
| 10 | Unplugged the reader in the hub | the gate, naming `los_videos_en_firestore.dart` | **not at first — see below** |
| 11 | Replaced `_guardarEsteVideo` for recovered videos | the gate | yes |
| 12 | Shortened the too-long refusal | the character-by-character comparison, showing the mangled string | yes |

### Control 10 did not fire, twice, and the reason was a blind test in the gate

This is the finding of the phase, and it happened to the instrument this feature
was built around.

**First pass.** Unplugging the reader left the gate green. The entry read
`usa: 'LosVideosDe'`, and `LosVideosDe? get _lector` is a **type annotation**, so
a getter that constructs nothing and returns null still counted as use.

**Second pass.** Changing the marker to `LosVideosEnFirestore(` was still not
enough: the entry's `declara` named the *port* while `usa` named the *adapter*,
so the adapter's own file — which contains `const LosVideosEnFirestore(...)` —
counted as a use of itself. The gate's anti-blindness guard excludes the
declaring file, but that guard only works when declared and used are the same
thing.

**Third pass.** With `declara: 'class LosVideosEnFirestore'` and
`usa: 'LosVideosEnFirestore('`, matching the shape the `VideoEnStorage` entry
already had, unplugging the reader fails the gate naming the file.

Both wrong versions are written into the test beside the fix. The lesson is
narrow and worth keeping: **a gate that matches a type name cannot tell a wiring
from a signature.** Only constructing something cannot be faked by a declaration.

### What the numbers did, and why

| | Before (e7775b0) | After | Why |
|---|---|---|---|
| `flutter analyze` | clean | clean | — |
| `flutter test` | 3935 + 1 skipped | 3986 + 1 skipped | the feature |
| Firestore rules | 326 | 328 | **one reason only**: the `vistoEn: null` document, and its paired positive |
| Storage rules | 17 | 17 | untouched, as predicted |
| Functions | 191 | 191 | no function was added, as predicted |

`firebase/firestore.rules` is byte-identical to main: the rule did not move, only
the assertion it never had.

### Two new dependencies, 22 packages, and nothing else

`image_picker` 1.2.4 and `video_player` 2.14.1, both flutter.dev. No third
dependency was needed and none was added. `cross_file` resolved at **0.3.5+5**,
as predicted, which is the version where `XFile` has `path` — the adapters use
what resolves, not what today's pub.dev reference page describes.

### One control is reported NOT MEASURED, with its reason

**The screen bank does not measure the sending control.** Her screen's row (`hub
— nadador`) reads 10 texts both before and after the feature, measured by
stashing the change and running the bank twice. The control is supplied to the
bank's helper and does render, but the bank's window is 800×600 and the control
sits **below the fold** on that screen, which the project has known since 017
does not get built at that size.

It is not marked done quietly. What this means in practice: the sending control's
layout at 200% system font — the exact thing that found a 68-pixel overflow in
020 — is **not** covered by an automated test. It is covered only by step 1 of
the Pixel 7 walkthrough, on a real screen.

The scope-request control in the card **is** measured: `perfiles` went from 8
texts to 12, and that row was re-measured by running the bank rather than edited
to match.

### Final tally, run 2026-12-24

| | Before (e7775b0) | After | Moved because |
|---|---|---|---|
| `flutter analyze` | clean | clean | — |
| `flutter test` | 3935 + 1 skipped | **3989 + 1 skipped** | the feature |
| Firestore rules | 326 | **328** | the `vistoEn: null` document and its paired positive, and nothing else |
| Storage rules | 17 | **17** | untouched |
| Functions | 191 | **191** | no function was added |

`firebase/firestore.rules` is byte-identical to main.
