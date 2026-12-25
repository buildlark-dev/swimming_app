---
description: "Task list for feature 028 — The Coach Enrols a Swimmer"
---

# Tasks: The Coach Enrols a Swimmer (028)

**Input**: design documents in `/specs/028-el-entrenador-inscribe/`

**Branch**: `028-inscribir` (cut from `main` at `cf33b47`, three documentation commits on top).
`setup-tasks.ps1` reports `BRANCH` from `.specify/feature.json`, which says
`028-el-entrenador-inscribe` — **that is not the git branch**. `FEATURE_DIR`
resolves correctly; read nothing else from that field.

**Prerequisites**: [spec.md](./spec.md) (read whole, method sections included),
[checklists/requirements.md](./checklists/requirements.md) (**16 of 16** — show the
table and carry on, there is nothing to ask), [plan.md](./plan.md),
[research.md](./research.md) (nine findings), [data-model.md](./data-model.md)
(two tables of four cells), [contracts/puertos.md](./contracts/puertos.md),
[contracts/ui.md](./contracts/ui.md), [quickstart.md](./quickstart.md) (twelve
controls).

**Format**: `[ID] [P?] [Story] Description` · **[P]** = different files, no
dependency on unfinished work.

---

## What no task may do

Twenty-eight prohibitions. They are here because each one has a cost somebody
already paid.

1. Add a dependency, or touch `pubspec.yaml` at all.
2. Put an API key in the client.
3. **Generate the invitation code in the client.** A code the client picks is a
   code the client can guess for somebody else.
4. **Create a second place where a membership is granted** (FR-008a). Control 11
   measures this by **adding** a duplicate, not by removing anything.
5. **Add a second scheduled job, or a new sweep.** The lock at
   `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` asserts `hasLength(1)`
   over every `onSchedule(` in the server source, comment lines stripped, and it
   must stay green **without being edited**.
6. **Touch the `update` predicate on `nadadores`.** Leaving it still is what
   preserves two guarantees: no client may move a profile between communities,
   and none may attach a community to a profile that lacks one.
7. **Edit the existing request-path suites** (FR-008b). T059 checks this
   mechanically.
8. Reuse `DIAS_DE_VIGENCIA` (7, `consentimiento.ts:86`) as the window.
9. Put a literal figure in a widget.
10. Touch the instance cap in `firebase/functions/src/index.ts`.
11. Store credentials or card data in the repository or in Firestore.
12. **Store a contact detail anywhere but a live invitation.**
13. **Let the coach read anything of hers before she accepts** (FR-009).
14. **Create or store a minor's personal data before somebody entitled to
    consent has done so** (FR-014).
15. Collapse "acceptance missing" and "consent missing" into one message
    (FR-015).
16. Let an invitation move a swimmer who already belongs to another community
    without her acting (FR-012).
17. Let the coach become a swimmer of his own community by this route.
18. **Produce two profiles for one person** (FR-019).
19. Let a rule permit a client to grant itself a level, join a community on its
    own, book on another's behalf, or read another's appointment.
20. Touch `otorgarLaSuscripcion`'s quota transaction, or rebuild the quota.
21. Rebuild the video quota count, or give it a second home.
22. Touch video retention, the `Video` entity, the destruction path or its rules.
23. Touch `PlazaDeEncuentro`, `HoraAbierta`, `CitaPresencial`, their rules, their
    counts or the no-recording lock.
24. Put peso figures in the constitution or in any artifact.
25. Put names, brands, addresses, places or identifiers in logs or analytics.
26. Pre-tick a checkbox, or **pretend something was asked for that was never
    sent**.
27. Turn this into team management or bulk import, or **suggest who to invite in
    any form** — principle IV reserves that.
28. **Close the open door**: self-signup keeps working exactly as it does
    (FR-021, asserted by T058). And **do not fix 022's payment half or the
    appointment that is not shown — that is 029**, declared in the roadmap, and
    putting it here would hide it inside another feature. Nor the ten-week block.

