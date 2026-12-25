# Research: The Coach Enrols a Swimmer (028)

**Phase 0** · measured on branch `028-inscribir`, cut from `main` at `cf33b47`,
on 2026-12-24.

Nine findings. Each is measured, not reasoned, and each says how.

---

## Finding 1 — The repair is one predicate. The test is the hard part.

**Decision**: change the `create` predicate on `nadadores` so a coach may attach
**his own** community at creation, and leave `update` as it is.

**What is there now**, read from `firebase/firestore.rules`:

```
allow create: if esEntrenador()
              && !('comunidadId' in request.resource.data);

allow update: if esEntrenador()
              && resource.data.get('comunidadId', '') == miComunidad()
              && request.resource.data.get('comunidadId', '')
                 == resource.data.get('comunidadId', '');
```

So the coach may create a profile **only without** a community; membership *is*
`comunidadId`; and `lib/datos/firestore/mis_nadadores.dart` lists his swimmers
with `.where('comunidadId', isEqualTo: comunidadId)`. A profile he creates is
therefore guaranteed invisible to him. He cannot attach it afterwards either:
with the field absent, `resource.data.get('comunidadId','')` is `''`, which never
equals `miComunidad()`, so update denies.

**Rationale**: `create` must permit exactly one widening — the community being
**his own** — and nothing else. `update` stays untouched, which keeps two
existing guarantees intact: no client may move a profile between communities, and
no client may attach a community to a profile that lacks one. The membership
grant stays the only path for that, which is what FR-003 asks for.

**And the reason this was invisible, which matters more than the fix.** The only
test covering it is `firebase/test/reglas.test.js:420`, «el entrenador gestiona
nadadores», and it writes `{ nombre: 'Ana' }` — **no community** — asserting
success. Green because it never attempts what FR-013 requires. Every test that
needs a swimmer to belong to him calls `sembrarLaPertenencia`, which writes
`comunidadId` through the **admin** SDK, and the admin SDK **does not pass
through rules at all**. So in the whole suite, no client has ever attached a
membership. FR-005 requires that test to exist, and control 1 requires that
restoring the old predicate breaks it.

**This is the third time in two days** that a suite has been green over
something the product cannot do, after the two the re-walk of 2026-12-24 closed.
The shape repeats: *the tests never build the thing the way the product would
have to build it.*

**Alternatives considered**: widening `update` instead, so he could attach the
community after creating the profile. Rejected: it would have to permit a
transition from "no community" to "his", which is exactly the transition the
membership grant owns, and it would put a second path to membership in the rules
themselves.

---

## Finding 2 — The grant needs one new check, not a rewrite. The architecture already separated the pieces.

**Decision**: reuse `aceptarIngresoDe` as the single grant and add **one** check
to it: that the caller matches the record's origin.

**What is there now**, read from `firebase/functions/src/comunidad.ts`:

- `aceptarIngresoDe(db, {entrenadorId, nadadorId})` at line 78 is a domain
  function. It takes both identifiers **as data**.
- The "only the coach" gate is **outside** it, in `soloElEntrenador(auth)` at
  line 251, used by the `aceptarIngreso` callable at 264, which takes the coach
  from the token and never from the payload.

That separation is what makes D1 cheap. A second callable with a different gate —
hers — can call the same grant.

**And the grant's existing gates already pass for an invitation**, which is the
measurement that mattered. In its transaction it requires: the request document
exists; its `estado` is `esperando`; the profile exists; she is not already in
another community. An invitation written into the same collection with
`estado: 'esperando'` satisfies all four. **Nothing in the transaction needs to
change to make an invitation work.**

What *does* need adding is the refusal in the other direction, which FR-008
requires: the coach must not be able to accept an invitation on her behalf, and
she must not be able to accept a request that is hers to have made. One check on
origin versus caller, and it is the only change to the grant's body.

