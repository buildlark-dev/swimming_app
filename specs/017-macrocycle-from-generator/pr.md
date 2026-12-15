# The macrocycle from the generator

The generator could only ever be asked for one to seven days. Asking for a
whole macrocycle meant leaving it, finding the swimmer in another list and
starting again from her record. This adds the door. **It adds no engine**: the
structure screen, the skeleton and the derivation are feature 009's, unchanged,
and this feature reaches them from one more place.

## What it does

A span control inside the `Generar` tab — not a fifth sub-tab, see below — with
two values: a few days (what it always did) or the macrocycle. Choosing the
macrocycle shows the swimmers, and asking takes the duration, the pool and the
training days already filled in on the form straight to the structure screen.
One confirmation derives everything, as principle IV requires of deterministic
generation.

**What the generator carries, and what it must not.** It carries facts about
the week: duration, pool, which days. It does **not** carry `modeloDeLaPrueba`
or `modeloDelNadador`: those are steps 2 and 3 of section 4, they are the
coach's, and the control for this is the one that matters most here — filling
them from the request fails two assertions by name.

## The three questions he answered, and where each lives

- **Leftover weeks go to accumulation** (FR-010). Already the behaviour; the
  screen now says so where he can read it.
- **No fixed rule for a short run-up** (FR-011). The app names both numbers —
  «Hay 3 semanas y las fases piden 5» — offers three ways out with what each
  costs, pre-selects none, and **forgets the answer when the date changes**. He
  decides every time.
- **Replacing an existing macrocycle is offered, never assumed** (FR-018). The
  offer names what is being replaced and when it started. Declining changes
  nothing.

## What the measurements changed

**FR-014 could not be kept as written.** It asked the screen to say how many
sessions it is about to create; the test compared that against what the
derivation produced and they did not match — **42 promised, 39 created**. So
the sentence says «hasta 42» and the test fixes what can honestly be fixed:
created never exceeds promised, and the word «hasta» is in the text. A figure
that does not come true is worse than no figure, because that is what he
decides with. That a derived week silently produces nothing is a finding for
the derivation, recorded in the roadmap rather than fixed here under cover of
another task.

**The plan's "critical path" was not there.** Phase 0 concluded that the
replace offer needed a new repository method and a loosened Firestore rule, and
called those tasks the only ones touching security. That was wrong, and reading
the other implementation rather than one method's docs is what showed it:
`macrocicloPorNadador()` already reads drafts coach-side, and the rule already
allows it with no state condition on the coach's branch. **This feature changed
no Firestore rule and added no repository method.** The rules suite stands at
**279 of 279**, untouched.

**The span is not a fifth sub-tab, and the phone proves why.** The strip is
already 331 px of text against 380 on a Pixel 7. The walk confirmed it: the
phone shows three of the four segments, with «Demostración» off-screen.

## The controls

Eleven declared. **Seven observed failing; four not, and all four are named**
in the audit in `tasks.md` — T018 and T025 because the behaviour is guaranteed
somewhere stronger than where the control pointed, T042 because the UI offers
no path to the case (verified by hand in the walk instead), and T006 because
its prediction about when the field becomes load-bearing was wrong. The
sharpest of the seven is T036: removing the total shortfall statement failed
four new tests while all nine of the existing per-block warning tests kept
passing, which is what proves the two are different assertions rather than one
restated.

## What the walk found and this PR does not fix

Three things, in `docs/recorridos/2026-12-15-el-macrociclo-desde-el-generador.md`
and the roadmap. Two are 017's and small — an incomplete record is discovered
after asking rather than when the list is painted, and the floating button
covers a name in that list. One is the derivation's missing week. They are
written down rather than fixed because which of them is worth a commit is his
call, not this PR's.

## And one of his own findings, fixed here

He walked the feature himself on 2026-12-15 and reported nine things. **One is
this feature's and it is fixed in this branch**; the other eight belong to a
new corrections batch because they touch onboarding, the consent gate, the plan
lifecycle and the swimmer's screen — four earlier features. All nine are
written down in his words first, with what each one turned out to be, in
`docs/recorridos/2026-12-15-los-nueve-hallazgos-del-entrenador.md`.

His words for the one fixed here:

> Al tratar de generar macrociclo como entrenador, arroja error de que falta
> prueba y estilo objetivo, cuando si están puestas en el generador.

He was right twice over. `faltasParaElMacrociclo` demanded the target style and
event **on the record**; the generator asks for both in its own form and keeps
them in `PeticionGeneracion`. One door read one object and the other read the
other. And behind that sat a disagreement older than this feature: for plans
the style **comes from the request**, measured in
`el_estilo_sale_de_la_peticion_test.dart`; for macrocycles it came from the
record.

The overlay fills **only what the record lacks** — if the record carries a
style or an event, the record wins. Being told something is missing that is not
is what he reported; overwriting a record he filled on purpose is a different
decision and it is his.

**`modeloDeLaPrueba` and `modeloDelNadador` keep coming from the raw record.**
Widening the overlay that far would have made the existing constitutional test
pass over the top of itself, and that test is not softened to fit a fix.

### The control that caught a test of mine

Four controls on this one; three fired. The fourth did not, and that is worth
recording: my own constitutional half was passing with **zero text fields on
screen**, because both models live behind the competition date and the test
never set one. It passed for lack of anything to find — the same shape as T042
earlier in this feature. Fixed with a date **and** an assertion that the fields
exist at all; it then fired on the sabotage as designed.

A test that passes because it found nothing is indistinguishable, from the
outside, from one that passes because the code is right. That is the whole
reason controls are measured here rather than reasoned about.

## Numbers

| | Before | After |
|---|---|---|
| Dart tests | 3423 passing, 1 skipped | **3479 passing, 1 skipped** |
| `flutter analyze` | clean | clean |
| Firestore rules | 279 passing | **279 passing**, no rule changed |

The 56 new tests are accounted for one group at a time in `tasks.md` — 51 for
the feature and 5 for A4; a jump nobody can explain is tests that measure
nothing.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
