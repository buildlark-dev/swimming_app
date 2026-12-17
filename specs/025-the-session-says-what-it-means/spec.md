# Feature Specification: The session says what it means

**Feature Branch**: `025-the-session-says-what-it-means`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: findings 1 and 2 of the coach's walk of the deployed
PWA on 2026-12-16, recorded in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`.

## Why this feature exists

A session the app generates is correct and unreadable. Two complaints, both his,
both about the same object seen by the person who has to swim it.

**The words.** His words:

> Los nombres de los ejercicios y las siglas de intensidades puede que una
> persona no las entienda, no sabe qué significan. Aunque se explique cómo se
> hace no sabe qué dice la palabra. Esto debe ser más preciso y educativo, la
> persona debe entender a la perfección de qué habla la sesión.

Note what he is distinguishing: the app already explains **how a drill is done**.
What it does not explain is **what the word itself means**. «O. KICK», «BAND»,
«RUT L», «A1» — a swimmer who reads «BAND» and then a description of the movement
still does not know that «BAND» names a band, or what a band is for. The gap is
vocabulary, not instructions.

**The grouping.** His words:

> Las repeticiones se reparten mal dentro de cada parte de la sesión. O sea, la
> parte inicial dice: 250 m en total pero solo muestra 100 y 2x25 y 3 ejercicios
> sueltos. Debería mostrar algo más preciso para no perderse, o sea que se le
> pueden dar 2x25 a cada ejercicio y decir 6x25 y entre paréntesis decir 2: así,
> 2: así y 2: así. Por ejemplo: 6x25 (2: o.kick 2: Tec L 2: Band) esta sería una
> forma o propón una muy entendible.

### The arithmetic is sound. The number on the screen is not.

The roadmap recorded finding 2 as needing measurement first, because «if the
total and the sum of the parts do not agree, there is broken arithmetic under
what looks like a presentation problem». It was measured twice, and **the second
measurement changed what this feature is**.

**First measurement — the domain agrees, everywhere.** Generating sessions for
Iniciación, Precompetitivo/Acumulación and Precompetitivo/Transformación and
printing every part against the sum of its series:

```text
Precompetitivo / Acumulación — sesión 2000 m
  inicial: metros=800  suma=800  series=8  ¿cuadra? true
  central: metros=1000 suma=1000 series=15 ¿cuadra? true
  cierre:  metros=200  suma=200  series=2  ¿cuadra? true
  TOTAL sesion=2000 suma de partes=2000 ¿cuadra? true
```

Every part of every session: `true`. A part's metres are **derived** from its
series, so they cannot disagree with them. **Nothing underneath is broken and
there is no generation defect.**

**Second measurement — and this is the finding.** Walking feature 024 against the
seeded emulators, the initial part of a Precompetitivo session said **800 m**
while the lines on screen read `325`, `4×25`, `2×25`, `25` — five hundred. The
domain says that part holds **eight** series, not four:

```text
  inicial: metros=800
    1x325 = 325 m
    4x25  = 100 m   ┐
    4x25  = 100 m   ├ three series, shown as one line saying «4×25»
    4x25  = 100 m   ┘
    2x25  =  50 m   ┐
    2x25  =  50 m   ├ three series, shown as one line saying «2×25»
    2x25  =  50 m   ┘
    1x25  =  25 m
