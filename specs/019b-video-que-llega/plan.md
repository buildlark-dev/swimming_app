# Implementation Plan: Video That Actually Arrives (019b)

**Branch**: `019b-video` | **Date**: 2026-12-24 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification at `specs/019b-video-que-llega/spec.md`, checklist
16 of 16.

## Summary

Feature 019 shipped a video feature with no way to use it. This completes the
four ends it lacked: nothing uploads, nothing asks a family to authorise, nothing
lists or watches, and nothing marks seen. The plan's central obligation is
principle VII's dependency clause — two packages, justified by naming their
concrete problems — and its central design decision is how those packages stay
testable, which feature 019 already answered with a port.

## Technical Context

**Language/Version**: Dart, SDK constraint `^3.12.2`, Flutter 3.47.9 (measured)

**Primary Dependencies**: Flutter, Firebase (`cloud_firestore`,
`firebase_storage`, `firebase_auth`, `cloud_functions`, `firebase_core`),
`provider`, `shared_preferences`, `web`. **This feature adds `image_picker`
1.2.4 and `video_player` 2.14.1**, both flutter.dev, pulling 22 packages in
total. Justification below; measured resolution in research Finding 1.

**Storage**: Firestore (`videos` collection, rules already in place since 020),
Firebase Storage (bucket rules already in place since 019)

**Testing**: `flutter test` (Dart), `npm test` in `firebase/` (rules),
`npm test` in `firebase/functions/` (functions)

**Target Platform**: Android phone (Pixel 7) and web PWA at
`swimming-app-ab45f.web.app`. **Both, which is what D1 bought.**

**Project Type**: Mobile + web app with Firebase backend

**Performance Goals**: Every refusal reaches her before her connection has
carried the file (SC-003). This is not a latency target; it is an ordering
guarantee that already exists in `guardarElVideo` and that this feature must not
break.

**Constraints**: No credential in the repo. Rules deny by default. The quota
count keeps its single home. `flutter analyze` ends with no new errors or
warnings.

**Scale/Scope**: Three user stories, four loose ends, one new read path, and the
first enforcement principle VII has ever had.

## Constitution Check

*GATE: checked before Phase 0 and re-checked after Phase 1.*

| Principle | Status | Note |
|---|---|---|
| I–III | Pass | Untouched. |
| **IV — Methodology is the coach's** | Pass | Video carries no methodology. He decides what a video means by watching it; the software only moves and shows it. |
| **V — Her record is hers, and portable** | **Pass, and this feature is the one that most needs it.** A video is a minor's image. Verifiable guardian consent, dated, is the first of three gates, and FR-002 requires proving no upload path bypasses it by walking the source. Export already lists videos (`lib/datos/exportacion.dart`) and says `loVioElEntrenadorEl` when seen — which this feature finally makes true. |
| **VI — Honest freemium** | Pass | The quotas exist and are unchanged. This feature is what makes them deliverable: Premium sells three videos a month and none could be spent. No figure moves. |
| **VII — Vertical slices and simplicity** | **Violated by 019; corrected here; dependency clause engaged.** See below. |
| VIII — Read cost | Pass | The listing is one query filtered by her id; no fan-out. |

### Principle VII, both halves

**The first half is the reason this feature exists.** Its opening sentence
requires every feature to deliver a vertical slice a real person can use end to
end, *dato → regla → pantalla*. Feature 019 delivered data and rules and no
screen. Nothing in this project measures that, which is why it shipped. FR-019
and FR-020 add the measurement: a test that walks `lib/` and fails when a built
mechanism has only one end, carrying an anti-vacuum guard.

**The second half requires naming the concrete problem each dependency solves.**

**`image_picker` 1.2.4** — *nothing in this app can choose a video file from a
device.* There is no file-choosing capability of any kind in `lib/`, and the
upload use case cannot be reached without one. On the web this is `<input
type="file">` wrapped by `image_picker_for_web`; on Android it is the system
Photo Picker. One package covers both, which is the whole point of adding it
rather than writing two.

**`video_player` 2.14.1** — *nothing in this app can determine a video's
duration, and nothing can play one back.* The duration half is not cosmetic and
this is the argument:

