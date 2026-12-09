# Data model — the visual theme's second pass

**Feature**: `016-visual-theme-second-pass`

**This feature adds nothing to the domain.** Principle II keeps the domain in
pure Dart and feature 005 put the theme in `lib/ui/tema/`. Everything below is a
presentation value or a presentation-only grouping, and FR-028 forbids any change
to a stored shape, an audit result or a generated plan.

So this document has two halves: the **named values** the theme gains, and the
**one view model** that exists only while a screen is being read.

---

## 1. Named values added to the theme

All of these live in `lib/ui/tema/`. `paleta.dart` is the only file in the
project allowed a colour literal, and `frontera_tema_test.dart` enforces that by
reading the source of `lib/`, so the colour values below have exactly one home
and the existing lock already covers them.

### Surfaces

| Value | What it is | Light | Dark |
|---|---|---|---|
| `superficieDePagina` | The ground a screen sits on | A very light grey derived from the seed | A very dark tone derived from the seed |
| `superficieDeTarjeta` | The figure that carries content | Lighter than the page | One step lighter than the page |

Both are **derived from `Paleta.marino`**, the seed the whole scheme already
comes from, rather than picked by eye. The identity does not change; what changes
is that there are now two levels where there was one.

**Constraint**: `superficieDeTarjeta` MUST be distinguishable from
`superficieDePagina` in both modes, and the distinction MUST survive the contrast
tests feature 005 already runs. A card you cannot see is not a card.

### Card shape

| Value | What it is | Constraint |
|---|---|---|
| `radioDeTarjeta` | Corner radius of a card | Between 16 and 20 |
| `radioDeIcono` | Corner radius of the tinted icon square | Smaller than `radioDeTarjeta` |
| `sombraDeTarjeta` | The barely perceptible shadow | One named value; "barely" is decided here and nowhere else |
| no border | — | A card MUST NOT draw a border; the shadow is what separates it |

"Barely perceptible" is a number this project owns, in one place, because it is a
number the coach will ask to change.

### The accent and its tint

| Value | What it is | Constraint |
|---|---|---|
| `acento` | `Paleta.marino` — `#13395E` | Unchanged by this feature |
| `acentoTenue` | The accent at 10–15% for the icon square | Derived from `acento`, never a separate literal |

The accent appears on the filled primary button, the active navigation pill,
icons and links. **Nowhere else** (FR-005, FR-008).

### Reading width

| Value | What it is | Constraint |
|---|---|---|
| `anchoDeLectura` | The cap beyond which content centres instead of growing | One value for the whole app; the 420 of `acceso` and the 640 of the guardian confirmation come under it |

### The text scale

Not a new value — a **completion**. The scale currently defines eight styles and
leaves one unset, so the framework's smaller default passes through it. Every
style gets a value at or above the declared floor, and a test fails on the next
omission (FR-013a, FR-013b).

---

## 2. The one view model

### `LineaDeParte` — a line as the swimmer reads it

A display-only reading of a part's series. It exists while a screen renders and
is never stored, never serialised, and never seen by the domain.

| Field | What it holds |
|---|---|
| `repeticiones` | The combined count the line states |
| `distancia` | The distance the collapsed series share |
| `zona` | The zone they share, or none |
| `nombres` | One exercise name per series the line stands for, in swum order |
| `metros` | The sum of the metres of those series |

**Invariants, each one a test:**

- **L1**: `metros` equals the sum of the metres of the series the line stands
  for. A line that reports a different number is worse than four lines.
- **L2**: `nombres.length` equals the number of series collapsed. Losing a name
  is losing what the swimmer is supposed to do.
- **L3**: Series are collapsed only when they share `repeticiones`, `distancia`
  **and** `zona`, and are consecutive in the part. Anything else would state a
  distance nobody swims.
- **L4**: A run of one series produces a plain line with no name list — one
  series was already one line.
- **L5**: Building these lines MUST NOT mutate the part. The stored session keeps
  every series with the Library's exact name, because FR-004 of feature 002
  requires those names character for character and collapsing in the domain would
  destroy them.

**Why a view model and not a widget that figures it out as it draws**: L1 to L5
are rules about metres and names, and a rule that reaches the swimmer needs a
test that does not mount a screen (principle III). A pure function from a part to
a list of lines can be tested in the domain's own style; a widget doing the same
arithmetic inline cannot.

**Where it lives**: `lib/ui/nadador/` — it is presentation, so it stays out of
`lib/dominio/`, which the architecture test of feature 001 enforces.

---

## 3. What is deliberately not modelled

- **No new entity, field or stored key.** FR-028: a plan that existed before this
  feature audits identically after it.
- **No state manager and no new dependency.** Principle VII asks for a named
  problem that one would solve, and a visual pass over existing screens has none
  to offer.
- **No second theme system.** Dark mode is the same values inverted, not a
  parallel set of rules.
- **The row pattern is a component, not data.** The tinted square, title and
  subtitle are a widget with three parameters; modelling it as data would add a
  layer that nothing reads twice.