### Three test traps that have each bitten this project

- **A test that fails because a file is missing measures nothing.** It is a
  compile error dressed as a test; 027 paid for it. Every gate carries an
  anti-emptiness guard of **more than 100 files**.
- **A test that moves only one axis of a two-axis table measures nothing.** It
  left 025's T038, 026's gate and 027's control 10 hollow. **Both axes vary in
  every cell** of both tables in data-model.md.
- **An assertion conditioned on the same thing it watches passes vacuously.**

### Helpers that already exist — reuse them, do not build doubles

| Helper | Where | For |
|---|---|---|
| `aceptarIngresoDe` + its transaction | `firebase/functions/src/comunidad.ts:78` | The single grant |
| `soloElEntrenador` | `comunidad.ts:251` | The mould for a caller gate |
| `rechazarIngresoDe` | `comunidad.ts:150` | Declining |
| `esDeMiComunidad(nadadorId)` | `firebase/firestore.rules:83` | **Seven collections already use it — do not invent an eighth way to ask** |
| `miComunidad()`, `soyEseNadador()` | same file | Identity in rules. The helper is `autenticado()`; **`estaDentro()` does not exist** |
| `renovacionDiaria` | `suscripcion.ts:1117` (`'0 7 * * *'`, America/Bogota) | The sweep's home, unchanged in shape |
| `FieldValue.serverTimestamp()` + its lock | `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart` | Timestamps |
| The mail sender 019b confirmed works | — | The email channel |
| `mis_nadadores.dart` | `lib/datos/firestore/` | **The real query for his list — the gate uses it, it does not write another** |
| `ayuda_pantallas.dart` | `test/ui/tema/` | The screen bank |
| `sincronizadorQuieto()` | `test/ui/nadador/ayuda_demostracion_ui.dart` | Settling the UI |
| The explicit-list guardian **with its dead-entry guard** | `test/ui/analisis/el_video_solo_donde_el_contrato_dice_test.dart` | The mould for a source guardian |

**And what has bitten before**: `mesociclo` needs `id` **and** `sesiones`; `Plan`
needs `categoria` and `estiloObjetivo`; **`Categoria` has no `infantil`** — look
before writing a fixture; `expect` outside a test throws
`OutsideTestException`, so read files **inside** each test; the bank's 800×600
window does not build what falls below the fold; `PantallaNiveles` needs
`ciclo: CicloDeCobro.mensual`; **`Cuenta` throws if a coach carries a
`nadadorId`** and `perfil.ts` gives him `null`, so there is no profile to invite
and the refusal is explicit rather than incidental.

---

## Phase 1: Setup

- [X] T001 Re-run and record the baseline in `specs/028-el-entrenador-inscribe/research.md`: `flutter analyze`, `flutter test` (expect **4188 passing, 1 skipped**), `npm --prefix firebase test` (**410** Firestore + **17** Storage), `npm --prefix firebase/functions test` (**200**). **Read the last two with `grep -aE "^# (pass|fail|tests)"` — they print TAP, and `grep passing` finds nothing.** Stop any running emulators first with `Get-CimInstance Win32_Process` / `Stop-Process -Id`, because `npm test` starts its own. Discard the five regenerated plugin files with `git checkout -- linux/ macos/ windows/`.

---

## Phase 2: Foundational (blocks every story)

**⚠️ The gate goes first, and this feature's gate is different from the last
five.** 019, 020, 019b, 021 and 022 were all *additive* — no defect existed, so
their gates asserted something about the system as it stood. **This one
reproduces a real defect**: a profile the coach creates does not enter his list.

