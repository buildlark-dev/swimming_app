# Quickstart — validating the visual theme's second pass

**Feature**: `016-visual-theme-second-pass`

Six checks, in the order they stop being able to lie to you. The last one is his
and no command closes it.

## 0. Prerequisites

```powershell
flutter pub get
```

The bench is `pantallasDeLaApp()` in `test/ui/tema/ayuda_pantallas.dart`:
twenty-one screens built with **real content, not «abc»**, which is why the
measurements mean anything. Feature 005 built it for exactly this.

## 1. The floor holds, and cannot be walked around

```powershell
flutter test test/ui/tema/tamano_de_letra_test.dart test/ui/tema/frontera_tema_test.dart
```

**Expected**: no text on any of the twenty-one screens renders below the declared
floor, and leaving a style out of the theme's text scale fails. Before this
feature, two screens rendered at 11 px against a floor of 13 that exists because
some readers are nine years old.

This is first because it is the only check in this document that was a **defect**
rather than an improvement.

## 2. Two surfaces, and a card that looks like a card

```powershell
flutter test test/ui/tema/
```

**Expected**: every screen has a page surface and cards on it, in both modes;
every card takes its radius and shadow from the theme; no card draws a border.
Count the screens with no card — it must be zero, down from the five measured
before.

## 3. Colour means something

```powershell
flutter test test/ui/tema/escala_de_zonas_test.dart test/ui/tema/contraste_test.dart
```

**Expected**: every coloured element can be named as one of the six permitted
meanings, in both modes. The seven zone colours and the accent are byte-identical
to their values before this feature — check that by hand once, because it is the
promise that keeps a swimmer's zone readable.

## 4. Hierarchy and width

```powershell
flutter test test/ui/tema/pantallas_en_el_banco_test.dart
```

**Expected**: at most two body type sizes per screen, down from up to six; where a
screen has a subject figure it is the largest thing in its card with a small grey
label above; at a wide viewport every screen caps at the one named reading width
and centres, and no screen declares a cap of its own.

## 5. The technique in one line, with the names intact

```powershell
flutter test test/ui/nadador/
```

**Expected**: a part with four consecutive technical series of the same shape
shows one line and four names; the stored session still holds four series with
the Library's exact names; the line's metres equal the four series' metres.

**Check the fixture first.** The bench's `sesión del día` showed no series line at
all before this feature — they sat inside closed expanders — so a test written
against the old fixture would pass without reading a series. If this check passes
on a part whose expander is closed, the check is wrong, not the code.

## 6. Nothing else moved

```powershell
flutter test test/datos/ test/dominio/ ; if ($?) { flutter test test/ui/ }
```

**Expected**: every plan and demo month that existed before renders the same text
and audits identically. A demo month is born published and feature 013 promised
the swimmer it does not change by itself, so a diff here is a broken promise, not
a test to update.

## The whole thing

```powershell
flutter analyze; if ($?) { flutter test }
```

## 7. His answer, which no command gives

Show him the result and ask whether the three complaints of 2026-12-09 are
addressed: that the style was not pleasant, that almost everything was black and
white with too much text, and that it read saturated.

SC-010 exists because this cannot be measured. Principle IV reserves it for him,
and the honest form of that is to ask rather than to declare it done.

## Measuring the controls

Every behaviour above needs a control that fails when the behaviour is removed,
as principle III requires. **Each one must be measured by actually removing the
behaviour and counting the failures**, not by reasoning that it would fail — and
a control that measures zero gets deleted or re-aimed, which is what feature
014's `sinTrozosRepetidos` and feature 015's T055 both cost to learn.

The ones that matter most:

- Leave a style out of the text scale → the lock must fail. If it passes, the
  lock is reading something other than the scale.
- Make the card surface equal the page surface → the surface check must fail on
  every screen, not on some.
- Put the accent on something that is not interactive → the colour-meaning check
  must name it unnameable.
- Collapse series that differ in distance → the metres check must fail, because
  the line would state a distance nobody swims.
- Remove the width cap → sixteen screens must stretch again.

---

# Walked on 2026-12-09

Every check below was actually run, not reasoned about. Commands and their real
output.

## 1. The floor holds — PASS

```
flutter test test/ui/tema/frontera_tema_test.dart   → 6 passed
flutter test test/ui/tema/tamano_de_letra_test.dart → all passed
```

The lock found **two** holes rather than the one it was written for:
`labelSmall` (11 px, the one Phase 0 measured) and `titleSmall` (14 px, found
while chasing a stray size through five screens). And the first version of the
lock had the same defect it hunted — its slot list was hand-written and left
`titleSmall` out. It now reads `lib/` for the slots the code asks for.

## 2. Two surfaces — PASS

```
flutter test test/ui/tema/superficies_test.dart → 49 passed
```

21 screens × 2 themes, plus the theme-level checks and the row-pattern lock.

## 3. Colour means something — PASS

```
flutter test test/ui/tema/el_color_significa_test.dart → 51 passed
```

The seven zones are pinned byte for byte against the fourteen values written out
by hand. `Paleta.marino` is still `0xFF13395E`.

## 4. Hierarchy and width — PASS

```
flutter test test/ui/tema/jerarquia_test.dart → 46 passed
```

Body sizes per screen, measured after the work: every screen at **two**
({13, 15}), with titles at 16/18 and a screen title at 22 counted separately. No
screen reaches six, and none reaches five.

## 5. The technique in one line — PASS

