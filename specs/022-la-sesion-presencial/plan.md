# Implementation Plan: The In-Person Session (022)

**Branch**: `022-presencial` | **Date**: 2026-12-24 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification with D0–D3 answered and a 16/16 checklist

## Summary

A doctor-style booking screen for a paid in-person session: a calendar of the
hours the coach has opened, a quote per trip, payment inside the app, and a
confirmation. **021's slot machinery is reused rather than rebuilt** — an
appointment is its slot with a place where the link was — and the only genuinely
new mechanism is the **hold** between arranging and paying.

**The plan's main job was to decide how that hold expires, and measuring turned
the obvious answer down.** See research Finding 1.

## Technical Context

**Language/Version**: Dart (SDK `^3.12.2`), Flutter 3.47.9; TypeScript for
functions
**Primary Dependencies**: **none added.** See Constitution Check VII.
**Storage**: Firestore; no Storage bucket work
**Testing**: `flutter test`; `npm --prefix firebase test` for rules;
`npm --prefix firebase/functions test` for functions
**Target Platform**: Android (Pixel 7 is the walkthrough device) and web
**Project Type**: mobile + Firebase backend
**Performance Goals**: not a factor; a calendar of one coach's hours is small
**Constraints**: the amount never arrives from the client; rules deny by default;
one scheduled job and no more; every function declares an instance ceiling
**Scale/Scope**: one coach, one booking at a time — the roadmap's limit holds

### Measured starting state, run on 2026-12-24 rather than recalled

| | `main` at `b52164e` |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | **4057 passing, 1 skipped** |
| Firestore rules | **352** |
| Storage rules | **17** |
| Functions | **191** |

## Constitution Check

| Principle | Status |
|---|---|
| **I — Trainer's Methodology** | Not touched. Nothing here derives or judges training. |
| **II — Swimmer's Record** | Not touched. |
| **III — Verifiable Consent** | **Engaged, and narrowed by D3.** The default place is a public pool — his workplace, not personal data. Only an opt-in home address is, and FR-019 holds the default closed until a scope is named. See research Finding 6. |
| **IV — Methodology is His** | **Engaged.** Quoting a trip is his judgement; the app gives him somewhere to write it and never a formula. And D2 does not make him an arbiter: the only fault judged is his own. |
| **V — Portability** | Not touched; an appointment is readable by the family that bought it. |
| **VI — Honest Freemium** | **Engaged, and the heart of this feature.** The whole amount before any payment field; the floor never shown as the price; the reschedule and refund rules said before paying; no countdown over an hour. |
| **VII — Minimal Dependencies** | **☐ Explicitly empty, not blank.** No dependency is added. The gateway, the tokenised link and the slot machinery all exist. If any task believes one is needed, it names the concrete problem or it is not added. |
| **VIII — Internal Load Control** | **Engaged in one specific way**: the instance ceiling. A 020 deploy failed with "Quota exceeded for total allowable CPU per project per region" and took out eight functions including the payment webhook. Any function this feature touches keeps its ceiling, declared in `index.ts` and nowhere else. |

**Gate: PASS.** No violation to justify.

## The one thing this plan decided, and why the obvious answer was wrong

The hold between arranging and paying has to end by itself. Two things made the
obvious answer — a scheduled sweep — the wrong one, and both were measured:

1. **The project allows exactly one scheduled job, and a lock enforces it.**
   `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` asserts
   `hasLength(1)` over every `onSchedule(` in the server sources. A second job
   breaks it.
2. **Folding it into the existing daily job would make a short window long.** That
   job runs at 07:00 Bogotá. A two-hour hold swept once a day is a one-day hold.

**So the hold is not swept at all: it expires by being read.** This is the
project's own precedent, not an invention — `Suscripcion.estaActiva(ahora)` is
computed from `termina`, never swept to an "expired" state. An hour whose hold
window has passed simply reads as free, in the domain, in the query and in the
rule.

**Consequences the plan accepts and states**: the stale hold field stays on the
document until something overwrites it, so nothing may trust the field's presence
alone — only the field compared against now. That comparison is the invariant and
it gets a measured control.

**Functions still move**, but only for one reason: `iniciarElPago` must learn an
amount that does not come from a tier. No new function, no second scheduled job.

## How much this is, honestly

The roadmap says 022 *«needs less code than anything else on this list»*. **That
is now false** and this plan sizes against the truth: a calendar, a hold, a
quote, a single reschedule, a refund path, two screens, new rules, and a change to
a paying function. It is comparable to 021.

**The roadmap correction goes in its own commit, outside this feature**, with the
021 row and the principle VIII attribution that already wait on `docs-roadmap-021`.

## Project Structure

### Documentation

```
specs/022-la-sesion-presencial/
├── spec.md
├── plan.md               # this file
├── research.md           # the measured findings
├── data-model.md         # entities, the two 4-cell tables, invariants
├── contracts/
│   ├── puertos.md        # the ports
│   └── ui.md             # the keys, which are contract
├── quickstart.md         # the controls, with their predictions
└── checklists/requirements.md   # 16/16
```