- [X] T002 Write the gate at `test/arquitectura/la_ficha_que_el_crea_es_suya_test.dart`. **Write the prediction as a comment in the file before running it.** It walks `lib/` and `firebase/firestore.rules`, pairs the **class declaration with its construction** (`declara: 'class X'` / `usa: 'X('`, never a type annotation), matches **whole filenames** (never `endsWith` — 021's gate said `endsWith('niveles.dart')`, `pantalla_niveles.dart` ends that way too, and it blamed the wrong file), strips `//`, `///` and `*` lines **first** (021's "no runTransaction" assertion failed on its own prose), and carries an **anti-emptiness guard of more than 100 files**. It reads files **inside** each test.
- [X] T003 Run the gate and confirm it **fails for the stated reason and no other**. **If it passes: STOP**, find where the end really is, and write it in `specs/028-el-entrenador-inscribe/research.md` before touching any production code.
- [X] T004 [P] Record the gate's failure output and its reason in `specs/028-el-entrenador-inscribe/research.md`, under a heading saying this gate reproduces a defect rather than asserting an addition.
- [X] T005 Put the invitation window in `lib/dominio/suscripcion/niveles.dart`, the single source of truth, **with its reason written beside it**: it is a **data-retention bound** — how long the product may hold a way to contact somebody who has consented to nothing — **not** scarcity, because an invitation holds nothing scarce. **Never `DIAS_DE_VIGENCIA`.**
- [X] T006 Create `test/ayuda/dos_identidades.dart`: fixture helpers that hand out an **account id** and a **profile id** with **visibly different values** (FR-020), so passing one where the other belongs breaks the test. Every task below uses it. This is the line the identity defect of 2026-12-24 would have been caught by: 4175 Dart tests and 410 rules tests were green over two dead features because every one used a single value for both.
- [X] T007 [P] Create `lib/dominio/comunidad/invitacion.dart`: the entity, its `origen` (`'solicitud'` | `'invitacion'`, **absent means `'solicitud'`** so no existing document needs migration) and its states `esperando | aceptada | rechazada | retirada | caducada`, per [data-model.md](./data-model.md).
- [X] T008 [P] Create `lib/dominio/comunidad/codigo_de_invitacion.dart`: the code's shape and its validation. **Shape only — the value is generated server-side.**

**Checkpoint**: the gate fails for the right reason, the window has its reason,
and the two identifiers are distinguishable in fixtures.

---

## Phase 3: User Story 1 — A profile he creates is his (P1) 🎯 MVP

**Goal**: repair FR-013 of feature 012, which is merged and which the rules make
impossible. Nothing else can land without it.

**Independent test**: he creates a profile and it appears in his list — the
thing the walk of 2026-12-20 recorded as a symptom with no cause.

- [X] T009 [US1] Write the rules test in `firebase/test/reglas_ficha_propia.test.js` that **attaches membership through a client path** (FR-005). **This is the most important task of this half, not the predicate.** The only test covering this today is `firebase/test/reglas.test.js:420`, «el entrenador gestiona nadadores», which writes `{ nombre: 'Ana' }` **without `comunidadId`** and asserts success — green because it never attempts what FR-013 requires. Every test needing a swimmer of his calls `sembrarLaPertenencia`, which writes through the **admin SDK**, and **the admin SDK does not pass through rules at all**, so no client has ever attached a membership in the whole suite. Use `dos_identidades`: the profile id is **not** anyone's uid.
- [X] T010 [US1] Repair the `create` predicate on `match /nadadores/{nadadorId}` in `firebase/firestore.rules`: a coach may create a profile carrying **his own** community. Derive it with `miComunidad()`; **do not touch `update`** (prohibition 6).
- [X] T011 [P] [US1] Add the negatives to `firebase/test/reglas_ficha_propia.test.js`: a coach may **not** create a profile carrying **another** community, and no client may attach a community to a profile that has none. Both must deny.
- [X] T012 [US1] Add `crearFicha` to the port in `lib/datos/servidor/operaciones.dart` and its adapter member, writing `comunidadId` at creation. The community comes from his token — **never from an argument** ([contracts/puertos.md](./contracts/puertos.md)).
- [X] T013 [US1] Run the gate (T002) and confirm it now **passes**, and that `lib/datos/firestore/mis_nadadores.dart` is unchanged — the repair makes the query it already makes work, which is the point.
- [X] T014 [P] [US1] Add the Dart test in `test/datos/comunidad/la_ficha_nace_suya_test.dart`: a profile created by him carries his community and appears in the list `mis_nadadores.dart` queries. Different values for the two identifiers.

