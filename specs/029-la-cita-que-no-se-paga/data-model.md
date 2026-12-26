# Data Model: The appointment that cannot be paid for

**Feature**: 029 · **Branch**: `029-la-cita` · **Date**: 2026-12-26

Nothing here reshapes `HoraAbierta`, `PlazaDeEncuentro` or `CitaPresencial`
beyond what this feature needs, and where it needs something the section says so
explicitly.

---

## The two tables, which are what stops everything else passing on empty

**A test that moves only one axis of a two-axis table measures nothing.** That
trap left 025's T038 hollow, 026's gate hollow and 027's control 10 hollow.
**Both axes vary in every cell below**, and in each table the cells that make it
a table rather than a list are marked.

### Table 1 — What was bought × the hour's state when the payment lands

The webhook's decision. **Read `partes[1]` of the reference first** (research
F1); act only after.

| | **Hour still free** | **Hour already taken** |
|---|---|---|
| **An appointment (`cita`)** | Appointment created, hour marked reserved, family told. **The path this feature builds.** | **No appointment.** Both told; family offered the two ways out (D2). ← *the cell that pays for the table* |
| **A subscription (a tier)** | Tier granted. **The existing path, reached by the same decode, and its suites pass unedited.** | Tier granted, **unchanged** — an hour's state is nothing to do with a subscription. ← *the cell that proves the branch does not leak* |

**Why the bottom row is not filler**: without it, an appointment branch that ran
for every approval would pass every appointment test. The bottom-right cell is
the one that fails if the new branch reads the reference loosely.

### Table 2 — Does the caller hold this hour × is the hold still alive

The gate on the new appointment-payment call (research F3).

| | **Hold still alive** | **Hold lapsed** |
|---|---|---|
| **The caller holds it** | **Allowed.** The hold is the authorization; this is the only cell that opens a payment form. | **Refused**, and she is told the hour is gone **before** paying (FR-014). |
| **Someone else holds it, or nobody does** | **Refused.** Paying for an hour that is not yours is booking in another family's name. ← *the cell that pays for the table* | **Refused.** Both reasons apply and either alone is enough. |

**Why the bottom row is not filler**: without it, a gate that only checked the
clock would pass every positive test. These two cells are what stops a family
paying for an hour she never held.

---

## Entities

### `HoraAbierta` — unchanged in shape, newly reachable in state

Already exists. This feature **adds no field**. What changes is *who* moves it to
reserved and *when*: the server, at approval, instead of a client, at will.

- `reservadaPor` **present** already means "paid, do not touch" everywhere —
  delete refuses it, the coach's own edit refuses it, releasing refuses it. The
  block D2 asks for is **that existing concept reached at the right moment**, not
  a new one.
- `sostenidaPor` / `sostenidaHasta` keep their meaning and their **30-minute**
  window. **Nothing trusts `sostenidaHasta` to be present** — it is only ever
  compared against now (I21), because the hold is not swept.
- **The keys are asked with `in`, never `== null`**: a document carrying the key
  set to null **carries it**, and asking for null would let a second hold through.
  019b closed that after nine features without exercising it.

### `CitaPresencial` — unchanged in shape; its writer changes

Already exists with `horaId`, `nadadorId`, `centavosPagados`, `lugar`,
`yaSeTraslado`, `pagadaEn`, and `devueltaEn` when refunded. **No field is added.**

**What changes is who may create it: the server, and only on an approved
payment.** The client-side create closes (research F2), which is the free door.
`yaSeTraslado` keeps being the mechanism for 022's single reschedule — a "once"
that is not stored is a promise without a mechanism.

**Identity, stated rather than assumed**: `nadadorId` is the **profile id**, which
for a swimmer who signed herself up equals her account uid, and for a profile the
coach created does not. The rules compare it against `request.auth.uid`, so
**fixtures use visibly different values for the two** — passing one where the
other belongs must break the test. 4175 Dart tests and 410 rules tests were once
green over two dead features for exactly this reason.

### `SolicitudDePago` — gains the hour it already reads

Server-only (`allow create: if false`), and that is kept: whoever could write
there would mint their own token summary and issue themselves a payment link.

- It already carries `horaPedida`, **written at `suscripcion.ts:640` and never
  read again** — one line in the whole file. **This feature gives it its reader.**
- It gains `horaId` written at request time by the new callable, which is what
  `iniciarElPago` has always read **from the request and never from the input**.
- **It is the home of the in-flight state** (research F6): a request of hers
  naming an hour, with no settled transaction answering it, *is* "the payment is
  on its way". No status field is added to the appointment, because an
  appointment that is not confirmed must not exist (FR-012).

### `TransaccionDePago` — unchanged

Already records `estadosVistos` and the reference. Its idempotency guard
(`vistos.includes(estado)`) is what makes one approval produce one appointment —
**and it is also why F1's throw is unrecoverable**, since `APPROVED` is recorded
before the decode. The decode moving earlier is the fix; the guard stays as it is.

### `PeticionDeDevolucion` — **new, and the only new record**

The race's refund request (D2, FR-015c). **It is its own record and not a field
on an appointment, because in that race no appointment was ever created** — there
is nothing to hang it on, and inventing a phantom appointment would be a document
claiming a session was bought for a session that never existed (research F5).

| Field | What it is | Constraint |
|---|---|---|
| which payment | the approved transaction being refunded | **Required.** FR-015c: he needs it to find the payment in the gateway's console |
| which family | whose money it is | the **profile id**, per the identity note above |
| asked when | when she chose "money back" | server time, never the client's |
| settled when | when **he** marked it done | absent until he marks it; **its absence is what keeps it in front of him** |

**What it must never hold**: a bank account, a card, or any payout destination
(FR-015e, FR-017a). The transaction already names its own method, which is the
only destination this feature recognises. **The app never asks.**

**Its lifecycle is two states and the second is terminal**: asked → settled.
There is no "rejected", because D2 gives the family the choice and him the
action; a refund he declines is a conversation, not a state.

### `EstadoNadador` — one field, read by two surfaces

`miCita` already exists and **nothing writes it**: `citaPuesta` appears twice in
all of `lib/` — its declaration and its use. This feature gives it a writer.

**Both surfaces read this same field** (D4, FR-011): the calendar, whose
`_laCitaQueTengo` branch is written and unreachable today, and the notice where
she lands. A source-walking test asserts the notice owns **no second reader** —
and fails if one appears. Care is not a mechanism; 021's defect was two layers
agreeing by hand.

---

## The port, from eight members to nine

`lib/dominio/presencial/citas_presenciales.dart` has eight: `horasAbiertas`,
`abrirUnaHora`, `retirarUnaHora`, `sostenerLaHora`, `confirmarLaCita`,
`soltarLaHora`, `trasladarLaCita`, `devolverElDinero`. **None reads a swimmer's
appointment.**

The ninth reads hers, and is **the first member that reads rather than writes**.
Its cost was accepted in D3 and is budgeted here: a Firestore rule and its suite,
**including the negative that another family cannot read it** (FR-013) — with the
positive behind it, because against a collection with no rule every denial passes
for the wrong reason.

`confirmarLaCita` keeps its declaration and **loses its client-side path**
(research F2). A dead path that looks alive is the condition that produced this
whole feature.
