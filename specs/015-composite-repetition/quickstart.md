# Quickstart — validating the composite repetition

**Feature**: `015-composite-repetition`

Five checks, in the order they stop being able to lie to you.

## 0. Prerequisites

```powershell
flutter pub get
```

The real Library is loaded from `assets/biblioteca/ejercicios.json` by
`cargarBibliotecaReal()` in `test/dominio/notacion/ayuda_pruebas.dart`. No
fixture stands in for it: feature 002's FR-004 is about the Library's own
spelling, so a test Library would test nothing.

## 1. His three lines survive the round trip

```powershell
flutter test test/dominio/notacion/
```

Reads each line from `contracts/notacion-tramos.md`, renders it, reads it again,
and compares. **Expected**: `6x50 L (25 ROZAR SUPERFICIE + 25N)` comes back with
its drill, and `4x50 (35N + 15A3)` comes back with 35 metres that are not A3.

## 2. The numbers tell the truth

```powershell
flutter test test/dominio/calculo/ test/dominio/auditoria/
```

**Expected**: a plan holding `4x50 (25A3 + 25A1)` reports 100 m of A3 and 100 m
of A1. Count it by hand once — four repetitions, 25 m each per zone — and the
aggregation must agree exactly, not approximately.

## 3. Nothing composed before this changed

```powershell
flutter test test/datos/ test/dominio/demostracion/
```

**Expected**: every plan and demo month that existed before this feature renders
byte-identically and audits identically. A demo month is born published and
feature 013 promised the swimmer it does not change by itself, so a diff here is
a broken promise, not a test to update.

## 4. The generator uses them in two places and not a third

```powershell
flutter test test/dominio/generacion/
```

**Expected**: generated sessions contain transfer repetitions and at most one
stronger warm-up ending each; no generated session has more than half its
technical metres written as transfers; the zone distribution still matches the
phase within tolerance, counting each stretch in its own band.

## 5. The swimmer can read it

```powershell
flutter test test/ui/nadador/
```

**Expected**: each stretch's distance, effort in words and exercise are present,
in swum order, with one rest for the whole repetition and none between stretches.

## The whole thing

```powershell
flutter analyze; if ($?) { flutter test }
```

## Measuring the controls

Every behaviour above needs a control that fails when the behaviour is removed,
as principle III requires. The three that matter most:

- Remove the stretch list from the parser → his first line must lose its drill
  and the other two must report 200 m of A3. This is the defect measured on
  2026-12-09; if the control passes anyway, the test is not reading the parser.
- Make the aggregation read `serie.zona` again → the zone distribution must
  over-report the first zone of every composite.
- Remove invariant S1 → a series whose stretches do not sum must be constructible,
  and then `metros` lies.
