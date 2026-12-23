# Data Model: Video (feature 019)

## Entities

### Video

What a video *is*, in the domain. Pure Dart: no Flutter, no Firebase
(principle II).

| Field | Type | Rule |
|---|---|---|
| `id` | String | Identifies the video. Not derived from anything guessable about her |
| `nadadorId` | String | Whose it is. Never empty |
| `peticionId` | String | The feedback request it was attached to |
| `ruta` | String | Where the bytes are: `videos/{nadadorId}/{id}` |
| `subidoEn` | DateTime | When the bytes landed |
| `terminaEn` | DateTime | The declared end, computed at upload from the one retention period. **Immutable once set** |
| `vistoEn` | DateTime? | When the coach watched it. Null until he does. **Written here, counted by feature 020** |

**Invariants**

- **I1**: `terminaEn` is always present, and is always `subidoEn` plus the single
  retention period. A video with no end cannot be constructed.
- **I2**: no operation moves `terminaEn` later. There is no setter, no copy-with
  that takes it, and no server path that rewrites it.
- **I3**: `nadadorId` is never empty, because it is both the owner and half of
  the path.
- **I4**: `vistoEn` only ever goes from null to a time, once. He cannot un-watch
  it, and watching twice does not change the record — otherwise feature 020 would
  count the same video twice.

**States**

```
   uploading ──────► live ──────► closed ──────► destroyed
   (no document)     (within      (past          (bytes gone,
                      terminaEn)   terminaEn)     only the fact remains)
```

- **uploading → live**: the Firestore document is written. Before that the video
  does not exist for any reader (D3).
- **live → closed**: nothing runs. The Storage rule compares `terminaEn` to the
  request time, so the transition happens by the clock.
- **closed → destroyed**: the bucket's lifecycle rule, on age.
- **live → destroyed** directly: deletion on request — hers, a revocation, or
  `suprimirMisDatos`.
- There is no edge back. Nothing re-opens a closed video and nothing restores a
  destroyed one.

### ReferenciaDeVideo (exists today, grows)

Already in `lib/dominio/analisis/peticion_de_feedback.dart` with `ruta` and
`subidoEn`, written by feature 010 against a day that had not come. It gains the
link to the video and its end, so a request can say *"there was a video and it is
no longer kept"* without the video existing.

### Consentimiento (exists today, unchanged in shape)

`Alcance` already has `video`. Nothing about the entity changes. What changes is
that something finally asks for that scope, and that each scope carries its own
grant date so "when was video authorised" is answerable separately (FR-004).

### Feedback request (exists today)

Keeps its deterministic id from swimmer, plan and session. **It outlives the
video it carried**: when the video is gone the question, its date and its reply
state all remain (FR-017).

---

## What survives a destruction

The honest answer to a family has to be possible after the bytes are gone, so
something must remain. What remains is deliberately not a video and not an
identifier in a log:

- the feedback request, its question and its date;
- on it, that a video was attached and when it ended.

Nothing else. No thumbnail, no frame, no copy "for the record". A still image of
a minor is the same data in a smaller file.

---

## Relationships

```
Nadador ──1:N── Video ──1:1── PeticionDeFeedback
   │                              (the request outlives the video)
   └──1:1── Consentimiento
              └── Alcance.video decides whether a Video may exist at all

Comunidad (via nadadores/{id}.comunidadId)
   └── decides who may watch one that may exist
```

**The two gates compose and do not substitute** (FR-010):

| | consent absent | consent present |
|---|---|---|
| **not her coach** | refused twice over | refused — membership |
| **her coach** | refused — no file may exist | watches |

A test that only ever varies one axis passes in a vacuum. Both axes must move
independently, which is the trap features 025, 026 and 027 each paid for.
