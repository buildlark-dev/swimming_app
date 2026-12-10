# Implementation Plan: Visual theme, second pass

**Branch**: `016-visual-theme-second-pass` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/016-visual-theme-second-pass/spec.md`

## Summary

Feature 005 built **where** colour, type and spacing live, and the lock that
forbids colour literals outside `paleta.dart`. It never settled **how a screen
should feel**, which is what his three complaints of 2026-12-09 were about.

Phase 0 measured the twenty-one screens of the existing bench instead of
reasoning about them, and his three complaints turned out to be one thing with
three faces: **the app has a palette and no hierarchy**. Type sizes per screen
run from 2 to 6; five screens have no card at all; one screen renders 120 texts
and 39 expanders; sixteen screens have no width behaviour on a desktop.

The approach is therefore not "restyle the screens". It is: **give the theme the
two or three things it is missing, then make every screen go through them.** Two
surfaces where there is one, a completed type scale, one named reading width, one
row component.

**And reading the code before writing tasks changed what the work is.** Three of
the pieces already exist and are in the wrong place rather than missing:

- **The card's look is a theme setting, not a widget.** `Tarjeta` already
  delegates radius, shadow and colour to Material's `Card`. The `cardTheme` in
  `tema.dart` sets `elevation: 0` **and a `BorderSide`** — a border and no
  shadow, which is exactly the opposite of what he asked for. That is three
  lines in one file, not twenty-one screens of work.
- **The row pattern already exists**, as `FilaDeAjuste`: a tinted square at 12%
  of the accent — inside his 10–15% — with radius 12, the icon, a title and a
  subtitle. It was built for `Ajustes` from finding 3 of the PWA walk. And
  `Ajustes` is the single screen in the bench that measures **two** type sizes
  and **seven** width caps. The pattern he is asking for is already here, on one
  screen, and that screen is the one that measures best.
- **`radioAmplio = 16` already exists** in `espaciado.dart`, inside his 16–20.

So most of this feature is **generalising and adopting**, not inventing. That is
why no new directory appears below.

And Phase 0 found a defect rather than an improvement: the text scale leaves one
style unset, so the framework's 11 px default passes through a declared floor of
13 — a floor that exists, in the code's own words, because some readers are nine
years old. That is fixed first.

## Technical Context

**Language/Version**: Dart 3 / Flutter, as the rest of the project

**Primary Dependencies**: none added. Principle VII requires a named problem for
any new dependency, layer or state manager, and a visual pass over existing
screens has none to offer.

**Storage**: untouched. FR-028 forbids any change to a stored shape, and SC-007
measures it: every plan and demo month that existed before must audit identically
after.

**Testing**: `flutter test`, against the existing bench `pantallasDeLaApp()` —
twenty-one screens built with real content. The bench gains one fixture (a part
whose technical block is four series of the same shape, expander open) because
Phase 0 measured that the current fixture shows **no series line at all**.

**Target Platform**: the PWA, on a phone and on a desktop browser. The desktop
half is new ground: sixteen of twenty-one screens have no width behaviour today.

**Project Type**: Flutter app with a pure-Dart domain (principle II), theme in
`lib/ui/tema/`.

**Performance Goals**: no regression in the frame behaviour feature 005 measured.
Nothing here adds work per frame; two surfaces and a cap are layout values.

**Constraints**: `paleta.dart` is the only file allowed a colour literal, and
`frontera_tema_test.dart` enforces it by reading the source of `lib/`. Contrast,
touch-target and tabular-figure tests from 005 must keep passing in both modes.
No copy may be reworded except the explanation text (FR-027).

**Scale/Scope**: twenty-one screens, both modes. Four named values added, one
style slot filled, one row component, one view model, one new bench fixture.

## Constitution Check

*GATE: evaluated before Phase 0 and re-evaluated after Phase 1 design.*

### Before Phase 0

| Principle | Verdict | Why |
|---|---|---|
| **I — Methodology is normative** | **Pass** | Nothing methodological changes. The zone ramp stays byte-identical (FR-009), which is the one piece of colour the methodology owns. |
| **II — Pure-Dart domain** | **Pass** | Everything lands in `lib/ui/`. The one view model is presentation and the architecture test of feature 001 keeps it out of `lib/dominio/`. |
| **III — Tests of rules that reach the swimmer (NON-NEGOTIABLE)** | **Pass, with work** | The collapsed line's invariants L1–L5 reach the swimmer: a line that misstates metres or loses a name changes what she swims. They get tests that do not mount a screen, plus a measured control each. |
| **IV — The coach's judgement is not delegated** | **Pass** | SC-010 — whether this is *pleasant* — is written into the spec as his to answer, and the quickstart's step 7 asks him rather than declaring it done. |
| **V — Minors' data** | **Pass** | No data of any kind is read, written or moved. |
| **VI — Honest freemium** | **Pass** | No tier, price, quota or limit is touched. |
| **VII — Vertical slices and simplicity** | **Pass** | One slice: data → rule → screen, ending in twenty-one screens the coach can look at. No dependency, no layer, no state manager; `flutter analyze` must stay clean. |
| **VIII — Internal load control** | **Pass** | The RPE and observations the swimmer records are on `sesión del día`, which this feature restyles without changing what it collects. |

### After Phase 1 design

Re-evaluated against the artifacts actually produced
([research.md](research.md), [data-model.md](data-model.md),
[contracts/sistema-visual.md](contracts/sistema-visual.md),
[quickstart.md](quickstart.md)):

| Principle | Verdict | What the design added |
|---|---|---|
| **I** | **Pass** | C3 pins `Paleta.zonas`, `Paleta.zonasOscuro` and `Paleta.marino` as byte-identical before and after, so the check is mechanical rather than a promise. |
| **II** | **Pass** | `LineaDeParte` is a pure function from a part to a list of lines, living in `lib/ui/nadador/`. L5 forbids it mutating the part. |
| **III** | **Pass** | Eleven contract checks (C1–C11), each measured on the bench; L1–L5 tested without mounting a screen; five named controls in the quickstart, each to be measured by removing the behaviour. |
| **IV** | **Pass** | Research's closing section states that "pleasant" has no probe and says so rather than inventing one. |
| **V** | **Pass** | Unchanged. |
| **VI** | **Pass** | Unchanged. |
| **VII** | **Pass** | The design *removes* duplication rather than adding structure: three local width caps become one value, twenty-one screens' worth of ad-hoc rows become one component. Nothing was added to `pubspec.yaml`. |
| **VIII** | **Pass** | Unchanged. |

**No violations. The Complexity Tracking table is therefore empty and has been
removed**, as the template instructs.

One thing worth stating plainly: **FR-013a/FR-013b make this feature fix a
defect that belongs to feature 005.** That is deliberate. The floor is a type
rule, this is the type pass, and leaving a known 11 px on a screen a nine-year-old
reads while restyling everything around it would be indefensible.

## Project Structure

### Documentation (this feature)

```text
specs/016-visual-theme-second-pass/
├── plan.md                        # This file
├── spec.md                        # 31 FRs, 11 SCs, 4 user stories
├── research.md                    # Phase 0 — seven decisions, all measured
├── data-model.md                  # Named theme values + the one view model
├── contracts/
│   └── sistema-visual.md          # C1–C11, measured on the bench
├── quickstart.md                  # Six checks + his answer + the controls
├── checklists/
│   └── requirements.md            # 16/16
└── tasks.md                       # Phase 2 — created by /speckit-tasks
```

### Source Code (repository root)

```text
lib/ui/tema/
├── paleta.dart                    # + superficieDePagina, superficieDeTarjeta,
│                                  #   acentoTenue — derived from the seed, not
│                                  #   picked by eye. Only file allowed literals.
├── tipografia.dart                # + the unset style slot, at the floor
├── espaciado.dart                 # + radioDeTarjeta, radioDeIcono,
│                                  #   sombraDeTarjeta, anchoDeLectura
└── tema.dart                      # wires the above into both ThemeData

