# Port Contracts (022)

## `CitasPresenciales`

| Member | Contract |
|---|---|
| `horasAbiertas(desde, hasta)` | The hours in a range. Must not return hours in the past. |
| `abrirUnaHora(hora)` | Coach only. Refused without a place and without a quote at or above the floor. |
| `retirarUnaHora(horaId)` | Coach only. **Refused once the hour is paid for.** |
| `sostenerLaHora(horaId, nadadorId, hasta)` | Returns `bool`. **False means somebody arranged it first — not retried.** |
| `confirmarLaCita(horaId, nadadorId)` | Called after payment settles. Moves `reservadaPor` from absent to a value, once. |
| `soltarLaHora(horaId)` | Frees an hour whose hold has passed or whose appointment moved. |
| `trasladarLaCita(citaId, aHoraId)` | **Refused if `yaSeTraslado` is already true.** |
| `devolverElDinero(citaId)` | **Coach only, for his own absence.** No family-facing path exists. |

**`sostenerLaHora` returning false is the normal outcome of a race, not an
error.** The same shape as 021's `reservar`: the rule decides, the client reports.

## What the payment path learns

`iniciarElPago` gains one more source for the amount: **when the request names an
appointment rather than a tier, the amount is read from the hour's own document.**

- **The client sends a token and nothing that decides money.** FR-008 is not
  defended by a signature; it is defended by never reading an amount from input.
- The refusal *«Ese nivel no se cobra»* still applies to tier requests.
- No new function. No second scheduled job. The instance ceiling is untouched.
