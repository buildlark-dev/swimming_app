# Phase 0 — Research: the corrections batch

**Feature**: 018 | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

Every finding was measured where it lives before anything was decided. Three of
the roadmap's own descriptions turned out to be wrong and are restated here with
what the code does; two findings turned out to share one cause; and one finding
is the **eighth** appearance of the defect shape this project keeps meeting.

---

## R1 — A generated plan has no "keep it" step (US1, finding 1)

**Measured.** `hub.dart:800` `_abrirGenerado` calls `_editor.abrirGenerado(plan)`
and nothing else. `estado_editor.dart:234` stores the plan and its sessions in
memory. Three consequences follow from one cause:

1. `puedeGuardar => repositorio != null && planId != null`. A generated plan has
   no `planId`, so **the editor's own save button is off for it.**
2. Its only exit is `_revisarPlan` → `PantallaPlan` → sign and deliver. The
   `planRevisado` getter exists precisely for that, and its comment says so.
3. With no id it is not in `Ver Plan`, and the delete control is only ever
   offered to a plan that is listed.

**`guardarBorrador(Plan)` already exists** in `RepositorioPlanes` and in both
implementations, and **no screen ever calls it for a generated plan**: today's
callers are the macrocycle path and the in-memory repository's own internals.

**Decision**: persist the generated microcycle as a draft through the existing
`guardarBorrador`, at the moment it is opened for review, and give the editor the
returned id so `puedeGuardar` becomes true for it like any other draft.

**Rationale**: it is the narrowest change that fixes all three symptoms at once,
it reuses a method that is already tested and already covered by the Firestore
rule for drafts, and it does not touch the sign-and-deliver path that works.

**Alternatives rejected**: a "Save" button the coach has to press — the defect is
precisely that the week is lost by leaving, and a button he must remember is the
same defect with a different excuse. A local-only cache — it would make a second
source of plans, which is the shape this batch keeps finding.

---

## R2 — The wake-up token exists and one of the two cached lists never got it (US2, findings 3 and 4)

**The roadmap says finding 3 is a filter. It is not, and the real cause is
already half fixed in the code.**

**Measured.**

- The HUB keeps every destination alive in an `IndexedStack`; its own
  documentation at `hub.dart:11` says so.
- `PantallaPerfiles` (`pantalla_perfiles.dart:70`) and `PantallaAnalisis`
  (`pantalla_analisis.dart:89`) each read `nadadores.listar()` once, in
  `initState`, with no stream and no `didUpdateWidget`.
- Accepting **does** trigger a reload. `hub.dart:204-215` calls
  `aceptarIngreso`, then increments `_vecesQueCambioLaComunidad`, then awaits
  `_recargar()`.
- `_recargar()` (`hub.dart:623`) reloads plans, assignments, records,
  macrocycles and the summary. **It does not reload swimmers**, because the HUB
  holds no swimmer list — each destination holds its own.
- `_vecesQueCambioLaComunidad` is the wake-up token for exactly this. Its comment
  at `hub.dart:447` says: *"Solo sirve para despertar a quien cachea su lista.
  `Análisis` la lee en `initState` y nada la volvía a leer."*
- `contenidos.dart:357` spends it: `key: ValueKey('analisis-${ctx.vecesQueCambioLaComunidad}')`.
  A new key makes a new element, a new State, and `initState` runs again.
- **`PantallaPerfiles` never receives it.** Its constructor takes `repositorio`,
  `alEmpezarUnMacrociclo`, `alVerSuMacrociclo`, `quienTieneMacrociclo` and
  `alSacarDeLaComunidad`, and nothing else.

So the swimmer is in `Análisis` and not in the `Nadadores` tab because `Análisis`
was given the token and the `Nadadores` tab was not. **This is the eighth
appearance of the defect shape**: a fix introduces a second mechanism, and the
reader that only knew the first is left behind in silence. The previous seven are
listed in the roadmap; this one is the first found inside the repair of an
earlier one.

**Decision**: two parts, because fixing only the first would leave the trap set.

1. Spend the token on every destination that caches a swimmer list, not only
   `Análisis`.
2. **Lock it by reading `lib/`**, not by a hand-written list of screens: a test
   that finds every widget which reads `nadadores.listar()` in `initState` and
   asserts that its build site is keyed by the community counter. A hand-written
   list is what let this one through — and it is also the mistake feature 016
   found in my own type-scale lock, which is why the lock reads the tree.

**Alternatives rejected**: converting the lists to streams — bigger, changes
offline behaviour, and the token already exists and already works. Reloading on
tab selection — it would not fire for a destination the coach is already looking
at.