```

The session view already groups consecutive same-shape series into one line with
the drill names underneath — that is the reading built in feature 014 and
corrected in 016, and it is the right idea. **But the grouped line keeps the
first series' repetition count instead of the combined one.** Three series of
`4×25` are shown as `4×25`. The line holds the true metres internally; the
notation the reader sees states a hundred where three hundred were planned.

**So finding 2 is not about readability. It is a number that is false.** A
swimmer who reads `4×25` and swims four twenty-fives swims a third of what the
part says, and her own session told her to. Her total will not match the part
heading, and nothing on screen tells her which of the two to believe.

**And it is exactly what he caught.** His words: «la parte inicial dice: 250 m en
total pero solo muestra 100 y 2x25 y 3 ejercicios sueltos» — a hundred plus fifty
is a hundred and fifty, not two hundred and fifty. He was not asking for a
prettier line. He had added it up, found it short, and said so in the gentlest
possible terms.

**His proposed form is the correction, not a decoration.** `6x25 (2: O.KICK 2:
Tec L 2: BAND)` states the combined count — six twenty-fives is a hundred and
fifty, the true sum of three `2×25` — and then each drill's share of it. That is
what makes the line both readable and true, and it is why US1 is a correctness
requirement rather than polish.

**What this does not reopen.** The metres are right in the domain and right
inside the line itself. Nothing in generation, in the audit, or in a stored plan
changes. What changes is the repetition count the reader is shown, which today is
one series' count standing in for several.

### Why this matters beyond readability

Principle IV reserves methodology for the coach. A swimmer who cannot read the
session cannot follow it as written, so she improvises, and what she swims stops
being what he planned. Unreadable output quietly transfers his decisions to her.

### Where this lands, after feature 024

Feature 024 changed two things this spec was written before, and both widen it.

**The session view now serves two readers.** It took a flag for the coach, so
that three pieces written for the swimmer — the «Tu sesión» title, what she
answered, and the invitation to the test — are not shown to him. Everything else
is the same view for both. **Both halves of this feature land inside it**, so the
spec must say, for each half, which reader it is for. See the Assumptions.

**And the same session now opens from four places**, not one: her own screen, the
macrocycle under review, the plan screen, and the request queue. Anything this
feature adds inside a session appears in all four, and a wrong repetition count
is wrong in all four — including the two the coach reads **before he signs**.
That is worth stating plainly: US1 is not only about what she swims, it is about
what he approves.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A grouped line states the repetitions it actually holds (Priority: P1)

Where a part contains consecutive series of the same distance differing only in
the drill, the session presents them as a single line that names **the combined
repetitions** and then each drill with its share — his own example, `6x25 (2:
O.KICK 2: Tec L 2: BAND)`.

Today that line already exists and already lists the drills, but it carries the
**first series' repetition count**, so three series of `2×25` are shown as
`2×25`. This story makes the count true.

**Why this priority**: measured today, the line understates the work by the
number of series it collapses — a swimmer following it as written swims a third
of the part. That is a wrong number in front of the person who has to act on it,
not a readability preference, and it is the only thing in this feature that can
make her swim something other than what he planned.

**Independent Test**: Generate a session whose initial part has three
same-distance blocks, and confirm the line states the combined repetitions, names
each drill's share, and that the metres it implies equal the metres the part
already states.

**Acceptance Scenarios**:

1. **Given** a part with three consecutive `2x25` series of different drills,
   **When** the session is shown, **Then** one line presents them grouped, naming
   the **combined** repetitions — six, not two — and each drill's share of them.
2. **Given** that same part, **When** the repetitions the line states are
   multiplied by its distance, **Then** the result equals the metres the line
   represents. **A line whose own notation contradicts its own metres is the
   defect this story exists to close**, and a test must hold the two together.
3. **Given** that grouped line, **When** its metres are added to the rest of the
   part, **Then** the part's stated total is unchanged. Grouping is presentation;
   it MUST NOT alter a single metre **in the stored plan**, even though it
   corrects the number the reader sees.
4. **Given** a part whose series have **different** distances, **When** it is
   shown, **Then** they are not grouped — grouping a `2x25` with a `2x50` would
   state a repetition count that no series has.
5. **Given** a part with a single series, **When** it is shown, **Then** it reads
   exactly as it does today, byte for byte; a group of one is not a group, and
   its count was never wrong.
6. **Given** a series built of stretches — the composite repetition of feature 015
   — **When** it appears beside same-distance siblings, **Then** grouping does not
   flatten it into a plain repetition, because its stretches carry zones of their
   own.
7. **Given** series that are same-shape but **not adjacent**, **When** the part is
   shown, **Then** they are not collected together. Order inside a part is his,
   and today's reading already respects that.

### User Story 2 - Whoever is reading can find out what a word means (Priority: P1)

Any drill name and any intensity abbreviation the session shows can be asked
about, and the answer says what the word itself means, not only how the movement
is performed.

**For both readers, and he decided that on 2026-12-16.** The session view serves
the swimmer and the coach since feature 024, and asking what a term means is not
one of the three pieces written only for her. He reads sessions the generator
wrote, in four places, and two of them are before he signs. It is also the
cheaper half: one piece with no condition on who is looking.

**Why this priority**: It is the half he asked for in the strongest terms — «la
persona debe entender a la perfección de qué habla la sesión» — and it is the
half that cannot be approximated. A wrong definition is worse than none.

**Independent Test**: Open a generated session, ask about one drill name and one
intensity abbreviation, and confirm both answer with a meaning.

**Acceptance Scenarios**:

1. **Given** a session showing a drill name, **When** she asks what it means,
   **Then** she is told what the name refers to, in words a person who has never
   trained can follow.
2. **Given** a session showing an intensity abbreviation, **When** she asks what
   it means, **Then** she is told what that intensity is — what it feels like and
   what it is for — and not only its label expanded.
3. **Given** a term with no meaning recorded yet, **When** she asks, **Then** she
   is told that it is not explained yet, naming the term. **It MUST NOT be
   guessed**: a definition invented by the app is methodology invented by the app,
   which principle IV forbids.
4. **Given** she has asked about a term, **When** she dismisses the answer,
   **Then** she returns to the same place in the session.
5. **Given** the coach reading the same session — from the macrocycle, from the
   plan screen or from the request queue — **When** he asks about a term,
   **Then** he is answered exactly as she is. The three pieces that are hers
   stay hers; this is not one of them.

### User Story 3 - The coach sees which words have no meaning yet (Priority: P3)

The coach can see which drill names and abbreviations appearing in his swimmers'
sessions still have no meaning recorded, so the gap is a list he can work
through rather than something a swimmer discovers.

**Why this priority**: It makes story 2's honest refusal actionable instead of
permanent. P3 because story 2 is already honest without it.

**Independent Test**: With some terms unexplained, open the coach's view of them
and confirm exactly those are listed.

**Acceptance Scenarios**:

1. **Given** terms appearing in sessions with no meaning recorded, **When** he
   looks, **Then** exactly those are listed.
2. **Given** every term has a meaning, **When** he looks, **Then** it says so and
   does not show an empty list that could be mistaken for a failed read.

### Edge Cases

- A part where same-distance series are **not** adjacent — `2x25 A`, `2x50 B`,
  `2x25 C` — must not be reordered to group them. Order inside a part is
  methodology: the warm-up's sequence is not arbitrary.
- A grouped line must stay readable when it holds many drills; his example has
  three, a part could have six.
- A drill name that is also an intensity abbreviation must resolve to one meaning,
  not two stacked answers.
- Asking about a term while the session is still loading must not answer about a
  term from the previous session.
- The meanings must be readable with no connection, like everything else the
  swimmer reads at the poolside.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Consecutive series within a part that share a distance and differ
  only in the drill MUST be presented as one grouped line stating the **combined**
  repetitions and each drill's share of them. Stating one series' count for
  several is what the line does today and is what this requirement forbids.
- **FR-001b**: The repetitions a line states, multiplied by its distance, MUST
  equal the metres that line represents. The two MUST NOT be allowed to drift
  apart again, and a test MUST assert them against each other rather than each
  against a fixture.
- **FR-002**: Grouping MUST NOT change any metre, any repetition count, any zone,
  or the order of anything within a part. It is presentation only, and a test
  MUST prove the totals are untouched.
- **FR-003**: Series with differing distances MUST NOT be grouped together.
- **FR-004**: A composite repetition MUST NOT be flattened by grouping.
- **FR-005**: Every drill name and intensity abbreviation shown in a session MUST
  be askable **by whoever is reading it** — the swimmer or the coach, in any of
  the four places a session opens — and the answer MUST state what the term
  means, distinct from how the movement is performed. It MUST NOT be conditioned
  on which reader is looking.
- **FR-006**: A term with no recorded meaning MUST be reported as not yet
  explained, naming the term. The app MUST NOT generate a meaning.
- **FR-007**: Meanings MUST be readable without a connection.
- **FR-008**: Meanings MUST come from one source. A second list of definitions
  written for one screen is the defect this project has closed twelve times.
- **FR-009**: The coach MUST be able to see which terms appearing in sessions have
  no meaning recorded.
- **FR-010**: Asking about a term and dismissing the answer MUST return to the
  same position in the session.
- **FR-011**: Explanations MUST NOT name a swimmer, a brand, or any identifier —
  they are about vocabulary and nothing else.

### Key Entities

- **Term**: a drill name or an intensity abbreviation that appears in a session,
  with a meaning written for a person who has never trained. Whether this extends
  the existing Library and glossary or sits beside them is a design question for
  `/speckit-plan`, not a requirement.
- **Grouped line**: a presentation of several same-distance series as one. It owns
  no data: everything it shows is derived from the series it groups.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: **Every line of every generated session can be added up to its own
  part's total.** Take each part of a generated session, multiply each line's
  stated repetitions by its stated distance, add them, and the result equals the
  metres that part states. Today this fails: the Iniciación part he reported
  gives 150 against a stated 250, and a Precompetitivo initial part gives 500
  against 800.
- **SC-002**: In the part he reported — 250 m as `1x100` plus three `2x25` — one
  line stands for the three, it says six repetitions, and the part still states
  250 m.
- **SC-003**: Nothing in the stored plan changes: the same session generated
  before and after this feature holds the same series, the same metres and the
  same order. Only what is shown changes.
- **SC-004**: Any drill name and any intensity abbreviation shown in a session can
  be asked about and answered — **by either reader** — or reported as not yet
  explained by name.
- **SC-005**: No meaning shown by the app was written by the app. Removing the
  recorded meanings leaves the app saying it does not know, and a test proves it.
- **SC-006**: A reader who has never trained can say, after reading a session and
  asking about its words, what each line asks her to do — confirmed by him on a
  walk, not by a count.
- **SC-007**: Explanations are readable with the device offline.

## Assumptions

These are decisions taken so the spec is complete, not facts he confirmed.

- **His notation is taken as the form**, since he offered it and invited an
  alternative — «esta sería una forma o propón una muy entendible». The grouped
  line follows `6x25 (2: O.KICK 2: Tec L 2: BAND)`. A better form is a `/plan`
  decision, not a reason to delay. **What is no longer open is the count**: the
  measurement showed the current line understates it, so whatever form is chosen
  MUST state the combined repetitions.
- **The false count stays inside this feature**, as US1, and he decided that on
  2026-12-16 when the measurement was put to him. It lives in the same file as
  the grouping and his own proposed notation already corrects it; splitting it
  out would cost a branch and a PR to change nothing about the fix.
- **Grouping is limited to adjacent series.** Reordering a part to collect
  same-distance series would change the methodology's sequence, which is his.
- **Writing the meanings is his, not the app's.** This feature builds where they
  live and how they are asked for; filling them is methodology. Feature 018
  already hit this: its finding 10 was blocked on him classifying ~70 Library
  exercises, and that is the same kind of work.
- **The grouped line and the explanation are one feature** because they are one
  object — the session as read. Measuring finding 2 is what established that it is
  presentation and not arithmetic, which is what made the grouping safe.

## Dependencies

- Feature 015 for the composite repetition, which FR-004 must not flatten.
- Feature 014 and the Library for the drill names and their existing
  how-it-is-done descriptions, which the meanings sit beside rather than replace.
- Feature 014 and 016 for the grouped line itself, which already exists and
  already lists the drills. **This feature corrects its count rather than
  inventing it**, and the invariant that one series still reads byte for byte as
  it does today comes from there.
- Feature 024, **implemented and on its own branch**, for the two-reader session
  view and for the three places beyond her own screen where a session now opens.
  This branch is cut from its tip because both touch the same view. Without 024
  this feature would still be worth doing — her own screen shows the false count
  too — but the coach would see it in one place instead of four.

## Out of scope

- What the generator produces. Measured twice and agreeing both times: every
  part's metres equal the sum of its series, in every category tried. **Nothing
  under the presentation is changed**, and a success criterion holds the stored
  plan byte for byte.
- The part and session headings. They already state the true metres; it is the
  lines under them that understate.
- Findings 5, 10 and 11 — reaching and reading a plan before signing it. Feature
  024.
- Finding 3 — the order of sessions in Análisis.
- Finding 12 — clearing demo data when a swimmer joins a community.
- Translating the vocabulary. Visible vocabulary is Spanish, as everywhere else.
