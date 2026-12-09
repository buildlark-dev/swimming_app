# Feature Specification: The session generator

**Feature Branch**: `014-session-generator`

**Created**: 2026-12-07

**Status**: Draft

**Input**: Coach's findings 4, 5, 6 and 7 from the PWA walk of 2026-12-07, plus the two causes located in the code during that walk.

## Why this feature exists

The generator is the core of the product: it is what turns a structure the coach signed into something a swimmer can get into the water and do. Right now what comes out contradicts itself.

A stranger opens her trial month, picks "Un mes de técnica", and reads a session the app itself describes as *"Técnica y drills a muy baja intensidad; recuperación · Fase Acumulación"*. Inside that session are `25 Nado Libre (Máx)` and `25 Nado Espalda (Máx)` — sprints at RPE 7–10. The description and the content are talking about two different workouts, and the one that is lying is the description.

In the coach's words: *"El generador de planes no genera planes coherentes ni entendibles. Si una persona lee lo que arroja de una deja la app."*

Two causes were located during the walk, and this feature exists to remove them:

1. **The phase's intensity distribution is applied to every session instead of to the block.** The Accumulation split — A1 55% · A2 23% · A3 10% · AT 5% · Máx 7% — is a property of the *microcycle*. Applying it inside each session makes every session of the week identical and puts maximal-intensity work inside a session whose declared purpose is low-intensity technique. A real week has sessions that are pure A1 and sessions that carry the hard work; the *week* is what adds up to the split.
2. **The session is described by its dominant zone, not by what it contains.** A session is named from whichever zone has the most metres — "A1, muy baja intensidad" — while the session also holds Máx. The label is computed from a part of the truth and presented as the whole of it.

A third gap is about reading rather than arithmetic: today a session is delivered as notation (`7x25 FLECHA (Libre) (A1)`) and nothing else. A swimmer who has never been coached cannot tell what that is for.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A week whose intensity adds up, and no session that contradicts its phase (Priority: P1)

A swimmer opens any session of a generated microcycle. What is in the water matches what the session is for: a technique-and-recovery session contains low-intensity work only, and the harder work lives in the sessions meant to carry it. Across the whole week, the intensity distribution is the one the phase prescribes.

**Why this priority**: This is the difference between output that can be swum and output that cannot. Everything else in this feature — better wording, explanations — makes an incoherent plan easier to read, not correct. Finding 6 is this and nothing else.

**Independent Test**: Generate a microcycle for a known phase and category, then check two things that are checkable without any screen: no single session mixes a declared low-intensity purpose with maximal-intensity work, and the sum of all sessions matches the phase's prescribed distribution within the methodology's tolerance.

**Acceptance Scenarios**:

1. **Given** a confirmed Accumulation structure for Precompetitivo, **When** the engine composes the microcycle, **Then** the week's metres by zone match the phase's prescribed split within tolerance, and no session whose declared character is low intensity contains any series in AT or Máx.
2. **Given** the same structure, **When** the engine composes the microcycle, **Then** the sessions are not all alike: at least two sessions differ in their zone composition.
3. **Given** a category that does not use ATR phases, **When** the engine composes the microcycle, **Then** every session stays in the aerobic-technical range that category works in, as it does today.
4. **Given** the methodology's ordering rule — "no high metabolic fatigue before quality speed or technique work; quality first, metabolic load after" — **When** a session carries both, **Then** the quality work comes before the metabolic load inside that session.

---

### User Story 2 - A session that says what it is (Priority: P2)

A swimmer reads the one-line description at the top of her session and it is true of the session. If the session has sprints in it, the description does not call it very low intensity.

**Why this priority**: It is the cheapest half of finding 4 and it stays necessary even after US1: a correct session can still be described wrongly, and a description that contradicts what is below it teaches the reader that the app cannot be trusted.