**Checkpoint**: a coach-created profile is his from the moment it exists, and a
client path attaches membership for the first time in the project's history.

---

## Phase 4: User Story 2 — He invites someone to join him (P1)

**Goal**: the invitation. Zero `inscribir` exists in all of `lib/`, measured.

**Independent test**: he creates a profile, issues a code, she signs up, redeems
it, and belongs — with exactly **one** grant and exactly **one** profile.

### The record and its rules

- [X] T015 [P] [US2] Add `origen`, `invitadaPor`, `codigo`, `correo`, `emitidaEn` and `caducaEn` to the `solicitudesDeIngreso` shape in `firebase/functions/src/comunidad.ts` and `lib/datos/firestore/solicitudes_firestore.dart`, per [data-model.md](./data-model.md). The key stays `{profile id}|{community id}`. `invitadaPor` holds the coach's **account id**.
- [X] T016 [US2] Extend the `solicitudesDeIngreso` rules in `firebase/firestore.rules` for the new fields. Ask membership with the existing `esDeMiComunidad(nadadorId)` — **seven collections already use it, do not invent an eighth way**.
- [X] T017 [P] [US2] Rules tests in `firebase/test/reglas_invitacion.test.js`: positive and negative for every new permission (principle III). Include that she cannot write `origen` herself and cannot read another swimmer's invitation.

### The grant, and the one check it gains

- [X] T018 [US2] Add the **origin-versus-caller** check to `aceptarIngresoDe` in `firebase/functions/src/comunidad.ts`. **This is the only change to its body.** Its four existing gates already pass for an invitation — the document exists, `estado == 'esperando'`, the profile exists, she is not in another community — so **no task changes the transaction**.
- [X] T019 [US2] Add the refusal to the existing `aceptarIngreso` callable: it refuses when `origen` is `'invitacion'` — he would be accepting on her behalf, the "she never acted at all" failure D1 rejected.
- [X] T020 [US2] Add the `aceptarInvitacion` callable in `firebase/functions/src/comunidad.ts`, gated on **her**, calling **the same** `aceptarIngresoDe`. It refuses when `origen` is `'solicitud'` — she would be approving herself. Model the gate on `soloElEntrenador`; **do not copy the grant**.
- [X] T021 [US2] Write **table 2 of [data-model.md](./data-model.md) as four tests** in `firebase/functions/test/quien_dispara_el_otorgamiento.test.ts`: record origin × who calls. **Its two refusal cells are what make it a table and not a list** — without them a gate that always says yes passes every positive test. **Both axes vary in every cell.**

### The two channels

- [X] T022 [US2] Add `emitirInvitacion` in `firebase/functions/src/comunidad.ts`, gated on `soloElEntrenador`, taking the **profile id** and, on the email channel, an address. **Generate the code server-side** (prohibition 3), unique among outstanding invitations.
- [X] T023 [P] [US2] Add the refusals to `emitirInvitacion`: the profile already belongs to another community (FR-012), and the profile is a coach's — `perfil.ts` gives him `nadadorId: null`, so there is no profile and the refusal is **explicit rather than incidental**.
- [X] T024 [US2] Add the email issuing path, reusing the sender 019b confirmed works. The address lives **only on this invitation**: not reused, never copied to a profile (FR-009c).
- [X] T025 [P] [US2] Write in `firebase/functions/src/comunidad.ts`, as a comment beside the redemption path, **why the public `canjear` shape of 004 is not reused**: an invitation may precede her account, but *redeeming* it need not — she signs up first and redeems second, so no public endpoint ever writes a membership. `canjear` and `pagarSuscripcion` are public because their actor may have no account **and never will**; an invited swimmer is going to have one, which is what she is accepting.
- [X] T026 [US2] Add `canjear` to the port in `lib/datos/servidor/operaciones.dart` and the adapter `lib/datos/firestore/invitaciones_firestore.dart` — authenticated, hers, **not** the public shape.
- [X] T027 [US2] Write the claim: `usuarios/{uid}.nadadorId` binds her new account to the profile he created, via the `yaExiste` branch at `perfil.ts:146` that **has never been written by anything**. This feature is its first writer.
- [X] T028 [US2] Test in `firebase/functions/test/una_sola_ficha.test.ts` that redeeming binds the existing profile **instead of creating a second** (FR-019). Different values for the two identifiers (FR-020).
- [X] T029 [P] [US2] Add `lib/dominio/comunidad/invitar_a_una_nadadora.dart`: the use case and its gates, **in order**, free of Firebase types (principle II).
- [X] T030 [P] [US2] Domain tests in `test/dominio/comunidad/invitar_a_una_nadadora_test.dart`, including that a code identifies nobody until redeemed (FR-009b).

