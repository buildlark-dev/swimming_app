# Research — the visual theme's second pass

**Feature**: `016-visual-theme-second-pass`

**Method**: every decision below was reached by **running a probe over the
twenty-one screens of the existing bench** and reading the numbers, not by
reasoning about what the code probably does. That is what feature 015 taught:
Phase 0 done by reasoning finds nothing, and Phase 0 done by measuring found
three silent defects in one afternoon. It found one here too, and it is the worst
thing in this document.

---

## The measurement that everything else rests on

The bench — `pantallasDeLaApp()` in `test/ui/tema/ayuda_pantallas.dart` — holds
**twenty-one** screens, not twenty. Every figure below is from mounting all of
them at 412×915 in the light theme and counting what is on screen.

| Screen | Texts | Type sizes | Cards | Expanders | Width caps |
|---|---|---|---|---|---|
| hub — entrenador | 7 | **3** | **0** | 0 | 0 |
| hub — nadador | 10 | **4** | 1 | 0 | 0 |
| petición — la lista de preguntas | 22 | 3 | 3 | 0 | 0 |
| petición — en qué va la mía | 18 | **4** | 3 | 0 | 0 |
| acceso | 6 | **4** | **0** | 0 | 1 |
| sesión del día | 33 | **5** | 4 | 2 | 0 |
| mi progreso | 11 | **6** | 3 | 0 | 0 |
| perfiles | 4 | 3 | 1 | 0 | 0 |
| editor de sesión | 19 | **5** | 4 | 0 | 0 |
| petición de plan | 24 | **5** | 3 | 0 | 0 |
| alta — nombre | 6 | **5** | **0** | 0 | 0 |
| alta — términos | 15 | **5** | 5 | 0 | 1 |
| alta — acudiente | 15 | **5** | 5 | 0 | 1 |
| confirmación del acudiente | 11 | **5** | 1 | 0 | 1 |
| plan | **67** | **6** | 2 | 0 | 0 |
| ajustes | 14 | 2 | **0** | 0 | 7 |
| macrociclo — estructura | 20 | **5** | 2 | 0 | 0 |
| macrociclo — el del nadador | **120** | **5** | 4 | **39** | 0 |
| análisis — sus nadadores | 4 | **4** | 1 | 0 | 0 |
| análisis — la lectura de una nadadora | 15 | **4** | 4 | 0 | 0 |
| macrociclo — revisar | 23 | **4** | 4 | 2 | 0 |

**His three complaints are in this table.** "Saturated" is 120 texts and 39
expanders on one screen, and 67 texts on another. "Too much text" is the same
number. And "not pleasant" is the type-size column: a screen with six different
text sizes has no hierarchy, because when everything is a different size nothing
is bigger.

---

## Decision 1 — The floor of 13 px is not holding, and this is why it is first

**Finding, measured**: two screens render text at **11 px** — `plan` and
`análisis — la lectura de una nadadora`.

`lib/ui/tema/tipografia.dart` declares the floor and gives the reason:

> `menor = 13` — **No baja de aquí.** Los seis `fontSize: 12` y `fontSize: 11`
> que había repartidos por las pantallas llegaban a ser incómodos al sol, y
> algunos de quienes leen esto tienen nueve años.

**The cause**: `Tipografia.escala()` builds a `TextTheme` with eight styles —
`headlineSmall`, `titleLarge`, `titleMedium`, `bodyLarge`, `bodyMedium`,
`bodySmall`, `labelLarge`, `labelMedium` — and **leaves `labelSmall` out**. The
framework's own default for `labelSmall` is 11 px, so it passes straight through
the theme untouched. Two screens ask for it: `pantalla_plan.dart:279` and
`lectura_de_un_nadador.dart:368`.

**This is the seventh time this project has produced the same defect shape**: a
rule is stated in one place, and a path that never heard of the rule leaks past
it. Feature 013 added a second source and left six readers behind; feature 015
found two more while finishing its own task list. Here the "second source" is the
framework's default scale, and the reader that was left behind is every widget
asking for a style the app never filled in.

