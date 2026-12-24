# Research: The Virtual Meeting (021)

**Measured on `main` at `1a94daa`, 2026-12-24.** Everything here was read from the
source or run, not recalled. Where a claim in `spec.md` turned out to be wrong,
the correction is recorded first rather than quietly applied.

---

## Finding 1 — **A claim in this feature's own spec was wrong, and it reframes D4**

`spec.md` says, as its second loose end, that *«Premium can be sold past its cap
today»*. **That is false.** Measured by reading `firebase/functions/src/suscripcion.ts`:

- The cap **is** enforced, server-side, inside a transaction
  (`suscripcion.ts:180–197`). It reads `cupos/{nivel}.ocupadas`, compares against
  `nivel.plazas` from the single source of truth, and refuses with
  `'cupoLleno'`.
- The refusal reaches the family. `operaciones.dart:600` maps the server's
  `resource-exhausted` to `ClaseDeNegativa.cupoLleno`, and
  `pagina_de_pago.dart:79` renders `CupoLlenoAlPagar`.
- FR-015 of 020 is honoured in the same place: the check is skipped when
  `renueva`, so reaching a cap never affects anyone already subscribed.
- A `cupos` collection exists and `COL_CUPOS` is counted; the 020 function suite
  seeds **eight concurrent grants** against a cap one short of full, precisely
  because *«con ocho, el solapamiento sí ocurre»* — its own comment records that
  the test was fixed rather than the control.

So the cap is real, counted and defended at the moment of payment.

### What is actually wrong, which is narrower and different

**Nobody reads `cupos/` from the client.** Measured with grep: zero references in
`lib/`. That is why `plazasOcupadas` is threaded through four interface layers and
is always null — the layers are correct, the supply never arrives.

The consequence is a **disclosure** defect, not an overselling one: the cap is
enforced at the till and never shown on the shelf. A family learns Premium is full
only after choosing it and reaching the payment page. Principle VI requires that
what a tier includes be *«mostrados completos antes de pedir datos de pago»*, and
a tier that cannot be bought at all is the most complete thing there is to say
about it.

### What this does to D4

D4 asked whether *making the cap real* belongs to this feature. It is already
real. The question becomes: **does showing the remaining places, before payment,
belong here?**

That is a much smaller piece of work — one read of `cupos/{nivel}` wired into a
supply that already exists — and the argument for doing it here is stronger than
the original D4's was, because this feature is the one that makes those places
mean something. **Decision: yes, in scope**, as a small sixth piece, and `plan.md`
records it as such.

**The spec is corrected rather than left standing.** A measured claim that turns
out wrong is worth more as a correction than as a quiet edit: the same reasoning
that produced the wrong conclusion — four unwired UI layers *looked* exactly like
019b's defect — is the reasoning that will produce the next one.

---

## Finding 2 — The client has never used a read-then-write transaction

Measured with grep across `lib/`:

- `runTransaction`: **zero** occurrences in `lib/`. Every one lives in
  `firebase/functions/src` (`comunidad.ts` ×3, `consentimiento.ts`).
- The client uses `WriteBatch` only, and `video_en_storage.dart:62` records why:
  *«se escribe con `WriteBatch` y no con `runTransaction` porque no hay nada que
  leer»*.

So there is no client precedent for compare-and-set, and inventing one is a
design choice that needs its reason stated rather than assumed.

---

## Finding 3 — The slot can hold itself, with the rule the project already measured

**Decision: the booking lives on the slot document, and a Firestore rule enforces
absent → value, once.**

**Rationale.** This is the same transition `vistoEn` makes, and 019b closed its
blind spot on 2026-12-24: the rule asks `!('reservadaPor' in resource.data)`
rather than `== null`, because a document carrying the key with a null value
*has* the key, and asking for null would let a second write through. Firestore
serialises writes to one document and re-evaluates rules against committed state,
so two concurrent bookings of one slot resolve to exactly one — the second sees
the first's write and is refused.

**What it buys**: no new function, no admin credentials, and the protection sits
where a client cannot go around it. 019b established the principle plainly — a
server function arrives with admin credentials that **do not pass through rules**,
so using one here would remove the protection rather than add to it.

**Alternatives considered**:

- *A callable function doing `runTransaction`.* Would work, and would cost the
  191 functions their stability plus a privileged path around the rule. Rejected:
  no concrete problem required it, and the rule does the job.
- *A client `runTransaction`.* Possible, but it would be the project's first, and
  it is not needed: the rule enforces the invariant whether or not the client
  reads first.

**And the known trap, carried forward**: two `await`s from one process serialise,
which is why 020's control 5 did not fire until eight concurrent payments were
seeded. The race here must be **built**, not described.