### His screen

- [X] T031 [US2] Build `lib/ui/comunidad/pantalla_inscribir.dart` with the literal keys of [contracts/ui.md](./contracts/ui.md): `pantalla-inscribir`, `crear-ficha`, `nombre-de-la-ficha`, `invitar-con-codigo-$fichaId`, `invitar-por-correo-$fichaId`, `correo-de-la-invitacion`, `el-codigo-emitido`, `ya-es-de-otra-comunidad`, `sin-ficha-que-invitar`. **No pre-ticked checkbox**, including anything opting into the email channel.
- [X] T032 [US2] Test in `test/ui/comunidad/la_pantalla_inscribir_test.dart` that **the code button is primary and the email button secondary, asserted BY TYPE and not by position** — the code path stores no contact detail of hers at all, which is why it is the default. Assert first that what is being looked at exists (017); find controls by key or type, **never by text**; compare text **character by character**, because Flutter trims silently.

**Checkpoint**: both channels work, one grant, one profile per person.

---

## Phase 5: User Story 3 — She is never ambushed by it (P2)

**Goal**: nothing of hers is read before she accepts, nothing of a minor's is
stored before somebody entitled to consent does, and the three failure reasons
stay distinguishable.

**Independent test**: an expired invitation says **expired**, a withdrawn one
says withdrawn, and a missing consent is never reported as a missing acceptance.

- [X] T033 [US3] Build her redemption screen with the keys of [contracts/ui.md](./contracts/ui.md): `canjear-invitacion`, `codigo-de-invitacion`, and the refusals.
- [X] T034 [US3] Write the single helper in `test/ui/comunidad/ayuda_negativas.dart` that asserts the **five mutually exclusive negatives together** — `invitacion-caducada`, `invitacion-retirada`, `invitacion-no-encontrada`, `ya-perteneces-a-otra`, `sin-invitaciones-pendientes` — presence of one with **absence of the other four**, through one helper so none can be forgotten. This is 022's shape, and the shape that caught the duplicate-key crash the re-walk found.
- [X] T035 [US3] Write **table 1 of [data-model.md](./data-model.md) as four tests** in `test/ui/comunidad/que_encuentra_quien_la_tiene_test.dart`: what the invitation is × who holds it. **The bottom-left cell is the one that measures something** — an expired invitation must say **expired** and never «no es válida» (FR-010c), because the holder did nothing wrong and a wrong answer sends her to the coach with the wrong question. **Both axes vary in every cell.**
- [X] T036 [US3] Keep `falta-que-acepte` and `falta-el-consentimiento` as **two separate refusals** (FR-015), with a test that each appears without the other. Confusing them misdirects him — the same class of error as 022's `hora-ya-reservada` / `hora-pasada` pair, which lied in both directions.
- [X] T037 [P] [US3] Test that the coach can read **nothing** of hers before she accepts (FR-009), and that nothing of a minor's is created or stored before consent (FR-014).
- [X] T038 [US3] Build `lib/ui/comunidad/invitaciones_pendientes.dart`: `invitaciones-pendientes`, `invitacion-$fichaId`, **`emitida-el-$fichaId`**, `retirar-invitacion-$fichaId`, `sin-invitaciones-pendientes`. The date is required, not decoration: expiry is silent (D4), so this is the only way he learns an invitation is going stale.
- [X] T039 [US3] Implement `retirar`: closes the invitation and **removes `codigo` and `correo`**.
- [X] T040 [US3] Give the sweep to `renovacionDiaria` in `firebase/functions/src/suscripcion.ts`: close expired invitations as `caducada` and **remove `codigo` and `correo`**. **No new `onSchedule`** — giving existing work to the job that already runs is not a second job. 022 rejected a sweep because a hold measured in **hours** cannot wait for a daily job; a window measured in **days** can, and that refusal was **checked rather than inherited**.
- [X] T041 [US3] Test the removal in `firebase/functions/test/la_direccion_se_borra.test.ts` by reading the document **as ADMIN** after expiry and asserting the field is **absent**. **Reading through rules proves nothing — a rule can hide a field that is still there.** This is the difference from 022, which accepted that its stale field survives: a stale hold is harmless, a stale address is the data still being there.
- [X] T042 [P] [US3] Test that expiry is **silent** and that the profile he created **survives untouched** (D4) — a coach-created profile, never claimed, is the **expected end state** of an unanswered invitation, not a failure.

