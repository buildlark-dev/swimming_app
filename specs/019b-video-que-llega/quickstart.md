# Quickstart: validating 019b

**Date**: 2026-12-24

## Prerequisites

```
flutter pub get
cd firebase && npm install && cd ..
cd firebase/functions && npm install && cd ../..
```

The emulators hold the ports `npm test` needs, so stop them before running the
suites. They start with:

```
firebase emulators:start --project demo-natacion --only auth,firestore,functions,storage
```

Without `--project` it fails. There is no `pkill` on this machine: use
`Get-CimInstance Win32_Process` and `Stop-Process -Id` through the PowerShell tool.

## Baseline to compare against

Measured on main (e7775b0) on 2026-12-24. **Confirm by running it, not from
memory.**

| | Baseline |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 3935 passing, 1 skipped |
| `npm test` in `firebase/` | 343 (Firestore 326, Storage 17) |
| `npm test` in `firebase/functions/` | 191 |

**Expected movement**: Firestore rules up by a small number, for the missing
`vistoEn: null` test only (research Finding 8). Storage not expected to move.
Functions not expected to move at all — this feature adds no function. Any other
movement is a stop-and-find-out.

## The gate (run before writing any production code)

Assert that every mechanism in `lib/` has both ends. Today it finds four with one
end and **fails on its own assertion**, inside code that already exists.

```
flutter test test/arquitectura/la_rebanada_llega_entera_test.dart
```

Write the prediction as a comment in the file **before** running it. If it
**passes**, stop: the four loose ends are not where the spec says they are. Find
out where they actually are and write it in research.md before touching
production code.

It carries an anti-vacuum guard asserting it read more than 100 files. Feature
020's equivalent lock needed exactly that guard on 2026-12-24.

## The twelve controls

Each removes the behaviour, runs the named assertion, and records in research.md
what fell. **A control that does not fire is reported NOT MEASURED, with its
reason.** Restore with `cp`, never with `git checkout --`, which takes everything
uncommitted with it.

| # | Remove this | Run this | Must fall |
|---|---|---|---|
| 1 | The consent check in `guardarElVideo` | the upload use-case tests | the refusal naming consent |
| **2** | Nothing — **add a second upload path** that skips the gate | the source-walking lock (I15) | the lock. **Predicted not to fire** unless the lock reads the source: the unit tests only know the path they call |
| 3 | The quota check | the upload use-case tests | both quota refusals |
| 4 | The duration check | the upload use-case tests | the too-long refusal |
| 5 | The ordering — move a gate after the upload | the ordering assertion | the "no bytes sent" assertion |
| **6** | Collapse `!('vistoEn' in …)` to `… == null` in the rules | `npm test` in `firebase/` | the null-key test. **Predicted NOT to fire against today's suite** — Finding 8 measured all 14 staying green, which is feature 019's control 11 still open. The shape must be **constructed and sent** |
| 7 | The `affectedKeys().hasOnly` clause | the rules suite | a wider update being refused |
| 8 | Her id from the listing query | the read-path tests | table 2's off-community cells |
| **9** | The sentinel rejection in the measuring adapter | the measuring tests | the unmeasurable refusal. **Predicted not to fire from a tidy fake**: `Duration(milliseconds: -9007199254740990)` has to be fed in deliberately |
| 10 | The button's removal once seen | the UI tests | marker and button being mutually exclusive |
| 11 | The retention check from the listing | the read-path tests | the expired video's message |
| **12** | A word from each refusal text | the UI tests | the character-by-character comparison. **Predicted to pass if any assertion uses `findsOneWidget`** — that is why 027's control 10 did not fire |

## The two four-cell tables

Both axes must vary in each. See [data-model.md](./data-model.md). A test that
moves one axis measures nothing — the trap that hollowed out 025's T038, 026's
gate and 027's control 10.

The cell most likely to be skipped: **a swimmer with neither consent nor quota
must hear about consent**, because the gates run in order and saying the month is
spent would imply authorisation exists.

## The walkthrough, on the Pixel 7

This feature has **its own**, before the shared 019–022 one, because what it
verifies are properties of the device and not of the code. It checks the four
things research could not:

1. A video can actually be picked, from the gallery, on the phone.
2. Its duration **reads back finite and positive** — not the Infinity sentinel.
3. It plays back.
4. **In the browser**, a blob URL survives the round trip into the player and
   yields a duration. This is the one inferred from source rather than documented.

Two documented behaviours that will look like bugs and are not (research Finding
10): a browser prohibits autoplay with sound and throws in JS if attempted, and
seeking restarts the video on sources without HTTP range support.

Also confirm, because it is configuration a person does by hand and no test
reaches it: `<uses-permission android:name="android.permission.INTERNET"/>` is in
the Android manifest, and `retrieveLostData()` runs at startup — without it, a
video picked while the activity was destroyed is lost with no error at all.
