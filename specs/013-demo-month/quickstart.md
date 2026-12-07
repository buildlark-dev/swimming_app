# Quickstart — The demo month

How to see this feature work, and how to see it **refuse**, which is the half that matters.

Nothing here is a payment. If any step below asks for one, the feature is wrong.

---

## Prerequisites

```bash
flutter pub get
```

```bash
firebase emulators:start --project demo-natacion --export-on-exit
```

```bash
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 node firebase/functions/tools/sembrar-emulador.js
```

**What the seed needs for this feature**, beyond what feature 012 already asks of it:

- a coach with a community, as before;
- **a category with three confirmed structures**, and **a second category with only two** —
  without the second one, "the demo is not offered for your category" passes for the wrong
  reason;
- **a swimmer of the three-structure category who belongs to nobody**;
- **a minor of that same category whose guardian has not authorised**, because SC-007 cannot
  be walked without her.

---

## The gates

Each walk below names the guarantees it is checking. `D#` are the domain guarantees, `S#` the
server's, `R#` the rules' — all in
[contracts/la-demostracion.md](./contracts/la-demostracion.md).

```bash
flutter test
```

```bash
flutter analyze
```

```bash
npm --prefix firebase/functions test
```

The rules suite is the one that matters most here, because R4, R5 and R8 are not code:

```bash
npm --prefix firebase/functions run test:reglas
```

---

## V0 — Nothing is offered that he has not confirmed

**Checks**: D1, D3, FR-001, FR-003, FR-004, US1 scenario 1.

Sign in as the coach, open **Generar**, open the demo catalogue. Every category reports it
has nothing to offer yet, except the two the seed filled.

Then sign in as the swimmer of the **two-structure** category. Where her plan would be she
is told the demo is not available for her category yet — **in words**. She is not shown a
chooser with two options, and not shown an empty one.

---

## V1 — He confirms three, and they differ in something she can read

**Checks**: S1–S5, D1, FR-007, FR-008, FR-008a, FR-008b, US1 scenario 2.

As the coach, confirm three structures for a third category. Each one gets a title, text
written for her, and an **accented component** — technique, aerobic base, speed.

Then try the four refusals:

- a fourth structure for a category that already has three → refused (S3);
- a structure whose accented component repeats one already live in that category → refused
  (S4);
- an ATR phase on `iniciacion` or `tecnificacion` → refused (S5), because the engine forbids
  it there;
- confirming as a swimmer → refused (S1).

**And change one before confirming it.** What ends up offered must be what he confirmed, not
what was proposed to him.

---

## V2 — The signature is the server's, not his phone's

**Checks**: R2, S2.

From the swimmer's session *and* from the coach's, attempt a direct write to
`estructurasDeDemostracion`. Both are refused. **The coach's too** — that is the point of R2,
and a suite that only tries the swimmer's proves half of it.

Then confirm one properly and read the document: `confirmadaEn` is the server's timestamp and
`confirmadaPor` is his name taken from his profile, whatever the request said.

---

## V3 — She installs the app, knows no coach, and trains

**Checks**: D6, D7, FR-018 to FR-023, SC-001, SC-005, US2.

Create an account in the three-structure category. Where every screen tells her today she
has not joined a coach, she is offered the demo month instead.

Read the three options **without opening any of them** — the difference has to be legible
from the list (FR-019). Confirm the offer says how long the month lasts and what happens when
it ends, **before** she chooses (FR-020).

Choose one. Then do it: today's session, mark it done, an RPE, an observation, and a
discomfort recorded apart — exactly as a swimmer with a coach does (FR-023).

**Time it.** SC-001 says she can be looking at a session she can do within five minutes of
first opening the app. Write down the real number.

**And walk every screen of the flow looking for a payment field.** SC-005 is zero, and zero is
checkable.

---

## V4 — It is a plan for her category, and it says so

**Checks**: D9, FR-013, SC-006, US2 scenario 6.

Read what her demo plan says it is. It states that it is a plan **for her category** and was
not designed for her in particular, and his name is on it (FR-009a).

Then confirm the inverse: no screen presents it as designed for her personally. A demo that
signed his name would be worse than no demo.

---

## V5 — One, and the refusal says why

**Checks**: D5, R4, FR-021, FR-033.

Return to the offer. She cannot choose a second structure, and **the refusal explains
itself** rather than greying something out.

Then go under the app: from her session, attempt to create `mesesDeDemostracion/{suId}` a
second time → refused by R4. Attempt to create one at **another swimmer's** id → refused.

---

## V6 — The month ends, and nothing of hers is lost

**Checks**: R5, R6, FR-029 to FR-032, SC-003, SC-009, US3.

