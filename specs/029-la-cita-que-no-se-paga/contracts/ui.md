# Contracts: the UI keys

**Feature**: 029 · **Branch**: `029-la-cita` · **Date**: 2026-12-26

**Keys are contract and are used literally.** Controls are found **by key or by
type, never by their text**. Every UI test asserts first that what it is about to
look at exists (017). Every assertion about text compares **character by
character**, because Flutter clips silently.

---

## Keys that already exist and are reused, not reinvented

`lib/ui/presencial/calendario_de_citas.dart` already carries these. **None is
renamed.**

| Key | What it is today |
|---|---|
| `calendario-de-citas` | the calendar itself |
| `hora-libre-$horaId` | an hour she can take |
| `hora-apartada-por-ti-$horaId` | one she is holding |
| `hora-ya-reservada-$horaId` | one somebody paid for |
| `hora-pasada-$horaId` | one already gone by |
| `sin-horas-abiertas` | he has published none |
| `no-se-pudieron-leer-las-horas` | the read failed |
| `lugar-de-la-cita`, `cotizacion-de-la-cita` | where, and what it costs |
| `reglas-antes-de-pagar` | what she agrees to before paying |
| `pedir-en-mi-casa`, `direccion-de-la-cita` | 022's D3 option |
| **`pagar-la-cita`** | **the button that lies — see below** |
| `mi-cita-$citaId`, `cita-confirmada-$citaId` | the confirmed appointment, **unreachable today** |
| `trasladar-la-cita-$citaId`, `ya-se-traslado-una-vez` | 022's single reschedule |

### `pagar-la-cita` — the sharpest statement of the gap, measured

Its label is **«Pagar y reservar esta hora»** and its handler is
`widget.alPedirLaHora(...)`, wired to `pedirUnaCita` → `sostenerLaHora`
(`calendario_de_citas.dart:206-212`). **It holds the hour and does neither of the
two things it says.** The key stays; its handler gains the payment step.

**This is also a text-versus-behaviour lie the app shows today**, which is why a
UI test asserting the button exists would pass while nothing works — the 020
lesson, that behaviour tests pass over a control built and unwired.

---

## Keys this feature adds

### The window between paying and confirming (D1, FR-016)

| Key | What it says |
|---|---|
| `pago-en-camino-$horaId` | the payment is on its way; the appointment appears when it lands |

**Never shown together with `cita-confirmada-$citaId`** — the two are mutually
exclusive states of the same thing.

### The race and its two ways out (D2, FR-015a)

| Key | What it says |
|---|---|
| `la-hora-se-perdio-$horaId` | she paid and the hour had gone |
| `escoger-otro-horario` | book another time, with the money already paid |
| `pedir-la-devolucion` | ask for the money back |
| `devolucion-pedida` | he has it, and it is not instant (FR-015d) |

**`escoger-otro-horario` and `pedir-la-devolucion` are offered together and
neither is preselected.** No checkbox is ever preselected.

### The refusal to the second payer (FR-014b)

| Key | What it says |
|---|---|
| `espacio-ya-tomado-$horaId` | «Este espacio ya fue tomado por otra persona, escoge otro horario» |

**Asserted character by character**, because this exact sentence is the coach's
own wording and Flutter clips.

### The notice where she lands (D4, FR-011)

| Key | What it says |
|---|---|
| `aviso-de-mi-cita` | she has an appointment, and when |
| `aviso-pago-en-camino` | a payment of hers is in flight |
| `aviso-hora-perdida` | the race happened and a choice is waiting |
| `sin-avisos-de-citas` | there is nothing to tell her |

### His side: the refund request (FR-015c)

| Key | What it says |
|---|---|
| `devoluciones-pendientes` | the list |
| `devolucion-de-$peticionId` | one request, naming **which payment** |
| `marcar-devolucion-resuelta-$peticionId` | he settles it |
| `sin-devoluciones-pendientes` | none waiting |

---

## The mutually-exclusive sets, asserted together by one helper

**Presence of one with the absence of the others**, the 022 shape that caught the
duplicate-key defect in the walk. Two sets here:

**Set A — the state of an hour she is dealing with**:
`pago-en-camino-$horaId`, `la-hora-se-perdio-$horaId`,
`espacio-ya-tomado-$horaId`, `cita-confirmada-$citaId`.

**Set B — what the notice says**: `aviso-de-mi-cita`,
`aviso-pago-en-camino`, `aviso-hora-perdida`, `sin-avisos-de-citas`.

**Never collapsed into one message**: `la-hora-se-perdio-$horaId` (she paid, the
hour went) and `espacio-ya-tomado-$horaId` (she has not paid, pick another).
They are different things and confusing them tells a family they lost money when
they did not, or that they did not when they did — the same class of error as
022's `hora-ya-reservada` / `hora-pasada` pair, which lied in both directions.

---

## The screen bench

`test/ui/tema/ayuda_pantallas.dart` measures every new screen **if it is supplied
with its calls**. 022 fixed the instrument and found **two** real defects; 028
gave it **six** screens and found **three** more. This is a record, not a
promise. The count stands at **35** and rises here.

Its **800×600 window does not build what falls below the fold**, so where a
control lands matters. A screen the bench cannot reach is reported **NOT
MEASURED, with its reason**.