**Rationale**: FR-008a requires exactly one place where a membership is granted.
Two callables with two gates calling one grant satisfies it; two grants would
not. 026 measured what the duplicate costs — a locally rewritten copy of a shared
rule left every test passing, and the finding was «a duplicate that is right
today is still a duplicate».

**How FR-008b is checked, because a requirement nobody checks does not exist**:
the existing request-path suites must pass **unedited**, and that is verified
mechanically — `git diff --stat` over those test files must be empty at the end
of the feature. An edit to them is the signal that the change went further than
it should.

**Alternatives considered**: a separate `aceptarInvitacionDe` with its own
transaction. Rejected above. Also considered: branching inside the single
callable on who the caller is. Rejected because the caller gate is what
distinguishes them, and collapsing two gates into one function is how a gate
gets weakened by accident.

---

## Finding 3 — Which identifier goes where, settled before anything else is designed

**Decision**: every write in this feature uses the identifier named below, and
the two are never interchangeable.

| Written | Identifier | Why |
|---|---|---|
| `nadadores/{id}` document id | **profile** | A coach-created profile exists before any account; it cannot be a uid. |
| `nadadores/{id}.comunidadId` | the coach's **community** | Derived from his token, never from a payload. |
| `solicitudesDeIngreso/{profile}|{community}` | **profile** + community | The existing key shape, unchanged. |
| `invitadaPor` on that document | the **coach's account** | It records who acted. |
| `usuarios/{uid}.nadadorId` | **account** → **profile** | The binding. The one place the two meet. |
| Rule comparisons `request.auth.uid` | **account** | Always. |

**Measured**: `firebase/functions/src/perfil.ts:146` reads
`const nadadorId = esEntrenador ? null : (yaExiste ?? uid);` — so for a swimmer
who signs herself up, **the profile id is her account uid**, and the `yaExiste`
branch exists for a profile that predates the account and **has never been
written by anything**. This feature is the first thing to write it.

**Rationale**: the re-walk of 2026-12-24 found the app writing the profile id
where the rule compares `request.auth.uid`, dead in two whole features, with
4175 Dart tests and 410 rules tests green over it — because **every test passed
the uid in the slot where the app passes the profile id**, so the two were never
distinguishable. This feature creates the first case in the product where they
genuinely differ, so it is the first that can be tested properly and the first
that can be got wrong invisibly.

**The consequence is a test requirement, not a note**: fixtures use a profile id
and an account id with **different values**, and passing one where the other
belongs must break them (FR-020). Control 9 measures exactly that.

---

## Finding 4 — A code that identifies nobody, and how that is actually achieved

**Decision**: the invitation document is keyed by the profile and the community
as it already is, and the **code is a separate random secret** stored on it. The
code is what is handed over; it names no one.

**Rationale**: FR-009b requires that a code identify nobody until redeemed.
Handing over a document id would identify the profile to anyone holding it. A
random secret, checked server-side against the document, reveals nothing about
who it is for, and the product stores no contact detail of hers on this path at
all — which is principle V's minimisation and what keeps FR-014 whole: on the
default channel, **inviting creates no datum of the minor whatsoever**.

**The cost, named**: a code is a bearer token. Whoever holds it can redeem it, so
a code read out to the wrong family enrols the wrong person. That is an accepted
property of handing something over in person, it is listed as an edge case, and
it is one of the things the code walkthrough has to exercise by hand.

**Alternatives considered**: deriving the code from the profile id (reversible,
so it identifies her — rejected), and a short numeric code (collides and is
guessable at the lengths that are readable aloud — rejected; the shape and its
validation live in `lib/dominio/comunidad/codigo_de_invitacion.dart`).

---

## Finding 5 — The public `canjear` shape is deliberately not reused

**Decision**: redemption requires an authenticated caller. She signs up first and
redeems second.

