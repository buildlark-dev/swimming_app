# Phase 1 — Quickstart: validating the corrections batch

**Feature**: 018 | **Date**: 2026-12-10 | **Plan**: [plan.md](plan.md)

How to prove each finding is closed. The suite proves most of it; four of the ten
are only really proved by walking the app, because they are about what happens
between two screens.

---

## Prerequisites

```
flutter pub get
```

The Firebase emulators, for anything that crosses the server:

```
firebase emulators:start --project demo-natacion --export-on-exit
```

**Two traps that look like app defects**, both recorded before:

- The rules suite under `firebase/test/` calls `clearFirestore()` in each
  `beforeEach`, against the same emulator the app uses. Running it halfway
  through a walk wipes plans, macrocycles and assignments.
- An APK built without `--dart-define=USAR_EMULADORES=true` points at the real
  project, and signing in then fails with «El correo o la contraseña no
  coinciden».

Seeding:

```
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 node firebase/functions/tools/sembrar-emulador.js
```

---

## The whole suite

```
flutter test
```

```
flutter analyze
```

Both must be clean. The baseline on `main` before this feature is **3301
passing, 1 skipped** — the skipped one is the screenshot tool of feature 016,
which is skipped on purpose.

---

## V1 — A generated plan survives (US1, C1)

```
flutter test test/integracion/el_generado_se_guarda_test.dart
```

Then by hand, which is the only way to see the symptom he saw:

1. Sign in as the coach. `Generar` → fill the form → generate.
2. The microcycle opens in the editor. **Leave the screen** without signing.
3. `Ver Plan` → it is listed as a draft.
4. Open it: the same series, the same metres, the same methodology stamp.
5. Delete it: it goes.
6. Generate a mesocycle inside a macrocycle and look at that one: it is a draft
   and it carries **no delete control at all**. `Plan.sePuedeBorrar` decides, and
   the screen does not paint a disabled decoy (H12), so there is no visible
   reason — the repository re-checks and refuses, and the integration test is
   what measures that. (Walked 2026-12-12; the step used to promise a visible
   reason and there is none.)

**What used to happen**: step 3 showed nothing, and there was no delete button
anywhere, because the button is only offered to a plan that is listed.

---

## V2 — The accepted swimmer appears everywhere (US2, C2)

```
flutter test test/ui/hub/toda_lista_de_nadadores_despierta_test.dart
```

That test reads `lib/` rather than naming screens. Then by hand, in this exact
order, because the order **is** the defect:

1. As the coach, open `Ver Plan` → `Nadadores` tab. Note who is there.
2. Go to the queue and **accept** a waiting request.
3. Return to `Ver Plan` → `Nadadores`. She is there, without restarting.
4. Open `Análisis`. She is there too.
5. Remove her from the community and repeat 3 and 4: she is gone from both.

**What used to happen**: step 3 did not show her and step 4 did, because
`Análisis` was keyed by the community counter and the `Nadadores` tab was not.

6. On the coach's Home: a waiting request is announced, and taps through to the
   queue. With none waiting, nothing is announced.
7. Break **only** the request read and reload the Home: it says it could not
   read them and still shows the rest. Do **not** stop the emulators for this —
   walked 2026-12-12, and with them stopped the Home is never reached at all:
   the profile cannot be read either and `puerta_del_perfil.dart` deliberately
   asks for the sign-up again.

---

## V3 — The gate lets her through (US3, C3)

```
flutter test test/dominio/entidades/una_sola_regla_de_perfil_test.dart
flutter test test/ui/peticion/la_compuerta_dice_la_verdad_test.dart
```

By hand:

1. As the coach, create a swimmer with **a name and a category only**. Save: the
   screen accepts it.
2. Sign in as her → `Generar`. **She gets the six questions**, not a refusal.
3. Answer «¿Qué quieres trabajar?» and «¿Qué prueba te viene?» and send.
4. As the coach, generate from her request: the plan carries the style and event
   **she** chose.
5. Now blank her category and try again: refused, and the message names the
   category alone.

**What used to happen**: step 2 said *"Tu entrenador tiene que completar tu
categoría y tu prueba objetivo"* with the category already set — about a screen
whose own first two questions fill the event.

---

## V4 — His inflections, and nothing swallowed (US4, C4)

```
flutter test test/dominio/biblioteca/los_sinonimos_test.dart
flutter test test/dominio/notacion/nada_desaparece_en_silencio_test.dart
```

By hand, in the editor:

1. Type `8×50 Rozando superficie`. It resolves, and the saved plan reads
   `ROZAR SUPERFICIE`.
2. Type `25 Rozandu superficie` — a near miss. It is **reported** as outside the
   Library.
3. Type `25 ROZANDU SUPERFICIE`. Same report, same place.

**What used to happen**: step 2 produced nothing at all. No correction, no
warning, and the drill simply was not in the session.

---

## V5 — Three months that are three (US5, C5)

```
flutter test test/dominio/demostracion/tres_propuestas_test.dart
```

By hand, and **Iniciación and Tecnificación are the two that matter** — they are
the categories with `usaAtr: false`:

1. Install fresh, sign up as a stranger, choose Iniciación.
2. Read the three proposals **series by series**, not by their titles.
3. No two are the same month.
4. Repeat for Tecnificación.

**What used to happen**: two of the three were identical, series for series, and
three different sentences made them look like three.

---

## V6 — The diagnosis comes from a list (US6, C6)

```
flutter test test/ui/generacion/el_diagnostico_es_una_lista_test.dart
```

By hand: `Generar` → the diagnosis field offers the declared terms and the
exercises' «error que corrige». Choose one; the engine receives the catalogue's
phrase. Then type a diagnosis that is not in the catalogue: free text still
works.

---

## V7 — One order for the zones (US7, C7)

```
flutter test test/dominio/generacion/un_solo_orden_de_zonas_test.dart
```

No manual step: the point is that the suite fails if the enum is reordered. To
see it, swap two zones in `zonas.dart` and run the suite — it must fail. Put
them back.

---

## V8 — Implements (US8, C8)

```
flutter test test/dominio/generacion/los_implementos_test.dart
```

By hand:

1. Generate a session that contains kick-only work in freestyle → **fins**.
2. Generate one with breaststroke kick → **no fins**.
3. Generate one with arm-only work → **paddles**.
4. Generate the same request twice → identical implements.
5. The central block carries nothing automatic; add one by editing.

**Before this**: every generated session carried zero implements, because
`generador.dart` never set the field.

---

## What proves the whole feature

- `flutter test` green, `flutter analyze` clean.
- **Every new behaviour has a control that was measured failing**, not reasoned
  about. A control that never failed is deleted or re-aimed; feature 016 found
  two of its own tests measuring nothing that way.
- All seventy Library exercises classified, by him.
- The ten findings of the roadmap's 018 section each closed, and the three whose
  description was wrong corrected there.