### Source

```
lib/dominio/presencial/
├── cita.dart                  # the open hour, the appointment, the hold
├── citas_presenciales.dart    # port: offering, booking, rescheduling
├── pedir_una_cita.dart        # the use case and its gates
└── trasladar_la_cita.dart     # the single reschedule

lib/datos/presencial/
└── citas_en_firestore.dart    # the adapter

lib/ui/presencial/
├── calendario_de_citas.dart   # hers: the calendar and the free hours
└── horas_del_entrenador.dart  # his: opening hours and quoting

firebase/functions/src/
└── suscripcion.ts             # iniciarElPago learns a quoted amount

firebase/
└── firestore.rules            # the new collections

test/
├── arquitectura/              # the gate, and what 022 does not touch
├── dominio/presencial/
├── datos/presencial/
└── ui/presencial/

firebase/test/
└── reglas_presencial_firestore.test.js
```

## Phase plan

| Phase | What |
|---|---|
| **1 — Baseline** | Run it. The figures above are from today, not memory. |
| **2 — The gate** | One assertion about the system as it stands, failing on its own claim. See below. |
| **3 — US1** | The calendar, the hold, the booking. |
| **4 — US2** | The quote, the floor, and what is said before paying. |
| **5 — US3** | The single reschedule and the refund path. |
| **6 — US4** | His screen: opening hours and quoting. |
| **7 — The charge** | `iniciarElPago` learns a quoted amount, server-side only. |
| **8 — Measurement** | Its own phase. Twelve controls, with four predicted not to fire. |
| **9 — The tally** | Counted and explained, not just recorded. |

### The gate (phase 2), and what 021 taught it

This feature adds rather than fixes, so the gate asserts something about the
system **as it stands**, inside code that already exists, and fails on its own
claim. A test that fails because a file is missing **measures nothing** — it is a
compile error dressed as a test, and 027 paid for that.

**The three lessons 021 paid yesterday, built in:**

- **A gate can fail for the right reason and name the wrong thing.** 021's said
  `endsWith('niveles.dart')`, which `pantalla_niveles.dart` also satisfies, so its
  message accused the wrong file. **Every path comparison here matches the whole
  file name.**
- **A source assertion that does not exclude comments measures the comments.**
  021's "does not use runTransaction" failed on its own prose explaining why it
  does not. **Every source scan here strips `//`, `///` and `*` lines first** —
  which the scheduled-job lock already does, and is why it still passes.
- **A real design defect can appear only when two layers must agree on a field
  name.** Budgeted: the hold field is read by the domain, the query and the rule,
  and all three must agree on what "still held" means.

Each entry pairs **a class declaration with its construction**, never a type
annotation. Anti-empty guard over 100 files. **If it passes before the change:
stop**, find where the ends really are, and write it in research.md first.

### Measurement (phase 8) is a phase, not polish

Twelve controls in [quickstart.md](./quickstart.md), each removing a behaviour and
running a named assertion. **A control that does not fire is reported NOT MEASURED
with its reason.**

**Four are predicted to misbehave, and the tasks say so in advance:**

1. **The race for an hour** — predicted not to fire sequentially, because two
   `await`s in one process serialise. 020's stayed green until eight concurrent
   payments were seeded. **021's version is already written and merged**: reuse it.
2. **The hold's expiry** — predicted to pass in vacuum against a suite that never
   advances the clock past the window. The test has to **move time**, not wait.
3. **The single reschedule** — predicted to pass against a suite that only moves
   an appointment once. It must move one **twice**.
4. **The amount from the client** — predicted to pass unless a test actually sends
   a tampered amount. It must send one.

### The screen bank, and 021's NOT MEASURED, which this feature can avoid

021 reported its bank coverage NOT MEASURED because `ayuda_pantallas.dart` does
not supply its screens' callbacks. **Measured today: the bank supplies thirteen
callbacks including `alPedirElPago` and `alSuscribirse`**, so the payment screen
is reachable — but the calendar's are not there.

**So this plan budgets adding the calendar's callbacks to the bank**, rather than
repeating 021's report. If a screen still cannot be reached after that, it is
reported NOT MEASURED with its reason, as 019b and 021 both did.

## What is expected to move, said in advance

| | Expected |
|---|---|
| Firestore rules **352 → up** | new collections: who sees an hour, who opens one, the hold, the booking, the reschedule, the quote nobody may edit |
| Storage **17** | **unchanged** — this feature never touches the bucket |
| Functions **191 → up** | **one reason only**: `iniciarElPago` learns a quoted amount. No new function and no second scheduled job |
| `flutter test` **4057 → up** | the domain, the two screens, the locks |

**A Storage movement, or a functions movement for any other reason, is a stop-and-
find-out, not a number to record.**

## Complexity Tracking

No constitutional violation requires justification. The one judgement call — the
hold expiring by being read rather than by being swept — **reduces** complexity:
no second scheduled job, no sweep, and it follows a precedent already in the code.
