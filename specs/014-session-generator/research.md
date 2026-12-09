# Phase 0 — Research: where every number comes from

**Three sources, and nothing else.** The written methodology (`docs/metodologia/`), the
coach's own `Macrociclo - Precompetitivo Agosto.xlsx`, and what he said on 2026-12-07. A
number that is in none of the three does not enter the engine; where the rule runs out, the
engine refuses instead of choosing.

---

## Q1 — Is the phase's intensity split a property of the session, the week, or the mesocycle?

**Decision: the mesocycle.**

**Rationale.** His own Accumulation is the evidence. The phase's envelope names A3 at 10%,
AT at 5% and Máx at 7%, and his four Accumulation weeks contain **no AT and no Máx at all**,
with A3 appearing once, in the last week, in a single session:

| | MC02 | MC03 | MC04 | MC05 |
|---|---|---|---|---|
| Vol/session | 1900 | 2000 | 2100 | 2000 |
| Zones | A1-A2 | A2 | A2 | A2, and A2-A3 in the last session |
| RPE | 2-3 | 3-4 | 3-4 | 3-4, and 3-5 in the last |

A split satisfied week by week could not produce that table, and a split satisfied session
by session — which is what the engine does now — could not produce any of its columns.

**Alternatives considered.** *Satisfied per week*: rejected, it makes every week alike and
forces Máx into an Accumulation that has none. *Satisfied per session*: rejected, it is the
current defect and the source of finding 6.

---

## Q2 — How do the weeks of a mesocycle progress?

**Decision: per phase, and the rule is the coach's.** Stated by him on 2026-12-07.

| Phase | Volume across the mesocycle | Intensity ceiling |
|---|---|---|
| Accumulation | rises 5%, 5%, then falls 5%, repeating | rises |
| Transformation | held | held |
| Realisation | falls (the taper) | held |

**Rationale.** The written methodology does not state this anywhere. It has the phase
envelopes (section 12), the technical share 50/30/20, the taper rule (section 250) and
Issurin's block durations, and stops. So the rule was read out of his macrocycle, shown to
him, and he stated it — which is principle I working as intended: his methodology is
normative, and where it was only practised, it got written down.

**Accumulation's falling week is the hardest of its mesocycle, not the softest.** It drops
5% of volume and is the only week that reaches the hardest band the phase admits. That is
counter-intuitive enough that it is worth a comment in the code: somebody will later read
"the week that pulls back" and try to soften it.

**Realisation's rule was already written.** Section 250: *"en la fase de Realización y en
semanas de competencia, el volumen por sesión puede descender por debajo del rango de la
categoría como parte de la puesta a punto. Este descenso debe ser deliberado, progresivo y
justificado en la entrega; nunca producto de un error de suma."* What he added on
2026-12-07 is that the **ceiling holds** while volume falls — which is what makes it a taper
and not a wind-down.

**One cell disagrees and is recorded, not resolved.** His Transformation runs
2100 · 2200 · 2200 · **2000** · 2200. His rule says volume is held. The rule is what gets
built; the dip is written down in the spec so the next reader does not think one of the two
is a mistake.

---

## Q3 — How long is a mesocycle?

**Decision: as long as its phase, which the app already proposes.**

**Rationale.** His correction on 2026-12-07: a mesocycle is not four weeks by decree; its
length follows from the competition date and from when the macrocycle was asked for.
`esqueletoParaMacrociclo` already proposes the skeleton from the competition date, and the
structure screen already warns when a phase falls outside Issurin's published ranges
(2-6 weeks accumulation, 2-4 transmutation, 8-15 days realisation) without suspending,
because swimming uses longer phases than the general literature.

A trial month is the four-week case of the rule and not the rule itself: a demo month is 28
days by its own definition (`diasDeUnMesDeDemostracion`), which is four microcycles.

**Consequence for the progression**: the three-up-one-down cycle **repeats**. A five-week
Accumulation rises, rises, rises, falls, rises — which is exactly what his Transformation
does across MC06-MC10, and the reason the fifth week is not a special case.

