# Phase 1 — Data model: the corrections batch

**Feature**: 018 | **Date**: 2026-12-10 | **Plan**: [plan.md](plan.md)

Five things change shape and two are new. Nothing moves between layers, and no
entity gains a personal field — principle V.

---

## 1. `Ejercicio` gains a classification (US8, new field)

`lib/dominio/biblioteca/ejercicio.dart`

| Field | Type | Constraint |
|---|---|---|
| `familia` | `FamiliaDeEjercicio` | Required in the packaged data; **comes from the coach and is never inferred from the name** (FR-014). Phase 0 measured why: 7 of the 70 carry "PATADA" in the name, and among them `CLAVADO + SUB + 6 BRAZADAS` is not an arm drill while `BRAZADA CORTA – CODOS JUNTOS` is full swimming. |
| `sinImplemento` | `bool`, default `false` | When true the implements rule writes nothing for this exercise, whatever its family. This is FR-015b: an exception he finds while marking the seventy needs no code change. |

```
enum FamiliaDeEjercicio { soloPatada, soloBrazada, ninguna }
```

**Why an enum of three and not two booleans**: an exercise cannot be both
kick-only and arm-only, and two booleans would let the data say it is.

**Where it lives**: `assets/biblioteca/ejercicios.json`, one value per exercise,
all seventy. `Ejercicio.desdeJson` reads it. A missing value is **not** defaulted
to `ninguna` silently: the packaged Library must be complete, and the test that
loads it says so, because a silent default is how a half-done classification
would look exactly like a finished one.

**The seventy, as Phase 0 counted them**: 23 Libre, 18 General, 10 Espalda,
10 Pecho, 9 Mariposa.

---

## 2. `TablaDeSinonimos` (US4, new)

`lib/dominio/biblioteca/sinonimos.dart`

| Field | Type | Constraint |
|---|---|---|
| `escrito` | `String` | How the coach writes it, e.g. «Rozando superficie». Compared with case and spacing normalised, as `Biblioteca._normalizar` already does. |
| `nombreBase` | `String` | The Library's own `nombreBase`, e.g. `ROZAR SUPERFICIE`. **MUST exist in the Library**; a synonym pointing nowhere is a lie and the loading test fails on it. |

**Declared, never deduced.** `indice_terminos.dart` already wrote down why and
this follows it: letter-similarity would match `patada` with `brazada` before
`dosiflexión` with `dorsiflexión`. A synonym that is not declared does not
resolve, and then the analyser **reports** it — which is finding 6's second half.

**What is stored is unchanged**: the Library's spelling. FR-004 of feature 002
holds, and a test asserts the stored plan never contains the inflection.

---

## 3. `Nadador.faltas` — one rule, three fields fewer (US3, changed)

`lib/dominio/entidades/nadador.dart`

| Today | After |
|---|---|
| `nombre`, `categoria`, `estiloObjetivo` | `nombre`, `categoria` |

And `peticion_del_nadador.dart`'s own predicate
`categoria != null && pruebaObjetivo.trim().isNotEmpty` is **deleted**: the gate
uses `faltas`.

**`estiloObjetivo` and `pruebaObjetivo` stay on `Nadador`** — they are still
useful once known, and `sugerencias.dart` and `estructura.dart` read them. What
changes is that neither makes a profile incomplete.

**What still needs a target style, and gets it from the request**:
`criterios.dart:498-524` and `agregacion_plan.dart:156-172` read
`plan.estiloObjetivo`. A plan generated from a request already carries one, so
nothing in the audit changes. A test asserts exactly that, because it is the
claim most likely to be wrong.

---

## 4. The generated plan becomes a draft (US1, no new field)

No field changes. What changes is **when** a `Plan` acquires an `id`:
`guardarBorrador(plan)` is called when the generated microcycle is opened for
review, and the returned id is given to the editor.

| Property | Before | After |
|---|---|---|
| `id` | `null` until signed | assigned on review |
| `estado` | `borrador`, unsaved | `borrador`, saved |
| `sePuedeBorrar` | never consulted — not listed | consulted, and it already says: only a draft, and never a mesocycle a macrocycle points at |

**Three symptoms, one cause**: with an id, it appears in `Ver Plan`, the editor's
`puedeGuardar` becomes true, and the delete control is offered.

---

## 5. The zones' order stops being data (US7, deleted)

`ordenDeZonas` in `lib/dominio/generacion/reparto.dart` — a hand-written
`const List<Zona>` of seven — is **deleted**. The tie-break order is read from
`Zona.values`, whose declaration order already is the hardness order and which
feature 015's `N` resolution already uses directly.

A test fails when the two diverge, so inserting a zone can no longer leave two
readers quietly disagreeing.

---

## 6. The accented component becomes a cause (US5, changed meaning)

`EstructuraDeDemostracion.componenteAcentuado` is a `String` today and stays
one, but it stops being only a name. `estructura_de_demostracion.dart:67` already
asserts it is *"el eje que distingue las tres (FR-008)"* — true of the intent,
false of the code.

**What Phase 0 found**: for a category with `usaAtr: false` — **Iniciación** and
**Tecnificación** — all three proposals are built with `fase: null`, so the only
difference between them is this string. That is why two of the three are the same
month, series for series.

So the component has to move the zone split, or the sessions, or both. The
control that checks it compares **what is swum**, never the sentence: comparing
labels is how this hid.

---

## 7. Waiting requests reach the Home (US2, read path only)

No entity. `ResumenDelEntrenador` gains a count of waiting join requests, read
**apart** from the rest, the way `cola_del_entrenador.dart:135` already reads
them apart from `_cargar` — so that a failing request read says so instead of
blanking the Home.

| Value | Meaning |
|---|---|
| `ingresosEsperando` | how many requests are waiting; `0` shows nothing |
| unreadable | the Home says it could not read them, and shows the rest |

---

## 8. The diagnosis stops being only prose (US6, changed input)

`Nadador.diagnosticoTecnico` stays `List<String>`. What changes is where the
strings come from: the screen offers the phrases declared in
`indice_terminos.dart` **and** the exercises' `errorQueCorrige` values, and
**keeps free text** as an escape hatch, by his decision of 2026-12-09.

A chosen entry reaches the engine as the catalogue's own phrase, so the engine
stops parsing prose for every case the catalogue covers.

---

## The implements rule is a function, not an entity (US8)

`lib/dominio/generacion/implementos.dart` — one place, so it cannot be declared
twice the way the zone order was:

| Input | Output |
|---|---|
| kick-only, style swum ≠ breaststroke | `[Implemento.aletas]` |
| kick-only, style swum = breaststroke | `[]` |
| arm-only | `[Implemento.palas]` |
| `ninguna`, or `sinImplemento` | `[]` |

**Deterministic by construction**: the output depends on the classification and
on the style swum. No count, no position, no chance. The 90% he spoke of is
"almost always" plus a stated exception, and the exception is a rule.

**The style that decides is the one the series is swum in**, not the catalogue's,
for the exercises the Library files as `General`. Stated in the spec as a reading
rather than asked, because it is the only one under which his rule means what he
said.