Advance the clock past `termina` (the domain takes `hoy`, so the test holds the day still;
in the app, seed a month that started 29 days ago).

- the plan is still readable, and every session, RPE and observation she recorded is still
  there (SC-003);
- the export contains all of them (FR-030);
- she is told it has ended, and what she can do next (FR-032);
- attempt an update to her demo month from her own session → refused by R5. **Nothing was
  written when the month ended**, so check that too: the document is byte-for-byte what it
  was at birth;
- read her `nadadores` document before and after and diff it **field by field**. SC-009 says
  identical, and identical is checkable.

---

## V7 — The guard that used to pass by not reading

**Checks**: R8, R9. **This is the walk that closes a defect rather than adding a feature.**

With her demo month in place, from her session:

1. create a `registro` for **today's** demo session → **succeeds**. Without this one, the
   rest of the walk proves nothing: a rules file that failed to load refuses everything.
2. create a `registro` for a demo session dated **tomorrow** → **refused**.
3. create a `registro` naming a `sesionId` that does not exist in her demo month →
   **refused**.

Step 3 is the one that would have passed before this feature, in both collections, because
the guard returned `true` when it could not find the session. Note in `tasks.md` whether the
`planes` path still carries that leniency and why — feature 009's gap is not closed here, and
pretending otherwise would be worse than leaving it recorded.

---

## V8 — A minor whose guardian has not authorised still gets her month

**Checks**: FR-026, FR-027, SC-007, research D7.

Sign in as the minor the seed created without authorisation. Offer, chooser, choice, a month
of sessions she can do — **all of it works**.

Then check the server: **zero fields of her demo month reached it.** No
`mesesDeDemostracion` document, no sessions, no `registros`. Everything is in the device
store, exactly where her records already go.

Then confirm the other half: the consent scope is unchanged, and no family who has already
consented is asked again (FR-027).

**And note the honest cost** (research D7): with the gate shut there is no server document, so
"one demo month" is enforced by the device. A reinstall would give her another. That is the
same trade her records already make, and the alternative is sending a minor's category to a
server before her guardian said yes.

---

## V9 — She meets a coach while her month is running

**Checks**: D8, FR-035, FR-036, FR-037, US4.

Ask to join the coach's community and have him accept. Then:

- her demo month is **still there** — not deleted, not hidden, not stopped (FR-035);
- he publishes a plan for her that covers today. Open **every** screen that can show a
  session — `pantalla_sesion_del_dia`, `pantalla_mi_progreso`, `home_del_nadador`,
  `mi_macrociclo` — and confirm **all four give the same answer**: his plan. Four screens
  disagreeing is the defect FR-036 exists to prevent, and feature 012 found exactly that
  shape of bug in exactly these screens;
- leave the community. She does **not** get a new demo month (FR-037).

---

## V10 — Erasure leaves no residue

**Checks**: S8, FR-034a.

As the swimmer, exercise erasure from Ajustes. Afterwards:

- `mesesDeDemostracion/{suId}` is gone, sessions included;
- nothing anywhere still counts a demo month against her;
- create a new account with the same person's details → **she is offered a demo month
  again**. That is not a leak, it is FR-034a: deleting stays deleting, and the cost is
  accepted in writing.

---

## V11 — The negative control, on the suite that carries the feature

**Checks**: principle III.

Feature 012 measured its rules suite against a collection with **no rule at all** and found
5 of 10 tests passing anyway, every failure an `assertSucceeds`. Do the same here: delete the
`mesesDeDemostracion` block from the rules, run the suite, and **write down how many tests
still pass**.

If the number is not close to zero, the suite is measuring less than it claims and that is a
finding, not a footnote.

---

## The walk

**2026-12-07.** Firebase emulators (auth, firestore, functions) + a **Pixel 7** AVD,
Android 15 (API 35), 1080×2400, app built with `--dart-define=USAR_EMULADORES=true`
and seeded with `sembrar-emulador.js`. Everything claimed about what reached the
server was read from Firestore directly, not from the screen.