lib/ui/componentes/
├── tarjeta.dart                   # EXISTS — already delegates radius, shadow
│                                  #   and colour to Material's Card, so the
│                                  #   card's look is `cardTheme` above, not a
│                                  #   new widget. Only its padding is local.
├── fila_con_icono.dart            # RENAMED from fila_de_ajuste.dart — the row
│                                  #   pattern ALREADY EXISTS: tinted square at
│                                  #   12% of the accent, radius 12, title and
│                                  #   subtitle. Built for Ajustes from finding 3
│                                  #   of the PWA walk. It is generalised and
│                                  #   adopted, not invented.
├── cifra_protagonista.dart        # NEW — the hero figure with its grey label
├── ancho_de_lectura.dart          # NEW — the single centred cap
└── cabecera_seccion.dart          # EXISTS — the section title outside the card

lib/ui/nadador/
├── lineas_de_parte.dart           # NEW — the collapsing, as a pure function
└── sesion_en_lectura.dart         # uses the lines; explanation becomes a dialog

lib/ui/**                          # the 21 benched screens adopt the components

test/ui/tema/
├── ayuda_pantallas.dart           # + the fixture whose technical block is four
│                                  #   series of the same shape, expander open
├── frontera_tema_test.dart        # + the text-scale completeness lock (C5)
├── pantallas_en_el_banco_test.dart# UNTOUCHED — it scans `lib/ui` for
│                                  #   `class Pantalla*` and fails when one is
│                                  #   missing from the bench. A coverage guard,
│                                  #   not a measurement; it keeps working for
│                                  #   free.
├── tamano_de_letra_test.dart      # + the floor over all 21 screens (C4)
├── superficies_test.dart          # NEW — C1, C2, C7, C8
└── jerarquia_test.dart            # NEW — C4, C6

test/ui/nadador/
├── las_lineas_de_una_parte_test.dart   # NEW — L1–L5, no screen mounted (C9)
└── la_explicacion_es_un_dialogo_test.dart # NEW — C10
```

**Structure Decision**: the existing layout is kept exactly. Theme values go to
`lib/ui/tema/`, where feature 005 put them and where the colour-literal lock
already reads. Shared widgets go to `lib/ui/componentes/`, which already exists
and already holds `margen_seguro.dart` — the same kind of thing. The collapsing
goes to `lib/ui/nadador/` because it is the swimmer's reading, and it must stay
out of `lib/dominio/`, which feature 001's architecture test enforces.

**No new directory is created.** Four new values, four new components, one new
view model and three new test files all have an existing home. Creating a
`design_system/` package would be the layer principle VII asks me to justify, and
the justification does not exist: one app, one surface system, one reader.

## Phase ordering

The four user stories are ordered so that each one is deliverable alone, and so
the riskiest thing is not last.

1. **The floor first** (FR-013a, FR-013b). It is a defect, it is two lines of
   value plus a lock, and it is the only thing here that a nine-year-old notices
   today.
2. **US1 — surfaces, hierarchy, rows, width.** The biggest piece, and the one his
   complaint actually names. Delivered alone, the app stops reading saturated.
3. **US2 — colour means something.** Second because it is what keeps US1 from
   quietly breaking the zone ramp. It is mostly a check that fails, plus the
   removals it points at.
4. **US3 — the technique in one line.** Independent of the theme; the single
   largest reduction in text on the screen he complained about.
5. **US4 — the explanation as a dialog.** Smallest, depends on nothing, ships
   last without holding anything back.

Then the polish: measure all the controls by removing each behaviour, walk the
quickstart, and **ask him** — which is the only step that can fail in a way no
test reports.
