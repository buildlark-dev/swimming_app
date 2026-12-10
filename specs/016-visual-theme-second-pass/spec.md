# Feature Specification: Visual theme, second pass

**Feature Branch**: `016-visual-theme-second-pass`

**Created**: 2026-12-09

**Status**: Draft

**Input**: User description: "Segunda pasada del tema visual. La feature 005 construyó dónde viven el color, la tipografía y el espaciado, y el candado que prohíbe literales de color fuera de paleta.dart. Lo que no resolvió es cómo debe sentirse una pantalla. Sus tres quejas del 2026-12-09: el estilo no es agradable, casi todo es blanco y negro con demasiado texto, y se lee saturado. La referencia es su otra app, Dulce Nota, de la que mostró cuatro capturas; las capturas NO van al repositorio porque llevan nombres de clientes reales y sus cifras de ingresos, y el repositorio es público por decisión suya. Lo que se transfiere son las reglas: fondo gris muy claro; tarjetas blancas con sombra apenas perceptible y esquinas de 16 a 20, sin bordes; un solo color de acento para el botón primario, la pastilla de navegación activa, los iconos y los enlaces, y el color solo SIGNIFICA, nunca decora; un icono dentro de un cuadrado redondeado teñido al 10-15% del acento, con título y subtítulo al lado, que es el patrón de fila; el número grande es el sujeto y su etiqueta pequeña y gris encima; botón primario relleno y secundario delineado en el mismo acento; títulos de sección FUERA de la tarjeta; separación generosa entre tarjetas y dos tamaños de tipografía por pantalla en vez de cinco. Dos cosas deliberadamente no copiadas: su verde y su rojo significan dinero, y aquí el color tiene que significar ZONA, de las que la metodología ya tiene siete; y sus capturas son un teléfono, pero la PWA también corre en escritorio, así que el sistema tiene que decir qué pasa cuando hay ancho de sobra. El acento está decidido y es el azul que la app ya tiene: Paleta.marino, #13395E; la identidad no cambia, cambia cuánto de una pantalla toca y dónde. El verde y el rojo conservan su único trabajo, «mejoró / empeoró» en Análisis. Eso mantiene intacta la rampa de zonas, que ya es una rampa azul de #D8E6F0 en A1 a #17405E en Explosivo, así que zona y acento salen de la misma familia. Y se traen aquí dos piezas de la lectura de la 014 porque las dos son presentación y el tema las reescribiría igual: la técnica agrupada en UNA línea con los nombres enumerados debajo, como él la escribe —`8×50 TEC E` y luego los cuatro ejercicios—, hecho en el momento de leer y NO en el generador, porque colapsar las cuatro series perdería los nombres exactos de la Biblioteca y rompería el FR-004 de la 002: el dominio conserva las cuatro y la pantalla muestra una línea; y la explicación como un diálogo sobre la pantalla en vez de un cajón, «para que la atención se centre sólo en leer la explicación», y escrita con más detalle porque hay lectores que no saben qué significa un término y es ahí donde deberían aprenderlo. Es la feature 016 del roadmap."

## Why this feature exists

Feature 005 built **where** colour, type and spacing live, and the lock that
forbids colour literals anywhere but `paleta.dart`. What it never settled is
**how a screen should feel**. The coach said it in three sentences on
2026-12-09: the style is not pleasant, almost everything is black and white with
too much text, and it reads saturated.

Those are not three bugs. They are one: **the app has a palette but no visual
hierarchy**. Every piece of text on a screen carries the same weight, so the eye
has nowhere to land and the reader does what he described — gives up when they
see that much text.

The reference is his own other app, *Dulce Nota*, which he showed as four
screenshots. **The screenshots are deliberately not in this repository**: they
carry real customer names and his revenue figures, and this repository is public
by his decision. What transfers is not his screens but the rules he was pointing
at, and those are written out below as requirements.

This is also where two pieces of feature 014's walk land, because both are
presentation and this theme would rewrite them anyway: the technique collapsed
into one line, and the explanation as a dialog rather than an inline expander.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A screen has somewhere for the eye to land (Priority: P1)

The swimmer opens today's session. Instead of a wall of same-weight text on
white, she sees a very light grey page with white cards floating on it. The
number that matters — the session's metres — is the biggest thing on the card,
with a small grey label above it. Each part of the session is a row with an icon
in a softly tinted rounded square, a title and a subtitle beside it. Section
titles sit outside the cards, so she can tell what a card is before reading it.

**Why this priority**: this is the whole complaint. A reader who gives up at the
sight of the text never reaches any other feature. Delivered alone, with no
other story, the app already stops reading saturated.