---

## Q4 — What does a session's role mean, and where does it come from?

**Decision: a role is the set of bands a session may hold, derived from the week's target
and the number of sessions in the week.**

**Rationale.** The constitution settles who decides: once the coach has confirmed the
structure, *"mesociclos, microciclos y sesiones se derivan por construcción: ahí no queda
criterio que delegar, y exigir cinco confirmaciones más sería pedirle que firme aritmética"*.
So roles are derived, not confirmed.

What they are derived **from** is the methodology's load-ordering rule, section 4 step 6:
*"no colocar fatiga metabólica alta antes de un trabajo de velocidad o técnica de calidad;
primero la calidad, luego la carga metabólica."* The rule is stated for both the session and
the microcycle; the engine applies it inside a session today and will now apply it across
the week.

**Alternatives considered.** *Ask the coach which day is hard*: rejected by the constitution
— and impossible for a demo month, where there is no coach to ask. *Spread the week's
target evenly across its sessions*: rejected, that is the current defect one level up.

---

## Q5 — Where does a session's description come from?

**Decision: from the series the session actually holds.**

**Rationale.** `_zonaDominante` picks the band with the most metres and `_objetivoFisiologico`
describes the session with it. The band with the most metres is almost always A1, because A1
is the biggest share of every phase — so a session with 1 500 m of A1 and 100 m of Máx is
described as *"muy baja intensidad"*. The quantity is right and the sentence is false.

The hardest band present is what changes what the swimmer must do, so the description names
it whatever its share. The same applies to `rpePrevisto`, which is computed the same way and
would otherwise promise an RPE the session does not ask for.

---

## Q6 — Where do the intervals come from?

**Decision: from the pace estimate the engine already has.**

**Rationale.** `Serie.tiempoSalida` has been modelled since feature 001 and the renderer
prints it when present — `renderizador.dart` reads it. The generator never sets it, which is
why generated series have no interval and his own hand-written ones do (`6×100 Nado Libre
A2 / 1'40"`).

`EstimacionDuracion` already estimates pace per category and is already declared as an
assumption inside every generated plan (*"Ritmo medio estimado por categoría"*). The
interval is that estimate plus the zone's rest, so it inherits the declaration instead of
needing a new one.

---

## Q7 — Should explanations be stored?

**Decision: no. Derived at read time.**

**Rationale.** FR-037: nothing already composed is rewritten. A demo month is born published
and immutable, and feature 013 promised the swimmer her month does not change by itself.
Storing explanations would mean either a migration over immutable documents or months that
never get them.

Derived costs nothing: everything an explanation says comes from the session that is already
on the device — its zone, its exercises, its phase, its accentuated component. It is
therefore also readable with no connection (FR-017) by construction rather than by caching.

**Consequence worth naming**: an explanation can improve for a month composed months ago,
without that month changing. The month is the same; what we can say about it got better.

---

## Q8 — Does the audit get stricter, looser, or neither?

**Decision: neither. It changes what it compares against.**

**Rationale.** `CriterioIntensidadesFase` evaluates one `Plan`, and a generated `Plan` is one
microcycle. Under Q1 and Q2, a correct first week of Accumulation is pure A1-A2 — Z3 at 0%
against an envelope asking 6-10%. The criterion would fail correct weeks, and a criterion
that fails correct work gets loosened by the next person who meets it. That is how a real
check becomes a rubber stamp.

So C03 compares a week against **that week's target** when the plan declares its position in
a mesocycle, and against the phase's envelope when it does not — a hand-written plan, or one
from the editor, keeps today's behaviour exactly.

What guarantees the envelope is still honoured is a **pure test over the targets**: for
every category, every phase and every mesocycle length the engine supports, the targets sum
into the published envelope. That is cheaper and stronger than auditing it per plan, because
it covers every mesocycle that could be generated rather than the ones that happen to be.
