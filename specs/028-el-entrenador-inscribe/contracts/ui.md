# Contracts: the screens and their keys (028)

**Phase 1.** These keys are contract and are used **literally**. Controls are
found **by key or by type, never by their text** — a rule this project has held
since 017, because text changes and a test that matches text fails for the wrong
reason.

Every UI test asserts first that what it is about to look at **exists** (017).
Every assertion about text compares **character by character**, because Flutter
trims silently.

---

## His screen — `lib/ui/comunidad/pantalla_inscribir.dart`

| Key | What it is |
|---|---|
| `pantalla-inscribir` | The screen itself |
| `crear-ficha` | Create a profile for someone he trains |
| `nombre-de-la-ficha` | Its name field |
| `invitar-con-codigo-$fichaId` | Issue a code — **the default** |
| `invitar-por-correo-$fichaId` | Issue by email |
| `correo-de-la-invitacion` | The address field, shown only on the email path |
| `el-codigo-emitido` | The code, shown so he can read it out |
| `ya-es-de-otra-comunidad` | Refusal: she belongs elsewhere (FR-012) |
| `sin-ficha-que-invitar` | Empty state: no profile selected |

**The default is not decoration.** `invitar-con-codigo-$fichaId` is the primary
control and `invitar-por-correo-$fichaId` the secondary, because the code path
stores no contact detail of hers at all (D2, research 4). A test asserts which
is which **by type**, not by position.

**No checkbox here is pre-ticked**, including anything that would opt into the
email channel.

## His list — `lib/ui/comunidad/invitaciones_pendientes.dart`

| Key | What it is |
|---|---|
| `invitaciones-pendientes` | The list |
| `invitacion-$fichaId` | One outstanding invitation |
| `emitida-el-$fichaId` | **The date it was issued.** Required: expiry is silent (D4), so this is the only way he learns an invitation is going stale |
| `retirar-invitacion-$fichaId` | Withdraw it |
| `sin-invitaciones-pendientes` | Empty state |

## Her side — redeeming

| Key | What it is |
|---|---|
| `canjear-invitacion` | Where she types the code |
| `codigo-de-invitacion` | The field |
| `invitacion-caducada` | **Expired** — never "invalid" (FR-010c) |
| `invitacion-retirada` | He withdrew it |
| `invitacion-no-encontrada` | Never existed |
| `falta-que-acepte` | Acceptance missing |
| `falta-el-consentimiento` | Guardian consent missing |
| `ya-perteneces-a-otra` | She is in another community (FR-012) |

### The negatives are mutually exclusive and are asserted together

`invitacion-caducada`, `invitacion-retirada`, `invitacion-no-encontrada`,
`ya-perteneces-a-otra` and `sin-invitaciones-pendientes` are **mutually
exclusive**. Every test asserting one asserts the **absence of the other four**,
through one helper so none can be forgotten — the shape 022 used, and the shape
that caught the duplicate-key crash the re-walk found.

**`falta-que-acepte` and `falta-el-consentimiento` are the pair that must never
collapse into one** (FR-015). They are different things missing: one sends him to
her, the other to her guardian. Confusing them misdirects him, which is the same
class of error as 022's `hora-ya-reservada` / `hora-pasada` pair, where confusing
them lied in both directions.

---

## The screen bank

Both new screens are added to `test/ui/tema/ayuda_pantallas.dart` **with their
callbacks**, which is what the bank needs in order to build them at all.

021 reported its two screens **NOT MEASURED** because the bank did not supply
theirs. 022 repaired the instrument instead of repeating the report and **found
two real defects in its own screens the moment it did**, neither visible to any
unit test. Repeating 021's report here would be choosing not to look.

Then: overflow, dark mode, and 200% font. The bank's 800×600 window **does not
build what falls below the fold**, so where these screens fall is checked rather
than assumed. If one still cannot be reached, it is reported **NOT MEASURED with
its reason**, never marked done quietly.
