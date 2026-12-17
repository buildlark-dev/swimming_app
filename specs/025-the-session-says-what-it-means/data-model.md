# Data model — 025

**Almost nothing here is new.** Two of the three entities already exist and are
listed so the plan says what it is extending; one field changes meaning and one
repository is added.

## Already there, and used as they are

### `LineaDeParte` — `lib/ui/nadador/lineas_de_parte.dart`

A presentation value built by `lineasDe(Parte)`. It owns no data: everything it
holds is derived from the series it stands for.

| Field | Today | After |
|---|---|---|
| `series` | the run it stands for | unchanged |
| `repeticiones` | **the first series' count** | **the combined count** — `series.length × series.first.repeticiones` |
| `distancia` | the shared distance | unchanged |
| `zona` | the shared zone, nullable | unchanged |
| `etiquetaTecnica` | `TEC L`, `TEC E`… nullable | unchanged |
| `nombres` | drill names, empty for a run of one | unchanged; **what changes is how they are written**, with each one's share |
| `metros` | the true sum (invariant L1) | unchanged |

**Invariant to add, FR-001b**: `repeticiones × distancia == metros`. It holds
by construction once `repeticiones` is combined, because `_seJuntan` forces
every series in a run to share both numbers. It is stated as an invariant
anyway, because the two drifted apart once already and nothing noticed.

**Invariants kept from the 014/016, unchanged**:

- **L4** — a run of one carries no `nombres`, and reads byte for byte as today.
  Its count was never wrong.
- **L3** — only consecutive series group, and only on equal repetitions,
  distance and zone, both technical. Order within a part is his.
- **L5** — collapsing happens on reading, never in the domain.

### `TerminoGlosario` — `lib/dominio/notacion/glosario.dart`

**Already exists, since feature 002, and nothing has ever written one.**

| Field | Meaning |
|---|---|
| `termino` | the word as it appears, normalised upper-case on lookup |
| `definicion` | what he wrote |
| `fechaIncorporacion` | when he clarified it |

This is the house FR-008 asks for. `Glosario` already takes
`incorporados: List<TerminoGlosario>` and already normalises; what it lacks is
anyone handing it a list.

### The four homes a term can have

No term belongs to two, so routing satisfies «one source» without merging
anything:

| Term | Home | Already holds |
|---|---|---|
| drill name | `Ejercicio` | `descripcion`, `errorQueCorrige` |
| intensity | `ZonaTid` | `descripcion`, all seven |
| implement | `Implemento` | `abreviatura`, `nombre` |
| modifier | `Modificador` | `abreviatura`, `nombre` |

## What this feature adds

### `RepositorioGlosario`

The way into the house that does not exist. Reads the clarified terms so a
`Glosario` can be built with them, and writes one when he clarifies it.

| Operation | Why |
|---|---|
| read all | to build the `Glosario`, and to answer offline (FR-007) |
| write one | so a clarification survives the screen closing — the lesson of the 023's signature |

**Readable with no connection** is a requirement, not a nicety: she reads at the
poolside. Whether that means the existing local store or something else is an
implementation choice for `/speckit-tasks`, not a model decision.

### `SignificadoDeTermino` — the answer, not a stored thing

What a lookup returns. It owns nothing; it is one of three outcomes:

| Outcome | When | What it says |
|---|---|---|
| found | the term has a meaning in its home | the meaning, and which family it came from |
| **not explained yet** | the term is known but has no meaning | the term by name — **never a guess** (FR-006, and rule R3 of the 002) |
| not a term | the text is not vocabulary | nothing to ask about |

**The middle one is the important one.** It is what makes the feature
deliverable with the table empty, and it is already this project's rule: «un
término ausente del glosario y de la Biblioteca se trata como desconocido: se
pregunta, no se supone».

## What is explicitly not modelled

- **A meaning written by the app.** Principle IV. There is no field for a
  generated definition and no code path that could fill one.
- **Anything in the stored plan.** Grouping is presentation; a session before
  and after this feature holds the same series, metres and order (SC-003).
- **Per-swimmer vocabulary.** A meaning is about a word, not about a person. No
  name, no identifier, nothing that could reach a log (FR-011).
