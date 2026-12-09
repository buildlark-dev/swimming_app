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
stronger warm-up ending each; no generated session has more than a fifth of its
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
as principle III requires. **Each one below was measured by actually removing
the behaviour and counting the failures**, not by reasoning that it would fail.

| Control | Behaviour removed | Failures |
|---|---|---|
| T035 | the parser stops reading stretch lists | **31** |
| T036 | `repartoPorZona` ignores the stretches and reports the series zone | **35** |
| T037 | invariant S1 stops refusing stretches that do not tile the distance | **4** |
| T044 | the renderer stops writing the stretches, so the screen shows only the repetition | **2** |
| T055 | `distanciasTecnicas` stops following the pool length | **1** |
| T056 | the transfer cap is lifted | **2** |
| T063 | the strong ending stops asking whether the central block presses | **1** |
| T064 | `conLaZonaDeLosN` stops resolving a typed `N` | **4** |
| T027a | the session's description reads `serie.zona` again | **1** |
| T027b | the part's explanation asks the series instead of its stretches | **1** |
| T070 | the hard-band ending drops his 25 m and his one repetition | **1** |

**T055 measured zero the first time, and that was worth more than the number.**
It was written as "remove the pool-length rule and a 50 m pool gets 25 m
technique" — which cannot fail, because the general filter in
`como_se_escribe_una_serie.dart` already discards any distance that is not a
multiple of the length. What `distanciasTecnicas` actually decides is the short
pool: before this feature it asked for `[50, 25]` and the engine took the longest
that fit, so a drill ran two lengths. Re-aimed there, it measures 1.

That is the same lesson as `sinTrozosRepetidos` in feature 014: a control that
measures zero is not reassurance. It is a test pointed at somewhere the
behaviour was never decided.