**Finding 4** is separate and simple: `home_del_entrenador.dart` has no mention
of a join request at all. `ResumenDelEntrenador.de(...)` is built from plans,
assignments and swimmers-with-records; waiting requests are not among its
inputs. The queue reads them itself in `_cargarIngresos`
(`cola_del_entrenador.dart:135`), apart from `_cargar` on purpose, so that a
failing request queue does not take the rest of the screen down. The same
separation is kept: the count is read apart, and its failure says so instead of
blanking the Home.

---

## R3 — One completeness rule, and the gate was circular (US3, finding 5)

**Measured.**

- `peticion_del_nadador.dart:251`:
  `_fichaCompleta(ficha) => ficha.categoria != null && ficha.pruebaObjetivo.trim().isNotEmpty`.
- `Nadador.faltas` (`nadador.dart:166`) reports name, `categoria` and
  `estiloObjetivo`. `pruebaObjetivo` is not in it.
- `pantalla_perfiles.dart:314` enables saving when `faltas.isEmpty`, and line 247
  does write `pruebaObjetivo` — but nothing requires it.
- **The guarded screen already asks for both.** Its own first two questions are
  `pregunta-estilo` «¿Qué quieres trabajar?» (line 394) and `pregunta-prueba`
  «¿Qué prueba te viene?» (line 412).

So the gate refuses her entry to the screen whose first two questions fill the
field it waits for, and the message blames the coach for not having filled what
the design puts in her hands. Nobody can satisfy it from where it puts them.

**Decision**, by the coach on 2026-12-09: a complete profile is **name and
category**. `estiloObjetivo` and `pruebaObjetivo` both leave the completeness
rule; they are the request's, answered by the swimmer. The rule lives in one
place — `Nadador.faltas` — and the gate uses it instead of its own predicate.

**What still needs the target style**: `criterios.dart:498-524` and
`agregacion_plan.dart:156-172` read `plan.estiloObjetivo`, not the profile's. A
plan generated from a request already carries one. So removing it from the
profile rule does not touch the audit, and a test must say so.

---

## R4 — Synonyms are declared, not deduced (US4, finding 6)

**Measured.**

- `biblioteca.dart:56` says `_normalizar` handles case and spaces only: *"**No**
  corrige tildes ni acepta..."*. There is no synonym layer anywhere in `lib/`;
  the word does not appear.
- The silence is at `analizador.dart:1016`:
  `candidatos.where((t) => t.texto.length > 1 && t.texto == t.texto.toUpperCase())`.
  Only tokens written **entirely** in uppercase can become a reported fragment.
  Anything else falls through to `return const _Resolucion(null, [])` — no
  exercise and no report.
- Feature 015 already wrote this defect down in the code it had to work around,
  at `analizador.dart:712-716`, and assigned it here.

**Decision**: a declared synonym table — his inflection → the Library's
`nombreBase` — consulted by the Library lookup, with the Library's own spelling
still being what is stored, as FR-004 of feature 002 requires.

**Rationale**: `indice_terminos.dart` already set the precedent and wrote down
why, in a comment worth obeying: it refuses letter-similarity because that would
match `patada` with `brazada` before `dosiflexión` with `dorsiflexión`, and it
refuses to deduce terms because the coach declares each way of naming a thing.
A stemmer would be exactly the "parecido de letras" that file rejects. Significant-word
matching, which that index does use, is not enough here either: «Rozando» and
«ROZAR» differ by inflection, not by a stopword.

**And the silence is fixed separately**: an unresolved candidate is reported
whatever its capitalisation. The two travel together because synonyms fix the
match and this fixes what happens when the match still fails — a near-miss that
is silently dropped is worse than one that is refused, because he cannot see
what he lost.

---

## R5 — Findings 7 and 8 are one cause (US5)

**Measured.** `tres_propuestas.dart:96` `tresPropuestasPara(categoria)`:

- When `categoria.usaAtr` is **false**, all three proposals are built from
  `_objetivosDe(FaseAtr.acumulacion)` with **`fase: null`**. They differ only in
  `componenteAcentuado` and in the title derived from it.
- When it is **true**, each proposal gets its own `FaseAtr`, so the zone split
  differs and the three months really are three.
- `categorias.dart`: `usaAtr: false` for **Iniciación** and **Tecnificación**,
  and `true` for Precompetitivo, Competitivo and Alto Rendimiento.

Those two are exactly the categories the roadmap names. So finding 7 is not a
separate bug from finding 8: **without ATR there is nothing to vary, because the
accented component is only a name.** The label comparison explains why nobody
saw it, not why it happened.

