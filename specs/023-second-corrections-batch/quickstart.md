# Quickstart — walking the second corrections batch

Everything here is walked **against the emulators**, seeded, and then on a
Pixel 7. Eight of these nine checks correspond to one of his findings, so each
one is him being able to do the thing he could not do on 2026-12-15.

## Setting up

```
firebase emulators:start --import ./.emuladores --export-on-exit --project demo-natacion
node firebase/functions/tools/sembrar-emulador.js
```

Then the PWA with `USAR_EMULADORES=true`, and for the phone
`adb reverse tcp:8080 tcp:8080` and `adb reverse tcp:9099 tcp:9099`.

---

## V1 — A new swimmer can ask for her training (his findings 9 and 1-b)

1. Sign up as a brand-new swimmer and complete onboarding, **choosing
   Iniciación**, not Precompetitivo. Precompetitivo survives the bug by
   accident, so walking with it would prove nothing.
2. Open the request screen.
3. **Expected**: she can ask. No «A tu ficha le falta algo».
4. Repeat with Tecnificación and Alto Rendimiento, the other two that are lost
   today.

## V2 — Somebody with no coach is told so (his finding 1-a)

1. Sign up, complete onboarding, and **join no community**.
2. Open the request screen.
3. **Expected**: told that no coach is reading yet, and **no way to send a
   request**. Today it accepts one and answers «Esperando a tu entrenador».

## V3 — An adult he enrolled is not held for a guardian (his finding 4)

1. As the coach, enrol a new swimmer and give her a date of birth that makes
   her an adult.
2. Deliver her a plan.
3. **Expected**: delivered, with nothing waiting on a guardian.
4. **Then the half that matters more**: enrol a minor and deliver. It must
   still be held. If this half does not hold, stop and fix it before anything
   else in this batch ships.

## V4 — What he signs stays signed (his finding 6)

1. Open a draft plan from **«Ver Plan»** and approve it.
2. **Leave the screen and come back.**
3. **Expected**: still approved. Today it reads as a draft again, after a
   message saying it was approved and locked.
4. Repeat from the generator's queue, which already worked, to confirm nothing
   was broken fixing the other.
5. Approve a plan the audit refuses. **Expected**: the screen names what
   blocked it.

## V5 — A plan is delivered to somebody (his finding 5a)

1. Approve a plan and try to deliver it without choosing a swimmer.
2. **Expected**: refused, and the screen says why.

## V6 — Any plan can be deleted, with its cost in front (his finding 5b)

1. Delete a draft. **Expected**: works as before.
2. Delete a **delivered** plan that the swimmer has already recorded against.
3. **Expected**: before anything happens, the number of sessions, that it is
   delivered, and that she has swum part of it.
4. Decline. **Expected**: nothing changed — checked in storage, not on screen.
5. Confirm. **Expected**: gone.
6. **And check feature 017's sentence is gone**: the structure screen must no
   longer say mesocycles cannot be deleted one by one. Its test will have
   failed by now and told you so.

## V7 — A 60-minute precompetitive session generates (his finding 3)

1. Ask the generator for Precompetitivo, 60 minutes.
2. **Expected**: it generates. Today it is refused outright.
3. Ask for something that genuinely does not fit — Alto Rendimiento in 30
   minutes.
4. **Expected**: warned, told **how much volume fits in 30 minutes**, and
   allowed to continue.
5. Continue, then open the plan. **Expected**: it records that he was told.
6. Same request in a 50 m pool. **Expected**: the minutes quoted differ by
   about 2%, and the screen says the figure is an assumption of ours.

## V8 — A swimmer says exactly when she competes (his finding 2)

1. As a swimmer, open the request screen.
2. Choose a competition **six weeks** away — a date none of the shortcuts
   covers.
3. **Expected**: she can give the exact day.
4. The four shortcuts still work, and «No lo sé» still works.

## V9 — Onboarding does not hide its own button (his finding 7)

1. Start onboarding on the **web**.
2. At the date of birth, open the picker **through the edit button**, which is
   how he hit it, and close it.
3. **Expected**: «Continuar» is reachable.
4. Repeat on the Pixel 7.
5. **This is the one with no diagnosis**, so if it does not reproduce, say that
   it did not reproduce rather than declaring it fixed.

---

## Before any of this is called done

```
flutter analyze
flutter test
cd firebase && npm test
```

The rules suite is at **279 passing** and the Dart suite at **3479 passing, 1
skipped** as this batch begins. The rule change for deletion adds tests; none
of the 279 may turn red.
