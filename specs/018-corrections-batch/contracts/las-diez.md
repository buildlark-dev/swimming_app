# Phase 1 — Contracts: the ten findings

**Feature**: 018 | **Date**: 2026-12-10

What each finding guarantees once it is closed, written so a test can be read off
it. Every one carries its **negative control**: what must be removed for the test
to fail. A control that cannot be made to fail is measuring nothing — that is how
finding 7 hid for a whole feature, and how two of feature 016's own tests turned
out to be broken.

---

## C1 — A generated plan is a draft (finding 1)

**Guarantees**

- Opening a generated microcycle for review assigns it an id through
  `guardarBorrador`.
- It is then listed by `RepositorioPlanes.listar()` with `estado == borrador`.
- The editor's `puedeGuardar` is true for it.
- Deleting it obeys `Plan.sePuedeBorrar`: a draft yes, a mesocycle of a
  macrocycle no.
- Its series, metres and methodology stamp are the generated ones, unchanged.

**Negative control**: remove the `guardarBorrador` call. `listar()` must stop
returning it, `puedeGuardar` must go false, and the delete test must fail.

---

## C2 — Every cached swimmer list wakes up (findings 3 and 4)

**Guarantees**

- After accepting a request, **every** destination that lists swimmers shows the
  new swimmer without the app restarting — the `Nadadores` tab included.
- After removing a swimmer, every such destination stops listing her.
- The coach's Home reports a waiting request, and reports nothing when none
  waits.
- When the requests cannot be read, the Home says so and still shows the rest.

**The lock, and it reads `lib/`**: a test that finds every widget calling
`nadadores.listar()` inside `initState` and asserts its build site is keyed by
the community counter. **It must not contain a hand-written list of screens** —
a hand-written list is what let this finding through in the first place, and it
is the same mistake feature 016 found in its own type-scale lock.

**Negative control**: take the counter out of `Análisis`'s `ValueKey` and the
lock must fail naming `Análisis`; add a new screen that caches the list without
the key and the lock must fail naming it.

---

## C3 — One rule for a complete profile (finding 5)

**Guarantees**

- `Nadador.faltas` reports name and category, and nothing else.
- The request gate uses `faltas`. A swimmer with a name and a category reaches
  the questions.
- A refusal names only what is actually missing, and says the coach fills it.
- The style and event she answers in the request reach the generated plan.
- The audit criteria and the plan aggregation still get a target style, from the
  plan.

**Negative control**: put `estiloObjetivo` back into `faltas` and the gate test
must fail; leave the gate's own predicate in place and the "she reaches the
questions" test must fail.

---

## C4 — His inflections resolve, and nothing is swallowed (finding 6)

**Guarantees**

- A declared synonym resolves to its Library entry.
- What is stored is the Library's spelling. FR-004 of feature 002 holds.
- A word that resolves to nothing is **reported**, whatever its capitalisation:
  `25 Rozando superficie` and `25 ROZANDO SUPERFICIE` behave the same.
- No drill ever disappears from a session without a report.
- A synonym that points at no Library entry fails the loading test.

**Negative control**: restore `t.texto == t.texto.toUpperCase()` in the
suspicious-word filter and the mixed-case test must fail; empty the synonym table
and the resolution test must fail.

---

## C5 — Three proposals that are three (findings 7 and 8)

**Guarantees**

- For **every** category, including the two with `usaAtr: false`, no two of the
  three proposals are the same month compared **series by series**.
- A named accented component changes what is swum.
- The comparison never passes on differing titles or objectives alone.

**Negative control**: make the accented component inert again and the test must
fail; compare labels instead of series and the control must stop failing — which
is the measurement that proves the test is not the old one in disguise.

---

## C6 — The diagnosis comes from the catalogue (finding 2)

**Guarantees**

- The screen offers the phrases declared in the terms index and the exercises'
  `errorQueCorrige` values.
- A chosen entry reaches the engine as the catalogue's phrase.
- Free text still works for a diagnosis the catalogue has no entry for.
- Nothing is deduced: a phrase outside the index resolves to no exercise and is
  reported, as the index already requires.

**Negative control**: empty the offered list and the screen test must fail;
remove free text and the escape-hatch test must fail.

---

## C7 — The zones' order is declared once (finding 9)

**Guarantees**

- `ordenDeZonas` no longer exists.
- The generator's tie-break order is `Zona.values`.
- Inserting or reordering a zone makes the suite fail.

**Negative control**: reintroduce a hand-written list that disagrees with the
enum by one position and the test must fail.

---

## C8 — Implements, by his rule (finding 10)

**Guarantees**

- All seventy Library exercises carry a family that came from him.
- A kick-only series carries fins, unless it is swum in breaststroke.
- An arm-only series carries paddles.
- Anything else carries nothing, the central block included.
- An exercise marked `sinImplemento` carries nothing whatever its family.
- The same request twice gives the same implements.

**Negative control**: remove the breaststroke exception and the breaststroke test
must fail; classify one exercise by its name and the "came from him" test must
fail; make the rule depend on a counter and the determinism test must fail.

---

## What every one of them shares

- `flutter analyze` clean.
- No new dependency (principle VII).
- No Flutter import inside `lib/dominio` (principle II).
- Nothing new written to a log, and no personal identifier anywhere near one
  (principle V).
- Firestore rules still deny by default, and the drafts rule already covers C1.