| | |
|---|---|
| V0 | **Pass**, coach's side. Every category states what it is missing — "Faltan 3 — todavía no se ofrece", "Falta 1", "Se ofrece: tres estructuras". The swimmer's side of the two-structure category was **not walked**: no seeded swimmer of that category belongs to nobody, and after what V3 found, making one was not the useful next step. |
| V1 | **Pass.** Three structures confirmed for Competitivo, one of them **edited before confirming** — what ends up offered is the edited text, not the proposed one. All four refusals exercised: a fourth structure (S3), a repeated accent (S4), an ATR phase on `iniciacion` (S5), confirming as a swimmer (S1). The last two have no path through the UI and went through the callable. |
| V2 | **Pass.** Direct writes to `estructurasDeDemostracion` refused from **both** sessions, the coach's included. `confirmadaEn` is `new Date()` **inside the function** and `confirmadaPor` is read from his own `nadadores` document — neither comes from the request. |
| V3 | **FAIL — see finding 1.** The screen never leaves "Buscando qué te podemos ofrecer". With the category written by hand, the rest passes and SC-001 is **2 min 54 s**. SC-005 holds: no payment field anywhere in the flow. |
| V4 | **Pass.** "Es un plan para Precompetitivo, diseñado por Sebastián Gallón. No está hecho para ti en particular: nadie te ha visto nadar todavía." It says whose it is, which category it is for, and denies being designed for her. |
| V5 | **Pass.** Creating her month twice, creating one at another swimmer's id, and updating an expired one are all refused by the rules (R4, R5), and her month stays readable. |
| V6 | **Pass on what it checks.** The expiry notice is right, and the month plus its twelve sessions plus her `nadadores` document are **byte-for-byte identical** before and after the app read the expired month — nothing is written when a month ends (FR-031, SC-009), checked by diffing two dumps. **SC-003 does not hold in practice**, for the reason in finding 2. |
| V7 | Not walked. |
| V8 | **Pass**, on 2026-12-07 in `docs/recorridos/2026-12-07-pixel-7.md`: the unauthorised minor chose her month, trained, recorded RPE and observations, and `mesesDeDemostracion` and `registros` stayed **empty on the server**. |
| V9, V10 | Not walked. |
| V11 | **Done**, recorded under T070: deleting the `mesesDeDemostracion` block from the rules leaves **263 of 269** tests passing. That is the same finding feature 012 wrote down, and it is a finding, not a footnote. |

### What the walk found that the tests did not

**1. No account ever gets a category, so the demo month is never offered to anyone real.**
The five sign-up steps are name, birth date, country, terms, community. None asks for
a category, and **nothing anywhere in the app writes `nadadores/{id}.categoria`** —
not sign-up, not the coach accepting a swimmer (that writes `comunidadId` and
`miembroDesde` only), not Ajustes. The seeded swimmers have one because the seed
script wrote it with the admin SDK.

Without it, `mirarElMesDeDemostracion` hits `if (… categoria == null) return;` and
returns **without touching the state**, so the screen stays on "Buscando qué te
podemos ofrecer. Un momento." for ever. The same file has a comment explaining that
a hung read "deja la pantalla en «buscando» para siempre" and puts a deadline on it;
the missing-category path produces exactly that state and nobody looks.

SC-001 is not "five minutes". It is never. Writing the category by hand made the
whole flow work on the first try, which is what proves the cause.

**2. The consent gate holds adults too, for ever, and the screen blames the network.**
`PuertaFirestore.puedeSalir` asks one question: is there a `consentimientos/{id}`
document with `vigente: true` and the right scope. **It never asks how old she is.**
An adult who signs herself up has no such document and never will, because there is
no guardian to grant one. So her month and her records stay on the phone forever —
verified: after choosing a month, training a session, recording RPE, an observation
and a discomfort, `mesesDeDemostracion` and `registros` were both empty on the
server. Granting her a consent document made the month upload immediately.

Meanwhile the footer tells her "Lo que anotaste está guardado aquí y saldrá cuando
haya conexión". There was connection. It is the same defect feature 014 just fixed
for the minor — saying one cause for another — and worse here, because nothing will
ever unblock her.

It also makes SC-003 false in practice: reinstalling the app lost the session she
had recorded, because it had never left the phone. `con_puerta.dart` has that price
written down ("reinstalar la app lo derrota… queda escrito, no arreglado") — but it
was written for an unauthorised minor, and it turns out everyone pays it.

**3. The generator's fourth tab is still cut off.** Feature 014 dropped the icons
from the segmented control and the test went green; on a real Pixel 7 "Demostración"
is still clipped at the right edge. It can be swiped, but nothing says so. The
measurement that said it fit was taken under the test font.

**4. With three structures confirmed, the form still invites a fourth.** "Proponer
una" disappears and the "Faltan N" line goes, but the six fields and an active
**Confirmar** stay — on re-entry too. Filling them and pressing it costs the work and
returns S3's refusal. (This also corrects E3 of the 2026-12-07 report, which said the
form disappears: only the proposal button does.)

**5. `demostracion.ts` lost its accents.** Six messages the coach reads said
"categoria", "edicion", "version", "aqui". The other eight functions have theirs.
Fixed in this PR.