**Checkpoint**: all three stories work independently.

---

## Phase 6: Measurement — its own phase, not polish at the end

Each control removes the behaviour, runs the named assertion, and records in
`research.md` what fell. **A control that does not fire is reported NOT MEASURED
WITH ITS REASON**, never ticked quietly. Copy to the scratchpad with `cp` and
restore with `cp` — **never `git checkout --`**, which takes everything
uncommitted with it. Scratchpad script names are unique, prefix **`t028-`**: a
reused name once ran an old script and added 85 lines to a test file.

History this budgets against: 019 had three that did not fire and all three were
blind tests; 020 showed six behavioural tests pass with a control built and
unplugged; 021 measured eleven of twelve and reported one NOT MEASURED with its
reason; **022 fired all twelve — the first since 019 — because each of its four
failure predictions was used to build the test that defeated it.**

**And 022's warning about the measurements themselves**: its control 11 first
reported "did not fire" because the script pointed at a path that does not
exist, so the mutation never happened. That was recorded as a **failed
measurement, not a result**. Before accepting any "did not fire", **confirm with
`git diff` that the mutation actually landed.**

- [X] T043 Control 1: restore `!('comunidadId' in request.resource.data)` on the `nadadores` create. **Must fall**: T009's client-path test and the gate.
- [X] T044 Control 2: remove the origin check in the grant. **Must fall**: table 2's two refusal cells (T021).
- [X] T045 Control 3: remove `origen` from the invitation document. **Must fall**: telling "he invited" from "she asked" after the fact (SC-004a).
- [X] T046 Control 4: remove her caller gate on `aceptarInvitacion`. **Must fall**: somebody other than the invited swimmer accepting.
- [X] T047 Control 5: remove the code's uniqueness. **Must fall**: two outstanding invitations sharing one.
- [X] T048 Control 6: stop removing `correo` on close. **PREDICTED NOT TO FIRE** if the assertion reads through rules, because a rule can hide a field that still exists. **Defeated by T041, which reads as ADMIN and asserts the field is absent.**
- [X] T049 Control 7: stop using the expiry window. **Must fall**: the sweep test and the expired-not-invalid message.
- [X] T050 Control 8: remove the refusal when she is in another community. **Must fall**: FR-012's test.
- [X] T051 Control 9: make the fixture's profile id equal the account id. **PREDICTED NOT TO FIRE** against fixtures that use one value for both — exactly how 4175 Dart tests and 410 rules tests stayed green over two dead features. **Defeated by T006, whose two values are visibly different.**
- [X] T052 Control 10: collapse `falta-que-acepte` and `falta-el-consentimiento` into one message. **Must fall**: T036.
- [X] T053 Control 11 — **additive, measured by ADDING the duplicate and not by removing anything**: add a **second** place that writes `comunidadId` together with `miembroDesde`. **PREDICTED NOT TO FIRE**: a second grant passes every behavioural test, because it does the same thing correctly. **Defeated by a source scan** counting where those two are written together. 019b measured its second upload path this way and 021 its no-recording lock. 026 measured what the duplicate costs: a locally rewritten copy of a shared rule left every test passing — «a duplicate that is right today is still a duplicate».
- [X] T054 Control 12: remove the two screens' entries from the screen bank. **Must fall**: their overflow / dark-mode / 200% coverage.
- [X] T055 Record all twelve in `specs/028-el-entrenador-inscribe/research.md`: what was removed, what fell, and for any that did not fire, **NOT MEASURED with its reason**.

