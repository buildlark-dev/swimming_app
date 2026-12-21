# Implementation Plan: The demo does not mix with the real thing

**Branch**: `027-the-demo-does-not-mix` | **Date**: 2026-12-21 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/027-the-demo-does-not-mix/spec.md`

## Summary

His finding was that the demo month mixes with the real thing. Measuring moved
**where**: the swimmer's screen already separates them — feature 013 built that
and locked it — while **his HUB credits a plan he delivered as «En uso» on the
strength of answers she gave to a trial month he did not write**.

The fix is one shape change in one query, which costs nothing because the field
is already in the documents it already reads, plus two labels where the demo is
presented, plus a gate that must first confirm a second, derived contradiction:
that a molestia from the demo month marks her in his list and shows nothing when
he opens her.

## Technical Context

**Language/Version**: Dart 3 / Flutter (stable), as in the rest of the project.

**Primary Dependencies**: None added. Principle VII requires a new dependency to
be justified, and this feature needs none — every piece it touches exists.

**Storage**: Cloud Firestore, plus the local store that mirrors it. **No schema
change**: `planId` is already written on every record, and `miembroDesde` is
already on the profile.

**Testing**: `flutter test` for domain and widget tests; `firebase/npm test` for
the rules, which this feature does not touch.

**Target Platform**: PWA and Android, as today.

**Project Type**: Mobile/web app with a pure-Dart domain (principle II).

**Performance Goals**: **Unchanged, and that is a requirement, not a hope.** The
counting query stays at two reads for the seeded group, two at thirty swimmers,
three at sixty. Any design that returns to one read per swimmer is a regression
of decision D10 and is rejected by name in `research.md`.

**Constraints**: Pure domain, no Flutter or Firebase in `lib/dominio/`. The demo
plan never enters `planes/`. No second rule for «which plan is now».

**Scale/Scope**: Four files for the count (one interface, three
implementations), one domain summary, two UI labels, and the tests for each.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Principle | How this feature stands | Verdict |
|---|---|---|
| **I. Coach's methodology is the norm** | Nothing methodological changes. A trial month's structure was confirmed by him in advance (feature 013). | PASS |
| **II. Pure, verifiable domain** | The counting decision stays in `lib/dominio/hub/`; the query shape changes in `lib/datos/`. No Flutter or Firebase crosses into the domain. | PASS |
| **III. Rules that reach the swimmer are tested** | `firestore.rules` is untouched; the 284 must not move. If they do, stop and find out why. | PASS |
| **IV. The coach's judgement is not delegated** | This is the principle the feature serves: a plan he did not write stops being counted as his, and a trial month stops being presented unlabelled. | PASS |
| **V. Athlete data: minimal, protected, portable** | Nothing is deleted, nothing is hidden from her, and the Ley 1581 export keeps the demo month. SC-004 proves it with a test. | PASS |
| **VI. Honest freemium** | «Set aside, not delete» is this principle read straight, and it was his decision on 2026-12-20. No amendment needed. | PASS |
| **VII. Vertical slices and simplicity** | No new dependency, no new component: the label reuses the marker shape feature 026 built. No new field: `planId` and `miembroDesde` already exist. | PASS |
| **VIII. Internal load control** | Molestias stay in their own section, above the rest, and are not folded into anything. The feature labels them; it does not move or filter them. | PASS |

**Post-design re-check**: unchanged. The design adds no dependency, no field, no
second rule, and no new screen. The one risk it introduces — a richer return type
on a repository method — is held by the compiler across all three
implementations, which is stronger than a test, plus one test for the semantics
the compiler cannot see.

## Project Structure

### Documentation (this feature)

```text
specs/027-the-demo-does-not-mix/
├── plan.md              # This file
├── research.md          # Phase 0 — the four decisions, measured
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1 — the gate and the controls
├── contracts/
│   ├── consultas.md     # The counting query's contract
│   └── ui.md            # Keys and labels
├── checklists/
│   └── requirements.md  # 16 of 16
└── tasks.md             # /speckit-tasks — NOT created here
```

### Source code touched

```text
lib/
├── dominio/
│   ├── repositorios/repositorios.dart        # the interface, shape change
│   └── hub/resumen_del_entrenador.dart       # «en uso» asks about the plan
├── datos/
│   ├── firestore/registros_firestore.dart    # reads planId it already fetched
│   ├── local/repositorios_locales.dart       # same pairing, locally
│   └── registros_de_las_dos_partes.dart      # delegation follows
└── ui/
    ├── hub/hub.dart                          # passes the richer answer through
    ├── nadador/…                             # her label, beside the plan's name
    └── analisis/…                            # his label, on the molestia entry

test/
├── dominio/hub/                              # the gate, and «en uso» by plan
├── datos/                                    # local and remote agree
├── ui/nadador/                               # her label
└── ui/analisis/                              # his label
```

## Phases

### Phase 1 — The gate, and it must fail

Two assertions, written before any production line:

1. **A delivered plan is not «En uso» when the only thing she answered was her
   trial month.** This must **fail** today. Predicted in advance: with one
   published plan assigned to her and zero answers to any of its sessions, the
   plan **is** currently counted. Measured end to end on 2026-12-20.
2. **The derived contradiction of D5**: a molestia from the demo month marks her
   in his list while her reading shows none. This is **derived, not yet
   measured**. The gate confirms or refutes it.

**If the first passes before the change, the defect is not where the measurement
says.** Stop, find out where, and write it in `research.md` before continuing —
the rule feature 026's gate followed, which caught its own hollow assertion.

**If the second does not reproduce**, say so and drop what depends on it rather
than inventing a failure. A control that does not fire is reported NOT MEASURED
with its reason.

### Phase 2 — The count, by plan

The query returns pairs; the domain asks about the plan; the three
implementations move together under the compiler; one test pins the semantics the
compiler cannot. Decisions D1 and D2 of `research.md`.

### Phase 3 — Her label

Beside the plan's name, never a second permanent banner. Decision D3.

### Phase 4 — His label

On the molestia entry, inside the section principle VIII already gives it.
Decisions D3 and D4 — and what it says is **«from her trial month»**, not «from
before she joined», because measuring showed those are not the same thing.

### Phase 5 — What must not have moved

The three guarantees feature 013 already holds get re-run, not rebuilt: joining
does not remove her month, leaving grants no other, expiry does not delete.
Plus the export (SC-004) and the structural facts of FR-005 and FR-011.

### Phase 6 — Measurement, as its own phase

Each control removes a behaviour, runs the named test, and records what fell.
**A control that does not fire is reported NOT MEASURED with its reason** — never
marked done quietly, never forced.

**Two of this feature's requirements are structural and will not be caught by
running anything**: FR-005 («the rule is not duplicated») and FR-011 («the demo
plan does not enter `planes/`»). Feature 026 learned this the hard way three days
ago: its control 2 asked a behavioural question about a structural requirement,
passed with 2328 tests green, and the honest answer was to write the source-
reading lock that was missing. **Expect the same here, and budget for writing the
lock rather than weakening the control.**

### Phase 7 — The walk

Against seeded emulators, in Spanish, in `docs/recorridos/`. **Membership is
seeded as the server writes it** — `comunidadId` and `miembroDesde` on her
profile — because no screen in the coach's app enrols a swimmer, which feature
026's walk found and this feature does not fix. The walk says that it did so and
why. SC-007 allows the walk to name the step it cannot take.

## Complexity Tracking

No constitutional gate is violated, so nothing is tracked here. The one place
this feature adds structure — a richer return type on `nadadoresConRegistros` —
replaces information that was being thrown away, and it costs no extra read.
