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

### The arithmetic is not broken, and that was measured before this spec was written

The roadmap recorded finding 2 as needing measurement first, because «if the
total and the sum of the parts do not agree, there is broken arithmetic under
what looks like a presentation problem». It was measured, by generating an
Iniciación session and printing every part against its series:

```text
--- inicial: total=250 m, series=4
    1x100 = 100 m  ejercicio=-
    2x25  =  50 m  ejercicio=O. KICK
    2x25  =  50 m  ejercicio=BAND
    2x25  =  50 m  ejercicio=RUT L
    suma=250  ¿cuadra? true
```

**It agrees exactly**, and it is exactly what he described: the 100, then three
separate `2x25`, one per drill — his «3 ejercicios sueltos». So finding 2 is not
a generation defect and nothing underneath needs fixing. It is how the three
identical-distance blocks are printed: three lines where one would read better.
That measurement is what puts findings 1 and 2 in the same feature — both are the
session as it is read, not as it is computed.

### Why this matters beyond readability

Principle IV reserves methodology for the coach. A swimmer who cannot read the
session cannot follow it as written, so she improvises, and what she swims stops
being what he planned. Unreadable output quietly transfers his decisions to her.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Repetitions of the same distance read as one block (Priority: P1)

Where a part contains consecutive series of the same distance differing only in
the drill, the session presents them as a single grouped line that names the
total and then each drill with its share — his own example, `6x25 (2: O.KICK 2:
Tec L 2: BAND)` — instead of three separate lines.

**Why this priority**: It is the one that makes a part legible at a glance, and
it is the one he gave a concrete form for. It changes nothing underneath, so it
is also the cheapest of the two.

**Independent Test**: Generate a session whose initial part has three same-distance
blocks, and confirm one grouped line is shown and the metres still agree with the
part's total.

**Acceptance Scenarios**:

1. **Given** a part with three consecutive `2x25` series of different drills,
   **When** the session is shown, **Then** one line presents them grouped, naming
   both the combined repetitions and each drill's share.
2. **Given** that grouped line, **When** its metres are added to the rest of the
   part, **Then** the part's stated total is unchanged. Grouping is presentation;
   it MUST NOT alter a single metre.
3. **Given** a part whose series have **different** distances, **When** it is
   shown, **Then** they are not grouped — grouping a `2x25` with a `2x50` would
   state a repetition count that no series has.
4. **Given** a part with a single series, **When** it is shown, **Then** it reads
   as it does today; a group of one is not a group.
5. **Given** a series built of stretches — the composite repetition of feature 015
   — **When** it appears beside same-distance siblings, **Then** grouping does not
   flatten it into a plain repetition, because its stretches carry zones of their
   own.

### User Story 2 - A swimmer can find out what a word means (Priority: P1)

Any drill name and any intensity abbreviation the session shows can be asked
about, and the answer says what the word itself means, not only how the movement
is performed.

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
  only in the drill MUST be presented as one grouped line stating the combined
  repetitions and each drill's share of them.
- **FR-002**: Grouping MUST NOT change any metre, any repetition count, any zone,
  or the order of anything within a part. It is presentation only, and a test
  MUST prove the totals are untouched.
- **FR-003**: Series with differing distances MUST NOT be grouped together.
- **FR-004**: A composite repetition MUST NOT be flattened by grouping.
- **FR-005**: Every drill name and intensity abbreviation shown in a session MUST
  be askable, and the answer MUST state what the term means, distinct from how the
  movement is performed.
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

- **SC-001**: In the initial part he reported — 250 m as `1x100` plus three
  `2x25` — the three appear as one grouped line, and the part still states 250 m.
- **SC-002**: Grouping changes no total anywhere: a test adds every part of every
  generated session before and after and finds the same numbers.
- **SC-003**: Any drill name and any intensity abbreviation shown in a session can
  be asked about and answered, or reported as not yet explained by name.
- **SC-004**: No meaning shown by the app was written by the app. Removing the
  recorded meanings leaves the app saying it does not know, and a test proves it.
- **SC-005**: A reader who has never trained can say, after reading a session and
  asking about its words, what each line asks her to do — confirmed by him on a
  walk, not by a count.
- **SC-006**: Explanations are readable with the device offline.

## Assumptions

These are decisions taken so the spec is complete, not facts he confirmed.

- **His notation is taken as the form**, since he offered it and invited an
  alternative — «esta sería una forma o propón una muy entendible». The grouped
  line follows `6x25 (2: O.KICK 2: Tec L 2: BAND)`. A better form is a `/plan`
  decision, not a reason to delay.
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
- Feature 024 for reaching a session at all from the macrocycle and from a
  request. Without it, the coach has fewer places to read what this feature
  improves — although the swimmer's own session view already exists.

## Out of scope

- What the generator produces. Measured and agreeing; nothing under the
  presentation is changed.
- Findings 5, 10 and 11 — reaching and reading a plan before signing it. Feature
  024.
- Finding 3 — the order of sessions in Análisis.
- Finding 12 — clearing demo data when a swimmer joins a community.
- Translating the vocabulary. Visible vocabulary is Spanish, as everywhere else.