**Rationale**: FR-009a requires the invitation to be able to **precede** her
account, and it does — the invitation exists while she has no account at all.
But *redeeming* it need not precede her account, and keeping redemption behind
authentication means no public endpoint ever writes a membership.

`canjear` is public on purpose and `index.ts:81` records that `pagarSuscripcion`
is public «in `canjear`'s shape and for the same reason», so the pattern exists
and is tested. It is **not** reused here, and the reason is written so nobody
re-proposes it: those two are public because the actor — a guardian consenting,
a payer paying — may have no account *and never will*. An invited swimmer is
going to have an account by definition; that is what she is accepting.

**Alternatives considered**: a public redemption that creates the account and
grants in one step. Rejected: it would put account creation, consent and
membership behind one unauthenticated endpoint, and FR-015 requires acceptance
and consent to stay distinguishable, with separate refusals.

---

## Finding 6 — The expiry figure is a retention bound, and that is what makes it defensible

**Decision**: the window is its own figure in
`lib/dominio/suscripcion/niveles.dart` — the single source of truth — with its
reason written beside it, and it is **not** `DIAS_DE_VIGENCIA`.

**Measured**: `DIAS_DE_VIGENCIA` is **7**, at
`firebase/functions/src/consentimiento.ts:86`, borrowed from the consent link
and imported into `suscripcion.ts`. 022 measured that reusing it by reflex for an
appointment hold was wrong. **The lesson is the reflex, not the number.**

**Rationale, and it changed during clarification.** Asked on its own, the window
looked indefensible: an invitation holds nothing scarce — no hour is kept from
anyone — so a figure would be defending nothing. Once D2 put email in scope, the
window became **a data retention bound**: how long the product may hold a way to
contact a person who has consented to nothing. That is a reason a figure can be
defended by, and it is the reason that goes in the source of truth beside it.

**Alternatives considered**: no expiry at all, with withdrawal as the only
control (FR-010 requires withdrawal regardless). Defensible on the code path,
where nothing is stored; indefensible on the email path, where it would mean an
address held indefinitely. One rule for both channels is simpler and is the one
the stricter channel demands.

---

## Finding 7 — Read-time expiry is not enough here, and 022's refusal of a sweep does not transfer

**Decision**: expiry is enforced by the daily job that already runs, and it
**deletes** the stored address.

**Why read-time expiry fails here, which is a real difference from 022.** 022's
hold expires by being read, and explicitly accepted the cost that *the stale
field survives until something overwrites it*. For an appointment hold that is
harmless: a stale `sostenidaHasta` is a field nobody honours. **For a minor's
contact address it is the data still being there.** FR-009c therefore requires
removal, not disregard. A control measures it by reading the document **as
admin** after expiry — a read through rules would prove nothing, because rules
can hide a field that still exists.

**Why a sweep is allowed here when it was refused there.** 022 rejected a sweep
because a hold measured in **hours** cannot wait for a job that runs once a day.
An invitation window measured in **days** can. Measured:
`firebase/functions/src/suscripcion.ts:1117` is `renovacionDiaria`, scheduled
`'0 7 * * *'` in `America/Bogota`, and it is the project's only `onSchedule`.
**Giving existing work to the job that already runs is not a second job**, so the
lock in `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` — which asserts
`hasLength(1)` over every `onSchedule(` in the server source, comment lines
stripped — stays green untouched. FR-010d forbids a second job without
forbidding the work.

**This refusal was checked rather than inherited**, and that is the point worth
keeping: a constraint recorded by an earlier feature is a measurement of *that*
feature's situation, not a law.

---

## Finding 8 — The sweep deletes the invitation and the address, and leaves the profile alone

**Decision**: on expiry the invitation is closed and the address removed; the
profile the coach created is untouched.

**Rationale**: D4. The two are separated because they are different things — the
profile is **his work**, a real person he trains, possibly with plans written
against her, and deleting it because she never typed a code would delete that
work. The invitation is only the offer of an account.

