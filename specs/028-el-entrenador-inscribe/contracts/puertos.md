# Contracts: ports and callables (028)

**Phase 1.** Every member says **which identifier** each argument carries. That
is not documentation style: the re-walk of 2026-12-24 found two features dead
because one identifier was passed where the other belonged, with every test
green. See [research.md](../research.md) finding 3.

Throughout:

- **account id** — the Firebase `uid`; what `request.auth.uid` is compared to.
- **profile id** — the `nadadores/{id}` document id; not a uid for a
  coach-created profile.

---

## The Dart port

`lib/dominio/comunidad/invitaciones.dart` — abstract, no Firebase types
(principle II). Implemented by `lib/datos/firestore/invitaciones_firestore.dart`.

| Member | Takes | Returns | Notes |
|---|---|---|---|
| `crearFicha` | the profile's visible fields | **profile id** | Writes `comunidadId` at creation. The repair. The community comes from his token, never from an argument. |
| `invitarConCodigo` | **profile id** | the code | Stores no contact detail. |
| `invitarPorCorreo` | **profile id**, address | the code | The address lives only on this invitation. |
| `lasQueEsperan` | — | outstanding invitations with `emitidaEn` | His list (FR-010). Scoped to his community by the rule, not by the argument. |
| `retirar` | **profile id** | — | Removes `codigo` and `correo`. |
| `canjear` | the code | what happened | Called by **her**, authenticated. Not the public `canjear` of 004 — see research 5. |

**Deliberately absent**: any member that reads the invited person before
acceptance (FR-009), any that lists candidates to invite (principle IV), and any
that takes a community id as an argument.

---

## The callables

### `aceptarIngreso` — exists, and the only change is a refusal

Gate stays `soloElEntrenador`. The coach comes from the token.

**New behaviour**: refuses when the record's `origen` is `'invitacion'` — he
would be accepting on her behalf, which is the "she never acted at all" failure
D1 rejected. That is the bottom-left cell of table 2 in
[data-model.md](../data-model.md).

### `aceptarInvitacion` — new

Gate: authenticated, and she must be the swimmer the invitation names, which
means her account must already be bound to that profile (or be binding to it in
this same call via redemption).

Calls **the same** `aceptarIngresoDe`. It does not re-implement the grant, and a
control counts the places `comunidadId` is written with `miembroDesde` to keep it
that way (FR-008a).

**Refuses** when `origen` is `'solicitud'`: she would be approving herself.

### `emitirInvitacion` — new

Gate: `soloElEntrenador`. Takes the **profile id** and, on the email channel, an
address. Generates the code server-side — never client-side, because a code the
client chooses is a code the client can guess for someone else.

Refuses when the profile already belongs to another community (FR-012), and when
the profile is a coach's (FR-013 of this spec; a coach has `nadadorId: null`, so
there is no profile, and the refusal is explicit rather than incidental).

### `renovacionDiaria` — exists, gains work

`'0 7 * * *'`, `America/Bogota`, `firebase/functions/src/suscripcion.ts:1117`.
It sweeps expired invitations: closes them as `caducada` and **removes `codigo`
and `correo`**.

**No new `onSchedule`.** The lock at
`test/ui/suscripcion/cancelar_y_vencer_test.dart:290` asserts `hasLength(1)` over
every `onSchedule(` in the server source, comment lines stripped, and it must
stay green **without being edited**.

---

## The grant stays one place

`aceptarIngresoDe(db, {entrenadorId, nadadorId})` —
`firebase/functions/src/comunidad.ts:78`.

- `entrenadorId` is an **account id**. `suComunidad()` derives the community.
- `nadadorId` is a **profile id**.
- Its four existing gates are unchanged and **already pass for an invitation**:
  the document exists, `estado == 'esperando'`, the profile exists, she is not in
  another community.
- The one addition is the origin-versus-caller check above.

**Both callables call it. Neither copies it.** FR-008b requires the existing
path's tests to pass **unedited**, checked mechanically: `git diff --stat` over
those files is empty at the end of the feature.

---

## Error vocabulary

Visible text in Spanish. These are contract strings, matched character by
character, because Flutter trims silently.

| Situation | What is said |
|---|---|
| Expired | «Esa invitación ya caducó.» — **never** «no es válida» (FR-010c) |
| Withdrawn | «El entrenador retiró esa invitación.» |
| Never existed | «No encontramos esa invitación.» |
| Already in another community | «Ya perteneces a otra comunidad. Tienes que salir de ella antes de entrar aquí.» |
| Acceptance missing | «Falta que ella acepte la invitación.» |
| Consent missing | «Falta el consentimiento de su acudiente.» |

**The last two are never one message** (FR-015). They are different things
missing and collapsing them tells the coach to chase the wrong person.