---

## Finding 4 — The meeting count reuses the quota shape rather than copying it

`contarMesesGastados` (`lib/datos/suscripcion/meses_gastados.dart:19`) counts by
`nadadorId` plus a server-stamped `apuntadoEn` window:

```
.collection('mesesGastados')
.where('nadadorId', isEqualTo: nadadorId)
.where('apuntadoEn', isGreaterThanOrEqualTo: …)
.where('apuntadoEn', isLessThan: …)
```

The shape generalises: an identifier, a server stamp, a window. The meeting count
needs exactly that.

**Decision: reuse the shape, not the collection.** A meeting is not a spent month
of video quota, and putting both in `mesesGastados` would make
`contarMesesGastados` answer two questions — which is how a count acquires a
second home. The meeting count gets its own collection and the same proved shape,
with the server stamp as the only thing the count trusts (FR-022 of 020: the
device writes `periodo`, and a fast clock would put it wherever it liked).

---

## Finding 5 — Which month a meeting belongs to (FR-011)

**Decision: the month of the slot's time, not of the booking.**

**Rationale.** I8 takes the video period from the **upload** rather than the
viewing, and its written reason is that uploading is hers while watching is his —
measuring her quota with his clock would make a late viewing cost her a video
from the following month. Here both ends are hers, so that reason does not
transfer, and the question is different: she books in November for a meeting on
the 2nd of December.

The meeting is what Premium sells. She receives it in December, so December is
the month it spends. Booking in advance must not cost her November's meeting for
something she gets in December — that would let one month's entitlement be
consumed by a slot in another.

**What this costs, stated**: a swimmer could book December's meeting in November
and December's again in December, which is correct, and would hold two slots at
once across the turn of the month. FR-001 caps her at one meeting **per month**,
not one at a time, so this is the rule working rather than a hole in it.

---

## Finding 6 — How the no-recording lock is enforced (FR-024)

**Decision: a source-walking lock over `lib/` and `firebase/`, in the shape of
019b's `el_video_solo_donde_el_contrato_dice_test.dart`.**

That guard already proves the pattern works: it holds an explicit allowlist, it
fails when video appears somewhere the contract does not name, and — the part
that matters — it has a **dead-entry check**, so an entry that stops being true
fails rather than widening the list in silence.

The meeting lock is the inverse: an empty allowlist. No file may introduce a
recording, a stored stream, or a control that produces one. It walks the source
because the whole basis of D3 is a property of the system rather than of one code
path, and a property is not proved by exercising the path somebody remembered.

**Where this lock's reach ends, and it is written into the lock's own message**:
D1 put the room in the coach's own Meet or Zoom, which has a record button the app
cannot see. The product can guarantee that *it* records nothing and keeps nothing.
It cannot guarantee that he does not. 019 set the precedent for this exact
situation — two things live outside the repository and no test reaches either, and
its guard says so in its own failure message.

---

## Finding 7 — Principle VII: no dependency is added, and that is now measured

D1 settled it. `pubspec.yaml` needs nothing for this feature: a pasted link is a
string, a slot is a document, and a hold is a rule. 019 spent the dependency
exception on `firebase_storage` and 019b spent it twice more on `image_picker`
and `video_player`. **This feature spends none**, and `plan.md` states that in its
Constitution Check rather than leaving the box blank.

---

## Finding 8 — The baseline, confirmed by running it

| | On `main` (`1a94daa`) |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | 3989 passing, 1 skipped |
| Firestore rules | 328 |
| Storage rules | 17 |
| Functions | 191 |

Run, not recalled.

---

## Finding 9 — The baseline, run on `021-encuentro` before anything was built (T001)

| | Measured |
|---|---|
| `flutter analyze` | clean |
| `flutter test` | **3989 passing, 1 skipped** |
| Firestore + Storage rules | **345** |
| Functions | **191** |

Matches `main` at `1a94daa`, as expected: the four commits on this branch are all
documentation.

---

## Finding 10 — The gate failed as predicted, and on the right thing (T002–T003)

`test/arquitectura/el_encuentro_llega_entero_test.dart` asserts that **a tier's
entitlement must be read in the domain, not only painted on a screen.**

It fails, inside merged code, naming:

> «un encuentro virtual al mes» (`encuentrosAlMes`) se enseña en
> `lib\ui\suscripcion\pantalla_niveles.dart` y NO SE LEE EN EL DOMINIO: nada
> actúa sobre ella

The asymmetry is real and was measured before the gate was written:

- `videosAlMes` → read in `lib/dominio/suscripcion/cuota_del_mes.dart`, where it
  is acted on, **and** displayed. Both ends.
