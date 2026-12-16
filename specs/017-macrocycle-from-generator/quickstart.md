# Phase 1 — Quickstart: walking feature 017 by hand

**Feature**: 017, the macrocycle from the generator
**Date**: 2026-12-14

Every step below was written to be **done**, not read. Where a step turns out to
be wrong when walked, it gets corrected here — as features 013 and 018 both had
to do, and as the 018 walk did to two of its own steps.

## Prerequisites

```powershell
firebase emulators:start --import .\.emuladores --export-on-exit
```

```powershell
$env:FIRESTORE_EMULATOR_HOST="127.0.0.1:8080"; $env:FIREBASE_AUTH_EMULATOR_HOST="127.0.0.1:9099"; node firebase/functions/tools/sembrar-emulador.js
```

**Do not run the rules tests mid-walk.** `firebase/test/*.test.js` calls
`clearFirestore()` in every `beforeEach` against the same emulator the app uses,
and it will empty the plans, macrocycles and assignments this walk depends on.

Sign in as the coach. The walk is done **twice**: once on the PWA and once on the
Pixel 7 AVD, because feature 018 measured five things that only a phone shows.

---

## V1 — The door (US1)

1. Open `Generar`. Confirm the sub-tab strip still shows **four** segments:
   Generador, Editor, Solicitudes, Demostración. *A fifth means this feature
   broke its own structural decision.*
2. In `Generador`, fill category, target style, target event, pool length and
   session length.
3. Choose **a whole macrocycle** instead of the days.
4. Name the swimmer.
5. **Expected**: the structure screen opens, carrying the pool length, the
   session length and the days per week already filled in — and asking you for
   the two things it must ask: the event model and the swimmer model.
6. Go back **without confirming**. **Expected**: no macrocycle, no mesocycle and
   no session has appeared anywhere. Check `Ver Plan`, not just the screen you
   left.
7. Return, confirm **once**. **Expected**: the whole macrocycle appears —
   mesocycles, microcycles and sessions — with no second confirmation asked
   between levels.
8. Compare against the other door: start one for a second swimmer through
   `Ver Plan` → `Nadadores` → «Empezar un macrociclo» with the same structure.
   **Expected**: the same shape of result. A difference here is a second engine.

---

## V2 — The two edges of the date (US2)

1. On the structure screen, pick a competition date that gives a span **between**
   two of the offered ones — 11 weeks, say.
2. **Expected**: the blocks add up to 11 exactly, realización and transformación
   keep their usual lengths, and **accumulation carries the difference** — and the
   screen says so.
3. Now pick a date **sooner than the phases need** — 5 weeks.
4. **Expected**: the app says *how many weeks there are and how many are asked
   for*, in those terms. Finding only the per-block Issurin warnings is a failure
   of this step: those existed before this feature.
5. **Expected**: it offers the ways out — another date, the shortest skeleton the
   methodology allows with what was dropped named, or a compressed skeleton marked
   as below the minimums — and **does not pick one**.
6. Pick one. Then change the date to another short run-up. **Expected**: it asks
   again. Remembering the previous answer is a failure (FR-011b).
7. Edit a block's phase and its number of weeks by hand. **Expected**: your edit
   stands and is not overwritten by a fresh proposal.
8. Set the competition date to **today** and to a **past date**. **Expected**:
   refused with a reason, before any skeleton appears.

---

## V3 — Told before, not after (US3)

1. Ask for a macrocycle and reach the confirmation.
2. **Expected**, before confirming: how many sessions are about to be created,
   and that the mesocycles cannot be deleted one by one.
3. Confirm, then open the macrocycle and look at a mesocycle. **Expected**: no
   delete control — which is what step 2 warned about. *The day that control
   exists, step 2's sentence must go, and the test that asserts it must fail
   first.*
4. Back out at step 2 instead. **Expected**: nothing created.

---

## V4 — One in flight (FR-018)

1. With the macrocycle from V1 in place, ask for another for the **same swimmer**.
2. **Expected**: an offer to **replace**, naming which macrocycle and how much of
   it has already been swum.
3. Decline. **Expected**: the existing one is untouched and nothing new was
   derived.
4. Ask again and confirm the replacement. **Expected**: one macrocycle for that
   swimmer, the new one.
5. **The draft case, which is the point**: start a macrocycle and leave it as a
   draft, undelivered. Ask for another. **Expected**: the offer to replace still
   appears. *If it does not, the in-flight check is reading delivered macrocycles
   only and FR-018 misses its commonest case.*

---

## V5 — Backstroke (FR-016)

1. Ask for a macrocycle with **backstroke** as the target style.
2. **Expected**: the app says before deriving that the style-priority table has no
   row for backstroke.
3. **Not expected**: a derived macrocycle that fails at approval time with no
   warning beforehand. That is the silent wall this requirement exists to stop.

---

## V6 — The rules (emulators)

Run **after** the hand walk, never during it:

```powershell
cd firebase; npm test
```

**Expected**: the new coach-side read passes for a coach reading his own
community, and is **denied** for a swimmer — including a swimmer reading her own
undelivered macrocycle.

---

## V7 — The phone (Pixel 7)

```powershell
flutter emulators --launch Pixel_7
```

1. Repeat V1 and V2 on the phone.
2. **Expected**: the `Generar` strip still shows four segments and the span
   control is reachable **without horizontal scrolling that gives no sign it is
   needed**.
3. **Expected**: the shortfall statement and its options are readable without a
   floating button covering them — feature 018 found three places where one did.

**Known limit, stated rather than hidden**: text injected with `adb input text`
does not open the soft keyboard, so whether the editor survives it is **not**
tested by this walk.