**6. Two sign-up texts assume she already belongs to someone.** "Es lo que verá tu
entrenador" and "Es para que el club sepa de dónde viene cada nadador", shown to
someone who, by the time she reaches the demo month, has neither.

**7. After expiry, two texts did not notice.** The card says "No hay sesiones por
delante" but its button still says "Ver mi sesión", and the footer still offers
"Lo que anotes se guarda en el teléfono" on a month that is read-only.

### What the walk then fixed, in this PR

Findings 1, 2, 3 and 5 are closed. 4, 6 and 7 are written down and left to him.

**1 — She states her category at sign-up.** A sixth step, right after the
birth date, because that step already tells her a category "depends on your
abilities, not your age" — this is the one that asks. Each of the five is
described the way she would say it ("Estoy aprendiendo a nadar, o vuelvo
después de mucho tiempo") with the methodology's own figures beside it, and
both come from the `Categoria` enum rather than from the screen: a second
description of the same thing is a second thing to keep in step.

It **cannot be skipped**, unlike the country. A country that is blank decides
nothing; a category that is blank is the hung screen again under another name.
And it does not take the coach's judgement (principle IV): it is what she says
about herself so she can start without knowing anybody, which is exactly who
the demo month is for. Once he accepts her, classifying her is his again.

**2 — The gate asks the age first.** `PuertaFirestore` now calls
`necesitaAcudiente` — the one place in the domain that decides who is a minor,
which this gate was not calling — and lets through anyone who has no guardian
to ask. The rules got the same change, because the client passing is no use if
the server still refuses: `tieneConsentimientoVigente` and
`tieneConsentimientoDeAlcance` now also pass for an adult, and the comment that
said "un nadador **menor** sin consentimiento vigente" since feature 004 is
finally true.

**Doubt still holds.** No readable birth date means minor, on both sides. The
rules compare the date as a `YYYYMMDD` integer rather than with
`timestamp.date`, which for a 29 February plus eighteen years would build a
date that does not exist.

Measured control: replacing `|| esMayorDeEdad(nadadorId)` with `|| false`,
**2 of the 7** new rules tests fail — the two that expect success. The other
five are the counterweight that stops the gate being opened for everyone.

**3 — The bar says it scrolls.** Not by making the tabs fit: `BarraDesplazable`
shows a gradient on whichever edge still has content, and nothing at all when
everything fits. Measuring text to decide whether something fits is what got
this wrong four times; this does not measure text.

**5 — The accents are back** in `demostracion.ts`.

**Walked again on the Pixel 7 after the fixes**, because the thing this walk
taught is that a green test is not the proof — the icons fix was green and
still clipped:

- A brand-new account reached the chooser **on its own**, with nothing written
  to Firestore by hand. **SC-001: 2 min 03 s** from first opening the app to
  having her month chosen. This morning the same flow never arrived at all.
- Her `nadadores` document came out `{fechaNacimiento, categoria:
  "precompetitivo", nombre}` — written by sign-up.
- **No consent document, and her month is on the server** with its twelve
  sessions. Both the gate and the rules let the adult through.
- **And the minor is still held.** The seeded twelve-year-old without guardian
  authorisation chose her month, and `mesesDeDemostracion` and `registros`
  stayed empty on the server. SC-007 survived the fix, which is the half that
  mattered: the easy way to make an adult pass is to open the gate for
  everyone.
- The generator bar now fades at the right edge instead of cutting a tab in
  half.

### What worked, and is worth saying

- After a refusal the form **keeps everything typed**. Nothing is lost.
- "Proponer una" proposes the accent that is **missing**, never one already live:
  Técnica → Umbral → Velocidad, with the counter going 3 → 2 → 1.
- The three are listed **in confirmation order** (feature 014's fix for E2), and the
  refusals say what to do instead: "Para cambiar una, se edita."
- Feature 014's corrections hold on a real phone: the help texts are whole (C3), the
  signed text reads from the beginning in a grown field (C1), the floating button no
  longer covers the last field (C5), the counter counts (E1), and Home says "La de
  hoy, hecha / Repasar la sesión" once the session is done (E4).

---

## What is NOT closed here

- **The `planes` leniency in `elDiaDeLaSesionYaLlego`.** Feature 009's gap stays open, with
  its comment. This feature makes the demo path strict and says so; it does not pretend to
  have fixed the other one.
- **Payment, prices, tiers, quotas, caps** — feature 015. This whole quickstart runs with no
  payment system in existence, which is the test that FR-022 really holds.
- **Video** — 014. **The virtual meeting** — 016. **The in-person session** — 017.
