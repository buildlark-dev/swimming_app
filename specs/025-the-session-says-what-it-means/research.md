# Phase 0 — what reading the code changed about this plan

**Feature**: 025, the session says what it means
**Date**: 2026-12-16
**Method**: read the code before designing anything, and measure rather than
reason. Twice now that has changed what gets built — finding 10 of the 023, and
finding 2 of this one.

---

## Decision 1 — the false count is four characters, and the fix must not move

**Decision**: correct `LineaDeParte.repeticiones` in
`lib/ui/nadador/lineas_de_parte.dart` to the combined count, and change the
string in `_UnaLinea` of `lib/ui/nadador/sesion_en_lectura.dart` to carry each
drill's share. Nothing else moves.

**What is there today.** `lineasDe(Parte)` is a pure function that walks a part
and collapses runs of consecutive series that share repetitions, distance and
zone, and are both technical. For each run it builds:

```dart
repeticiones: primera.repeticiones,        // ← the first series' count
metros: tirada.fold(0, (s, x) => s + x.metros),   // ← the true sum
```

And the widget writes `'${linea.repeticiones}×${linea.distancia} …'`.

**So the line contradicts itself by construction.** Three series of `4×25` give
`repeticiones = 4` and `metros = 300`, and `4 × 25` is 100. The file's own
comment on `metros` says «la suma de verdad, no `repeticiones × distancia ×
cuántas`» — it knew the two were different numbers and documented the
difference instead of reconciling it.

**Why the combined count is arithmetically safe.** All series in a run have the
same `repeticiones` and `distancia`, because that is what `_seJuntan` requires.
So for a run of `n` series, `metros = n × rep × dist`, and the combined count
`n × rep` times `dist` is the same number. **The corrected line cannot disagree
with its own metres**, and that identity is what FR-001b pins down.

**Rationale**: the arithmetic underneath is sound — measured across Iniciación,
Precompetitivo/Acumulación and Precompetitivo/Transformación, every part's
metres equal the sum of its series — so nothing in the domain, the generator or
a stored plan needs touching.

**Alternatives considered and rejected**:

- *Collapse in the generator.* The file says why, and it is still right:
  collapsing in the domain would lose the Biblioteca's exact names, which FR-004
  of the 002 requires character by character.
- *Move `lineasDe` to `lib/dominio/`.* An architecture test from the 001 keeps
  presentation out of the domain, and this is presentation.
- *Show the metres on each line instead of fixing the count.* It would make the
  part add up while leaving a repetition count nobody can act on. The number she
  swims by is the count.

## Decision 2 — his notation, and where the shares go

**Decision**: follow his form, `6x25 (2: O.KICK 2: Tec L 2: BAND)`, and keep the
shares on the second line the widget already has, not inside the first.

**Rationale**: `_UnaLinea` already writes two lines in one `SelectableText` —
the notation, then `nombres.join(' · ')`. The 016 settled that shape against a
real constraint: two stacked `SelectableText`s are two touch targets and each
would need 48 px, making a collapsed line taller than the four lines it
replaced. Putting the shares into the existing second line changes
`' · '`-joined names into `'2: O.KICK 2: TEC L 2: BAND'` and costs nothing
structurally.

**Alternatives considered**: putting the whole thing on one line, exactly as he
typed it. Rejected on width — his example has three drills; the measured
Precompetitivo part has three per run and a part could have six, and the
notation line is the one place the 016 said must not wrap badly.

## Decision 3 — the meanings already have a house, and nobody writes to it

**This is the finding of Phase 0, and it changes what US2 costs.**

`lib/dominio/notacion/glosario.dart` has had, since feature 002:

```dart
class TerminoGlosario {
  final String termino;
  final String definicion;
  final DateTime fechaIncorporacion;
}

Glosario({List<TerminoGlosario> incorporados = const []})
```

and a header that states rule R3: «Un término ausente del glosario y de la
Biblioteca se trata como desconocido: se pregunta, no se supone. El entrenador
puede incorporar términos aclarados, que quedan registrados con su fecha.»

**R3 is FR-006, written years of features earlier for the parser instead of the
reader.** The spec's requirement that an unexplained term be named rather than
guessed is not a new rule; it is the rule this project already runs on.

