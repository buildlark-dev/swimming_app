# Implementation Plan: The session says what it means

**Branch**: `025-the-session-says-what-it-means` | **Date**: 2026-12-16 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/025-the-session-says-what-it-means/spec.md`

## Summary

Two halves of one object: the session as it is read.

**US1 corrects a number that is false.** The session view already groups
consecutive same-shape series into one line and lists the drills underneath —
that is the reading built in feature 014 and corrected in 016 — but the grouped
line keeps the **first series' repetition count** while standing for several.
Three series of `2×25` print as `2×25`. The fix is one field in
`lineasDe(Parte)` and the string that writes the line; nothing underneath moves,
because measuring showed every part's metres already equal the sum of its
series.

**US2 and US3 give the vocabulary somewhere to be asked about.** Reading the
code found that the house already exists and **nobody has ever written to it**:
`TerminoGlosario` and `Glosario(incorporados:)` have been there since feature
002, with rule R3 already saying that an unknown term is asked about rather than
assumed. What is missing is a way in. The feature adds that, and ships useful
with the table empty.

## Technical Context

**Language/Version**: Dart 3 / Flutter, as the rest of the project

**Primary Dependencies**: none new. Principle VII makes adding one need a named
problem in this plan, and this feature has none.

**Storage**: the clarified terms need to survive a restart and be readable with
no connection; which local store is a `/speckit-tasks` choice, not a design one.

**Testing**: `flutter test` for domain and widget; the Firestore rules suite is
untouched by this feature.

**Target Platform**: the PWA and the Pixel 7, as everywhere else.

**Project Type**: mobile/web app with a pure-Dart domain.

**Constraints**: visible vocabulary in Spanish; meanings readable offline; the
notation line must not wrap badly, which is why the drill shares go on the
second line the widget already has.

**Scale/Scope**: four files in `lib/` expected to change, one repository added,
and roughly four to seven term families depending on what the zones already
answer.

## Constitution Check

| Principle | Gate | Verdict |
|---|---|---|
| **I. Methodology as the norm** | nothing may invent or alter his notation | **Passes.** The line keeps his form and the 002's `Renderizador`. The correction makes it state the count it already stood for. |
| **II. Pure, verifiable domain** | the domain stays Dart with no UI | **Passes.** `lineasDe` stays in `lib/ui/` where the 001's architecture test keeps it; the repository interface goes in the domain and its implementation in `datos/`. |
| **III. Tests for the rules that reach the swimmer** | a rule she acts on needs a test | **Passes, and this is the point.** The count is the number she swims by. FR-001b gets a test that pairs the two numbers against each other. |
| **IV. The coach's judgement is not delegated** | the app must not author methodology | **Passes, and it is the hardest gate here.** No code path composes a definition. An unexplained term is named, never guessed — which is rule R3 restated. |
| **V. Athlete data: minimal, protected** | no identifiers where they do not belong | **Passes.** Meanings are about words. Nothing per-swimmer is stored, logged or shown. |
| **VI. Honest freemium** | nothing here gates or prices | **Not engaged.** |
| **VII. Vertical slices and simplicity** | one usable slice, no new dependency unjustified | **Passes.** US1 alone is a usable slice that needs nothing from him. No dependency is added. |
| **VIII. Internal load control** | | **Not engaged.** Nothing about volume or load changes. |

**No gate needed an exception.** The one that came closest is IV, and the way it
passes is the honest refusal: a feature that answers «not explained yet» is
inside the principle, and one that fills the gap with a plausible sentence is
not.

## Project Structure

```text
lib/
  dominio/
    notacion/glosario.dart          ← extended: a way in for clarified terms
    repositorios/repositorios.dart  ← RepositorioGlosario added
  datos/                            ← its local implementation
  ui/
    nadador/
      lineas_de_parte.dart          ← the false count, and the shares
      sesion_en_lectura.dart        ← the line's string, the key, asking

test/
  ui/nadador/                       ← grouping, the paired-numbers invariant, asking
  dominio/notacion/                 ← the glossary with terms in it
```

## How each story gets built

### US1 — the count (P1, and it ships alone)

1. `LineaDeParte.repeticiones` becomes the combined count. Safe arithmetically:
   `_seJuntan` forces every series in a run to share repetitions and distance,
   so `n × rep × dist` is the metres the line already holds.
2. The string in `_UnaLinea` writes each drill's share: `2: O. KICK  2: TEC L`.
3. The line gets a key, `linea-de-parte-$tipo-$i`. **Without it the regression
   test cannot be written** — asserting on a whole part's text cannot say which
   line claimed what, which is part of why this survived two features.
4. A run of one keeps reading byte for byte as today (L4).

### US2 — asking (P1)

5. `RepositorioGlosario`, and a `Glosario` actually built with what it returns.
   **This is the real build**, because the parameter has never had a caller.
6. A term in a session becomes askable, for **both readers**, unconditioned on
   `paraElEntrenador`.
7. Lookup routes by family — drill to the Biblioteca, intensity to the zone,
   implement and modifier to their enums, anything else to the clarified terms —
   and returns found, not-explained-yet, or not-a-term.

### US3 — the worklist (P3)

8. The terms appearing in sessions with no meaning, listed for him, with the
   «all explained» case said out loud rather than shown as an empty list.

**Order matters and is not arbitrary.** US1 first because it is a wrong number
in front of someone acting on it, it needs nothing from him, and it is the
cheapest. US2 second because it is the real construction. US3 last because US2
is already honest without it.

## How this avoids the tests that lie

Three shapes have burned this project, and each has a countermeasure here:

- **Measuring the label, not the behaviour.** Phase 10 of the 023 caught two.
  Controls are found by key or type, never by their text.
- **Checking a number against a fixture instead of its partner.** This is
  exactly how the false count survived. The FR-001b test asserts
  `repeticiones × distancia == metros` **on the line itself**. A fixture with
  the wrong number written in by hand passes, and did.
- **An assertion that quietly stopped existing.** The 024's T040 found a deleted
  FR-007 guard with the suite green. Hence the measurement phase below.

And the 017's rule: every UI test first asserts that what it is about to look at
exists.

## The measurement phase

Ten controls, in [quickstart.md](./quickstart.md), each removed with the named
test run. **Control 2 is predicted not to fire**, and that prediction is written
down in advance so nobody forces it: pairing the two numbers is what makes the
test real, and showing that the fixture version stays green is the argument.
Whatever happens gets recorded, including a prediction that turns out wrong —
the 024's T034 did, and the correction was written rather than smoothed.

## Complexity Tracking

| Thing | Why it is not simpler |
|---|---|
| A repository for the terms | The meanings must survive the screen closing and be readable at the poolside. Holding them in memory would repeat the 023's signature, which looked saved and was not. |
| A key on each line | The regression test cannot be written without one, and this defect lived through two features partly because no test could name a single line. |
| Routing across four homes instead of one table | Each family already has exactly one home and no term belongs to two. A fifth table would be the recurring defect; merging four working ones would be worse. |

## Post-design re-evaluation

Re-checked after writing the artifacts; **no gate changed, and nothing needed an
exception**.

The design got smaller than the spec implied, in one place and one only: US2's
storage was expected to be new and turns out to be an existing, empty house. The
work is a way in, not a structure.

It got **larger** in one place too, and that is worth saying: the spec treated
US1 as the cheap half. It is still the cheap half in lines of code, but it is
now the half with a correctness test that has to be written carefully, because
the obvious version of that test is the one that already passed while the number
was wrong.
