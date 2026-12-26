# Data Model: The Coach Enrols a Swimmer (028)

**Phase 1** · derived from [spec.md](./spec.md) and [research.md](./research.md).

---

## The rule that orders this document

**Every field below says which identifier it holds.** Not a convention — the
re-walk of 2026-12-24 found the app writing the profile id where the rule
compares `request.auth.uid`, dead in two whole features, with every test green
because they all used one value for both. This feature creates the first case in
the product where the two genuinely differ.

- **account id** = the Firebase `uid`. What `request.auth.uid` is compared to.
- **profile id** = the `nadadores/{id}` document id. For a self-signup it
  *happens to equal* the uid; for a coach-created profile it **cannot**.

---

## Entities

### Invitation — a document in `solicitudesDeIngreso`

**The same collection and the same key as a request to join.** One record, two
origins (D1). The key stays `{profile id}|{community id}`.

| Field | Holds | Notes |
|---|---|---|
| `origen` | `'solicitud'` \| `'invitacion'` | **New.** Absent means `'solicitud'`, so every existing document keeps its meaning without migration. |
| `invitadaPor` | **account id** of the coach | Only on invitations. Records who acted. |
| `estado` | `esperando` \| `aceptada` \| `rechazada` \| `retirada` \| `caducada` | Existing field; `retirada` and `caducada` are new values. |
| `codigo` | random secret | Only while outstanding. Identifies nobody (research 4). Removed when the invitation closes. |
| `correo` | an address | **Only on the email channel, and only while outstanding.** Removed on accept, withdraw or expiry (FR-009c). Never copied to a profile. |
| `emitidaEn` | server timestamp | What his list shows beside each one (FR-010). |
| `caducaEn` | server timestamp | Issued time plus the window from the single source of truth. |
| `resueltaEn` | server timestamp | Existing field. |

**Not stored**: a name, an age, a phone, or anything else about the invited
person. On the code channel the document holds **no contact detail at all**.

### Coach-created profile — a document in `nadadores`

Unchanged in shape. What changes is that it may now be **created carrying
`comunidadId`** (the repair). Its id is a **profile id** that is not anyone's
uid, and that is the whole point.

### The binding — `usuarios/{account id}.nadadorId`

Already exists, already has the branch for a profile that predates the account
(`yaExiste ?? uid` at `perfil.ts:146`), and **has never been written by
anything**. This feature is the first writer. One account points at one profile;
that is what stops a person ending with two (FR-019).

---

## State machine

```
                    (coach creates)                (she signs up and redeems,
                          │                         or she accepts in-app)
                          ▼                                   │
  esperando ──────────────┬───────────────────────────────────┴──► aceptada
      │                   │                                           │
      │ (he withdraws)    │ (she declines)        (sweep, window passed)
      ▼                   ▼                                   ▼
  retirada            rechazada                           caducada
```

- Only `esperando` is acceptable. The grant already enforces that and the check
  is not rewritten.
- `caducada` is reached **silently** (D4) — nothing is sent to anyone.
- Entering `retirada`, `rechazada` or `caducada` **removes `codigo` and
  `correo`**. Removal, not disregard (research 7).
- The profile is untouched by every transition. His work survives (D4).

---

## Table 1 — what the invited person meets, and both axes vary

Rows: what the invitation is. Columns: who is holding it.

| | **The person it was issued for** | **Somebody else holding the code** |
|---|---|---|
| **Outstanding, within the window** | Accepts; membership begins; the code and any address are removed | **Redeems successfully** — a bearer code is redeemed by whoever holds it. The accepted cost of handing something over in person (research 4), and the reason the code walk is by hand |
| **Past its window** | Told it has **expired**, not that it is invalid | Told it has expired. The same answer, because the holder's identity is not what failed |

**The cell that measures something is the bottom-left.** An expired invitation
must say *expired* and not *invalid*: the person holding it did nothing wrong and
a wrong answer sends her to the coach with the wrong question. Collapsing the
three failure reasons — expired, withdrawn, never existed — is forbidden where it
would mislead the holder (FR-010c).

## Table 2 — who may trigger the grant, and both axes vary

Rows: the record's origin. Columns: who is calling.

| | **The coach calls** | **She calls** |
|---|---|---|
| **`origen: 'solicitud'`** | **Granted.** The existing path, unchanged, and its tests must pass unedited (FR-008b) | **Refused.** She would be accepting her own request — approving herself into his community |
| **`origen: 'invitacion'`** | **Refused.** He would be accepting on her behalf, which is the "never acted at all" failure D1 rejected | **Granted.** The new path |

**This table is the whole of D1 in four cells**, and the two refusals are what
make it a table rather than a list. Without them, one gate that always says yes
would pass every positive test. Both axes vary in every cell — the trap that left
025's T038, 026's gate and 027's control 10 hollow.

---

## Validation rules

- An invitation MUST NOT be created for a profile already in another community
  (FR-012). The grant's existing check covers acceptance; the issuing path
  refuses earlier so he is told at the time, not at hers.
- An invitation MUST NOT be created for a coach's own account (FR-013 of this
  spec). `perfil.ts` gives a coach `nadadorId: null`, so there is no profile to
  invite — the refusal is explicit rather than incidental.
- A code MUST be unique among outstanding invitations.
- An address MUST NOT appear on any document other than the outstanding
  invitation that carries it.
- Membership MUST NOT begin for a minor without guardian consent in place, and
  the refusal MUST say **which** of acceptance or consent is missing (FR-015).
  Two refusals, never one message.

---

## What this model does not add

- No new collection. One record with an origin (D1).
- No second grant. One place writes `comunidadId` with `miembroDesde`
  (FR-008a), and a control counts them in the source.
- No field on `nadadores` for invitations. A profile does not know it was
  invited; the invitation knows.
- No contact detail anywhere outside an outstanding invitation.