**The accepted cost, recorded rather than discovered later**: expiry is silent,
so he is not told. A family meaning to accept late meets a dead code and he
learns by asking. The mitigation that already exists for free is FR-010: his
outstanding invitations are in front of him with the date each was issued, so the
information is available by looking even though nothing pushes it at him.

**And this makes an unanswered invitation's end state a normal one, not a
failure**: a coach-created profile, never claimed, belonging to him and usable.
Story 1 already delivers value for exactly that profile, which is why the repair
is P1 and not a prerequisite chore.

---

## Finding 9 — The screen bank reaches new screens if they are supplied, and this feature supplies its own

**Decision**: the two new screens are added to `test/ui/tema/ayuda_pantallas.dart`
with their callbacks, in the same movement 022 made.

**Rationale**: 021 reported its screen-bank coverage **NOT MEASURED** because the
bank did not supply its screens' callbacks. 022 repaired the instrument instead
of repeating the report, and **found two real defects in its own screens the
moment it did** — two that no unit test could see. Repeating 021's report here
would be choosing not to look.

**Carried**: the bank's 800×600 window does not build what falls below the fold,
so where these screens fall is checked rather than assumed. Overflow, dark mode
and 200% font follow. If a screen still cannot be reached, it is reported **NOT
MEASURED with its reason**, never marked done quietly.

---

## What this research did not have to decide

- **Whether the coach may become a swimmer of his own community**: already
  refused. `Cuenta` has said since 004 that «el entrenador no es un nadador de su
  propia comunidad», and `perfil.ts` gives a coach account `nadadorId: null`.
  This feature must not become a way around it (FR-013 of this spec), which is a
  test, not a design.
- **What membership means**: 012 decided it and nothing here changes it.
- **Whether self-signup survives**: it does, untouched, and FR-021 states it as a
  requirement so a test holds it rather than an intention.

---

## T001 — The baseline, re-run on this branch

Run on `028-inscribir` (four documentation commits on `cf33b47`), with nothing in
`lib/`, `test/` or `firebase/` changed yet.

| | Result |
|---|---|
| `flutter analyze` | **No issues found!** |
| `flutter test` | **4188 passing, 1 skipped** |
| Firestore + Storage rules | **# tests 410 / # pass 410 / # fail 0** |
| — of which the Storage suite | **17**, in `firebase/test/reglas_video_storage.test.js` |
| Functions | **# tests 200 / # pass 200 / # fail 0** |
| `onSchedule(` in server source | **1** |

Read with `grep -aE "^# (pass|fail|tests)"` — the Node suites print TAP, and
`grep passing` finds nothing. Emulators stopped first with `Get-CimInstance
Win32_Process` / `Stop-Process -Id`, because `npm test` starts its own. The five
regenerated plugin files discarded with `git checkout -- linux/ macos/ windows/`.

---

## T003/T004 — The gate failed, and for the predicted reasons

`test/arquitectura/la_ficha_que_el_crea_es_suya_test.dart`, run before any
production code was touched. **Prediction written as a comment in the file
first.** Result: **+1 -2**, which is the prediction exactly.

| Test | Predicted | Actual | Reason given |
|---|---|---|---|
| «la regla le deja crear una ficha que ya es suya» | fails | **fails** | the `create` on `nadadores` still carries `!('comunidadId' in request.resource.data)`, so a profile he creates cannot enter the list `mis_nadadores.dart` queries |
| «los dos extremos de crear una ficha suya existen» | fails | **fails** | all four ends missing: `crearFicha` declared, `crearFicha(` used, `class PantallaInscribir` declared, `PantallaInscribir(` used |
| «su lista y la regla hablan del mismo campo» | **passes** | **passes** | both ends are built and **contradict each other** — this is the one that shows the clash |