**Independent Test**: open the twenty-one benched screens in the light theme and
confirm the surface system, the row pattern, the hero number and the type scale
hold on each. The coach judges whether it is pleasant; the tests judge whether
the rules were followed.

**Acceptance Scenarios**:

1. **Given** any benched screen, **When** it is rendered, **Then** the page
   background is the light grey surface and every card is the lighter card
   surface, with a shadow and no border.
2. **Given** a card holding a figure that is the subject of the screen, **When**
   it is rendered, **Then** the figure is the largest text in the card and its
   label is smaller and grey and sits above it.
3. **Given** a list of things of the same kind, **When** it is rendered, **Then**
   each is a row with an icon in a rounded square tinted from the accent, a
   title, and a subtitle.
4. **Given** any benched screen, **When** its text styles are collected, **Then**
   at most two type sizes are used for body content.
5. **Given** a section of a screen, **When** it has a heading, **Then** the
   heading is outside the card it describes.

---

### User Story 2 - Colour means something or it is not there (Priority: P2)

Nothing on a screen is coloured to look nice. The accent — the blue the app
already has — appears on the primary button, the active navigation pill, icons
and links, and nowhere else. The seven zone colours mean zone. Green and red
mean "improved" and "got worse" in `Análisis`, and nothing else anywhere.

**Why this priority**: this is what keeps the first story from undoing the
methodology. If colour decorates, then a coloured thing on screen no longer
tells the swimmer which zone she is in, and the zone ramp — the one piece of
colour that carries meaning for training — stops being readable.

**Independent Test**: collect every coloured element on the twenty-one screens and
check each against the list of meanings. Any colour that cannot be named a
meaning is a failure.

**Acceptance Scenarios**:

1. **Given** any benched screen, **When** every coloured element is listed,
   **Then** each one is either the accent on an interactive affordance, a zone
   colour on something that has a zone, a plan-state colour, a notice colour, or
   green/red on a comparison in `Análisis`.
2. **Given** a screen with no zones and no comparisons, **When** it is rendered,
   **Then** the only colour beyond text and surfaces is the accent.
3. **Given** the zone ramp, **When** this feature is complete, **Then** the seven
   zone colours are unchanged from before it.

---

### User Story 3 - The technique is one line, and the names are still exact (Priority: P3)

The swimmer's session shows `8×50 TEC E` as one line, with the four exercise
names listed beneath it, which is how the coach writes it himself. Four separate
lines of the same thing is what made him say: *«Leer tantas líneas hace que uno
abandone cuando ve tanto texto.»*

**Why this priority**: it is the single biggest reduction in text on the screen
he complained about, and it is independent of the surface system — it would help
even with no other change.

**Independent Test**: render a part holding four consecutive technical series of
the same shape and confirm one line appears with four names under it, then
confirm the stored session still holds four series with the Library's exact
names.

**Acceptance Scenarios**:

1. **Given** a part with four consecutive technical series of the same
   repetitions and distance, **When** the part is read on screen, **Then** one
   line shows the combined count and distance and the four exercise names are
   listed below it.
2. **Given** that same part, **When** the stored session is inspected, **Then**
   it still holds four separate series, each with its own Library name.
3. **Given** consecutive technical series of **different** repetitions or
   distances, **When** the part is read, **Then** they are not collapsed into one
   line, because the line would then state a distance nobody swims.
4. **Given** a collapsed line, **When** its metres are added up, **Then** they
   equal the metres of the series it stands for.

---

### User Story 4 - The explanation takes the whole screen, and teaches (Priority: P4)

When the swimmer asks why a part of the session is there, the explanation opens
as a dialog over the screen rather than expanding in place — *«para que la
atención se centre sólo en leer la explicación»* — and it is written in more
detail than today, because some readers do not know what a term means and this is
where they should learn it.

**Why this priority**: it is the smallest of the four and it depends on nothing,
so it can ship last without holding anything back.

**Independent Test**: open the explanation from a session part and confirm it
arrives as a dialog, that the screen behind it is not competing for attention,
and that a term a beginner would not know is explained rather than named.

**Acceptance Scenarios**:

1. **Given** a part of a session on screen, **When** the swimmer asks why it is
   there, **Then** the explanation opens as a dialog over the screen.
2. **Given** the explanation is open, **When** the swimmer dismisses it, **Then**
   she returns to the same place in the session she was reading.
3. **Given** an explanation naming a zone or an exercise, **When** it is read,
   **Then** the term is explained in words a first-time reader can follow, not
   only named.

---

### Edge Cases

- **A card wider than it should be.** On a desktop browser there is far more
  width than any card needs. Content is capped at a comfortable reading width and
  centred, with the grey surface showing on both sides — the pattern the access
  screen already uses.