```
flutter test test/ui/nadador/ → 246 passed
```

The screen shows `8×50 TEC L (A1)` and the four names; the stored session still
holds four series with `PUNTO MUERTO`, `TOCAR AXILA`, `ROZAR SUPERFICIE`,
`PUÑOS`.

**And this check caught a real error of mine**: I first wrote `8×50 TEC A1`,
putting the zone where his notation puts the style. The glossary of feature 002
says `TEC L` is Libre. A screen that invents notation reads perfectly and says
something else.

## 6. Nothing else moved — PASS

```
flutter test test/ui/tema/contraste_test.dart          → in the 130 below
flutter test test/ui/tema/area_pulsable_test.dart      → ″
flutter test test/ui/tema/cifras_tabulares_test.dart   → ″
flutter test test/ui/tema/tamano_de_letra_test.dart    → ″
                                                   130 passed, both modes
flutter test test/dominio/                             → 1813 passed
```

`contraste_test.dart` did fail once, and the fix was not the obvious one: A1
measured 1.16 against the new page where 1.2 is required. **Darkening A1 was
forbidden** (FR-009), so the test was re-aimed at the surface a zone chip is
actually drawn on — a card — following the precedent the file had already set for
`Aviso`. A second test *measures* A1 against the page without demanding
anything, with a note to look again the day a chip leaves its card.

**T057 — no copy was reworded.** Verified by extracting every user-facing string
literal from `lib/` at `7099c54~1` and at HEAD, normalising whitespace, and
diffing the sets: **1551 → 1555**. The four new ones are the collapsed technical
line's format (`${linea.repeticiones}×${linea.distancia}`,
`${linea.etiquetaTecnica ?? …}`, `(${zona.abreviatura})`, `${zona == null ? …}`),
which is the one thing this feature changes on purpose. The single apparent
removal, `).isEmpty) return`, is an artefact of my extractor: adding braces to a
one-line `if` changed which quotes its regex paired. Proved rather than assumed —
`Escribe tu contraseña` appears once in `pantalla_acceso.dart` before this
feature and once after.

## The whole thing

```
dart format .  → no changes pending
flutter analyze → No issues found!
flutter test    → 3301 passed
```

## 7. His answer — OPEN

Not a command, and not mine to close. The screenshots and the question are at the
end of the feature; principle IV reserves it for him.

---

# T059 — every control, measured

Each one was measured by **removing the behaviour and counting the failures**,
never by reasoning about what would happen. A control that measures zero gets
deleted or re-aimed — as happened to `sinTrozosRepetidos` in feature 014 and to
T055 in feature 015.

| # | What was removed | Failures | What it proved |
|---|---|---|---|
| T005 | `labelSmall` from the scale | red | the floor lock reads the scale |
| T006 | — | — | vacuity: `Typography.material2021().englishLike.labelSmall` is 11, and `ThemeData.light().textTheme.labelSmall` is **null** (I had asserted 11 and was wrong) |
| T023 | card colour = page colour | **41 of 47** | see below — it measured **1** first |
| T024 | `BorderSide` back on `cardTheme` | 1, named | "la tarjeta dibuja un borde de 1.0 px" |
| T025 | `AnchoDeLectura` from the wrapper | **21 of 21** screens stretch at 1400 px | the task predicted 16, research said 19 |
| T032 | accent on a decorative divider | **24**, named | see below — it measured **0** first |
| T033 | A1 moved one byte (`D8E6F0` → `D8E6F1`) | 2 | both ramp tests |
| T043 | the distance check in `_seJuntan` | 3, one named | "dice 8×50 por 2 series y declara 1200 m" |
| T044 | the name list from the line | 2 of 4 | |
| T045 | the **old** fixture, nothing to collapse | 3 of 4 | not the vacuous pass predicted — see below |
| T050 | `ExpansionTile` back | **5 of 5** | every dialog test |
| T052 | — | — | the instrument now judges C1 and C4 on 21 screens × 2 modes |

## The two controls that found the test broken, which is the point of having them

**T023 measured 1 of 47 before it measured 41.** The task text had warned
exactly this: "a control that fails on three screens out of twenty-one is reading
three screens". Two defects, stacked:

1. The per-screen check asserted the card matched the theme, not that it
   *differed from the page*. Equalising the two surfaces left it true.
2. It read `Card.color` and skipped the card when null — and null is the normal
   case, precisely because the colour comes from the theme. The `if` skipped
   **every** card on **every** screen. The block passed by looking at nothing.

Fixed by reading the `Material` that `Card` builds, where the colour is
resolved: the difference between checking what someone declared and checking what
is painted. Each screen now carries a vacuity guard that fails if no card was
examined.

**T032 measured 0.** I put the accent on a purely decorative 2 px divider and all
forty-nine tests passed, because `Container(color: …)` builds a `ColoredBox` and
the walk only looked at `DecoratedBox`. Covering it also surfaced two colours I
could not name — `surfaceContainer` in both modes, which is what the navigation
bar paints itself — probed rather than assumed, then added as the surface it is.

**T045 measured something else than predicted, and it is worth keeping.** The
task expected the test to "pass vacuously" against the old fixture. It fails, 3
of 4, because the positive assertions fail rather than pass on something that
does not exist. The half the task pointed at was real: a suite made only of
*negative* assertions — that the four old lines are gone — would have passed
whole against the old fixture and claimed this feature worked. That is why the
positive assertions go first, and why the fixture changed.
