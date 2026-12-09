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