---

## Phase 7: Polish, locks and the accounting

- [X] T056 Add both new screens to `test/ui/tema/ayuda_pantallas.dart` **with their callbacks**, which is what the bank needs to build them at all. 021 reported its screens **NOT MEASURED** because the bank did not supply theirs; **022 repaired the instrument instead of repeating the report and found two real defects in its own screens the moment it did**. Then check overflow, dark mode and 200% font, and **where these screens fall relative to the 800×600 fold** — the bank does not build what is below it. If one still cannot be reached, report **NOT MEASURED with its reason**.
- [X] T057 [P] Add the inherited-invariants lock in `test/arquitectura/lo_que_la_028_no_toca_test.dart`: `update` on `nadadores` unchanged, the quota transaction untouched, the video count with one home, `PlazaDeEncuentro`/`HoraAbierta`/`CitaPresencial` and their rules untouched, the instance cap unchanged, and no new dependency.
- [X] T058 [P] Assert FR-021 in `test/arquitectura/la_puerta_abierta_sigue_abierta_test.dart`: self-signup still works exactly as it did. **This feature adds a door; it does not close the one that is there.**
- [X] T059 Verify FR-008b **mechanically**: `git diff --stat` over the existing request-path test files must be **empty**. An edit to them is the signal the change went further than it should. A requirement nobody checks does not exist.
- [X] T060 Confirm the `onSchedule` lock at `test/ui/suscripcion/cancelar_y_vencer_test.dart:290` is still green **and still unedited**.
- [X] T061 Run everything and account for the movement in `specs/028-el-entrenador-inscribe/research.md`: Firestore rules **up for two reasons and only two** (the repaired `create`; the origin/code/address fields); **Storage unmoved at 17**; functions **up for three** (the origin check; `aceptarInvitacion` + `emitirInvitacion`; the sweep); Dart up. **A Storage movement, or a functions movement for a fourth reason, is a STOP-AND-FIND-OUT, not a number to record.** Remember a 020 deploy failed with «Quota exceeded for total allowable CPU per project per region» and took **eight functions with it, the payment webhook among them** — the symptom looks nothing like its cause. Validate rules with `npm --prefix firebase test`; **`firebase deploy --dry-run` cannot be used, the credentials are expired.**
- [X] T062 `flutter analyze` ends with no new errors or warnings. Suppressing a lint needs a **written** comment with its reason.

---

## Phase 8: The two walkthroughs

**This feature carries its own and inherits no exception.** The bounded one for
019–022 is spent: walked twice on 2026-12-24, ten defects, merged as PR 45.
**Two walks, not one**, because the channels fail in ways with nothing in common.