**Decision**: `labelSmall` is filled in at the floor, and the lock that already
guards colour literals gains a sibling that **fails when any style in the theme's
text scale is left unset**. A floor that can be walked around by asking for a
style nobody filled in is not a floor; it is a convention.

**Alternative rejected**: fixing the two call sites. That leaves the hole open
for the next screen, which is how this one got here — the two call sites did
nothing wrong.

---

## Decision 2 — Two surfaces, derived once, named in the palette

**Finding, measured**: there is no page surface and no card surface today. The
whole scheme comes from `ColorScheme.fromSeed(Paleta.marino)`, and **four of the
twenty-one screens have no card at all** — `hub — entrenador`, `acceso`,
`alta — nombre` and `ajustes` put content straight onto the scaffold.

> **Corrected while implementing.** The first draft of this line said *five*,
> which was a miscount of the four screens it then listed. The table above is
> the measurement; the sentence was the mistake.

That is the mechanical cause of "almost everything is black and white": with one
surface there is no figure and no ground, so every screen is text on a flat
field.

**Decision**: two named surfaces in `paleta.dart` — the page behind and the card
in front — with a value for each mode. They are **derived from the existing seed
rather than picked by eye**, so the identity does not change and the harmony the
seed already gives is kept. `paleta.dart` is the only file allowed a colour
literal and `frontera_tema_test.dart` enforces that by reading the source of
`lib/`, so the new values have exactly one home and the lock already covers it.

**Alternative rejected**: using Material 3's `surfaceContainer` roles straight
from the scheme. They exist, but their relationship to each other is the
framework's decision and can shift between Flutter versions; "barely
perceptible" has to be a number this project owns, because it is a number the
coach will ask to change.

---

## Decision 3 — At most two body sizes, and the heading is not body

**Finding, measured**: sizes per screen run from 2 to 6. Only `ajustes` is at
two. Six screens are at five and two are at six.

**Decision**: a screen uses at most two sizes for body content. The hero figure
and headings are counted separately, because they are what the hierarchy is made
of — the point is not fewer sizes, it is that the sizes left **mean** something:
this is the subject, this is everything else.

Counting is by **distinct `fontSize` in use on a mounted screen**, which is what
the probe already does, so the criterion is measured the same way it was found.

**Alternative rejected**: capping total sizes including headings. That would
forbid the hero figure, which is the single thing he pointed at most clearly in
the reference.

---

## Decision 4 — The width cap is one named value, and it already exists three times

**Finding, measured**: **two** screens cap their width deliberately — `acceso` at
**420** and `confirmación del acudiente` at **640**. The other nineteen stretch
to whatever the viewport gives them.

> **Corrected while implementing, and the correction matters.** The first draft
> of this line said *five* screens with *three different numbers*, counting seven
> caps in `Ajustes`. That was reading the probe's "width caps" column as if it
> meant deliberate caps. It does not: the probe counts **every**
> finite-`maxWidth` constraint in the widget tree, including the ones Flutter and
> the widgets create internally. Grepping the source for `maxWidth:` found two,
> and `Ajustes` and `alta` have none of their own.
>
> The conclusion got stronger, not weaker: it was nineteen screens with no width
> behaviour, not sixteen. But the number I published first was an artefact of my
> instrument, and an instrument whose readings you do not understand is worse
> than no instrument.

So on his desktop browser, nineteen screens today put a single column of text
across the full width of a monitor, which is the least readable thing a page can
do — and two screens had already solved it, with different numbers, locally.

**One exception, found while implementing**: the editor is not a reading screen.
Above 900 px it already splits into two columns — what he types on the left, what
the app read on the right — and that is what he uses the computer for. Its width
behaviour is better than a centred column, so it keeps it.

**Decision**: one named reading width, used by a single wrapper that every screen
goes through. The three existing numbers come under it. The spare space shows the
page surface, which is what makes the centred column read as deliberate rather
than as a layout that failed to fill.

**Alternative rejected**: a grid or a two-pane layout. He chose the centred
column, and the probe says why it is the right first move: sixteen screens have
**no** width behaviour at all, so the cheapest correct thing beats the most
sophisticated one.

