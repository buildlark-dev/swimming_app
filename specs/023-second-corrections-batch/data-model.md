# Data model — the second corrections batch

Nothing new is invented. Four existing things change, and one of the changes is
personal data, which is why it is named first.

## Swimmer record (`Nadador`) — gains two fields on the coach's side

| Field | What changes |
|---|---|
| `fechaNacimiento` | Already exists on the entity and is already read by the consent gate. **The coach's form has no way to fill it**, so every swimmer he enrols reaches the gate without one. |
| `declaraSerMayorDeEdad` | Same: exists, read, unfillable from his form. |
| `categoria` | Unchanged in shape. What changes is that reading recovers it. |

**Principle V applies to the first of these.** A date of birth is personal data
about a person who is usually a minor. It is justified because the consent
gate — the thing that protects her — already depends on it and currently has to
assume the worst. It is minimal because no other new field is added. And it
must travel: whatever already erases and exports a swimmer's data has to carry
it, or Ley 1581's rights become partial.

**The declaration is the alternative for an adult who will not give a date**,
and `edad.dart` already handles both: the date decides when there is one, the
declaration decides when there is not, and with neither the answer is «minor».

### Category: one spelling written, both read

Stored today as the enum name (`iniciacion`). Read today by display name
(`Iniciación`). The resolution is that **reading accepts both** and writing
settles on one, so every existing record heals the moment it is read, with no
migration and nothing for him to re-enter.

Read tolerance is a migration path and is documented as one. Writing two
spellings is what caused this; accepting two **forever** would keep it alive.

## Plan (`Plan`) — one precondition gained, one lost

| | Today | After |
|---|---|---|
| Deliverable | approved | approved **and assigned to a swimmer** |
| Deletable | draft, and not inside a macrocycle | **any state**, with its cost shown first |

**These two pull in opposite directions and that is deliberate.** Delivery gets
stricter because a plan delivered to nobody helps nobody; deletion gets looser
because he asked for it after being told what it costs.

**`sePuedeBorrar` stops being a state question.** It becomes a permission
question, and the cost of the answer is shown before it is acted on: how many
sessions, whether it is delivered, whether she has recorded anything.

**Immutability is not repealed.** A signed plan still cannot be *edited*. What
changes is that it can be *removed*, and the two have to stay distinguishable
in the rule as well as in the entity.

## Pace estimate (`EstimacionDuracion`, `ritmoMedioMetrosPorMinuto`)

| Category | Was | Is |
|---|---|---|
| Iniciación | 15 | **25** |
| Tecnificación | 18 | **35** |
| Precompetitivo | 25 | **50** |
| Competitivo | 33 | **65** |
| Alto Rendimiento | 40 | **75** |

Confirmed by him on 2026-12-15 against what he sees at the pool. Precompetitivo
is 50 exactly and the five average 50 exactly, which satisfies both readings of
what he asked for.

**The estimate gains the pool length**, at 2% slower for 50 m — under a minute
on a 36-minute session — and keeps its standing declaration that it is an
assumption of ours.

**And it gains his sentence, in his words**: «Las sesiones llevan ese tiempo de
nado efectivo, lo demás es el tiempo de explicación». That is the only thing
that explains why 36 minutes of swimming fit inside a declared session of 60,
and without it the next person to read the table will think it is wrong.

## Request validation (`Impedimento`)

The volume-versus-minutes check stops producing a blocking impediment and
starts producing a warning that carries **how much volume does fit**, not only
that the minimum does not. The shape already exists: the per-block Issurin
warnings say «Se avisa y decide usted», and this joins them.

## Swimmer's request (`RespuestasDePeticion`)

`fechaDeCompetencia` is already a `DateTime?` and already carries any date. The
shortcoming is the screen, which offers four fixed horizons. **No model change
is needed** — which is worth writing down, because it means this finding is
cheaper than it looks.