- [X] T063 Write `docs/recorridos/2026-12-24-el-codigo-en-la-mano.md` **in Spanish**: issue a code, read it out, have it typed on another device. Then deliberately mistype it; redeem one already redeemed; redeem one that has **expired** and confirm it says **caducó** and not «no es válida»; and hand one to the wrong person to see that it **does** enrol them — a bearer code is redeemed by whoever holds it, that is an accepted property of handing something over in person, and the walk is where it gets seen rather than assumed.
- [X] T064 Write `docs/recorridos/2026-12-24-la-invitacion-por-correo.md` **in Spanish**: issue one to a real address; confirm it **arrives**, is legible, is not in spam, and that the link survives the recipient's mail client — **019b broke exactly there and the symptom was indistinguishable from an expired link**. Then let one expire and confirm **as ADMIN** that the stored address is gone.
- [X] T065 In both documents, record the check they share and that no suite reaches: after acceptance the person is **one** swimmer and not two — one profile, one account, bound. That is FR-019, and it is what the identity defect of 2026-12-24 would produce here if it recurred.

---

## Dependencies & execution order

- **Phase 1** → **Phase 2** (the gate must fail before any production code).
- **Phase 2** blocks everything. T005 and T006 block every story; **T006 blocks
  every test that writes an identifier**.
- **Phase 3 (US1)** blocks **Phase 4 (US2)**: nothing can land before the repair,
  because a profile he creates is invisible to him until then.
- **Phase 5 (US3)** needs US2's record and callables (T015–T020).
- **Phase 6** needs the behaviour built; it is a phase, not a polish step.
- **Phases 7 and 8** come last. T059, T060 and T061 are the accounting.

### Parallel opportunities

- T007 and T008 together (different files, after T006).
- T011 and T014 together.
- T023, T025, T029 and T030 together.
- T037 and T042 together.
- T057 and T058 together.
- **Not parallel**: T018–T020 all touch `comunidad.ts`; the controls in phase 6
  run one at a time, each restored with `cp` before the next.

---

## Implementation strategy

**MVP = Phase 1 + Phase 2 + Phase 3 (US1).** The repair alone is deliverable:
profiles he creates become his, and story 1 delivers value for exactly the
profile that an unanswered invitation leaves behind.

Then US2 (the invitation, both channels), then US3 (the refusals and the sweep),
then measurement, then the two walks.

---

## Machine traps

No python — node with a `<<'MARCA'` heredoc. Inside `node -e "..."` bash eats
backticks: **write the script to a file and pass paths as arguments**; backticks
inside a JS template literal end it too. The repo stores LF and git checks out
CRLF, so every node script does `.split('\r\n').join('\n')` first and writes utf8
with `\n`. Before an anchor replacement, confirm it appears **exactly once**;
if twice, lengthen it, and where the count misleads use a line index
(`findIndex` + `splice`). **Check the anchor's indentation AND its line
wrapping** — an anchor copied from a paragraph the file breaks elsewhere does not
match, and that already failed today. A node script that aborts **before**
writing leaves the file intact: confirm with `git status`. The five generated
plugin files under `linux/`, `macos/` and `windows/` are regenerated by every
`flutter test` and **block a rebase**: `git checkout -- linux/ macos/ windows/`,
and they go in no commit. `git add -A` has slipped files into commits before:
add concrete paths, and note **`.specify/feature.json` is ignored** and
`git add`-ing it **breaks the commit chain**. Imports go **after** `library;`.
**Dart has no accented identifiers.** `pwsh` does not exist in bash: run `.ps1`
with the PowerShell tool. `cloud_firestore`, `firebase_storage`, `image_picker`
and `video_player` need platform channels and do **not** run under
`flutter test` — the project's precedent is to **read the source** instead of
executing. Flutter web paints to canvas. Flutter trims text silently. Scratchpad:
`C:\Users\PC\AppData\Local\Temp\claude\s\374149065179\scratchpad`.

---

## Notes

- Mark each task `[X]` as it completes.
- Commits in **English**, grouped logically, ending with
  `Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>`.
- Visible vocabulary in Spanish; everything published to GitHub in English,
  **this file included**. `docs/recorridos/*.md` are the exception: Spanish.
- **Do not open the PR** — the coach says when.