**Independent Test**: Compose sessions covering every zone combination the engine can produce and check that each description is consistent with that session's actual content — no description names an intensity band the session does not hold, and none omits the hardest band it does hold.

**Acceptance Scenarios**:

1. **Given** a session containing only A1 and A2 work, **When** it is described, **Then** the description says so and does not mention maximal or threshold work.
2. **Given** a session that contains any maximal-intensity series, **When** it is described, **Then** the description says the session includes maximal work, whatever the dominant zone is by metres.
3. **Given** a session and its description, **When** the description claims a characteristic, **Then** that characteristic is derived from the session's own content and not from the phase or the accentuated component alone.

---

### User Story 3 - Each part of the session explains itself (Priority: P3)

A swimmer taps a part of her session — initial, central, final — and reads, in Spanish, what that part is for, why those series are in it, and what it should feel like when it is being done right. She closes it and gets in the water knowing what she is doing.

**Why this priority**: This is finding 5, and it is what turns a correct plan into a plan someone who has never been coached can follow. It depends on US1 and US2 being true first: explaining an incoherent session in careful prose makes the incoherence worse, not better.

**Independent Test**: Open every part of a generated session and check that each explanation is present, is in Spanish, and states only things the engine actually computed — the zone, the exercise taken from the Library, the phase, the accentuated component. No explanation asserts anything about the reader herself.

**Acceptance Scenarios**:

1. **Given** a generated session, **When** the swimmer opens any of its parts, **Then** she reads what that part is for and why its series are there.
2. **Given** a part whose exercises come from the Library, **When** she reads the explanation, **Then** the exercise is named exactly as the Library names it, without abbreviating, rewriting or correcting.
3. **Given** a part the engine could not explain from what it knows, **When** she opens it, **Then** she is told that plainly instead of being given a generic paragraph.
4. **Given** any explanation, **When** it is read, **Then** it makes no claim about her technique, her condition or her body: the engine has not seen her swim.

---

### User Story 4 - A session shaped like one of his (Priority: P4)

A session the engine produces has the shape of a session in the coach's own planning: declared intervals, a technical focus of its own, and styles that rotate across the week rather than repeating.

**Why this priority**: This is finding 7, and it is what makes the output recognisable as this coach's work rather than a generic set of series. It is last because a week with the right intensities and honest descriptions is already trainable; this makes it good.

**Independent Test**: Compose a full microcycle and compare its shape against the methodology's session structure: every series states its interval, each session has a technical focus distinct from its siblings, and no single style dominates the week beyond the prescribed style distribution.

**Acceptance Scenarios**:

1. **Given** a generated session, **When** it is read, **Then** every series states the interval it is swum on.
2. **Given** a generated microcycle, **When** its sessions are compared, **Then** each one has a technical focus of its own.
3. **Given** a generated microcycle, **When** its styles are totalled, **Then** they follow the prescribed style distribution and no session repeats the previous session's focus style throughout.

---

### User Story 5 - Weeks that go somewhere (Priority: P5)

A swimmer in week three of her month can see that it is not week one again. The weeks of a mesocycle progress — more metres, then a week that pulls back — and she can tell how and why.

**Why this priority**: It is the last half of finding 4 that nothing else covers — identical weeks are also something a person reads and does not understand. It is last because the other four are what make a single session trainable, and a session that contradicts itself four weeks in a row is still the first problem.

**Independent Test**: Compose mesocycles of four, five and six weeks in each of the three phases and check that volume moves the way that phase says, that the intensity ceiling moves the way that phase says, that no week leaves the category's range except under the taper, and that composing the same request twice gives the same weeks.

**Acceptance Scenarios**:

1. **Given** a four-week **Accumulation** mesocycle, **When** the engine composes it, **Then** volume per session rises 5% in the second and third weeks and falls 5% in the fourth.
2. **Given** a five-week **Accumulation** mesocycle, **When** the engine composes it, **Then** the fifth week rises again: the three-up-one-down cycle repeats rather than stopping at the first fall.
3. **Given** an **Accumulation** mesocycle, **When** its weeks are read in order, **Then** the first works the phase's lowest bands, the middle ones settle a band higher, and the hardest band the phase admits appears only in the last week and in a single session of it.
4. **Given** a **Transformation** mesocycle of any length, **When** its weeks are compared, **Then** volume per session is the same in all of them and the intensity ceiling does not move: this phase has no pulling-back week.
5. **Given** a **Realisation** mesocycle, **When** its weeks are read in order, **Then** volume falls week by week while the intensity ceiling holds, and the fall may go below the category's range because the taper rule allows it.
6. **Given** a mesocycle of any phase, **When** its weeks are totalled, **Then** the phase's distribution is satisfied across the mesocycle, and individual weeks may hold none of a band the phase's envelope names.
7. **Given** a category whose volume range cannot absorb an Accumulation step, **When** the engine composes the mesocycle, **Then** it refuses with a stated impediment instead of pushing past the range or clipping silently.
8. **Given** that mesocycle, **When** a swimmer compares two of her weeks, **Then** she can tell how the second differs from the first and what the difference is for.
9. **Given** the same request composed twice, **When** the two results are compared, **Then** the weeks are identical, week for week.

---

### Edge Cases

- **A session role with no metres to give it.** In the smallest categories a microcycle has two sessions and the phase prescribes five bands. What happens when a band's share is smaller than the smallest unit the pool allows? The band is declared absent for that week rather than rounded into a session that cannot hold it.
- **A phase whose split cannot be honoured without contradicting a session's purpose.** The engine refuses with a stated impediment rather than producing a session that contradicts itself. Refusing is already how the engine behaves when it cannot compose; this extends the same door to this case.
- **The Library has no exercise for a role the plan needs.** Declared as a gap, as it is today. Nothing is substituted with something approximate, and no explanation is written for a series that is not there.
- **Trial months and plans already composed under the old distribution.** They stay as they are. A demo month is born published and never rewritten, and feature 013 promised the swimmer in so many words that her month does not change by itself; rewriting one would break FR-029 and SC-009 of that feature to fix a month nobody real has. The app has not been offered to anyone outside yet, so every month composed under the old distribution belongs to a test account on an emulator. The correction reaches what is composed from the moment it lands, and nothing earlier.
- **A session whose parts are empty.** Nothing is explained, and the part is not shown as an empty expandable.

## Requirements *(mandatory)*

### Functional Requirements

#### The distribution belongs to the week

- **FR-001**: The phase's prescribed intensity distribution MUST be satisfied by the microcycle as a whole, not by each session independently.
- **FR-002**: Each session of a microcycle MUST be assigned a declared role that determines which intensity bands it may contain.
- **FR-003**: Session roles MUST be derived from the methodology's codified rules, not asked of the coach and not chosen at random. Composition stays reproducible: the same request MUST produce the same microcycle, as it does today.
- **FR-004**: A session whose declared role is low-intensity or recovery MUST NOT contain any series in AT or Máx.
- **FR-005**: Within a session that carries both quality and metabolic work, the quality work MUST be placed before the metabolic load, per the methodology's ordering rule.
- **FR-006**: The sessions of a microcycle MUST NOT be identical in zone composition when the phase prescribes more than one band.
- **FR-007**: The weekly totals by zone MUST stay within the methodology's declared tolerance of the phase's prescribed split, and the audit MUST evaluate that tolerance against the microcycle, not the session.
- **FR-008**: When the phase's split cannot be honoured without producing a self-contradicting session, the engine MUST refuse with a stated impediment rather than compose it.

#### The description is derived from the content

- **FR-009**: A session's description MUST be derived from the series the session actually contains.
- **FR-010**: A description MUST name the hardest intensity band present in the session, even when that band holds the fewest metres.
- **FR-011**: A description MUST NOT state an intensity characteristic that the session's content does not support.
- **FR-012**: The microcycle MUST keep being named by its accentuated component, as the methodology requires, and that name MUST NOT be used as the source of a session's intensity description.