**And then the measurement.** Searching every `.dart` under `lib/` and `test/`
for `incorporados`, outside the file that declares it:

```text
(no matches)
```

**Nobody ever passes it.** The parameter exists, defaults to empty, and no
repository, no screen and no test writes a single term into it. It is this
project's recurring defect in its quietest form — a house nobody writes to —
and it is why US2 is not pure wiring: the shape is there, the way in is not.

**Decision**: extend that house rather than build a fifth. Terms get a
repository so the coach's clarifications persist and are readable offline; the
`Glosario` keeps being the one place that answers «what does this term mean».

**Alternatives considered and rejected**:

- *A new catalogue of meanings beside the Glosario.* Five houses where four
  already carve up the vocabulary cleanly. FR-008 exists to forbid exactly this.
- *Write the meanings into the Biblioteca's `descripcion`.* That field is how a
  drill **is done**, which the spec is explicit is not the same thing, and
  overwriting it would destroy what it holds.

## Decision 4 — the four sources, and which term belongs to which

Four families of term appear in a session, and each already has exactly one
home. **Which means FR-008 is satisfied by routing, not by merging.**

| Family | Where it lives | What it already has | What is missing |
|---|---|---|---|
| Drill name (`FLECHA`) | `Ejercicio` in `lib/dominio/biblioteca/ejercicio.dart` | `descripcion` (how it is done), `errorQueCorrige` | the meaning of the word |
| Intensity (`A1`, `A2`) | `ZonaTid` in `lib/dominio/metodologia/zonas.dart` | `descripcion` per zone, all seven | arguably nothing — see below |
| Implement (`AL`, `CAUCHO`) | `Implemento` in `lib/dominio/entidades/serie.dart` | `abreviatura`, `nombre` | the meaning |
| Modifier (`UW`, `Hyp`) | `Modificador`, same file | `abreviatura`, `nombre` | the meaning |

**What exists today is the label expanded**: `CAUCHO` becomes «Banda elástica»,
`UW` becomes «Subacuático», `Hyp` becomes «Hipóxico». That is precisely what the
spec says is not enough — «aunque se explique cómo se hace no sabe qué dice la
palabra». Knowing that `CAUCHO` means «banda elástica» does not tell a beginner
what a band is tied to or what it is for.

**The zones may already be answered**, and this must be checked against the
screen rather than assumed: the session already prints «A1: suave (1-2 de 10),
descansa 15°» beneath a part, and `ZonaTid.descripcion` holds a real sentence
for each of the seven. If that is already a meaning in his sense, intensities
need routing, not writing — and the measurement phase has to establish which,
because the difference is whether he has seven fewer things to write.

## Decision 5 — how this ships before he has written a single meaning

**Decision**: the feature is complete and useful with the meanings table empty,
and that is a requirement rather than a consolation.

Principle IV reserves methodology for him, and a definition invented by the app
is methodology invented by the app. Feature 018 already hit this wall: its
finding 10 stalled on him classifying some seventy Biblioteca exercises.

So the order of value is:

1. **US1 ships alone and fixes a wrong number.** It needs nothing from him.
2. **US2 ships with an empty table** and answers every term honestly by name —
   «this one is not explained yet» — which is more than today, where asking is
   not possible at all.
3. **US3 turns the emptiness into his worklist**, so the gap is a list he works
   through rather than something a swimmer finds.

**A feature that only works after he writes seventy definitions cannot be
delivered.** This one works on the day it merges and improves every time he
writes one.

## Decision 6 — both readers, and four places

Feature 024 gave the session view a `paraElEntrenador` flag and three pieces
shown only to the swimmer. He decided on 2026-12-16 that asking what a term
means is **not** one of them: both readers get it, unconditioned.

That also means the same session opens from four places — her screen, the
macrocycle under review, the plan screen, the request queue — so both halves
land in all four. **US1 matters most in the two he reads before signing**: a
count that understates by three is a count he approves.

**Consequence for the tests**: the grouping fix is tested where `lineasDe` lives
and in one screen; it does not need four screen tests, because all four render
the same widget. But at least one test must prove the coach's path shows the
corrected line, or the claim «in all four» rests on reading the code.

---

## Baseline measured, 2026-12-16

Before any change on this branch:

| | |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 3602 passing, 1 skipped |
| `cd firebase; npm test` | 284 of 284 |

This feature changes no Firestore rule. **If the rules count moves, something
happened that nobody asked for**: stop and find out what, rather than record the
new number.

## How controls get measured in this feature

Not reasoned — removed. Each control is taken out, the named test is run, and
what falls is written down. A control that does not fire is reported **NOT
MEASURED with its reason**, never ticked quietly. The 024 is why this is a phase
of its own: one of its ten did not fire, and the reason was that an assertion
had been deleted along with a test file, leaving a stated requirement with no
guard at all and the suite green.

**Two shapes of bad test this feature must avoid**, both caught on this project
before:

- *Measuring the label instead of the behaviour.* Phase 10 of the 023 caught two:
  one found the sign button by the text «Aprobar» and passed with the lock
  removed, because while signing it says «Firmando…». Controls here are found by
  key or by type.
- *Checking a number against a fixture instead of against its partner.* This is
  how the false count survived two features. The FR-001b test must assert
  `repeticiones × distancia == metros` **on the line itself** — a fixture with
  the wrong number hand-written into it would pass, and did.

And the rule from the 017: every UI test first asserts that the thing it is
about to look at exists.

## Baseline and the gate, 2026-12-17

Before any change on this branch:

| | Expected | Measured |
|---|---|---|
| `flutter analyze` | clean | clean |
| `flutter test` | 3602 passing, 1 skipped | 3602 passing, 1 skipped |
| `cd firebase; npm test` | 284 of 284 | 284 of 284 |

### The gate (T003) — the defect reproduces exactly where the plan said

`test/ui/nadador/las_lineas_suman_lo_que_la_parte_dice_test.dart`, run before
touching a line of production code:

```text
Iniciación: cada parte suma lo que declara [E]
  Expected: <250>
    Actual: <150>
  La parte inicial declara 250 m y sus 2 líneas dicen 150 m.

Precompetitivo/Acumulación: cada parte suma lo que declara [E]
  Expected: <800>
    Actual: <500>
  La parte inicial declara 800 m y sus 4 líneas dicen 500 m.
```

**Both numbers are the ones predicted in the plan**, from reading the code and
from the walk of the 024 against the emulators. The third case,
Precompetitivo/Transformación, also fails. The gate is satisfied: the defect is
where this plan says it is, and the work can proceed.

Note what the failure message says about the Iniciación case: **two** lines, not
four. The three `2×25` were already collapsed into one line — the grouping he
asked for exists and has existed since the 014. What it never did was say how
many repetitions it stood for.

## T016 — the zones, measured by looking

**First, a correction to decision 4 above.** It named `ZonaTid.descripcion` as
the home of the intensities. Wrong class: `ZonaTid` is the three-zone TID model
(Z1, Z2, Z3). **The seven intensities are `Zona`**, and each carries *two*
fields, not one — `nombre` and `descripcion` — plus an RPE band.

Printed, all seven:

| | `nombre` | `descripcion` |
|---|---|---|
| A1 | Aeróbico regenerativo / técnico | Técnica y drills a muy baja intensidad; recuperación |
| A2 | Aeróbico extensivo | Volumen continuo, base aeróbica, cuenta de brazadas |
| A3 | Aeróbico intensivo | Aeróbico algo duro a duro, a frecuencia cardíaca baja |
| AT | Umbral anaeróbico | Máximo ritmo sostenible (~ritmo 2000); splits parejos |
| Máx | Resistencia intensiva | ~ritmo 400 en esfuerzos largos con descanso medio-bajo |
| Velocidad | Alta intensidad | ~ritmo 200 o más rápido, en repeticiones de 25 a 100 m |
| Explosivo | Explosivo | ~10 a 20 m a velocidad muy alta, con descanso pasivo largo |

### Verdict: the intensities are answered. Seven fewer things for him to write.

These are **meanings, not expanded labels**. «A1» expanded is «Aeróbico
regenerativo / técnico», and that alone would be the thing the spec says is not
enough. But the second field says what the intensity *is* — how hard, what it is
for, what it feels like in RPE terms. That is what FR-005 asks for.

So the intensities need **routing, not writing**: the lookup reads what is
already there. He writes nothing for these seven.