- `guardarElVideo` requires `duracionEnSegundos` **before it sends a byte**, and
  feature 019's written reason is that a refusal arriving after the upload is a
  long wait on a phone connection that ends in a no.
- **The picker does not supply it.** Measured: no `image_picker` method returns a
  duration (research Finding 2).
- **`maxDuration` is not a substitute.** `image_picker_for_web` states it is not
  supported on the web, so relying on it would enforce the cap on the phone and
  silently not in the browser — a gate that holds on one platform is the same
  half-delivered shape this feature exists to correct.

Without a way to measure duration, the third gate cannot be satisfied at all and
the ordering of all three collapses. That is the concrete problem.

**What the exception costs, stated rather than minimised.** Feature 019 spent
this exception once on `firebase_storage`. These two bring the direct count to
nine and the resolved package count up by 22. Both are flutter.dev packages, which
lowers the abandonment risk but not the surface area. The honest summary: the
alternative was a feature that exists in one of the two places this product is
used, and the coach chose against that on 2026-12-24 with the reason recorded.

### Re-check after Phase 1

Unchanged. The design adds no further dependency, no architecture layer and no
state manager: the ports go in `lib/dominio/video/`, the adapters in
`lib/datos/video/`, and the screens use the `provider` that is already there.

## Project Structure

### Documentation

```
specs/019b-video-que-llega/
├── spec.md
├── plan.md               # this file
├── research.md           # Phase 0: ten findings, measured and sourced
├── data-model.md         # Phase 1
├── quickstart.md         # Phase 1: the twelve controls and the walkthrough
├── contracts/
│   ├── puertos.md        # the three new ports and what they promise
│   └── ui.md             # the key contract for the screens
└── checklists/
    └── requirements.md   # 16 of 16
```

### Source (only what this feature adds or touches)

```
lib/
├── dominio/video/
│   ├── guardar_un_video.dart        # EXISTS, untouched
│   ├── video.dart                   # EXISTS, untouched
│   ├── elegir_un_video.dart         # NEW: the picking port
│   ├── medir_un_video.dart          # NEW: the measuring port
│   └── los_videos_de.dart           # NEW: the read port
├── datos/video/
│   ├── video_en_storage.dart        # EXISTS; gains the seen-marking write
│   ├── elegir_con_image_picker.dart # NEW: adapter
│   ├── medir_con_video_player.dart  # NEW: adapter
│   └── videos_en_firestore.dart     # NEW: adapter for the read path
└── ui/
    ├── video/                       # NEW: sending, listing, watching
    └── nadadores/pantalla_perfiles.dart  # gains asking for the scope

firebase/
├── firestore.rules                  # one predicate measured, not changed
└── test/reglas_video_firestore.test.js   # gains the null-key test

test/  # mirrors lib/, plus the principle VII lock
```

**Structure decision**: ports in the domain, adapters in data, exactly as feature
019 did with `GuardarUnVideo` and `VideoEnStorage`. The reason is not symmetry: it
is that `image_picker` and `video_player` need platform channels and **do not run
under `flutter test`**, the same constraint `cloud_firestore` and
`firebase_storage` have. A screen calling a package directly would put half this
feature out of reach of the test suite — which is how 019's half got there.

## Phase 0: research

Complete. See [research.md](./research.md). Ten findings, each sourced. Three
are load-bearing:

- **The picker gives no duration** (Finding 2), which is the whole dependency
  argument.
- **The documentation does not connect blob URLs to the player** (Finding 4), so
  the source was read (Finding 5): blob URIs are a deliberate, commented case and
  duration arrives on `canplay` without playing.
- **An unmeasurable duration comes back as a large negative number** (Finding 6),
  which would pass the `>` comparison in the duration gate. No documentation page
  mentions it.

