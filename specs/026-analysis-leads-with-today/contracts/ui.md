# Phase 1 — UI contract: Análisis leads with today

**Feature**: 026 | **Date**: 2026-12-17

The app's only external interface is its screens. These keys are **contract**:
they are written literally in both the widget and the test, and **controls are
found by key or by type, never by their text.**

**Why that rule exists, measured twice**: feature 023's phase 10 caught two tests
that found a control by its text and passed with the behaviour removed — one
looked for a FAB by «Aprobar» while it says «Firmando…» mid-signature. Feature
025 needed the same discipline for a `SelectableText` painted with «×».

## Keys that already exist and do not change

From `lib/ui/analisis/sesion_y_respuesta.dart`:

| Key | What it marks |
|-----|---------------|
| `sesion-y-respuesta-$id` | one session row |
| `lo-programado-$id` | what was programmed |
| `lo-que-contesto-$id` | what she answered |
| `molestia-en-$id` | a pain report on that session |
| `pregunto-en-$id` | she asked him to look |
| `ya-la-vi-$id` | he has seen it |
| `marcar-vista-$id` | the control to mark it seen |

**The row key is how order is asserted.** A test reads the sequence of
`sesion-y-respuesta-$id` keys and compares it with the sequence the reading
reports — never which text appears highest on screen.

## Keys this feature adds

| Key | What it marks | Requirement |
|-----|---------------|-------------|
| `es-la-de-hoy-$id` | the marking on the session that **is** today's | FR-005 |
| `es-la-proxima-$id` | the marking on the leading session when it is **not** today's | FR-005 |
| `otras-sesiones-programadas` | the single collapsed line holding the remaining upcoming sessions | FR-008 |
| `cuantas-otras-sesiones` | the text on that line stating how many it holds | FR-009 |

### Rules these keys carry

- **`es-la-de-hoy-$id` and `es-la-proxima-$id` are mutually exclusive, and at most
  one session carries either.** A future session must never carry
  `es-la-de-hoy-$id`: calling a future session «hoy» is the app stating something
  false (FR-005, principle IV). A session whose date has passed carries neither.
- **A session with no date carries neither**, and is not inside
  `otras-sesiones-programadas` (FR-006).
- **`otras-sesiones-programadas` is absent, not empty, when there is nothing to
  hold** (FR-010). A test asserts absence by key.
- **`cuantas-otras-sesiones` exists so a test can assert the line is there before
  reading it** (the feature 017 rule). **The figure itself is never compared with
  a hand-written string**: the test counts the `sesion-y-respuesta-$id` rows the
  line opens to and compares that with what the reading reports, both derived
  from the same seeded plan (FR-009, SC-005).

## The collapsing control

Flutter's `ExpansionTile`, as `lib/ui/macrociclo/revisar_macrociclo.dart` already
uses twice. No new shared component for one use site (principle VII), and no new
dependency.

**It inherits the feature 005 lock**, stated for collapsing controls in
`lib/ui/nadador/mi_macrociclo.dart`: «los controles de plegado se miden al 200% de
letra y en área pulsable como todo lo demás desde la feature 005: un control que un
niño de nueve años no puede tocar hace el contenido alcanzable en teoría y no en la
práctica». Measured, not assumed.

## What the screen may not do

- **It may not reorder.** It presents what the reading gives it, in the order it
  is given. A second order in the UI over the domain's order is the two-houses
  defect this project has paid for since feature 009 — and this feature exists
  because of one (research.md, Decision 2).
- **It may not count.** The number on the collapsed line comes from the reading.
- **It may not decide what a session shows**, only where it sits and whether it is
  collapsed.

## Vocabulary

Visible text in Spanish. The markings name what they are without asserting more
than is known — today's session is today's; the leading future session is the next
one, not «hoy». The published artifacts of this feature are in English; the walk in
`docs/recorridos/` is in Spanish.
