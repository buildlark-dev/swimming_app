# Implementation Plan: The session generator

**Branch**: `014-session-generator` | **Date**: 2026-12-08 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/014-session-generator/spec.md`

## Summary

The engine composes a microcycle that contradicts itself: a session the app calls *"técnica
a muy baja intensidad"* holds `25 Nado Libre (Máx)`. Two causes were located during the PWA
walk, and a third gap came with them.

**The whole feature turns on one change of unit.** Today `Presupuesto.zonasDeSesion(i)`
applies the phase's intensity split to *every session*, and its own comment says so — *"para
poder repartir cada sesión con la misma distribución"*. That is the defect, stated in the
code as an intention. A phase's split is a property of a **mesocycle**; a microcycle gets a
target derived from where it sits in that mesocycle; a session gets a **role** within its
microcycle. Three units where there is one today.

Everything else follows:

- **The description stops lying** because it is computed from the composed session instead
  of from `_zonaDominante`, which looks at metres and ignores that one of the bands is Máx.
- **The audit changes what it compares against**, not how strict it is. `CriterioIntensidadesFase`
  measures one `Plan`, and a generated `Plan` is one week. Under the new rule a legitimate
  first week of Accumulation is pure A1-A2, so Z3 is 0% against an envelope that asks 6-10%
  — the criterion would start failing correct weeks. It has to compare each week against
  **that week's target**, and a pure test proves the targets of a whole mesocycle sum into
  the envelope.
- **The explanations are derived, never stored.** A demo month is immutable and FR-037 says
  nothing already composed is rewritten; an explanation computed at read time from the
  session that is already on the device changes nothing in storage and needs no migration.

**What is already right and must stay that way.** `compositor_sesion.dart` already encodes
the methodology's load-ordering rule — *"primero la calidad, luego la carga metabólica"* —
as a preference order per part. FR-005 is satisfied today; this feature locks it rather than
building it.

**One thing the engine must not learn.** How the weeks of a mesocycle progress is the
coach's, stated by him on 2026-12-07 and written into the spec as FR-023 to FR-027. The
engine applies it; it does not derive it, and where the rule runs out the engine refuses
instead of inventing.

## Technical Context

**Language/Version**: Dart 3.12.2 / Flutter 3.44.2

**Primary Dependencies**: none new. This feature is almost entirely inside
`lib/dominio/`, which imports nothing but Dart

**Storage**: none new, and **nothing stored changes shape**. The week's position in its
mesocycle is already modelled (`Microciclo.orden`, `Plan.ordenEnElMacrociclo`); explanations
are derived at read time. No migration, no new collection, no Firestore rule touched

**Testing**: `flutter test` for Dart. The rules and functions suites are untouched by this
feature and run as regression only

**Target Platform**: Android, iOS and web, from one codebase. The engine runs on the
swimmer's own device for a demo month (feature 013, decision D1) and on the coach's for a
macrocycle — the same pure code in both

**Project Type**: Flutter app with a pure-Dart domain (principle II)

**Performance Goals**: composition stays instant on a mid-range phone. A mesocycle is at
most six microcycles of at most ten sessions; the work is arithmetic over a few hundred
series

**Constraints**: pure and total — no clock, no randomness, no network inside the engine.
Same request, same plan, metre for metre (SC-008). Readable with no connection (FR-017)

**Scale/Scope**: five categories × three phases × mesocycles of 2 to 6 weeks. Roughly
1 200 generated sessions are reachable by the test matrix

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Principle | How this feature stands |
|---|---|
| **I — The coach's methodology is normative** | The progression rule did not exist in writing. It was read out of his own macrocycle, shown to him, and he stated it. `research.md` records where every number came from, and nothing is used that is not in the written methodology, in his macrocycle, or in his own words. ✅ |
| **II — Pure, verifiable Dart domain** | Every new piece lands in `lib/dominio/`: the mesocycle progression, the session roles, the description, the explanation. No Flutter, no Firebase, no clock. ✅ |
| **III — Tests, NON-NEGOTIABLE, with a negative control each** | Each of the five stories ships with its control, and each control is **measured** rather than asserted — the house standard since the floating-button control passed for the wrong reason. ✅ |
| **IV — The coach's judgement is not delegated** | The structure and the modelling of the event and of the swimmer stay his. The progression is his rule, applied. Output still starts in `borrador`, still passes the audit, still carries how it was generated, and still reaches nobody without his signature. Explanations are assembled from what the engine computed; **no language model writes what a swimmer reads**, which is what the principle reserves to deterministic generation. ✅ |
| **V — Minimal, protected, portable athlete data** | No field of a swimmer's is read, written or added. The engine still knows only her pool length and her training days. ✅ |
| **VI — Honest freemium** | Untouched: no tier, no quota, no price. A trial month gets the same engine the coach's plans get, which is what makes the free tier honest. ✅ |
| **VII — Vertical slices and simplicity** | Five stories, each independently testable; P1 alone is deliverable. The new concepts are three and they are named: the mesocycle's progression, the microcycle's target, the session's role. ⚠️ see *Complexity Tracking* |
| **VIII — Internal load control** | No number mixes the programmed with the perceived. The explanation says what a part is for and what it should feel like, from the zone's own published RPE band — it never asserts what she felt. ✅ |

**Gate: PASS**, with one item tracked below.

## Project Structure

### Documentation (this feature)

```text
specs/014-session-generator/
├── plan.md              # This file
├── research.md          # Phase 0: where every number comes from
├── data-model.md        # Phase 1: the three new concepts
├── quickstart.md        # Phase 1: how to see it, and what to compare against
├── contracts/
│   └── la-progresion-y-la-sesion.md
├── checklists/
│   └── requirements.md
└── tasks.md             # /speckit-tasks — not created here
```

### Source Code

```text
lib/dominio/
├── metodologia/
│   ├── progresion_del_mesociclo.dart   # NEW — his rule, codified once
│   └── fases_atr.dart                  # the envelope, unchanged
├── generacion/
│   ├── objetivo_del_microciclo.dart    # NEW — what this week has to add up to
│   ├── papeles_de_la_semana.dart       # NEW — what each session of the week is for
│   ├── como_se_lee_la_sesion.dart      # NEW — description and RPE, from the content
│   ├── explicacion_de_parte.dart       # NEW — what a part is for, in Spanish
│   ├── presupuesto.dart                # CHANGED — consumes the target, stops splitting per session
│   ├── generador.dart                  # CHANGED — roles, intervals, focus, honest description
│   ├── peticion.dart                   # CHANGED — carries the week's position
│   └── compositor_sesion.dart          # LOCKED — already orders quality before load
├── auditoria/
│   └── criterios.dart                  # CHANGED — C03 measures a week against its own target
├── demostracion/
│   └── armar_el_mes.dart               # CHANGED — passes each week its position
└── macrociclo/
    └── derivar_macrociclo.dart         # CHANGED — passes each week its position