- `encuentrosAlMes` → read in **exactly one place in the whole project**,
  `pantalla_niveles.dart:219`, which **displays it**. Zero readers in
  `lib/dominio/` outside its own declaration.

**Why the gate is shaped this way rather than as "the booking has both ends".**
Nothing of the booking exists yet, so an entry for it would fail with *«no se
declara en ninguna parte»* — which measures the absence of a file, the compile
error dressed as a test that 027 paid for. The entitlement claim is true about
code that is already merged, and it is the claim this feature exists to make
false. The both-ends entries are added **as each mechanism is written**, the way
019b added its fifth the same day.

### And the gate had a blind spot of its own, found by running it

Its first run reported *«se enseña en ningún sitio»* for a field displayed on line
219. The guard that excludes the declaring file said
`endsWith('niveles.dart')` — and **`pantalla_niveles.dart` also ends with
that**, so the guard was excluding the screen it was supposed to find.

The test failed for the right reason and **reported it wrongly**, which is half of
a blind test: the next person reads the message, not the predicate. Fixed to
compare the whole file name, with the reason written in the file. This is the
third consecutive feature in which the gate's own instrument needed measuring —
019b's twice, this one once.

---

## Finding 11 — The disclosure control already existed; only the supply was missing

`contracts/ui.md` named a key `plazas-que-quedan-$nivel` for FR-013. **It was not
needed.** `pantalla_niveles.dart` already carries `plazas-de-$clave` and
`cupo-lleno-$clave`, both correctly written, with the no-false-scarcity rule in
their own comment: *«sin cuenta atrás y sin "quedan pocas": se dice cuántas quedan
o se dice que no queda ninguna»*.

Adding a second control would have been a second place saying the same thing —
the shape of defect this project has spent two features removing. **The existing
key is used and no new one was added**, and this note records why the contract's
key is absent from the code.

What was genuinely missing was the supply: `plazasOcupadas` threaded four
interface layers since 020 with nobody ever providing it. It is now read in the
hub from `cupos/{nivel}` — the same document the server's transaction writes — and
passed through `contenidos.dart` to Ajustes.

**Nothing counts twice.** The adapter reads the server's own count rather than
recounting, because two counts of the same thing can disagree exactly when it
matters.

---

## Finding 12 — A real defect in this feature's own design, found by building it

The spent-meeting record stamped `gastadoEn` with the **booking** instant, while
the count read the window of the **slot's** month. Measured consequence: a booking
made in November for a slot on 2 December wrote into November's window, and
December's count never found it. She could have booked December twice.

I20 says the month is the slot's; the count has to read what the invariant names.
The record now carries `mesDelEncuentro`, copied from the slot's `empiezaEn` —
written by the coach, living in Firestore — and the rule requires it to match what
the slot says, so no device clock moves either which month it is or which records
fall inside. The server stamp stays, for audit rather than for counting.

**This was not caught by reasoning about the design; it appeared when the adapter
and the use case had to agree on a field name.**

---

## The measurement phase (T037–T050), run on 2026-12-24

Each control removed the behaviour, ran the named assertion, and was restored with
`cp` from a scratchpad copy. **Eleven of twelve fired. One is reported NOT
MEASURED with its reason, and the gate's own instrument was measured on all three
of its ends.**

| # | What was removed | Fired? | What fell |
|---|---|---|---|
| 1 | Her screen's construction in the hub | ✅ | the reachability lock, naming it |
| 2 | The tier gate in the use case | ✅ | table 1's bottom-right cell |
| 3 | The month-spent gate | ✅ | booking twice in one month succeeded |
| 4 | `in` → `== null` in the rule | ✅ | **two tests** — see below |
| 5 | The hold predicate, against 8 concurrent attempts | ✅ | «8 de 8 reservas simultáneas pasaron» |
| 6 | The 12-hour window | ✅ | releasing late kept the entitlement |
| 7 | The link requirement on a slot | ✅ | `plaza-sin-enlace` |
| 8 | `ver-el-enlace` from his screen | ✅ | the FR-020 lock |
| 9 | The count's `nadadorId` filter | ✅ | table 2's crossed cell |
| 10 | The month, taken from the booking instead of the slot | ✅ | the I20 test |
| 11 | **A recording ADDED** | ✅ | the no-recording lock, printing its own scope limit |
| 12 | One character off a refusal text | ✅ | the character-by-character comparison |

### Control 1 did not fire on its first attempt, and the fault was mine

