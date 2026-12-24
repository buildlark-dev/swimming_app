# Data Model: The In-Person Session (022)

## `HoraAbierta` — an hour the coach has opened

| Field | Rule |
|---|---|
| `id` | **Non-empty.** An hour without one has no route to live at. |
| `empiezaEn` | When the hour starts. **Must be in the future to be opened or booked** (FR-005). |
| `lugar` | Where it happens. **Defaults to the fixed pool** and is never blank (FR-016). |
| `centavosCotizados` | The quote for this trip. **Never below the floor** (FR-009), which comes from the single source of truth. **Written server-side only** (FR-008). |
| `sostenidaHasta` | **Absent while free.** Set when a family arranges an appointment and payment is pending. See I21. |
| `sostenidaPor` | Absent while free. Who is arranging. |
| `reservadaPor` | **Absent until paid.** Absent → value, once. Same predicate as 021. |
| `reservadaEn` | Server stamp, set with `reservadaPor`. |

**`lugar` sits where 021's `enlace` sat.** That is the whole shape difference, and
why that entity's rule transfers.

**Why this is a sibling of `PlazaDeEncuentro` and not the same entity**: the
fields overlap, the lifecycle does not. A meeting slot has no hold, no quote and
no reschedule count, and must not grow them — one thing answering two questions is
what 020 spent a feature undoing.

## `CitaPresencial` — what a paid booking becomes

| Field | Rule |
|---|---|
| `id` | Non-empty. |
| `horaId` | Which hour it is for. |
| `nadadorId` | Whose it is. |
| `centavosPagados` | What was actually charged. **Never changed afterwards** (FR-012). |
| `lugar` | Copied from the hour at purchase. The pool, or the home address given for **this booking only** (FR-018). |
| `yaSeTraslado` | **`false` at purchase, `true` after the one move.** This field is the only thing that makes "once" enforceable (FR-021, FR-022). |
| `pagadaEn` | Server stamp. |
| `devueltaEn` | Absent unless refunded. Reachable only by the coach, for his own absence (FR-024). |

**A "once" that is not stored anywhere is a promise with no mechanism.** That is
why `yaSeTraslado` is a field and not a derivation.

## The floor and the fixed pool

Both belong in the single source of truth
(`lib/dominio/suscripcion/niveles.dart`), beside the quotas and caps:

- **The floor** — the least a session costs. Same for everyone.
- **The fixed pool** — the public place, same for everyone, **not personal data**.
- **The hold window** — short, and explicitly **not** `DIAS_DE_VIGENCIA`.

**No figure appears in a widget, and no figure in pesos appears in this document
or any other artifact.**

---

## Table 1 — What a family is told when an hour cannot be had (4 cells)

The gates run in order, and the message must name the **first** reason, not the
most recent one. **Both axes vary in every cell.**

| | Hour is free | Hour is taken |
|---|---|---|
| **In the future** | the hour can be arranged | `hora-ya-reservada` |
| **In the past** | `hora-pasada` | **`hora-pasada`** — the cell that measures something |

**The bottom-right cell is the one that measures anything.** An hour that is both
past and taken must say it is past: telling a family it was taken implies it could
otherwise have been had, which is false. A test that only varies one axis passes
without measuring — the trap that hollowed out 025's T038, 026's first gate and
027's control 10.

## Table 2 — Who may do what to an hour (4 cells)

| | The coach | A family |
|---|---|---|
| **Open or withdraw an hour** | allowed; **withdraw refused once paid** (FR-006) | **denied** |
| **Arrange, pay, reschedule** | denied on another's behalf | allowed, **only for herself** |

The crossed cells prove the query filter and the rule predicate do different jobs:
**the filter decides what is asked for, the rule decides whether it is allowed. A
rule does not filter; it denies.**

---

## Invariants

### New in this feature

- **I21 — A hold is only a hold while its window has not passed.** Nothing may
  trust `sostenidaHasta` being present; only `sostenidaHasta` compared against
  now. This is the cost accepted in research Finding 1 and it carries a measured
  control.
- **I22 — An hour is held or booked by exactly one family.** `reservadaPor` goes
  from absent to a value once, enforced by the rule with `in` and never
  `== null`. **Proved with real concurrency**, reusing 021's merged eight-way
  test.
- **I23 — An appointment moves at most once.** `yaSeTraslado` is `false` → `true`,
  once, and never back.
- **I24 — A charged amount never changes.** `centavosPagados` is write-once, and
  `centavosCotizados` cannot be edited once an hour is paid for.
- **I25 — No place other than the fixed pool is kept beyond its own booking.** A
  home address never carries to the next booking and never reaches a profile.

### Inherited, not touched, and asserted so

- **I17** — a 021 slot is held by exactly one swimmer.
- **I18** — a spent meeting is recorded at most once.
- **I19** — the product records nothing of a virtual meeting.
- **I20** — a 021 booking belongs to the slot's month.
- **FR-015 of 020** — reaching a cap affects nobody already subscribed, including
  on renewal.
- **The instance ceiling** — declared in `index.ts` and nowhere else, because a
  deploy once failed there and took out eight functions.
- **One scheduled job** — `hasLength(1)`, which is why the hold is not swept.
