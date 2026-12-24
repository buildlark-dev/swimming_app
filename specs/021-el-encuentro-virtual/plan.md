# Implementation Plan: The Virtual Meeting (021)

**Branch**: `021-encuentro` (the scripts report `021-el-encuentro-virtual`; they
derive it from `.specify/feature.json`, not from git)
**Spec**: [spec.md](./spec.md) · **Research**: [research.md](./research.md)
**Date**: 2026-12-24
**Baseline**: `main` at `1a94daa` — analyze clean, 3989 Dart passing + 1 skipped,
rules 345 (Firestore 328, Storage 17), functions 191. Confirmed by running them.

## Summary

Premium charges for one virtual meeting a month and nothing delivers one. This
builds the slot, the booking, the release window, the count, the two screens, and
the lock that keeps the feature's own consent argument honest.

**Nothing here is new technology.** Every mechanism it needs the project already
has and has already measured: a document transition enforced by a rule (019b's
`vistoEn`), a count by identifier plus server stamp (020's `mesesGastados`), a
source-walking guard with a dead-entry check (019b's video-placement guard), and a
concurrency test that seeds real overlap (020's eight payments).

## Technical Context

**Language**: Dart 3.12.2 / Flutter 3.47.9 · **Rules**: Firestore (deny by
default) · **Functions**: TypeScript, and none added here.

| Unknown at spec time | Resolved |
|---|---|
| What the meeting is held on | D1: the coach pastes a link, one per slot |
| Whether a no-show spends the meeting | D2: release ≥12 h keeps it; later or never spends it |
| Whether a live call needs a consent scope | D3: no, because nothing is recorded |
| Whether the cap work belongs here | D4: yes, **but it is disclosure, not enforcement** — the question changed when it was measured (research.md, Finding 1) |
| Who holds the slot | research Finding 3: the slot document, with the rule enforcing absent → value once |
| Which month a meeting spends | research Finding 5: the month of the **slot's time**, not of the booking |

No `NEEDS CLARIFICATION` remains.

## Constitution Check

| Principle | Status | Why |
|---|---|---|
| **I. Methodology as norm** | Pass | Nothing here derives training content. |
| **II. Pure Dart domain** | Pass | Slot, booking, release window and entitlement are pure Dart; Firestore stays behind ports, the 019 shape. |
| **III. Rules tested (non-negotiable)** | Pass, and it carries the feature | The hold *is* a rule. New collections get their own suite before anything else reads them. |
| **IV. The coach's judgement is not delegated** | Pass, deliberately | D2 was chosen **because** it needs no arbiter: he never judges whose fault an absence was. Which hours exist as slots is his and is not derived. |
| **V. Athlete data minimal, protected, portable** | Pass | A booking holds an identifier, a time and a link. No meeting content, ever (FR-016). |
| **VI. Honest freemium** | Pass, and tightened | The entitlement, the release window and the cap all come from the single source of truth. FR-013 closes the one disclosure gap found: places are shown before payment, not only refused at it. No false countdown on a slot, no pre-ticked box. |
| **VII. Vertical slices and simplicity** | **Pass with nothing spent** | **This feature adds no dependency.** D1 made the integration unnecessary, so there is nothing to justify. 019 spent this exception on `firebase_storage` and 019b twice more on `image_picker` and `video_player`; the box is explicitly empty rather than blank. |
| **VIII. Internal load control** | Not engaged | Unrelated. The roadmap's claim that VIII sizes this feature is wrong and the spec records it; the real anchor is VI. |

**Post-design re-evaluation**: unchanged. The design adds no dependency, no
function, no privileged path around a rule, and no second home for a count.

## Phase 2 — The gate, and what it asserts

This is an **adding** feature, like 019, 020 and 019b: there is no defect to
reproduce, so the gate asserts something about the system **as it stands**, inside
code that already exists, and fails on its own claim. *A test that fails because a
file is missing measures nothing* — the 027 already paid for that.

**The gate**: every mechanism this feature completes has **both of its ends**, and
`encuentrosAlMes` is one of them. Today its only consumer displays it
(`pantalla_niveles.dart:219`) and nothing delivers it, so the gate fails naming
that, inside merged code, before a line of this feature is written.

**The prediction goes into the file as a comment before it is first run**, and it
carries the >100-file anti-emptiness guard — not paranoia: 020's equivalent lock
failed exactly that way when the body it inspected changed shape, found zero
fields, and said so instead of passing quietly.

**And it watches what is CONSTRUCTED, not what is named.** 019b's gate did not fire
twice when its reader was unplugged: first because a type annotation counted as
use, then because the entry declared the port while using the adapter, so the
adapter's file counted as a use of itself. A gate that matches a type name cannot
tell a wiring from a signature. Every entry here pairs a class declaration with
its construction, the shape `VideoEnStorage` already had.

**If the gate passes before the change**: stop, find out where those ends actually
are, and write it in research.md before touching production.

## Design

### Where things live

```
lib/dominio/encuentro/
  encuentro.dart            # the entity: slot + booking, and the release window
  plazas_de_encuentro.dart  # the port: offer, book, release, read
  reservar_un_encuentro.dart# the use case: the gates, in order
lib/datos/encuentro/
  encuentros_en_firestore.dart  # the adapter (platform channels: verified by reading)
  encuentros_gastados.dart      # the count — same shape as mesesGastados, own collection
lib/ui/encuentro/
  reservar_un_encuentro.dart    # hers: book, see it, release it
  plazas_del_entrenador.dart    # his: offer a slot with its link, see what is booked
firebase/firestore.rules          # new sections, denying by default
firebase/test/reglas_encuentro_firestore.test.js
```

### Who writes what, and why it is not a function

**The booking lives on the slot document and a rule enforces absent → value,
once.** This is `vistoEn`'s transition, and 019b closed its blind spot on
2026-12-24: the rule asks `!('reservadaPor' in resource.data)` and **not**
`== null`, because a document carrying the key with a null value has the key.
Firestore serialises writes to a document and re-evaluates rules against committed
state, so two concurrent bookings resolve to exactly one.

**No function is added, and the reason is the one 019b wrote down**: a server
function arrives with admin credentials that do **not** pass through rules, so it
would remove the protection rather than add to it. The 191 do not move.

The client has never used `runTransaction` — measured, zero occurrences in `lib/`
— and it does not start here, because the rule enforces the invariant whether or
not the client reads first.

### The three gates of booking, in order

Same discipline as `guardarElVideo`: refuse before doing anything, and let the
first refusal win.

1. **The tier includes a meeting** — `encuentrosAlMes > 0`. A swimmer on Basic
   hears about the tier, not about an exhausted quota, because hers is not
   exhausted: it is zero.
2. **The month's entitlement is unspent** — counted, not assumed.
3. **The slot is still free** — and this one the rule decides, not the client.

### What moves, predicted

| | Before | Predicted after | Reason |
|---|---|---|---|
| Firestore rules | 328 | **up** | New collections: slots with their booking, and the spent-meeting record. Read, create, update and delete each need refusing from the wrong actor, plus the absent→value transition and the `null`-keyed document that 019b proved nobody sends by default. |
| Storage rules | 17 | **17** | This feature never touches the bucket. |
| Functions | 191 | **191** | None added. A movement here is a **stop and find out**, not a number to record. |
| Dart tests | 3989 + 1 | up | The feature. |

A movement for a reason this plan did not predict is a stop-and-find-out.

## Phase 6 — Measurement is its own phase

Not polish. Each control removes the behaviour, runs the named assertion, and
records in research.md what fell. **A control that does not fire is reported NOT
MEASURED with its reason**, never marked done quietly.

**Four are predicted to misbehave, and the tasks say so in advance**, because 019
taught that three of its twelve controls did not fire and all three were blind
tests rather than wrong code; 020 taught that six behavioural tests pass with a
control built and unplugged; and 019b taught that the gate itself can be blind.

- **The slot-uniqueness race.** Predicted **not to fire** from sequential
  attempts: two `await`s in one process serialise, which is exactly why 020's
  control 5 stayed green until eight concurrent payments were seeded. The overlap
  must be **built**.
- **The `null`-keyed slot document.** Predicted **not to fire** against a suite
  that does not send it. 019b measured with grep that no test ever sent
  `vistoEn: null`, and collapsing `in` to `== null` left fourteen green. The same
  document must be constructed and sent here, on day one rather than nine features
  later.
- **The no-recording lock.** Cannot fire from a codebase that has no recording —
  it would pass vacuously. It must be measured by **adding** one, the way 019b
  measured its second-upload-route lock by adding a route rather than removing a
  gate.
- **The refusal texts.** Can pass over a silent Flutter truncation, like 027's
  control 10. No assertion about text uses `findsOneWidget` where it should
  compare character by character.

## Complexity Tracking

| Thing | Justified by |
|---|---|
| A new collection for spent meetings instead of reusing `mesesGastados` | A meeting is not a spent month of video quota. Sharing the collection would make `contarMesesGastados` answer two questions, which is how a count acquires the second home 020 spent a feature removing. The **shape** is reused; the home is not. |
| The slot carrying its own booking rather than a separate bookings collection | The hold has to be atomic against concurrency, and one document is the only place Firestore gives that for free. A separate collection would need a transaction, and the client has never had one. |
| No dependency, no function, no client transaction | Nothing required them. Recorded here because the absence is the result of a decision, not of not having looked. |

## The walkthrough

**Settled in the spec and not reopened here**: 021 falls inside the deferred
exception and goes to the shared walkthrough for 019–022. D1 removed the
condition — no room is created by this code, so no provider or network sits
between the feature and its outcome.

**One thing the shared walkthrough must carry because of D1**, and this plan
budgets writing it down rather than assuming someone remembers: that a pasted link
actually opens a room both parties can reach. No test in this repository can check
it, and it is the one failure the chosen option accepts by design.

## What no part of this plan may do

No dependency. No API key on the client. No card data anywhere. No rule that lets
a client grant itself a tier, book for another swimmer, or read another's booking.
No rebuilding the video quota count or giving it a second home. No touching video
retention, the `Video` entity, the destruction path or the deployed rules. No
pre-ticked box. No pretending something was sent that was not. No figures in pesos
in the constitution. No names, marks, videos, meeting contents or identifiers in
logs or analytics. No reopening D1 of 019 or D1–D3 of 019b. No modelling the
in-person session (022). No correcting the roadmap's principle VIII attribution
here — it is measured, written in the spec, and belongs in a commit of its own. No
fixing the missing enrolment gate, still out of scope.