My first unplugging left the text `ReservarUnEncuentro(` in the file behind a
`??`. The lock matches that string, so it found it and stayed green. **The
measurement was wrong, not the lock.** Removing the construction block properly
made it fire and name the screen. Worth recording because it is the same shape as
019b's blind entries: a source-matching lock measures the string, so an unplugging
that leaves the string behind measures nothing.

### Control 4 fired, and TWO tests fell rather than one

Predicted: only the `null`-keyed test would fall. Measured, collapsing
`!('reservadaPor' in resource.data)` to `== null`:

- `una plaza con la clave a nulo tampoco se puede reservar` → **failed**, meaning
  the write SUCCEEDED. That is the widening the distinction exists to prevent, and
  019b's lesson repeating exactly.
- `reservar una plaza libre funciona` → **also failed**, because on a free slot the
  key is ABSENT and `== null` against a missing field does not hold, so booking
  broke entirely.

So here the collapse is not a silent widening but a visible break **plus** a
widening. That is a stronger result than 019b's, where the same collapse left
fourteen tests green — because the `null`-keyed document is sent from day one.

### Control 5: the race fired, and the prediction was half right

The concurrent test was **built** rather than assumed, with eight simultaneous
attempts on one free slot, following 020's mould. Removing the hold predicate
produced `8 de 8 reservas simultáneas pasaron`.

**But the sequential test fired too** for this particular removal: `una plaza ya
sostenida no se puede volver a reservar` also failed. So the prediction that only
concurrency would catch it was wrong *for this control*. The race test is still
not redundant — it asserts a property no sequential test does, that Firestore
serialises writes to a document and re-evaluates the rule against committed state
— but removing the whole predicate is a cruder change than a race, and a cruder
change is caught by cruder tests. A narrower mutation might still need the
concurrency.

### Control 11 printed its own scope limit, as designed

The failure message named the added file **and** stated that the room is the
coach's Meet or Zoom, whose record button the app cannot see, so what is
guaranteed is that the product keeps nothing.

### T049 — the gate's own instrument, measured on all three ends

019b's gate did not fire twice. This one was measured by unplugging **each** end
separately, not one:

| End unplugged | Fired? |
|---|---|
| `EncuentrosEnFirestore` (the slots adapter) | ✅ |
| `EncuentrosGastadosEnFirestore` (the count adapter) | ✅ |
| His screen's construction | ✅ |

No blind entry. Each entry pairs a class declaration with its construction, which
is what 019b's two failures cost.

### T050 — **NOT MEASURED, with its reason: the screen bank does not reach either new screen**

The bank passes with 491 tests and **its counts did not move**, which is the
finding rather than a pass. Measured with grep: `ayuda_pantallas.dart` supplies
neither `alReservarElEncuentro` nor `alOfrecerUnaPlaza`, and both screens are
gated on those callbacks being non-null — so the bank builds the surrounding
screen with the new controls absent.

This is the same report 019b made about its sending control, for a related but
distinct reason: there the control fell below the 800×600 fold; here it is never
constructed at all. **Neither new screen has been measured for overflow, dark
mode, or 200% font**, and that is stated rather than implied by a green bank.

---

## Finding 13 — The final tally (T051), run rather than recalled

| | Before (`main` 1a94daa) | After | Predicted? |
|---|---|---|---|
| `flutter analyze` | clean | **clean** | yes |
| `flutter test` | 3989 + 1 skipped | **4057 + 1 skipped** | yes (up) |
| Firestore rules | 328 | **352** | yes (up) |
| Storage rules | 17 | **17** | yes (unchanged) |
| Functions | 191 | **191** | yes (unchanged) |

**The 24 new Firestore rule tests, by reason:**

1. **Who sees the slots** (2) — nobody signed out; anyone signed in, because she
   has to be able to choose one.
2. **Who offers** (4) — not a swimmer; the coach yes; never without a link
   (FR-019); and never born with the reservation key present.
3. **The hold, invariant I17** (5) — booking a free slot; not for another
   swimmer; not one already held; **not one carrying the key set to null**; and
   not while changing the link in passing.
4. **The race** (1) — eight simultaneous attempts resolve to exactly one.
5. **Releasing** (2) — only who holds it, and nobody else.
6. **Withdrawing** (2) — only the coach.
7. **The spent-meeting records** (8) — she reads hers, another swimmer does not,
   her coach does; she can only record against herself; **the month is not hers
   to choose** (I20); a record can never be edited (I18); she deletes hers on
   releasing in time, and nobody else can.

Storage did not move, as predicted: this feature never touches the bucket.
Functions did not move at all: no server function was added, because one would
arrive with admin credentials that do not pass through rules.

**Nothing moved for a reason this plan did not predict.**
