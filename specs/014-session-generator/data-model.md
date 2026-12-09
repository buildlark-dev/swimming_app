# Phase 1 — Data model: three concepts, none of them stored

Nothing in this feature is persisted. The three new types are computed, used and dropped;
the two things that *are* stored — a plan and a demo month — keep exactly the shape they
have today. That is what makes FR-037 free rather than a migration.

---

## `ProgresionDelMesociclo`

**What it represents.** The coach's rule for how the weeks of a mesocycle move, one rule per
phase. It is the only place in the engine where that rule exists.

| Field | Type | Meaning |
|---|---|---|
| `fase` | `FaseAtr` | which phase this progression belongs to |
| `volumen` | `ComoSeMueveElVolumen` | `sube` (rises with a pull-back) · `seMantiene` · `baja` |
| `techo` | `ComoSeMueveElTecho` | `sube` · `seMantiene` |
| `escalon` | `int` | percent of the previous week, 5 today |
| `cadaCuantasBaja` | `int?` | 4 for Accumulation, null where there is no pull-back week |

**Validation rules.**
- Exactly one progression per `FaseAtr`. A phase with none is a compile-time gap, not a
  runtime default: the engine does not fall back to "rises" because a phase was forgotten.
- `escalon` is a percentage of the **previous week**, not of the range. Compounding is what
  makes 1900 → 2000 → 2100 come out as his numbers do.
- `cadaCuantasBaja` is a period, not a position. That is what makes a five-week mesocycle
  rise again at week five instead of treating the fall as "the last week".

**What it is not.** It is not a curve with a parameter. The three phases are three rules —
accumulate, hold, taper — which is what their names have always meant.

---

## `ObjetivoDelMicrociclo`

**What it represents.** What *this week* has to add up to: its volume per session and its
intensity target. Derived from the phase, the category and the week's position; held for
the duration of one composition.

| Field | Type | Meaning |
|---|---|---|
| `semana` | `int` | 1-based position in its mesocycle |
| `deCuantas` | `int` | how many weeks the mesocycle has |
| `volumenPorSesion` | `int` | metres, quantised to the pool length |
| `metrosPorZona` | `Map<Zona, int>` | the week's target by band — **may be zero for a band the phase names** |
| `techo` | `Zona` | the hardest band this week may hold |

**Relationships.** A `ProgresionDelMesociclo` plus a position produces one of these. The
`Presupuesto` consumes it instead of computing the split itself, which is the single change
that moves the unit.

**Validation rules.**
- `volumenPorSesion` is inside the category's range, except in Realisation where the taper
  rule allows below it. Outside that, the engine refuses with an impediment — it does not
  clip, because a clipped week silently stops being the week the rule asked for.
- The sum of every week's `metrosPorZona` over a whole mesocycle lands inside the phase's
  published envelope. **This is a property, proved by a pure test over every category,
  phase and length** — not an assertion in a comment and not an audit on each plan.
- `techo` never exceeds the hardest band the phase admits.

---

## `PapelDeSesion`

**What it represents.** What one session of the week is for: the metres it gets and the
bands it may hold. It is the thing that does not exist today, and its absence is why every
session of a week comes out alike.

| Field | Type | Meaning |
|---|---|---|
| `indice` | `int` | 0-based position in its microcycle |
| `metros` | `int` | the session's volume |
| `bandasPermitidas` | `Set<Zona>` | what may appear in it |
| `caracter` | `CaracterDeSesion` | `tecnicaYBase` · `carga` · `calidad` · `recuperacion` |

**Relationships.** An `ObjetivoDelMicrociclo` plus the number of sessions produces the
week's `List<PapelDeSesion>`, in calendar order. The generator composes one session per
role.

**Validation rules.**
- The roles' metres sum to the week's volume exactly. Volume is a hard constraint
  (precedence level 3); distribution has tolerance, volume does not.
- The roles' bands, unioned and weighted by metres, satisfy the week's `metrosPorZona`
  within tolerance.
- A role whose `caracter` is `tecnicaYBase` or `recuperacion` has no `at` and no
  `resistenciaIntensiva` in `bandasPermitidas`. **This is the invariant that makes finding 6
  impossible to reintroduce**, and it is stated here rather than left to the composer.
- Load ordering across the week follows the methodology: a `calidad` role never comes
  immediately after a `carga` role. The same rule `compositor_sesion.dart` already applies
  inside a session, applied across the week.

---

## `ComoSeLeeLaSesion`

Not a stored entity — a function over a composed session, named here because it replaces a
behaviour rather than adding one.

**In:** the session's series. **Out:** the one-line description and the previewed RPE.

**Rules.**
- The description names the **hardest band present**, whatever its share of metres.
- It states no characteristic the content does not support.
- The previewed RPE comes from the same band, not from the one with the most metres.
- The microcycle keeps being named by its accentuated component, as the methodology
  requires — and that name is never the source of a session's intensity description.

**What it replaces.** `_zonaDominante`, which answers "which band has the most metres". That
is a real question with a real answer; it was being used to answer a different one.

---

## `ExplicacionDeParte`

Not stored either. Derived at read time from a part that is already on the device.

| Field | Type | Meaning |
|---|---|---|
| `paraQueEs` | `String` | what this part is for |
| `porQueEstaEsaSerie` | `List<String>` | one line per series, from its zone and its exercise |
| `comoSeSiente` | `String?` | the zone's published RPE band, in words |
| `noSePudoExplicar` | `String?` | when the engine cannot say, it says that instead |

**Validation rules.**
- Every sentence traces to something the engine computed: the zone, the exercise **as the
  Library names it**, the phase, the accentuated component, the pace or the interval.
- No sentence makes any claim about the reader — her technique, her condition, her body.
  The engine has not seen her swim, and feature 013 built a whole month on saying so.
- An exercise name is reproduced exactly: no abbreviating, no rewriting, no correcting
  (FR-004 of feature 002, still standing).
- When a part cannot be explained, `noSePudoExplicar` carries the reason and the other
  fields are empty. There is no generic paragraph.