Two decisions turned out to be already settled by merged code rather than open:
who writes `vistoEn` (Finding 7 — the client, because the rule enforcing I4 is
already deployed and admin credentials would bypass it), and whether the second
transition is tested (Finding 8 — it is, but **no test sends `vistoEn: null`**,
which is feature 019's control 11 still open).

## Phase 1: design

### The gate (Phase 2 of implementation)

This feature **adds**, like 019 and 020, so there is no defect to reproduce. The
gate asserts something about the system as it stands, inside code that already
exists, and fails on its own assertion.

**The assertion**: every mechanism in `lib/` that a feature built has both of its
ends — something that calls it, and something it reaches. Today that test walks
`lib/`, finds **four** mechanisms with one end, and fails. It fails on what it
asserts, not on a missing import, which is the trap feature 027 paid for.

It carries an anti-vacuum guard asserting it read a plausible number of files.
**That guard is not paranoia**: feature 020's equivalent lock failed exactly that
way on 2026-12-24 — the function body it inspected changed shape, it found zero
fields, and the guard reported that instead of passing silently.

If the gate **passes** before the change, stop: the four loose ends are not where
this spec says they are, and research.md gets the correction before any
production code is touched.

### Who writes what

| Fact | Written by | Enforced by |
|---|---|---|
| The video document and its month-spent record | Her, one transaction | Rules, in place since 020 |
| The bytes | Her | Storage rules, in place since 019 |
| `vistoEn` | **Her coach, from the client** | The `allow update` rule already deployed (Finding 7) |
| The consent grant | The guardian, through the merged redemption path | Unchanged since 004 |

### The read path, which does not exist at all

A port `LosVideosDe` in the domain, an adapter over Firestore in data. Feature
019's standing rule applies: **a query is proved by its filters**, so the listing
carries her identifier, as the six tightened collections do. `esDeMiComunidad` at
`firebase/firestore.rules:83` remains the single predicate for who may watch; no
seventh way of asking is invented.

### Rule movement, predicted in advance

Firestore rules are at 326 and Storage at 17. **Expected movement: Firestore up by
a small number for one reason only** — the missing `vistoEn: null` test from
Finding 8, which is a test and not a rule change. The predicate itself is not
expected to change. Storage is not expected to move at all.

**Any other movement is a stop-and-find-out, not a number to record.**

### Measurement is its own phase, not polish

Twelve controls, listed with their removals in [quickstart.md](./quickstart.md).
Each removes the behaviour, runs the named assertion, and records in research.md
what fell. A control that does not fire is reported **NOT MEASURED, with its
reason**.

**Four carry their predicted failure in advance**, because the two most expensive
lessons this project has learned both apply here:

- **Control 2 (the consent gate) may not fire.** Removing the check from
  `guardarElVideo` will fail its unit tests loudly — but the thing FR-002 actually
  protects is that no *second* path exists, and nothing today would notice one
  appearing. The lock must read the source.
- **Control 6 (the `in` versus `== null` distinction) will not fire** against the
  existing suite, and Finding 8 proves it: collapsing the predicate leaves all 14
  rules tests green. The missing shape must be **constructed and sent**, the way
  019's control 6 needed real bytes and 020's control 5 needed eight concurrent
  payments.
- **Control 9 (the negative duration sentinel) cannot fire from a fake.** A double
  returning a tidy duration never produces `Duration(milliseconds:
  -9007199254740990)`. The sentinel has to be fed in deliberately.
- **Control 12 (the refusal texts) may pass over a silent truncation**, as feature
  027's control 10 did. Every assertion about what she reads compares character by
  character, never `findsOneWidget`.

### The walkthrough

The spec already decided this feature gets **its own**, short, on the Pixel 7,
before the shared 019–022 one, and the plan budgets it. What it checks is exactly
the four things research could not verify without a device: that a file can be
picked, that its duration reads back finite, that it plays, and that a blob URL
survives the round trip in a real browser. Plus the two documented web behaviours
from Finding 10 that look like bugs and are not.

## Complexity Tracking

| Violation | Why needed | Simpler alternative rejected because |
|---|---|---|
| Two new dependencies (22 packages) | Nothing can choose a video file; nothing can measure a duration or play one | Browser-only via `package:web`, which was available and free, would leave the phone app without video — the same half-delivered shape this feature corrects. Decided by the coach on 2026-12-24 (D1) |
| Three new ports | `image_picker` and `video_player` need platform channels and do not run under `flutter test` | A screen calling the packages directly is simpler to write and puts half the feature outside the test suite, which is how 019's half got there |