**This gate reproduces a defect rather than asserting an addition**, which is a
difference of method from the five features before it. 019, 020, 019b, 021 and
022 were all additive: nothing was broken, so their gates asserted something
about the system as it stood. Here the broken thing is named in the failure
message, and the third test is green *because* the two ends exist and disagree —
which is precisely why a whole suite could stay green on top of it.

**The anti-emptiness guard did its job**: 283 `.dart` files under `lib/` plus the
screen bank were read, and the rules file came back over 100 code lines, so the
failures are measurements and not missing files. A test that fails because a
file is absent measures nothing — 027 paid for that — and the second test proves
the distinction: `pantalla_inscribir.dart` does not exist, and the test reports
**which end is missing** instead of crashing.

---

## Finding 10 (T012) — where the ends really are, measured rather than assumed

**Measured**: nothing in `lib/` writes the `nadadores` collection at all. The
only mention is `mis_nadadores.dart`, which **reads** it. Profile documents are
created by the server, in `perfil.ts`, when somebody signs up. So the coach has
never created a profile from the app — consistent with «zero `inscribir` in all
of `lib/`».

**Decision**: profile creation is a **client path against Firestore**, not a
callable, and the repaired rule is its gate. A callable would use the admin SDK,
which does not pass through rules, and the repair would then protect nothing —
which is the same hole research finding 1 describes in the test suite.

**Where each member lives**, splitting by mechanism exactly as the codebase
already does rather than inventing a pattern:

| Member | Home | Why |
|---|---|---|
| `crearFicha`, `lasQueEsperan` | `lib/dominio/comunidad/invitaciones.dart` → `lib/datos/firestore/invitaciones_firestore.dart` | Direct Firestore; the rules are the gate |
| `emitirInvitacion`, `aceptarInvitacion`, `canjear`, `retirarInvitacion` | `lib/datos/servidor/operaciones.dart` | Every other callable lives there. The code is generated server-side, and the grant is a transaction |

**This corrects T012's wording**, which named `operaciones.dart` for `crearFicha`
while [contracts/puertos.md](./contracts/puertos.md) put it on the invitations
port. The contract was right and the task was loose; the gate was updated to
assert the real ends rather than the ones first guessed, and it still pairs a
declaration with its use at both ends of every mechanism.

A port member that merely forwarded to another port would be an indirection with
nothing in it — a lesson this project already recorded — so neither port wraps
the other.

---

## Finding 11 — the gate's first assertion measured a substring, not the permission

Its first form required that `!('comunidadId' in request.resource.data)` **not
appear** in the `create` on `nadadores`. That was mis-measured: the repaired
predicate **keeps that branch**, as one side of an `or` — a profile may still be
born without a community, which is the request path. What was broken was never
that the branch existed; it was that it was **the only one**.

Corrected to read the whole `create` statement up to its semicolon and assert it
names `miComunidad()`. Verified **in both directions** by swapping the rules file
from the scratchpad copy:

| Rules file | Gate's first test |
|---|---|
| Original predicate | **fails**, naming the FR-013 consequence |
| Repaired predicate | **passes** |

This is the same class of error as 021's `endsWith('niveles.dart')`: an assertion
that failed for the right reason while pointing at the wrong thing. Here it
would have gone the other way — it would have kept failing after a correct
repair, which is how a gate teaches you to weaken it.

## US1 — the repair, measured

| | Before | After |
|---|---|---|
| Rules suite | 410 pass | **420 pass, 0 fail** |
| The two new positives (`el entrenador crea una ficha que ya lleva su comunidad`, `y entonces la ve en su lista`) | **fail** | pass |
| The existing 410 | pass | **pass, unedited** |

The second positive runs **the query the app actually makes**
(`.where('comunidadId', '==', …)`), not a `get` by id. A suite that only reads by
identifier goes green over a rule the app cannot use, and that was paid for twice
in feature 009.

### Finding 12 — the gate, run in full, accused the wrong file twice

T013 ran the gate once the screens existed. It failed, and both failures were
the gate's, not the code's — the 021 lesson repeating in a new shape.