lib/ui/nadador/
├── sesion_en_lectura.dart              # CHANGED — a part opens into its explanation
└── pantalla_sesion_del_dia.dart        # CHANGED — the same, where she trains

test/dominio/generacion/                # the five stories' tests and their controls
test/dominio/metodologia/
test/ui/nadador/
```

**Structure Decision**: the existing layout, unchanged. Four new files in the domain and
one concept each; the UI gains no screen, only a part that opens.

## Phase 0 — Research

See [research.md](./research.md). It answers one question per number this feature uses, and
records which of the three sources it came from: the written methodology, the coach's
`Macrociclo - Precompetitivo Agosto.xlsx`, or his own words on 2026-12-07. Nothing is used
that is not in one of the three.

## Phase 1 — Design

See [data-model.md](./data-model.md) for the three new concepts and what they are not, and
[contracts/la-progresion-y-la-sesion.md](./contracts/la-progresion-y-la-sesion.md) for the
interface each exposes. [quickstart.md](./quickstart.md) is how to see it working and what
to hold it against.

### Post-design constitution re-check

**PASS.** The design adds no Flutter to the domain, no stored field, no new permission and
no decision that was the coach's. The one item that needed tracking is below, and it did not
grow during design: it shrank, because the week's position turned out to be already modelled.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Three new domain concepts where there was one (principle VII asks for simplicity) | The defect **is** the missing distinction. One unit — the session — is being asked to satisfy a rule that belongs to a mesocycle, which is why every session comes out alike and why one of them contradicts its own label | Keeping one unit and "repairing" the split inside the session is what produced the current output. Two units — mesocycle and session — leaves no home for "what does *this week* have to add up to", which is exactly the question the coach's rule answers |
| `CriterioIntensidadesFase` grows a second mode | Under the new rule a correct first week of Accumulation sits outside the phase's envelope on purpose. A criterion that fails correct weeks would push the next person to loosen it, which is how a real check becomes a rubber stamp | Evaluating the whole mesocycle at once would change `Criterio.evaluar(Plan)` for all thirteen criteria to serve one. Keeping the per-plan signature and changing only what C03 compares against is the smaller cut |