#### Each part explains itself

- **FR-013**: Each part of a session MUST offer an explanation the swimmer can open: what the part is for, why its series are there, and what it should feel like when done right.
- **FR-014**: Explanations MUST be composed only from what the engine computed — the zone, the exercise as the Library names it, the phase, the accentuated component, the prescribed pace or interval.
- **FR-015**: Explanations MUST NOT make any claim about the reader's technique, condition, injuries or body.
- **FR-016**: When the engine cannot explain a part from what it knows, it MUST say so plainly instead of producing generic text.
- **FR-017**: Explanations MUST be readable without a connection, like everything else a swimmer reads.
- **FR-018**: Exercise names inside explanations MUST match the Library exactly, without abbreviating, rewriting or correcting.

#### The session's shape

- **FR-019**: Every series in a generated session MUST state the interval it is swum on, in whichever of the two forms applies to the swimmer — see *How the intervals are decided* below. Settled 2026-12-09: no input is pending.
- **FR-020**: Each session of a microcycle MUST carry a technical focus of its own, distinct from its siblings in the same week.
- **FR-021**: Styles MUST rotate across the sessions of a microcycle, within the prescribed style distribution.

#### Progression across the weeks

The rule below is **an input to this feature and not an output of it**. The engine does not derive how the weeks of a mesocycle progress; inventing one would be writing methodology, which principle IV forbids. The coach stated it on 2026-12-07 from his own `Macrociclo - Precompetitivo Agosto.xlsx`, where it was applied but never written down as a rule.

- **FR-022**: A mesocycle MUST have as many microcycles as its phase lasts. **Four is not a constant**: phase length follows from the competition date and from when the macrocycle was asked for, and the app already proposes it and warns when a phase falls outside the published ranges. A trial month is the four-week case of this rule, not the rule itself.
**Each phase progresses its own way**, and that is the coach's answer of 2026-12-07. The three are not variations of one curve: accumulate, hold, taper.

| Phase | Volume across the mesocycle | Intensity ceiling |
|---|---|---|
| Accumulation | rises, with a week that pulls back | rises |
| Transformation | held | held |
| Realisation | falls | held |

- **FR-023**: In **Accumulation**, volume per session MUST rise for three consecutive microcycles and fall on the fourth, in steps of 5% of the previous week, and this cycle MUST repeat for as long as the mesocycle lasts. A five-week Accumulation rises, rises, rises, falls, rises.
- **FR-024**: In **Transformation**, volume per session MUST be held across the mesocycle. There is no pulling-back week: the phase works at its level and the progression is in what is done, not in how far.
- **FR-025**: In **Realisation**, volume per session MUST fall across the mesocycle. This is the taper the written methodology already states, and under that rule it MAY go below the category's range when the fall is deliberate and progressive.
- **FR-026**: Outside the taper, volume MUST stay inside the category's range at every week. Where a step would leave it, the engine MUST refuse with a stated impediment rather than clip silently or walk past it.
- **FR-027**: The intensity ceiling MUST follow its phase. In **Accumulation** it rises: the first microcycle works the phase's lowest bands, the middle ones settle a band higher, and the hardest band the phase admits enters only at the end and in a single session of that week — which is why Accumulation's pulling-back week is the hardest of its mesocycle and not the softest. In **Transformation** and **Realisation** the ceiling is held: what changes there is volume, or nothing.
- **FR-028**: The phase's prescribed distribution MUST be satisfied by **the mesocycle**, and a microcycle's own target MUST be derived from where that week sits in its phase's progression. A band the phase names may be absent from a given week: the coach's own Accumulation weeks hold no AT and no Máx at all, while the phase's envelope names both.
- **FR-029**: A trial month MUST inherit its phase's progression with no rule of its own. Today its four microcycles differ only in their dates, and the code says so on purpose; what changes is that the engine now has a progression to inherit.
- **FR-030**: The progression MUST be legible: a swimmer comparing two weeks of her month MUST be able to tell how the second differs from the first, and what that difference is for.
- **FR-031**: Composition MUST stay reproducible with the progression in place: the same request produces the same microcycles, week for week.