---

## Decision 5 — Dark mode inverts the same system, and it already runs

**Finding, measured**: all **21 of 21** screens mount in `Tema.oscuro()` with no
failures. The palette already carries an `*Oscuro` variant of every semantic
colour and a second seven-colour zone ramp.

**Decision**: the same hierarchy with inverted values — dark page, card one step
lighter than the page, accent lightened enough to stay legible. What a colour
means does not change between modes, which is the one thing that must not become
mode-dependent: a swimmer who learns that a colour is her zone must not have to
relearn it at night.

**Alternative rejected**: leaving dark mode on feature 005's values. The probe
says every screen already renders in it, so leaving it behind would mean the app
has two visual systems and the second one is the old one.

---

## Decision 6 — The technique collapses when the part is read, and the bench cannot see it yet

**Finding, measured**: the bench's `sesión del día` fixture is an 800 m session
of two parts, and **not one series line is on screen**. The lines live inside
`ExpansionTile`s that are closed when the screen mounts, so the probe sees
`Inicial / 400 m / A1: suave (1-2 de 10), descansa 15"` and nothing else.

That means **the bench does not currently exercise the very lines this feature
collapses.** A test written against the bench as it stands would pass without
reading a single series.

**Decision**: the collapsing happens when a part is read for display and the
domain keeps every series. That is not a preference — collapsing in the domain
would destroy the Library's exact exercise names, which FR-004 of feature 002
requires to be preserved character for character.

And the bench gains a fixture whose technical block is four consecutive series of
the same shape, with the expander open. **Measuring a behaviour the bench cannot
see is how a control comes to measure zero**, which is the lesson feature 014
paid for with `sinTrozosRepetidos` and feature 015 paid for again with T055.

---

## Decision 7 — measured again on 2026-12-09, after US4

**The 39 expanders of `macrociclo — el del nadador` stay as they are, and this
is the record that says so rather than a decision I made for him.**

Measured: that screen renders **39 expanders and 120 texts** — more expanders
than the other twenty screens together, and six times the text of the next
busiest. US4 turned **one** expander into a dialog, the `¿Qué es esta parte?` of
the reading screen, because that is the one he named and gave a reason for:
«para que la atención se centre sólo en leer la explicación».

The 39 are not that explanation. They are the mesocycles and their weeks, and an
expander there is doing a different job: it is how a long structure gets browsed,
not how a term gets taught. Turning them into dialogs would mean 39 dialogs to
read one macrocycle, which is plainly worse, and turning them into anything else
is a question about how he reads a macrocycle — not a styling question.

So the number is written down and the question is his: **does the macrocycle
screen read as 39 drawers, or does it want another shape?** Asked at the end of
this feature with the measurement attached, instead of answered here.

## Decision 7 — The explanation is a dialog, and 39 expanders say why

**Finding, measured**: `macrociclo — el del nadador` renders **39 expanders** and
120 texts. `sesión del día` and `macrociclo — revisar` render 2 each. The
explanation is `ExpansionTile` at `sesion_en_lectura.dart:327`, and its trigger
reads `¿Qué es esta parte?`.

An inline expander does two things at once: it answers the question and it makes
the page longer, so the answer arrives surrounded by everything it was competing
with. That is his sentence — *«para que la atención se centre sólo en leer la
explicación»* — stated as a layout fact.

**Decision**: the explanation opens as a dialog over the screen, and dismissing
it returns the reader to the same scroll position. The screen behind stops
growing, so a reader who opens three explanations does not end up on a page three
screens taller than the one she started on.

**Not decided here**: whether the 39 expanders of the macrocycle screen are also
a saturation defect. They are not the explanation, and turning them into dialogs
is not what he asked for. The number is recorded so the question can be asked.

---

## What is explicitly not researched, because it is his

Whether the result is **pleasant** has no probe. SC-010 says so in the spec and
principle IV reserves it for him. Everything above measures whether the rules
were followed; only he can say whether following them fixed what he complained
about.