### But one thing the measurement found, and it is not solved here

**Some of those descriptions use vocabulary a beginner would also have to ask
about.** «~ritmo 2000», «splits parejos», «cuenta de brazadas», «~ritmo 400» are
his vocabulary, not a newcomer's. A swimmer who asks what AT means is told
«máximo ritmo sostenible (~ritmo 2000); splits parejos» and may be no better off.

This is **not** a reason to rewrite his descriptions — that would be the app
authoring methodology, which principle IV forbids and which FR-006 exists to
prevent. It is recorded here as what it is: a second layer of terms that the
US3 worklist will surface the day he looks at it, and a decision for him, not
for this feature.

**What it does mean for US2's scope**: the drill names, implements and modifiers
are where the gap really is. The intensities arrive already answered.

## What measuring produced, 2026-12-17

Ten controls, each removed and the named test run. **Nine fire. One is reported
NOT MEASURED**, and it was predicted in advance that it would not fire.

| # | Control | Removed | Result |
|---|---|---|---|
| T032 | The combined count | restored `primera.repeticiones` | **FIRES** — 11 tests fell |
| T033 | The two numbers checked against each other | rewrote the assertion against fixtures, then restored the false count | **NOT MEASURED** — see below |
| T034 | Each drill's share | joined the names with `·` again | **FIRES** — 3 fell |
| T035 | L4, a run of one carries no list | dropped the `tirada.length > 1` guard | **FIRES** — 3 fell |
| T036 | Different distances never group | let `_seJuntan` ignore distance | **FIRES** — 4 fell |
| T037 | Only adjacent series group | gathered same-shape series across the whole part | **FIRES** — 1 fell |
| T038 | The composite repetition is not flattened | `esCompuesta => false` | **FIRES, but only after a test was fixed** — see below |
| T039 | A term can be asked about | removed the `que-significa-$termino` key | **FIRES** — 7 fell |
| T040 | The app never composes a definition | returned a composed sentence for an implement | **FIRES** — 2 fell |
| T041 | Both readers can ask | conditioned the vocabulary on `paraElEntrenador` | **FIRES** — exactly 1 fell, the coach-side test |

### T033 — NOT MEASURED, and the prediction held exactly

The task was written in advance saying this one would not fire, so that whoever
ran it would not manufacture a failure. It did not fire.

The FR-001b assertion was rewritten the way it would ordinarily be written —
each number against a figure typed into the test:

```dart
expect(linea.repeticiones, 2);
expect(linea.distancia, 25);
expect(linea.metros, 150);
```

…and the false count was restored in `lineasDe`. Result:

```text
00:00 +1: All tests passed!
```

**Green, with the defect back in.** That is the whole argument for pairing the
two numbers against each other: a fixture carries whatever figure the person
writing it believed, and in 2014's and 2016's case that figure was the wrong
one. Reported NOT MEASURED because nothing fell, with the reason being the
finding rather than a gap.

This is not hypothetical. Two assertions exactly of this shape were in the repo,
green, and are quoted in the US1 commit: `expect(lineas.single.repeticiones, 8)`
for four series of 8×50, and `expect(linea.metros, repeticiones * distancia *
nombres.length)` — the contradiction written down as if it were the rule.

### T038 — the measurement found a weakness in a test written this week

The first run did not fire: setting `esCompuesta => false` left everything
green. The reason was not the code. The test read:

```dart
if (serie.esCompuesta) {
  expect(serie.tramos, hasLength(2));
}
```

**The assertion was gated on the very thing it was guarding**, so switching that
thing off made it pass vacuously. It is the same shape as the 024's T040 — a
stated requirement with no real guard and a green suite — found this time in a
test written two hours earlier rather than one inherited.

Rewritten without the `if`: find the composite series by its stretches, assert
it is there, assert its stretches survive, assert `esCompuesta` is true. The
control then fires.

**Two features in a row, the measurement phase has found a missing or vacuous
assertion that nothing else would have caught.** That is the argument for it
being a phase rather than polish.

### T040 is the principle IV control

Making the lookup compose «Un implemento llamado Banda elástica» for an
unexplained term fells two tests, one of them the explicit one that walks five
terms and asserts none of them comes back with a meaning nobody wrote. A
definition invented by the app is methodology invented by the app.
