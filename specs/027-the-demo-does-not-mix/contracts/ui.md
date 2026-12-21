# Contract — Keys and what the labels say

**Keys are contract and are used literally.** Controls are found **by key or by
type, never by their text** — the trap feature 023's phase 10 caught twice and
feature 025 needed again. And every UI test asserts first that the thing it is
about to look at exists, which is feature 017's lesson.

## New keys

| Key | Where | What it marks |
|---|---|---|
| `es-tu-mes-de-prueba` | Her screens, beside the plan's name | What she is being shown is the trial month |
| `molestia-del-mes-de-prueba-$registroId` | His molestia entries in Análisis | This pain report came from her trial month |

## Existing keys, unchanged

`se-acaba-tu-mes`, `home-sin-plan`, `home-nadador`, `molestias-de-$id`,
`sesion-y-respuesta-$id`, `es-la-de-hoy-$id`, `es-la-proxima-$id`,
`otras-sesiones-programadas`, `cuantas-otras-sesiones`.

## What the labels say, and why not what the spec first said

**Hers**: that what she is training is her trial month. It appears **only** while
the trial month is what she is being shown — that is, when the single rule
answers `ElDeDemostracion` or `ElDeDemostracionVencido`. It never appears over
her coach's plan.

**His**: **«from her trial month»**, *not* «from before she joined».

Measuring found those are different claims. With her accepted and no plan
delivered yet, what she is shown is the trial month, still running — so **a demo
record can be dated after she joined**. «From before she joined» would be false
in exactly the case where a new coach most wants to read it correctly. The record
attests which plan it belongs to; it does not attest a relationship. See D4 of
`research.md`.

This does not reopen his decision of 2026-12-20 — the molestia reaches him,
labelled. It corrects what the label says.

## Placement rules

- **Her label is not a banner.** `AvisoDelMesDePrueba` goes quiet mid-month on
  purpose — «un aviso pegado para siempre deja de leerse justo cuando empieza a
  importar» — and that reasoning stands. The label goes beside the plan's name,
  reusing the marker shape feature 026 built for `MarcaDeSesion`: a bounded
  container with an icon and a word, keyed, next to what it qualifies. **No new
  component in `lib/ui/componentes/`** for one use site (principle VII).
- **His label does not move the molestia.** Principle VIII keeps molestias in
  their own section, above the rest. The label marks the entry; it does not
  filter, reorder or relocate anything.
- **At most one label per thing.** A plan carries the trial marker or it does
  not; a molestia entry carries the trial marker or it does not.
- **Absent, not empty.** Where there is nothing to mark, there is no marker —
  not a marker that says «no». Same rule feature 026 held for its collapsed line.

## Reach, measured and not assumed

Both labels are measured at **200% text scale** and against the **48 px** tappable
minimum where they sit on or beside a control — the feature 005 lock. Feature
026 measured this for its collapsing control and found the first attempt measured
nothing, because the control's height came from its content. Measure the thing,
not the setting.
