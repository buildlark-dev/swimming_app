# UI Contract (022)

**Keys are contract and are used literally. Controls are found by key or by type,
never by their text.** Every assertion about text compares **character by
character**, because Flutter truncates silently.

## Hers — the calendar

| Key | What |
|---|---|
| `calendario-de-citas` | the calendar itself |
| `hora-libre-$horaId` | a free hour, choosable |
| `hora-ya-reservada` | this hour is taken |
| `hora-pasada` | this hour has passed |
| `sin-horas-abiertas` | **he has opened none** — said in words, not an empty grid (FR-004) |
| `lugar-de-la-cita` | where it will be, never blank (FR-016) |
| `pedir-en-mi-casa` | the opt-in for a home address (FR-017) |
| `direccion-de-la-cita` | the address field, **for this booking only** |

## The quote, before any payment field

| Key | What |
|---|---|
| `cotizacion-de-la-cita` | the complete amount (FR-013) |
| `reglas-antes-de-pagar` | **one move; missing the moved one means paying again; money back only if he cannot attend and no date works** (FR-014) |
| `pagar-la-cita` | goes to the payment screen |
| `cita-confirmada-$citaId` | the assignment, after settlement: hour, place, amount (FR-031) |

**`cotizacion-de-la-cita` and `reglas-antes-de-pagar` appear together and before
`pagar-la-cita`.** A rule a family meets only after it has cost them something is
the pattern principle VI forbids.

**The floor is never rendered where it could read as the price** (FR-010).

## Hers — an appointment she has

| Key | What |
|---|---|
| `mi-cita-$citaId` | the appointment |
| `trasladar-la-cita-$citaId` | move it — **removed, not disabled, once `yaSeTraslado`** |
| `ya-se-traslado-una-vez` | the refusal, naming that a session moves once (FR-022) |

**The move control is removed and not greyed out**, because a dead decoy has been
forbidden since 007 (H12). And **no refund control exists on her side**: D2 gives
her no path to one, so offering a dead one would be a false promise.

## His — opening hours

| Key | What |
|---|---|
| `abrir-una-hora` | open one |
| `lugar-de-la-hora` | the place, defaulting to the pool |
| `cotizacion-de-la-hora` | the quote he writes |
| `cotizacion-bajo-el-suelo` | refused, below the floor (FR-009) |
| `ver-la-hora-$horaId` | **what the family will see, character for character** (FR-011) |
| `retirar-la-hora-$horaId` | withdraw — **absent once paid** (FR-006) |
| `no-pude-asistir-$citaId` | his own absence, the only route to a refund (FR-024) |

## The mutually exclusive refusals

`hora-ya-reservada`, `hora-pasada`, `sin-horas-abiertas`,
`ya-se-traslado-una-vez` and `cotizacion-bajo-el-suelo` are **mutually exclusive
and asserted together**: the presence of one with the absence of the others.

**The pair most easily confused is `hora-ya-reservada` and `hora-pasada`**, and
confusing them lies in both directions — one says somebody else has it, the other
that nobody can.

Every UI test asserts first that the thing it is about to look at exists (017).
No countdown and no invented scarcity over an hour.
