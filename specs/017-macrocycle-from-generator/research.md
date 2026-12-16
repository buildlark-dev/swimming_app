# Phase 0 — What the code already does, measured

**Feature**: 017, the macrocycle from the generator
**Date**: 2026-12-14

Nothing here is reasoned from the spec. Every line was read in the files it
names, and three of the findings change what this feature has to build.

---

## 1. His Q1 answer is already the behaviour. Only the saying is missing

**Decision**: leftover weeks go to accumulation.
**Finding**: they already do, and not by accident.

`esqueleto_propuesto.dart:193-211` counts backwards and gives each phase its cap
in turn:

- realización takes `_topeEnDias(FaseAtr.realizacion)`, or everything if that is
  all there is;
- transformación takes its own cap, or whatever is left if less;
- **accumulation takes the remainder**: `diasDeAcumulacion = resto - diasDeTransformacion`.

The block's own sentence already says it out loud — «es la base, y se queda con
lo que no es transformación ni afinación» (`esqueleto_propuesto.dart:253`).

**What this means for the plan**: FR-010 is **not** a change to the arithmetic.
It is one sentence on screen plus a test that locks the rule, so the day someone
changes the order of those three assignments, something fails. Building a new
distribution would replace a correct implementation with a second one.

**Rationale**: his answer and the code agree. Rewriting agreement is how a second
source of a fact gets created — the defect shape this project has now hit ten
times.

---

## 2. His Q2 answer is half built, and the half that is missing is the half he asked for

**Decision**: no fixed rule — the app names the shortfall and he picks.

**What exists** (`esqueleto_propuesto.dart:261-274`): after the blocks are built,
each one that does not fit the published window produces a warning naming
Issurin's range, the section 12 note, the 14-week reference macrocycle, and
ending «Se avisa y decide usted». The posture he asked for is already the
project's posture.

**What does not exist**: the warnings are **per block and after the fact**. A run-up
of five weeks when the phases ask for eight produces several warnings about
individual blocks being short. It never says *there are five weeks and the phases
ask for eight*, and it offers no way out — the coach is left to infer the total
from three separate complaints.

**What this means for the plan**: US2's real work is a **shortfall statement**
(how many weeks there are, how many are asked for) and the three ways out as
explicit choices, per FR-011. The per-block warnings stay as they are; they
answer a different question and removing them would lose Issurin's ranges.

---

## 3. A macrocycle "in flight" cannot be read with what exists

This is the finding that most changes the shape of US3/FR-018.

`RepositorioMacrociclos` (`repositorios.dart:105-140`) offers:

- `deNadador(nadadorId)` — **delivered only**, and its doc says why in full: the
  Firestore rule demands «entregado» as part of the query, and a query that does
  not say it «no se puede demostrar contra la regla y el servidor la rechaza
  entera». It then says plainly: «Si algún día el entrenador necesita ver los
  borradores de un nadador, eso es otra pregunta y lleva otro método: dejar que
  esta los devuelva volvería a romper la pantalla de la nadadora.»
- `macrocicloPorNadador()` — one query for the whole list, **coach-side**, and its
  doc says «Si un nadador tuviera más de uno, gana el de la competencia más
  próxima».

**Two consequences, both of which the plan must carry:**

1. **FR-018 cannot be built on `deNadador`.** A macrocycle the coach started and
   has not delivered is exactly the case FR-018 is about, and that method cannot
   see it. Widening it is forbidden in writing by the comment above. So either a
   new coach-side method is added, with its Firestore rule and its rules test, or
   FR-018 is honestly scoped to what `macrocicloPorNadador` can see.
2. **"One per swimmer" is a new constraint, not a restatement.** The existing code
   *tolerates* several and resolves the ambiguity by nearest competition. His Q3
   answer narrows that. The tie-break must stay as a safety net for data that
   already exists, and the plan must not describe it as redundant.

---

## 4. The two doors do not speak the same language