#### What does not change

- **FR-032**: Generated output MUST keep being born in `borrador`, MUST keep passing the audit before it can be approved, and MUST keep carrying how it was generated. Nothing reaches a swimmer without the coach's signature.
- **FR-033**: The structure, and the modelling of the event and of the swimmer, MUST stay the coach's. This feature changes how what he signed is distributed and explained, not who decides.
- **FR-034**: Phase durations MUST keep coming from where they come from today: proposed by the app from the competition date, warned about when they fall outside the published ranges, and confirmed by the coach. This feature does not move that decision.
- **FR-035**: The Library MUST NOT be extended by this feature. What is missing is declared as a gap.
- **FR-036**: A trial month MUST keep being composed on the swimmer's own device, with no field of hers leaving it.
- **FR-037**: Trial months and plans already composed MUST NOT be rewritten, recomposed or replaced. The correction reaches what is composed from the moment it lands, and nothing earlier.

### How the intervals are decided — settled 2026-12-08

**Two paths, and which one applies is a fact about the swimmer, not a setting.**

- **She has a measured critical speed** → the send-off is computed from it. Nothing new is
  stored: `Nadador.marcas` already holds distance, stroke, time and date, and section 9
  estimates critical speed from maximal efforts at 200 and 400 m of her stroke (Scott 2024,
  Dekerle 2010, Ginn 1993; CV < 4%). Each zone's `% de CS` then gives the pace, and the
  interval follows.
- **She does not** → **no send-off is written at all**, and the series carries a **rest by
  zone** plus the **subjective effort** it is to be swum at. The coach closed this on
  2026-12-09: "Esos ritmos no estarán. Solo se trabajará con tiempos de descanso indicando
  el esfuerzo (subjetivo) al que se debe realizar el ejercicio." So the five per-category
  paces that would let a send-off be computed are **not going to exist**, and the question
  is closed rather than pending.

  The reason it has to be this way is his own: the `A2` on his sheet belongs to the few
  swimmers it was written for, and every athlete must have their own. A rest and an effort
  need no such pace — thirty seconds is thirty seconds for a fast swimmer and a slow one,
  and the effort scale is the zones' own `rpeMinimo`/`rpeMaximo`, which is the same 1-to-10
  she answers her session on. The rest is declared as a `[SUPUESTO]` in every plan that uses
  it, in one place and revisable in one go — what section 151 allows by name, the same
  mechanism `ritmoMedioMetrosPorMinuto` already uses.

A stranger on a trial month never has the marks, so she always gets the second path. That
is the honest answer and not a fallback, and her screen invites her to the section 9 test so
the first path is reachable rather than closed.

**The ratios came back to him before they were used**, and the table is what closed this:
the only pace the engine had without critical speed was a session-wide average including the
pauses, and it put a 50 of A1 on 2'25". His one written anchor is the `/ 20"` on technique
fifties, and it is where the rest scale is anchored.

### How a line is written — settled 2026-12-09

- **FR-038**: A continuous swim MUST be written closed — one distance, with its intensity —
  and not broken into repetitions. The coach's words: "no se tiene que leer todo por
  repeticiones. Si al inicio es 300 de Crol suave se escriben los 300 cerrados y no 6x50 o
  5x50 y en otra línea 3x25. […] El generador puede poner un 400 solo y marcar la intensidad
  de ese 400."