**The call lives in the wiring, not in the screen.** The gate demanded
`crearFicha(`, `emitirInvitacion(` and `canjearInvitacion(` inside
`pantalla_inscribir.dart` and `canjear_una_invitacion.dart`. No screen in this
project calls a port: every one takes callbacks and `hub.dart` supplies them.
So the gate was asserting a thing this architecture never does, and would have
been satisfied only by breaking the layering. `usaEn` now points at `hub.dart`,
which is also the end that matters most: 020 measured that six behaviour tests
pass with a control built and never plugged in, and the wiring is exactly what
they miss.

**And the screens were asserted against the test bank.** The two class entries
pointed `usaEn` at `ayuda_pantallas.dart` — the measuring instrument. A screen
constructed only in the bank is a screen nobody can open: that is the 020 defect
written inside the gate meant to catch it. They now point at
`planes_del_entrenador.dart` and `pantalla_ajustes.dart`, where the app itself
builds them. A third entry was added for `CanjearUnaInvitacion`, which had none.

Gate green after the correction: 3 tests, 3 passing.

### T056 — the bank found three real defects, the third feature running

Feeding `ayuda_pantallas.dart` the six new screens with their calls (21 of 016,
4 of 020, 4 of 022, 6 here → 35) failed immediately: `pantalla-inscribir`, the
empty state of the pending list, and `canjear-invitacion` all put their content
**straight on the screen floor with no card** — the thing 016 fixed in four
screens and 022 found again in its own two. No UI test of this feature would
have seen it: they all mount the widget bare, never as it is delivered.

Fixed in the screens, not in the bank. Bank green: 631 tests passing.

## Phase 6 — the twelve controls, measured

Each was applied, the named assertion run, and the mutation confirmed with
`git diff --stat` before any result was accepted — 022's control 11 once
reported "did not fire" because the script pointed at a path that does not
exist, so the mutation never happened, and that was recorded as a **failed
measurement, not a result**. Restores used `cp` from the scratchpad, never
`git checkout --`.

**That warning earned its place twice here.** Control 1's first anchor matched
nothing (the predicate is wrapped across three lines in the file) and control 2
could not be deleted at all — strict TypeScript refuses to build with three
symbols unread, and **a build failure measures nothing**, which is what 027 paid
for. Control 2 was made inert (`if (false && …)`) instead.

| # | What was removed | Result |
|---|---|---|
| 1 | the old `!('comunidadId' in …)` create predicate | **FIRED** — 2 rules tests (the client-path write and his list query) + the gate |
| 2 | the origin check in the grant | **FIRED** — exactly table 2's two refusal cells |
| 3 | `origen` from the invitation document | **FIRED** — 6 tests: "he invited" stops being distinguishable, and the sweep stops finding them |
| 4 | her caller gate on `aceptarInvitacion` | **did not fire → then FIRED.** A blind test, not bad code |
| 5 | the code's uniqueness | **did not fire → then FIRED.** There was no uniqueness to remove |
| 6 | deleting `correo` on close | **FIRED** — defeated by T041, read as admin, exactly as predicted |
| 7 | the expiry window | **did not fire → then FIRED.** Another blind test |
| 8 | the other-community refusal | **FIRED** — 1 test, plus a gap this feature's own refusal had |
| 9 | one value for both identifiers | **FIRED** — 3 tests, defeated by T006 exactly as predicted |
| 10 | collapsing the two missing things | **FIRED** — 2 tests (T036) |
| 11 | **ADDING** a second grant | **did not fire → then FIRED.** The scan watched one spelling |
| 12 | the six screens from the bank | **FIRED** — the count test and the A15 guardian |

### The four that first did not fire, and what each exposed

