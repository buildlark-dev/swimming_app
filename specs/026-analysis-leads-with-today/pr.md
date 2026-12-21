# Análisis leads with today

## Measuring reversed the premise before a line was written

The spec said Análisis «currently leads with the oldest session of the plan»,
and that a plan of twelve sessions «buries today's behind eleven».

**Both were false, and the truth was worse.** Seeding past, today and future
against `leerAlNadador` with today = 2026-12-17 produced:

```
1. dentro-de-tres-meses
2. dentro-de-un-mes
3. dentro-de-tres-dias
4. HOY
5. hace-una-semana
6. hace-dos-semanas
7. sin-fecha
```

Análisis has ordered **descending by date** since feature 010 — commit `327e5ff`,
2026-11-11, `_deLaMasRecienteALaMasAntigua` — so it led with the session
**furthest in the future**. The spec's own checklist had flagged «a plain
reversal would satisfy the first sentence and fail the second» as a future
implementation risk. **It was the live state of the code.** The trap had already
been fallen into once, two features before anybody wrote it down.

On a real derived macrocycle this is not an edge: 42 sessions in 3 mesocycles,
all 42 dated. On day one today's session is row **42 of 42**; two weeks in, 36 of
42.

## Why it stayed green for six features

The blind spot was in two places and it was the same one. Both Análisis suites
seeded **only past dates** — 2, 4 and 6 November, against a today of the 10th and
a `hoyDePrueba` of the 20th. Descending and correct coincide only when everything
is in the past, and that was the only case anybody seeded.

**Thirteen UI tests cover that screen, and the order could have been reversed
end to end without one of them noticing.** That is how a defect on the first
screen of a phone survived from feature 010.

## Inherited assertions that moved

Opening the blind spot moved **three**, and all three are the adherence
denominator: `'1 de 3'` → `'1 de 5'` and `'0 de 3'` → `'0 de 5'`, in
`la_adherencia_se_lee_como_adherencia_test.dart` and
`lectura_de_un_nadador_test.dart`.

**They were different, not wrong** — the seed gained two sessions, and adherence
is read, never recalculated. Recorded that way in `research.md` rather than
dressed up as a finding.

## What was built

- **The shared rule gained a second door, not a second copy.** `queTocaDeEstas(List<Sesion>, DateTime)` holds the body; `queTocaHoy(Plan, DateTime)` delegates with `plan.sesiones`. Its only existing call site and every one of its tests passed untouched.
- **Four derived getters** on `LecturaDelNadador` — `laQueEncabeza`, `lasQueYaPasaron`, `lasQueVienen`, `lasSinFecha` — never stored fields, so the collapsed line's count cannot disagree with what it opens.
- **The marking** says *why* a session leads: `es-la-de-hoy-$id` or `es-la-proxima-$id`, mutually exclusive, never on a past or undated session.
- **The rest collapsed, counted and expandable**, on a plain `ExpansionTile` following `revisar_macrociclo.dart`. Absent, not empty, when there is nothing to hold.

## The measurement phase: eleven controls, eleven firing

Two needed a second attempt, and in both the first attempt was wrong rather than
the guard.

**Control 2 did not fire, and that was the finding.** Replacing the shared rule
with a date comparison written inside the reading left **all 2328 tests
passing** — because the copy was correct, and no behavioural test can tell a
faithful duplicate from the original. But that is exactly the defect FR-003
exists for: feature 009 was not paid for one of two rules being wrong on day one,
it was paid for there being two that diverged, and the Home saying «Hoy no hay
sesión» on a day she had one. **A duplicate that is right today is still a
duplicate.** SC-004 had asked a behavioural question about a structural
requirement.

So the guard FR-003 actually needs was written, reading the source the way this
project already does for the domain boundary (feature 001) and the theme
(feature 005). Writing it took two corrections, both from measuring: a search for
`SesionDeHoy(` flagged four innocent `switch` patterns, and
`SinSesionesPorDelante` flagged a file that returns it when there is no plan at
all. With the rule removed from the reading entirely, exactly one test falls.

**Control 11's first attempt measured nothing**: lowering an `ExpansionTile`'s
minimum height does not shrink a control whose height comes from its content. A
real shrink took it to 42.0 px and the guard caught it.

And **the V1 theme lock caught this feature's own implementation** within an hour
of it being written: the first version of the collapsed group hid its divider
with `Colors.transparent`. The precedent uses the tile plain. Following it
properly removed the literal.

## The other half of the finding

`lib/ui/nadador/mi_macrociclo.dart` already solves this for the swimmer, and says
so in its own header: «por eso la vista se abre **en el día de hoy** y no en la
semana uno (M19)». **Her screen opened at today. His never did.** Same shape as
feature 025's glossary: built, documented, and reaching only one of its two
readers.

## The hand walk found a twelfth control

Walked against seeded emulators with a macrocycle generated in the app — 39
sessions, signed and delivered. The ordering works: Análisis led with 18/12
marked «La próxima», the other 38 collapsed behind one line, and the group opened
from 21/12/2026 to **22/03/2027** — the row the screen used to lead with.

**Then the empty-group case found a defect of this feature.** With all 39
sessions shifted into the past, the collapsed line was correctly **absent** — not
«Otras 0 sesiones programadas» — but the leading session, dated 22 November,
carried the marking **«La próxima»**, on 17 December.

The contract forbids it in so many words, and a test for it existed. It passed,
**because it measures past sessions that do not lead** — and when the whole plan
is behind, the leading one is a past session. Third trap of `tasks.md` again: an
assertion conditioned on something the seed never produced, the same shape that
left feature 025's T038 hollow and this feature's own gate hollow on its first
attempt.

The marking had two states and the rule has three. Fixed with one more getter
derived from the same shared rule, a UI that asks about three cases, two tests
written before the fix, and control 12, which drops them when the third case is
removed.

**And one pre-existing finding, recorded and not touched**: a swimmer the coach
creates from «Nuevo perfil» never enters his own list. The write omits
`comunidadId` by design (feature 012 made membership server-written) and the list
filters on it — both right alone, and together the two screens disagree about
what makes a swimmer his, with no enrolment door anywhere in the coach's app.

## Numbers

| | Before | After |
|---|---|---|
| `flutter analyze` | clean | clean |
| `flutter test` | 3649 passing, 1 skipped | **3696 passing, 1 skipped** |
| Firestore rules | 284 of 284 | **284 of 284, untouched** |

🤖 Generated with [Claude Code](https://claude.com/claude-code)