- **FR-039**: Repetitions MUST still be used where the repetition is the stimulus: technical
  work, which is done in 25s and 50s, the main set, which is written in the target event's
  distance, and the velocity and explosive bands, which live on what is rested between one
  repetition and the next.
- **FR-040**: A closed line MUST NOT exceed 400 m. Above that it is not a line, it is a
  block, and `650 O. KICK` is what that produced.

### Why it could not be derived, and what that cost

The first attempt is what showed the shape of the problem.

A send-off — the `/ 1'40"` he writes — is computed from the swimmer's **critical
velocity**, which is measured with two timed trials and is specific per stroke. The
engine does not have it and must not guess: a trial month knows a stranger's pool length
and her training days, and nothing else. The only pace it has is
`EstimacionDuracion`, a conservative per-category average that **includes rests**, which
makes it right for "does this volume fit in sixty minutes" and wrong as an instruction to
leave the wall.

A rest interval — his `/ 20"` after a technique 50 — needs no pace at all. The
methodology even sanctions inventing one, by name: section 151 allows declaring the
*format of rests* as a `[SUPUESTO]`, the same mechanism the pace estimate already uses.
What it does not give is the numbers.

That is why the question went to him rather than being answered in code, and why the
answer above has two paths instead of one.

### How a set is written — settled 2026-12-08

The walk found the engine turning metres into repetitions by arithmetic — `650 O. KICK`,
`11×50`, a lone `575` — where his are `8×50 TEC E` and `6×100 / 1'40"`, opened by a
`300 Nado Libre`. Four decisions close it:

- **The 40/50/10 is exact.** The warm-up and the close scale with the session instead of
  being fixed at 300 and 200. His sheets hold them constant; the structure section 14
  prescribes is a number, and that is what the engine honours.
- **The repetition distance of the main set comes from the target event**, not from the
  phase. Modelling the event is step 2 of section 4 and it is his; the distance a set is
  written in follows from it.
- **The repetition distance elsewhere is derived from the category and narrowed by the
  phase.** A category's volume per session says what it can hold — an Iniciación of 600 m
  does not sustain a 5×200, an Alto Rendimiento of 5 500 is not written in fifties — and
  intensity shortens it: Accumulation leans long, Realisation short.
- **A block that does not fit one clean set becomes a composite one**, longest first:
  `400 + 4×100 + 8×50`, which is his own example.

**The table that falls out of the 15 category × phase combinations comes back to him
before it is used.** What is derived is the rule; what is confirmed is the result.

### One cell that disagrees, and is not blocking

The coach's rule for Transformation is that volume is held. His own Transformation runs 2100 · 2200 · 2200 · **2000** · 2200: four weeks at or near the top of the range and one that dips. The rule is what gets built — he stated it after looking at that macrocycle — and the dip is recorded here so that the next person to read both does not think one of them is wrong. If MC09 was deliberate rather than circumstantial, it is a one-line change to FR-024.

### Key Entities