**Control 4 — a blind test, which is 019's lesson three times over.** The gate
lived inside the `onCall` wrapper and no test could reach it. Not bad code: an
unreachable assertion. `soloEllaMisma` is now exported, as the rest of the file
already exports its helpers, and `la_puerta_de_ella.test.js` asserts an account
with **no** `nadadorId` cannot resolve one — falling back to the uid is the exact
defect the 2026-12-24 walkthrough found with 4175 Dart tests green over it.
With the test, the control fires.

**Control 5 — there was no uniqueness to remove, and that is a real gap.** The
code was generated and written without checking whether a live invitation
already held it. 28^10 makes collision vanishingly unlikely, but
`canjearElCodigo` looks up by code and took `docs[0]`: a collision would hand
one person another's invitation **silently**, and a rare silent failure is worse
than a frequent loud one. FR-009b stated the property and nothing implemented
it. Now: ten attempts against live invitations, and a refusal rather than a
choice when more than one matches.

**And it found a second defect on the same path.** The Dart side strips hyphens
from a dictated code; the server stripped only whitespace. The screen sends what
was typed, **so the Dart fix was not on the real path at all**: `BCDF-GHJK-MN`
would not be found, and whoever received the code correctly would read "we
couldn't find that invitation" — FR-010c's error in the other direction. The
server now mirrors `comoSeTecleo`, hyphen included.

**Control 7 — blind again.** The sweep tests move `caducaEn` backwards by hand,
so the window's value never mattered to them. `la_ventana_de_la_invitacion.test.js`
now asserts an issued invitation expires ~30 days out, **and that the two layers
say the same number** — `diasDeUnaInvitacion` in Dart against
`DIAS_DE_UNA_INVITACION` here, which nothing tied together. That is 021's defect
in its numeric shape: two layers that must agree, with nothing checking. It also
asserts `DIAS_DE_VIGENCIA` is absent, because reusing a window by reflex already
went wrong once.

**Control 11 — predicted not to fire, and the reason was the assertion.** The
scan searched for the literal `{ comunidadId, miembroDesde }`. A second grant
written with explicit properties sailed straight past — and did. **An assertion
that watches one way of spelling a thing is a blind assertion.** It now counts by
neighbourhood: every line writing `miembroDesde` whose surroundings also write
`comunidadId`, excluding type declarations, deletions (she leaving is the
opposite shape), computations and returns. Tightening it to require a colon gave
**zero** sites — equally blind from the other side, since the real write uses the
short form. One site at baseline, two with the duplicate added.

### Control 12 also found a guardian this feature had not been told about

`test/ui/tema/pantallas_en_el_banco_test.dart` (A15) asserts every screen under
`lib/ui/` is in the bank. Removing the six broke it as well as the count — so a
screen added without a bank entry would have been caught anyway. Worth knowing.

## T061 — the accounting

| | Baseline | Now | Reasons |
|---|---|---|---|
| `flutter analyze` | clean | **clean** | — |
| Dart tests | 4188 + 1 skipped | **4323 + 1 skipped** | the screens, the use case, the gate, the bank |
| Firestore rules | 410 | **433** | **two and only two**: the repaired `create` (10) and the origin/code/address fields (13) |
| Storage rules | 17 | **17** | unmoved — this feature does not touch the bucket |
| Functions | 200 | **232** | see below |
| `onSchedule(` | 1 | **1** | the lock is green, unedited (T060) |

**Functions rose for the three predicted reasons — and one the plan did not
predict, which is a stop-and-investigate, so it was investigated.** The three:
the origin check (6), the two new calls (5), the sweep inside the daily job (7).
The fourth is **the code's uniqueness (6)**, which control 5 exposed: FR-009b
*stated* the property and nothing implemented it, so this is a stated
requirement that had no code, not scope that grew. The remaining 8 are tests for
gates that already existed — her caller gate (5) and the window (3) — written
because controls 4 and 7 could not reach them.

Also added: 11 test doubles of `OperacionesDelServidor` gained the four new
members. `flutter analyze` caught this, not the suites that pass without it.