- **Dark mode.** The reference rules are light-mode rules. In dark mode the same
  hierarchy holds with the values inverted: a very dark page, cards one step
  lighter than the page, and the accent lightened enough to stay legible. The
  rules about what colour means do not change.
- **A screen with no figure to make the hero.** Not every screen has a number
  that is its subject. Those screens use the row pattern and the type scale and
  simply have no hero figure, rather than promoting something arbitrary.
- **A style the app never filled in.** The theme's text scale left one style
  unset, so the framework's own smaller default passed straight through it and
  two screens render below the floor. The gap is closed by filling the scale and
  by a test that fails on the next omission, not by fixing the two call sites —
  the call sites did nothing wrong.
- **The largest text size the reader can choose.** The app already honours the
  system text scale. A two-size type scale must not break when text is scaled up:
  the hero figure and the labels keep their relative order.
- **A part with a single technical series.** One series is already one line.
  Collapsing must not turn it into a line plus a list of one name.
- **A collapsed line whose series carry different exercises in the same zone.**
  The names are what differ, so the names are what the list shows; the line
  itself states only what the series share.

## Requirements *(mandatory)*

### Functional Requirements

**The surface system**

- **FR-001**: Every screen MUST use a light grey page surface with content on a
  lighter card surface, both named in the palette. No screen may place content
  directly on the page surface where a card is what carries it.
- **FR-002**: A card MUST have a barely perceptible shadow, corners between 16
  and 20, and no border. Shadow, radius and the absence of a border MUST come
  from named theme values and not be set per screen.
- **FR-003**: Separation between cards MUST come from the existing spacing scale
  and MUST be larger than the separation between lines inside a card, so that a
  card reads as one object.
- **FR-004**: Section headings MUST sit outside the card they describe.

**What colour means**

- **FR-005**: The accent colour MUST be `Paleta.marino` (`#13395E`) and MUST be
  used only for: the filled primary button, the active navigation pill, icons,
  and links.
- **FR-006**: The secondary button MUST be outlined in the accent, and the
  primary button MUST be filled with it.
- **FR-007**: An icon that introduces a row MUST sit inside a rounded square
  tinted at 10–15% of the accent.
- **FR-008**: Colour MUST NOT be used decoratively. Every coloured element on a
  screen MUST be nameable as one of: the accent on an interactive affordance, a
  zone colour on something that has a zone, a plan-state colour, a notice
  colour, or green/red on a comparison in `Análisis`.
- **FR-009**: The seven zone colours MUST be unchanged by this feature.
- **FR-010**: Green and red MUST keep their single meaning — "improved" and "got
  worse" in `Análisis` — and MUST NOT appear anywhere else.
- **FR-011**: The lock that forbids colour literals outside the palette MUST
  still hold at the end of this feature, and MUST cover any new named value this
  feature adds.

**Hierarchy and type**

- **FR-012**: Where a screen has a figure that is its subject, that figure MUST
  be the largest text in its card, with a smaller grey label above it.
- **FR-013**: A screen MUST use at most two type sizes for body content. Headings
  and the hero figure are not body content.
- **FR-013a**: No text anywhere in the app MAY render below the floor feature 005
  declared, and the theme's text scale MUST define **every** style, so that
  asking for one the app never filled in cannot fall back to the framework's
  smaller default. Two screens render at 11 px today for exactly that reason,
  against a floor of 13 that exists because some readers are nine years old.
- **FR-013b**: A test MUST fail when any style in the theme's text scale is left
  unset, the same way the colour-literal lock already fails on a literal. A floor
  that can be walked around by asking for an unfilled style is a convention, not
  a floor.
- **FR-014**: The row pattern — tinted icon square, title, subtitle — MUST be a
  single named component, so that a list of the same kind of thing looks the same
  on every screen.

**Width and mode**

- **FR-015**: Where the viewport is wider than a comfortable reading width,
  content MUST be capped at that width and centred, with the page surface
  visible on both sides.
- **FR-016**: The cap MUST be a named value, not repeated per screen, so the
  three screens that already cap at their own numbers come under one rule.
- **FR-017**: Dark mode MUST carry the same hierarchy with inverted values: a
  dark page surface, a card surface one step lighter than the page, and an
  accent light enough to stay legible against it. What colour means MUST NOT
  change between modes.
- **FR-018**: Both modes MUST keep the contrast the accessibility tests of
  feature 005 already measure.

**The technique collapsed**

- **FR-019**: Consecutive technical series in the same part that share
  repetitions, distance and zone MUST be shown as one line stating the combined
  count and the shared distance, with each series' exercise name listed beneath
  it.
- **FR-020**: The collapsing MUST happen when the part is read for display. The
  stored session MUST still hold every series separately, with the Library's
  exact name on each, because collapsing them in the domain would lose those
  names and break FR-004 of feature 002.