The central integration problem, and it is not cosmetic.

- `derivarMacrociclo` (`derivar_macrociclo.dart:166-173`) requires `Nadador ficha`.
- `PantallaEstructura` (`estructura.dart:47-86`) requires `Nadador ficha`, and
  derives its suggestions from it: `sugerenciasDesdeLaFicha(widget.ficha)` reads
  `ficha.pruebaObjetivo` and `ficha.marcas` (`sugerencias.dart:48-62`).
- The generator's request is a `PeticionGeneracion` (`pantalla_peticion.dart:112`)
  — category, target style, target event, pool length, session length, available
  days, diagnosis, injuries — and **it names no swimmer**.

So "carry what he already typed" (FR-004) is not a matter of passing values
along: the destination wants a different thing entirely. And
`faltasParaElMacrociclo` (`esqueleto_propuesto.dart:367`) refuses to proceed
without `estiloObjetivo` and `pruebaObjetivo` **on the record**, which a
generation request does not write.

**Decision**: asking for a macrocycle from the generator **names a swimmer**, and
what travels is the request's values pre-filling the structure screen's inputs,
not a synthesised record.

**Alternative rejected**: building a throwaway `Nadador` out of the request so the
existing call sites compile. It would put a swimmer-shaped object with no swimmer
behind it through `faltasParaElMacrociclo`, which exists precisely to stop a
macrocycle being derived for someone the coach has not modelled — principle IV's
steps 2 and 3. It would also be the eleventh instance of this project's recurring
defect: a second source of "who this plan is for".

---

## 5. The sub-tab strip is full, and that is measured

`contenidos.dart:515-558` carries the arithmetic: four segments ask 331 px of
text on a Pixel 7's 380, `SegmentedButton` adds its own padding and per-segment
minimum on top, and the 013 quickstart walk found «Demostración» clipped even
after the icons came off. The comment names it «la cuarta vez que este proyecto
se equivoca midiendo así».

`BarraDesplazable` was built in response: it does not try to make it fit, it makes
visible that there is more.

**Decision**: the span choice goes **inside the Generador tab**, as a control in
the request form, not as a fifth segment. A fifth segment would push a strip that
already does not fit further past the edge, on the one screen where the 018 walk
measured that a clipped segment is invisible on open.

**This also settles SC-007 without new work**: nothing is added to the strip, so
nothing new can be clipped. The success criterion is met by not doing the thing
that would break it, and the test is that the strip still has four segments.

---

## 6. The derivation already marks how it was generated

`derivarMacrociclo` returns a `ResultadoDerivacion` carrying `supuestos`,
`vacios` and `avisos`, and `guardarElMacrociclo` (`guardar_macrociclo.dart:55`)
persists drafts through `guardarBorrador`. FR-005 needs no new machinery: what is
derived from the generator's door is the same object, born the same way.

**What must be tested** is that it is *still* true through the new door — the
measurement is removing the mark and watching a test fail, not reading the code.

---

## 7. Deleting a mesocycle is still not built

Confirmed on the current tree: the 018 walk's finding stands. FR-015's sentence
is therefore load-bearing and not decoration, and it has an expiry condition
written into the spec — «for as long as that remains true». A test that asserts
the sentence must fail the day deletion is built, so the sentence cannot outlive
its truth.

---

## What Phase 0 changes about the size of this feature

| Area | Looked like | Measured as |
|---|---|---|
| FR-010, leftover weeks | New distribution rule | One sentence + a lock on existing, correct arithmetic |
| FR-011, short run-up | New warning system | Shortfall statement + three choices; per-block warnings already exist |
| FR-018, one in flight | A check | **A repository method that does not exist**, with its Firestore rule and rules test |
| FR-004, carrying values | Passing a request along | Naming a swimmer; the two doors want different objects |
| SC-007, the phone strip | A layout task | Met by not adding a fifth segment |

Two of the five shrank. One grew, and it is the one that touches the security
rules.