- **Session role**: What a session is for within its microcycle — which intensity bands it may hold and in what order. Derived from the phase and the number of sessions in the week; it is the thing that is missing today.
- **Session description**: The one line a swimmer reads above her session. Derived from the session's content.
- **Part explanation**: What a swimmer reads when she opens a part of her session. Composed from what the engine computed; carries no claim about her.
- **Technical focus**: What a session works on technically, distinct from its siblings in the same week.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Across every category and every phase the engine supports, no generated session contains intensity work that contradicts its own declared purpose. Zero exceptions.
- **SC-002**: For every category and phase, the generated week's distribution by zone matches the phase's prescribed split within the methodology's declared tolerance.
- **SC-003**: In every generated microcycle with more than one prescribed band, at least two sessions differ in zone composition — the week is not the same session repeated.
- **SC-004**: Every session description is true of its session: an independent reading of the content supports every characteristic the description states, and contradicts none.
- **SC-005**: Every part of every generated session either carries an explanation or says it could not be explained. No part is silently blank.
- **SC-006**: No generated explanation contains a claim about the reader. Verified by inspecting every explanation the engine can produce for every category and phase.
- **SC-007**: A reader who has never been coached can say, after reading one generated session and opening its parts, what the session is for and what the hardest part of it will feel like. Verified with the coach on a real device, as the project verifies anything that a test cannot settle.
- **SC-008**: Composition stays reproducible: the same request twice produces the same microcycle and the same four weeks, metre for metre.
- **SC-009**: A generated Accumulation week for Precompetitivo is, placed side by side with the corresponding week of `Macrociclo - Precompetitivo Agosto.xlsx`, recognisable as the same kind of week: the same intensity character, intervals declared, a technical focus per session, and styles that rotate. Judged by the coach.
- **SC-010**: In a mesocycle of any length the engine supports, volume per session moves the way its phase says — rising with a pull-back in Accumulation, held in Transformation, falling in Realisation — and never leaves the category's range except under the taper.
- **SC-011**: Across a whole Accumulation mesocycle, the phase's distribution is satisfied; within it, at least one week holds none of at least one band the phase's envelope names — because that is what the coach's own Accumulation weeks do.
- **SC-012**: Nothing composed before this feature landed changes. A trial month composed under the old distribution reads, field for field, exactly as it did.

## Assumptions

- **The methodology is the normative source; the coach's spreadsheet shows it applied.** `Macrociclo - Precompetitivo Agosto.xlsx` in the `Planificación` folder is the reference for what a week should look like. Where the two could differ, the written methodology wins.
- **Session roles are derived, not confirmed.** The constitution settles this: once the coach has confirmed the structure — modelling the event and modelling the swimmer — mesocycles, microcycles and sessions derive by construction, and asking him to sign the shape of each week would be asking him to sign arithmetic. The methodology's load-ordering rule, "quality first, metabolic load after", is the codified rule the derivation starts from.
- **Explanations are composed deterministically.** They are assembled from what the engine already calculated. No language model writes what a swimmer reads here; the constitution reserves assisted generation for criterion and forbids it from replacing deterministic arithmetic or distribution.
- **This feature is about generation, not about the screens that already exist.** The session screens, the history and the trial month keep their current shape; what changes is what they are given and the explanations they can now open.
- **The audit of feature 001 stays the gate.** Where its criteria evaluate a distribution, this feature moves the unit of evaluation from the session to the microcycle; the criteria themselves are not relaxed.
- **No prices, no payment.** Nothing in this feature touches tiers, quotas or money.
- **The progression rule came from the coach, not from research.** The written methodology does not state how the weeks of a mesocycle progress: it has the phase envelopes, the 50/30/20 technical share, the taper rule and Issurin's block durations, and stops there. The Accumulation rule in FR-023 was read out of `Macrociclo - Precompetitivo Agosto.xlsx`, where it had been applied for fourteen weeks without being written down, and confirmed by the coach on 2026-12-07; he stated the Transformation and Realisation rules himself the same day.
- **The three phases are not three settings of one curve.** Accumulation builds, Transformation holds, Realisation tapers — which is what the names have always meant and what the phase envelopes already imply. The engine gets three rules, not one rule with a parameter.
- **A mesocycle is as long as its phase, and four weeks is only the trial month's case.** Phase length follows from the competition date and from when the macrocycle was asked for. The app already proposes it and already warns when a phase falls outside the published ranges; this feature does not touch that.
- **Realisation's rule is the taper the methodology already states**: volume falls deliberately and progressively, and may go below the category's range as part of the run-in. What the coach added on 2026-12-07 is that the intensity ceiling holds while it falls — which is what makes it a taper rather than a wind-down.
- **Nothing already composed is touched.** No migration, no recomposition, no second trial month offered. The app has not been offered to anyone outside yet, so every month composed under the old distribution belongs to a test account.
- **Spanish for everything a person reads in the app; English for the repository.**