- **FR-021**: The metres of a collapsed line MUST equal the sum of the metres of
  the series it stands for.
- **FR-022**: Series that differ in repetitions, distance or zone MUST NOT be
  collapsed together, since the line would then state something nobody swims.
- **FR-023**: A single technical series MUST be shown as a plain line, not as a
  collapsed line with a list of one name.

**The explanation**

- **FR-024**: The explanation of a part MUST open as a dialog over the screen
  rather than expanding in place.
- **FR-025**: Dismissing the explanation MUST return the reader to the same place
  in the session.
- **FR-026**: An explanation that names a zone, an exercise or a methodological
  term MUST explain it in words a first-time reader can follow, not only name it.

**What must not change**

- **FR-027**: No text the coach or a swimmer reads MAY be reworded by this
  feature except the explanation text FR-026 covers. The app is not offered to
  anyone outside yet, and rewording copy is not a visual pass.
- **FR-028**: No domain behaviour, stored shape, audit result or generated plan
  MAY change. A plan that existed before this feature MUST audit identically
  after it.
- **FR-029**: Every screen MUST keep the minimum touch target size and the
  tabular-figure rule that feature 005's tests already measure.

### Key Entities

- **Surface**: the two levels a screen is built from — the page behind and the
  card in front — each with its value in both modes.
- **Row pattern**: the tinted icon square with a title and subtitle beside it;
  one named component rather than a shape each screen rebuilds.
- **Hero figure**: the number that is a screen's subject, with its small grey
  label above.
- **Reading width**: the single named cap beyond which content stops growing and
  centres.
- **Collapsed technical line**: a display-only grouping of consecutive technical
  series that share their shape, holding the names of the series it stands for.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: All twenty-one screens in the existing bench render with the page and
  card surfaces, in both light and dark mode, with no screen placing card
  content directly on the page.
- **SC-002**: Every coloured element on all twenty-one screens can be named as one of
  the five permitted meanings; the count of unnameable coloured elements is zero.
- **SC-003**: No screen uses more than two type sizes for body content.
- **SC-003a**: No screen renders any text below the declared floor — measured as
  zero screens, down from the two measured before this feature — and leaving a
  style out of the scale fails a test.
- **SC-004**: A part holding four consecutive technical series of the same shape
  shows one line and four names, while the stored session still holds four series
  with their exact Library names — the metres of the line equal the metres of the
  four.
- **SC-005**: On a viewport wide enough for it, content on all twenty-one screens is
  capped at the single named reading width and centred.
- **SC-006**: The seven zone colours and the accent are byte-identical to their
  values before this feature.
- **SC-007**: Every plan and demo month that existed before this feature audits
  identically after it, and renders the same text.
- **SC-008**: The explanation opens as a dialog on every screen that offers one,
  and returns the reader to where they were on dismissal.
- **SC-009**: The contrast, touch-target and tabular-figure tests of feature 005
  pass unchanged in both modes.
- **SC-010**: The coach, shown the result, says the three complaints of
  2026-12-09 are addressed. This one is his to answer and no test can close it.
  **Met on 2026-12-09**: shown the 84 screenshots and the walk document, he said
  all three are addressed and the result reads well. The macrocycle screen's 39
  expanders, left open as his call, he also judged readable as they are.

## Assumptions

- **Scope is the twenty-one screens of the existing bench** — he chose this over a
  partial pass, so no screen is left with the old style beside a new one. The
  bench is `pantallasDeLaApp()`, which feature 005 built for exactly this kind of
  measurement.
- **Width behaviour is a centred column with a cap** — his choice. The access
  screen (420) and the guardian confirmation (640) already do this with their own
  numbers; those come under the single named value FR-016 asks for.
- **Dark mode keeps the same system with inverted values** — his choice. The
  palette already carries `*Oscuro` variants for every semantic colour, so this
  is a matter of using them consistently rather than inventing a second system.
- **"Barely perceptible" is a measurable value, not a judgement.** It is named
  once in the theme and every card uses that name, so what "barely" means is
  decided in one place and can be changed in one place.
- **Corners are 16 or 20, not a range per screen.** The range in his description
  is the range the reference uses across element sizes; here it becomes two named
  values, one for cards and one for the tinted icon square.
- **The technique collapsing applies to the swimmer's reading of a session.** The
  editor shows what he typed and must keep showing it line by line, because that
  is the text he is editing.
- **No new dependency and no state manager** is introduced. Principle VII asks
  for a justification for either, and a visual pass over existing screens has
  none to offer.
- **The explanation's extra detail comes from the methodology documents already
  in the repository**, whose checksums are verified in CI. It is not new
  methodology, and nothing in it is the coach's judgement being delegated.
