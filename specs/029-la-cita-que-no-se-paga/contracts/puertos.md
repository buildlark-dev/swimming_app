# Contracts: ports and server calls

**Feature**: 029 · **Branch**: `029-la-cita` · **Date**: 2026-12-26

---

## `CitasPresenciales` — the ninth member

`lib/dominio/presencial/citas_presenciales.dart`. Eight members today, none of
which reads a swimmer's appointment. The ninth does, and is **the first that
reads rather than writes**.

### `laCitaDe(nadadorId)` → `CitaPresencial?`

| | |
|---|---|
| **Takes** | the **profile id** (not the account uid — see the identity note in `data-model.md`) |
| **Returns** | her confirmed appointment, or nothing. **Never an unconfirmed one** (FR-012) |
| **Rule behind it** | she reads hers, her coach reads his community's, **nobody else reads anyone's** (FR-013) |
| **Dart type crossing in** | none. Firestore types stay in `lib/datos/` (principle II) |

**Its negative needs a positive beside it.** Against a collection with no rule,
every denial passes for the wrong reason, so the suite asserts **both** that she
can read hers **and** that another family cannot.

### `confirmarLaCita` — declaration kept, client path removed

Declared at `citas_presenciales.dart:25`, implemented at
`citas_en_firestore.dart:100`, **called by nobody**. After this feature the
server confirms (research F2), so the client-side write path **goes**. A dead
path that looks alive is the condition that produced this whole feature.

### `devolverElDinero` — gains its first caller, for 022's case only

It **moves no money**: it stamps `devueltaEn` (research F5). It serves 022's own
D2 — a refund on an appointment that exists. **It is not the race's path**,
because in that race no appointment was ever created and it keys on `citaId`.

---

## `OperacionesDelServidor` — one new member

`lib/datos/servidor/operaciones.dart`. Today `pedirElPago({nadadorId, canal})`
calls `emitirSolicitudDePago`, which is **coach-only** and stays that way.

### `pedirElPagoDeUnaCita({nadadorId, horaId})`

A **separate** member calling a **separate** server function. Not a mode of
`pedirElPago`.

**Why separate, and this is the plan's load-bearing reason**: the two gates ask
different questions. `emitirSolicitudDePago` asks "are you the coach", for a
stated reason — a swimmer billing her own family is not a path that needs to
exist. This one asks **"do you hold this hour, and is the hold alive"**, because
she is paying for an hour she herself holds and **the hold is the authorization**.
One callable whose permission check depends on its payload is how 028's
origin-versus-caller defect was born.

---

## Server calls

### `emitirSolicitudDePago` — **not touched**

Coach-only, `suscripcion.ts:1221`. Its suites must pass **unedited**, verified
with `git diff --stat` (FR-020).

### `emitirSolicitudDePagoDeUnaCita` — new

| | |
|---|---|
| **Gate** | Table 2 of `data-model.md`: **both axes**, caller-holds-it × hold-alive. Only the top-left cell opens a payment form |
| **Writes** | `horaId` into the payment request — which `iniciarElPago` has always read **from the request and never from the input** |
| **Never** | takes an amount from the caller, in any form (FR-003). The quote is the hour's own |
| **Refuses** | an hour already reserved, **before** any payment form (FR-014b), so the second payer is not charged |

### `iniciarElPago` — **not touched**

`suscripcion.ts:622-652`. Already correct: reads `horaId` from the request,
checks the hour exists, applies `SUELO_PRESENCIAL`, writes
`{horaPedida, referencia, pedidoEn}`.

### `webhookDeWompi` / `anotarLaTransaccion` — the decode moves, the guard stays

**What was bought is decided from `partes[1]` before anything acts** (research
F1, Table 1). Today `partes[1]` is read as the tier and `partes[2]` as the
cycle, so an appointment payment calls the grant with tier `cita`, which
**throws**, escapes an unguarded `await`, and — because `APPROVED` is recorded
**before** the decode — is dismissed as `repetida` on every retry.

| | |
|---|---|
| **Appointment + hour free** | create the appointment, mark the hour reserved, tell her |
| **Appointment + hour taken** | **no appointment**; tell both; offer the two ways out (D2) |
| **Subscription** | **unchanged path, unchanged suites** |
| **Unrecognised** | recorded and surfaced — **never thrown**, because a throw after `APPROVED` is unrecoverable forever |
| **Reported twice** | **one** appointment, **one** charge (FR-007). The existing `vistos.includes(estado)` guard is what provides this and is not altered |

**No new `onSchedule`.** The lock at `cancelar_y_vencer_test.dart:290` asserts
`hasLength(1)` and is **not edited**.

### The refund request — reaches him and stays

`PeticionDeDevolucion` (see `data-model.md`). Identifies **which payment**
(FR-015c), holds **no destination of any kind** (FR-015e, FR-017a), and its
**unset settled-mark is what keeps it in front of him**. The money moves in the
gateway's console, by his hand (D5). **The app never refunds.**

### "Book another time" — the money carries

FR-015b: the already-approved transaction is what the new hour's appointment
cites, instead of demanding a second payment. **Nobody is charged twice.**
