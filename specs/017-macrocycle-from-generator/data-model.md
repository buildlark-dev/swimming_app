# Phase 1 — Data model

**Feature**: 017, the macrocycle from the generator
**Date**: 2026-12-14

This feature adds **one field and one query**. Everything else on this page is an
existing shape, listed because the design depends on what it already holds.

---

## What is new

### 1. The span asked for — on `PeticionGeneracion`

The generation request gains what the coach is asking for. Today the request
implies a span by carrying `diasDisponibles`, a list built as
`List.generate(_dias, …)` from today, with `_dias` between 1 and 7.

| Field | Values | Rule |
|---|---|---|
| the span asked for | **a handful of days** (today's behaviour) or **a whole macrocycle** | Required; defaults to the days, so an existing request means exactly what it means today |

**Constraint, verbatim from the spec**: FR-001 says the generator "MUST offer the
coach a choice between the span it offers today and a whole macrocycle" — two
values, not a free number of weeks. Weeks are decided on the structure screen,
which is where they already live.

**Why on the request and not on the screen's state**: the request is what the
domain receives, and what the span changes is where the request goes, not how a
widget looks. A screen-only flag would be invisible to every test that exercises
the domain.

### 2. The in-flight read — on `RepositorioMacrociclos`

A coach-side read that can see a swimmer's macrocycles **including drafts**.

| Aspect | Rule |
|---|---|
| Who | The coach, for swimmers in his own community. **Never a swimmer.** |
| What | The swimmer's macrocycles, drafts included |
| Shape | **One query**, not one per swimmer, matching the rule `macrocicloPorNadador` already set |
| Why new | `deNadador` is delivered-only and its own documentation forbids widening it: «dejar que esta los devuelva volvería a romper la pantalla de la nadadora» |

**This is the only part of the feature that needs a Firestore rule**, and its
negative control is that a swimmer attempting the same read is denied.

---

## What already exists and is depended upon

### `EstructuraConfirmada` — why carrying values is well defined

Read at `macrociclo.dart:129-138`. Its fields are:

| Field | Comes from, through the generator's door |
|---|---|
| `modeloDeLaPrueba` | **The coach, on the structure screen.** Step 2 of section 4; never derived |
| `modeloDelNadador` | **The coach, on the structure screen.** Step 3 of section 4; never derived |
| `bloques` | The proposed skeleton, as edited by him |
| `confirmadaEn` | The moment he confirms |
| `diasPorSemana` | **The request** — `diasDisponibles` |
| `duracionSesionMinutos` | **The request** — `duracionSesionMinutos` |
| `longitudPiscina` | **The request** — `longitudPiscina` |

Three of the seven come straight from what he already typed in the generator,
which is precisely what FR-004 requires and the reason it is a pre-fill rather
than a translation. **The two that cannot come from the request are the two the
constitution reserves to him**, and the design must not let the generator supply
either of them.

### `Nadador` — the thing the other door has and the generator does not

`derivarMacrociclo` and `PantallaEstructura` both require a `Nadador ficha`, and
`faltasParaElMacrociclo` refuses to proceed without `estiloObjetivo` and
`pruebaObjetivo` **on the record**.

A request names a style and an event, but writing them to a record is not the
same act as the coach modelling a swimmer. So:

- Asking for a macrocycle from the generator **names a swimmer**.
- The request's values pre-fill; they do not stand in for the record.
- **No throwaway `Nadador` is synthesised.** Rejected in research §4: it would put
  a swimmer-shaped object with nobody behind it through the very check that
  exists to stop that, and create a second source of who a plan is for.

### The skeleton's arithmetic — unchanged, and now locked

`esqueleto_propuesto.dart:193-211`:

```
realización  ← its cap, or everything if that is all there is
transformación ← its cap, or the remainder if less
acumulación  ← the remainder
```

His Q1 answer is this, already. The feature adds a **lock** so the order cannot be
changed silently, and a sentence on screen so he can see it was applied.

### The shortfall — a derived fact, not stored

| Fact | Where it comes from |
|---|---|
| weeks available | the competition date and today |
| weeks the phases ask for | the caps the phases already declare |
| whether it is short | the first being less than the second |

**Not persisted.** It is recomputed whenever the date changes, because storing it
would be a second source of a fact that two existing values already determine —
the shape this project has now been bitten by ten times.

### What is derived — untouched

`MacrocicloDerivado`, `MacrocicloGuardado`, the `borrador` state and the audit
snapshot all stay exactly as they are. The new door produces the same objects by
the same call. **If this feature changes any of them, something has gone wrong.**

---

## State transitions

Unchanged from feature 009: `borrador` → `aprobado` → `publicado`, and only the
coach moves a thing to `aprobado`.

What this feature adds is **one step before the first state**, and it derives
nothing:

```
request (span = macrocycle)
  → name the swimmer
  → in-flight check ─── one found ──→ offer to replace ──┬── declined → nothing happens
  │                                                      └── confirmed ↓
  └── none found ───────────────────────────────────────────────────→ structure screen
                                                                         (pre-filled)
                                                                            ↓
                                                              he confirms, once
                                                                            ↓
                                                               everything derived, `borrador`
```

Backing out at any point before the confirmation leaves nothing derived and
nothing saved (FR-008, FR-018b).
