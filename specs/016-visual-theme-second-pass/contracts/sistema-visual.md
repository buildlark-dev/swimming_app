# Contract — the visual system

**Feature**: `016-visual-theme-second-pass`

This is the contract a screen must satisfy. It is written as checks because every
line of it is measured by mounting the twenty-one screens of
`pantallasDeLaApp()`, in both modes, and counting — the same way the research
measured the state before.

The interface this feature exposes is not an API. It is **what a screen looks
like**, and the bench is where that is enforced.

---

## C1 — Two surfaces, never one

```
For each of the 21 benched screens, in light and in dark:
  the page background      == superficieDePagina
  every card background    == superficieDeTarjeta
  superficieDePagina       != superficieDeTarjeta
  content that belongs on a card is not drawn on the page
```

**Measured before**: five screens had no card at all — `hub — entrenador`,
`acceso`, `alta — nombre`, `ajustes`. **After**: zero.

---

## C2 — A card's shape comes from the theme

```
For every card on every benched screen:
  corner radius  == radioDeTarjeta   (16 ≤ r ≤ 20)
  shadow         == sombraDeTarjeta  (one named value)
  border         == none
```

A screen that sets its own radius or its own shadow fails. The point of one named
value is that the coach can ask for "a little less shadow" and it changes
everywhere.

---

## C3 — Colour means or it is absent

```
For every coloured element on every benched screen, in both modes:
  its colour is one of
    - acento        on a primary button, active nav pill, icon or link
    - acentoTenue   on the square behind a row's icon
    - a zone colour on something that has a zone
    - a plan-state colour
    - a notice colour
    - exito / error on a comparison in Análisis
  and nothing else.

count(unnameable coloured elements) == 0
```

```
For a screen with no zones and no comparisons:
  the only colour beyond text and surfaces is acento (and acentoTenue)
```

```
Paleta.zonas and Paleta.zonasOscuro are byte-identical to their values
before this feature. Paleta.marino is byte-identical.
```

---

## C4 — Hierarchy

```
For each benched screen:
  count(distinct fontSize used for body content) <= 2

  if the screen has a figure that is its subject:
    that figure's fontSize > every other fontSize in its card
    its label's fontSize   < the figure's
    its label's colour     == the muted text colour
```

```
For every text on every benched screen, in both modes:
  fontSize >= Tipografia.menor
```

**Measured before**: type sizes per screen ran from 2 to 6; two screens rendered
at 11 px against a declared floor of 13. **After**: at most two body sizes, and
no text below the floor.

---

## C5 — The text scale is complete

```
For every style slot in the theme's text scale:
  the app defines it

A slot left to the framework's default fails this check.
```

This is the lock that keeps C4's floor from being walked around. It is the same
idea as the colour-literal lock, applied to type: one place decides, and
forgetting to use that place is a failing test rather than a surprise on a
screen.

---

## C6 — Width

```
For each benched screen, at a viewport wider than anchoDeLectura:
  the content's width  == anchoDeLectura
  the content is centred
  the spare space shows superficieDePagina

count(screens declaring their own finite width cap) == 0
```

**Measured before**: five screens capped their width, with three different
numbers, and sixteen had no width behaviour at all. **After**: one value, applied
once.

---

## C7 — The row pattern is one component

```
For every list of same-kind items on every benched screen:
  each item is the named row component
  the component renders: tinted square + icon, title, subtitle

count(hand-built rows that duplicate the pattern) == 0
```

---

## C8 — Dark mode carries the same system

```
For each of the 21 benched screens:
  it mounts in the dark theme                        (measured before: 21 of 21)
  the page is darker than the card
  the accent is legible against the card
  C3's list of meanings is the same list as in light
```

A colour's meaning MUST NOT depend on the mode. A swimmer who learns that a
colour is her zone must not have to relearn it at night.

---

## C9 — The collapsed technique

```
Given a part holding 4 consecutive technical series sharing
repeticiones, distancia and zona:

  lineasDeParte(parte).length                  == 1
  linea.nombres.length                         == 4
  linea.metros                                 == sum of the 4 series' metros
  parte.series.length                          == 4          (unchanged)
  parte.series[i].ejercicio.nombre             == the Library's exact name
```

```
Given series differing in repeticiones, distancia or zona:
  they are not collapsed together
```

```
Given one technical series:
  one plain line, no name list
```

**The bench must be able to see this.** Measured: the bench's `sesión del día`
fixture shows **no series line at all** — they are inside closed expanders — so a
check written against the bench as it stands would pass without reading a series.
The bench gains a fixture whose technical block is four series of the same shape,
with the expander open.

---

## C10 — The explanation

```
Given a part of a session on screen:
  asking why it is there opens a dialog over the screen
  the screen behind does not grow
  dismissing it returns the reader to the same scroll position
```

```
Given an explanation naming a zone, an exercise or a methodological term:
  the term is explained in words, not only named
```

---

## C11 — Nothing else moved

```
Every plan and demo month that existed before this feature:
  audits identically
  renders the same text

No copy anywhere is reworded, except the explanation text C10 covers.
Touch targets and tabular figures pass as feature 005 already measures them.
```

C11 is the one that matters most if the others go wrong. A visual pass that
changes a number a swimmer trains by is not a visual pass.