**Decision**: make `componenteAcentuado` change what is swum. The three
proposals then differ for every category, and the control compares what is swum
rather than the sentence describing it. `estructura_de_demostracion.dart:67`
already asserts the accented component is *"el eje que distingue las tres
(FR-008)"* — the assertion was true of the intent and false of the code.

---

## R6 — The zones' order is declared twice and they agree today (US7, finding 9)

**Measured.** `reparto.dart:22` declares `ordenDeZonas` as a seven-element
`const List<Zona>` in the order a1, a2, a3, at, resistenciaIntensiva, velocidad,
explosivo. `zonas.dart:97` declares the enum in the same order. They agree
exactly, and nothing fails if they stop agreeing.

**Decision**: derive the tie-break order from `Zona.values` and delete the
hand-written list. Lock it with a test that fails when the enum's order and the
order the generator uses diverge.

**Rationale**: the enum's declaration order already *is* the hardness order, and
feature 015's `N` resolution uses it directly. One declaration, and the trap
disappears instead of being documented.

---

## R7 — The implements rule needs no probability (US8, finding 10)

**Measured.**

- `serie.dart:10` declares seven implements: `aletas`, `palas`, `palasPequenas`,
  `pullBuoy`, `snorkel`, `paracaidas`, `caucho`.
- `generador.dart` writes **no** implement: the only two mentions
  (lines 654, 759) copy `serie.implementos` from what was already there.
- The generator writes exactly one modifier, `Modificador.recuperacion`
  (`generador.dart:544`), so there is no `PN`/`BR` marking to deduce the family
  from either.
- **The name cannot stand in**, measured over `assets/biblioteca/ejercicios.json`:
  70 exercises, of which 7 carry "PATADA" in the name. Among them
  `CLAVADO + SUB + 6 BRAZADAS` is not an arm drill, and `BRAZADA CORTA – CODOS
  JUNTOS` is full swimming with a short stroke. Matching on names would both
  invent and miss.
- The 70 break down as 23 Libre, 18 General, 10 Espalda, 10 Pecho, 9 Mariposa.

**Decisions, all his, on 2026-12-09:**

| Case | Implement |
|---|---|
| Kick-only, any style but breaststroke | **Fins** |
| Kick-only, breaststroke | **None** — the fin fights the kick |
| Arm-only | **Paddles** |
| Everything else, central block included | **None**; he places them |

**The 90% is not a percentage in the code.** "Almost always" plus a stated
exception is deterministic by construction; nine-of-ten by count or by position
would have had to count series, and the same request must give the same session.

**One reading taken rather than asked**: where a kick-only exercise's catalogue
style is `General` and the series declares the style it is swum in, the style
that decides the breaststroke exception is **the one the series is swum in**. It
is the only reading under which his rule means what he said — a breaststroke kick
with fins is still a breaststroke kick with fins whatever the catalogue says.

**The classification is data and it is his**, all seventy, by his decision. The
per-exercise marking can also say "no implement", so an exception he finds while
marking needs no code change.

---

## R8 — The diagnosis catalogue is already built (US6, finding 2)

**Measured.** `pantalla_peticion.dart:61` holds `_diagnostico` as a
`TextEditingController`; line 94 passes `diagnosticoTecnico: _lineas(_diagnostico)`
— the prose, split into lines. `indice_terminos.dart` already resolves a phrase
to prioritised exercises by significant words, and already refuses to guess:
*"Cada forma de nombrar un error la declara el entrenador."*

**Decision**: offer the index's declared phrases plus the exercises'
`errorQueCorrige` values as the list, by his decision of 2026-12-09, and keep
free text as an escape hatch for a diagnosis the catalogue has no entry for.

**Rationale**: the engine stops parsing prose for the cases the catalogue covers,
and the cases it does not cover are still expressible instead of being lost.

---

## What this research changes in the roadmap

| Finding | What the roadmap said | What the code says |
|---|---|---|
| 1 | One defect, not two | Confirmed, and it is three symptoms of one cause: no draft is written, so the editor's own save is off and the delete control is never offered |
| 3 | "A filter rather than a second source" | Not a filter. The wake-up token exists, fires on accept, and was spent on `Análisis` only |
| 5 | "Underneath it is a question: who picks the target event" | The gate is circular: the guarded screen's own first two questions fill the field it waits for |
| 7 | The control compared labels | True, and that is why it was invisible; the cause is that non-ATR categories get `fase: null` and differ only in a name |
| 9 | Hand-written order duplicates the enum's | Confirmed exactly, and they agree today |
| 10 | "Classifying 70 exercises" | Seventy exactly, and the generator writes no modifier either, so nothing can be deduced |
