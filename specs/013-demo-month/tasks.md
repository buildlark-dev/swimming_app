---
description: Task list for feature 013 — The demo month
---

# Tasks: The demo month

**Input**: Design documents from `/specs/013-demo-month/`

**Prerequisites**: [plan.md](./plan.md), [spec.md](./spec.md), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/la-demostracion.md](./contracts/la-demostracion.md), [quickstart.md](./quickstart.md)

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel — different files, no dependency on an unfinished task
- **[US1]**…**[US4]**: the user story in [spec.md](./spec.md) the task serves

## Tests are not optional, and two of them are the feature

Principle III is non-negotiable in this project: the lock goes in before the thing it
guards, and every lock gets its negative control run.

Three rules apply to every test written here, all three paid for already:

1. **The two requirements that live in the rules cannot be proven in Dart.** "One demo
   month per account" (R4) and the date guard (R8) are Firestore rules. A Dart test that
   asserts them is asserting its own double.
2. **A test that asserts a refusal passes for free when nothing is enforced.** Feature 012
   measured it: with the `registros` rule deleted, 5 of 10 tests still passed and every
   failure was an `assertSucceeds`. So every refusal in this feature's rules suite needs a
   success beside it, in the same file.
3. **A correct function nobody calls is this project's most expensive defect.**
   `alVolverLaRed`, `sinContestar`, `molestias_firestore`, the pending list — four times.
   `queTocaHoy` (D8) is the fifth candidate and T057 is the lock that watches it.

## Path Conventions

Flutter app at the repository root. Domain in `lib/dominio/` (pure Dart), data in
`lib/datos/`, interface in `lib/ui/`, rules and functions in `firebase/`.

---

## Phase 1: Setup

- [X] T001 Record the baseline in this file, beside this line: run the four gates on `013-demo-month` before any change — `flutter analyze`, `flutter test`, `npm --prefix firebase test`, `npm --prefix firebase/functions test` — and write down each count. The rules count is the one to watch: a feature whose whole counting rule is a Firestore rule and whose rules suite barely grows is not being tested

  > **Baseline, 2026-12-06, on `013-demo-month` before any change:**
  > `flutter analyze` — **no issues found**.
  > `flutter test` — **2288 passing**, 0 failing.
  > `npm --prefix firebase test` (the rules) — **224 tests, 224 pass**, 0 fail.
  > `npm --prefix firebase/functions test` — **66 tests, 66 pass**, 0 fail.
  >
  > The rules number is the one to watch. 224 is what this feature has to grow, and T070 measures whether the growth is real.
- [X] T002 [P] Create the domain folder `lib/dominio/demostracion/` with a `library` doc comment stating the two things research D1 and D2 settled: generation happens on the device, and a demo month does not live in `planes`. It is the first thing a reader of this folder needs to know
- [X] T003 [P] Create the test folder `test/dominio/demostracion/`. The rules suites do **not** get a folder: they live flat in `firebase/test/` as `reglas_*.test.js`, which is where the existing eleven are and where `npm --prefix firebase test` looks (`test/*.test.js`)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: the types every story reads, and the two guarantees that have to exist before anything writes to Firestore.

**⚠️ CRITICAL**: no user story work can begin until this phase is complete.

- [X] T004 [P] Write `test/dominio/demostracion/estructura_test.dart` first: a structure requires a non-empty `componenteAcentuado`, `titulo` and `paraQueSirve`; `faseAtr` **MUST be null when `categoria.usaAtr` is false**; and the negative control — a structure with an ATR phase on `Categoria.iniciacion` is refused by the constructor, and one with a phase on `Categoria.competitivo` is accepted (invariant I3, both directions)
- [X] T005 Create `EstructuraDeDemostracion` in `lib/dominio/demostracion/estructura_de_demostracion.dart` with exactly the fields of [data-model.md](./data-model.md): `id`, `categoria`, `componenteAcentuado` (required, non-empty), `faseAtr` (`FaseAtr?`, null when `categoria.usaAtr` is false), `titulo` (required, non-empty), `paraQueSirve` (required, non-empty), `diasPorSemana`, `duracionSesionMinutos`, `confirmadaPor` (the coach's **name**, not an identifier), `confirmadaEn`, `version` (starts at 1), `vigente`, `versionAnterior` (`String?`, null for version 1), `versionMetodologia`. Add a doc comment saying what must never be here: `modeloDeLaPrueba` and `modeloDelNadador`, because a structure confirmed before she existed cannot hold a model of her (FR-013)
- [X] T006 [P] Write `test/dominio/demostracion/catalogo_test.dart` first: three `vigente` structures give `HayTres`; two give `NoHaySuficientes` carrying the count `2`; a read failure gives `NoSePudoLeer`. **The control**: `NoSePudoLeer` and `NoHaySuficientes` must not be interchangeable, and a test that renders one as the other must not compile
- [X] T007 Create the sealed `CatalogoDeDemostracion` in `lib/dominio/demostracion/catalogo_de_demostracion.dart` with the three states `HayTres`, `NoHaySuficientes` (carrying the real count) and `NoSePudoLeer` (carrying the failure). More than three `vigente` for a category reports `NoHaySuficientes` with the real count rather than taking the first three — picking three of four would be the software choosing what he offers
- [X] T008 [P] Write `test/dominio/demostracion/mes_test.dart` first: `termina` equals `empieza` plus 28 days; `haTerminado(hoy)` is true only after `termina`; and the control — there is **no** settable `terminado` field, so no test can set one
- [X] T009 Create `MesDeDemostracion` in `lib/dominio/demostracion/mes_de_demostracion.dart` with the fields of [data-model.md](./data-model.md): `nadadorId`, `estructuraId`, `estructuraVersion`, `confirmadaPor`, `componenteAcentuado`, `empieza`, `termina` (= `empieza + 28 días`), `plan`, `longitudPiscina`, `versionMetodologia`, `auditoria`. Derived and never stored: `haTerminado(DateTime hoy)` and `diasQueQuedan(DateTime hoy)`. Doc-comment the absences and why: no `comunidadId` (FR-031), no `terminado` flag (FR-029 is the absence of an update rule), no counter (FR-034 is the document id), no `modeloDelNadador` (FR-013)
- [X] T010 Declare `RepositorioDemostracion` in `lib/dominio/repositorios/repositorios.dart` with the three methods of [contracts/la-demostracion.md](./contracts/la-demostracion.md) — `catalogoDe`, `elMioDe`, `guardarElMes` — and the doc comments that carry D1, D4 and D5: it never returns an empty list to mean unreadable; `elMioDe` **throws** on failure and `null` means only "she has none"; `guardarElMes` throws `YaTieneSuMes` and writes nothing
- [X] T011 [P] Add `YaTieneSuMes` to the feature's errors, carrying enough to explain the refusal to her (FR-033, D5). A refusal that cannot be explained becomes a greyed-out button
- [X] T012 [P] Create `RepositorioDemostracionMemoria` in `lib/datos/memoria/repositorios_memoria.dart` with the failure switches the other memory doubles have (`falla`), so the three catalogue states and the read failure are reachable in widget tests
- [X] T013 Extend the emulator seed `firebase/functions/tools/sembrar-emulador.js` with what [quickstart.md](./quickstart.md) requires: a category with **three** confirmed structures, a second category with **two** (without it, "not available for your category" passes for the wrong reason), a swimmer of the three-structure category who belongs to nobody, and a minor of that category whose guardian has not authorised

**Checkpoint**: the types exist, the doubles exist, the seed can produce every state. Stories can begin.

> **Done 2026-12-06. `flutter analyze` clean, 2331 tests passing (baseline was 2288: +43).**
> The seed runs against the emulators and its two assertions — three structures in
> `precompetitivo`, two in `tecnificacion` — pass.
>
> **Two findings came out of reading `validacion_peticion.dart` instead of assuming**, and
> both corrected the design rather than the code:
>
> 1. **The ATR phase is mandatory, not optional.** `ValidacionPeticion` adds an impediment
>    in *both* directions: a phase where `usaAtr` is false, and a **missing** phase where it
>    is true. FR-008b said a structure "MAY also carry a phase" in the ATR categories; the
>    engine does not permit that "may". FR-008b is corrected in `spec.md`, and the
>    constructor asserts `(faseAtr == null) != categoria.usaAtr`.
> 2. **`estiloObjetivo` and `pruebaObjetivo` come from the structure, not from her
>    profile.** A stranger who just installed the app has `estiloObjetivo` null and
>    `pruebaObjetivo` empty, and the engine refuses a request with no target event. Putting
>    them on her profile would also mean two swimmers choosing the same structure receive
>    different plans, which FR-015 confines to pool length. Two fields added to
>    `EstructuraDeDemostracion`, recorded in `data-model.md`.
>
> Two more constraints the engine already imposed are now enforced at confirmation time,
> where he can still fix them, rather than at generation time where she would meet them:
> `duracionSesionMinutos` has to reach the category's minimum volume, and accenting speed in
> a phase that assigns it no volume is refused (`_componente`). Both have a control that
> asserts the accepted case, so neither passes by refusing everything.

---

## Phase 3: User Story 1 — The coach confirms what may be offered (Priority: P1) 🎯 MVP

**Goal**: he decides, once per category, which three structures a stranger may receive. Nothing is offered that he has not confirmed.

**Independent Test**: confirm structures for one category and verify the catalogue reports three for it and none for the others; verify an unconfirmed structure is never offered.

### Tests for User Story 1 ⚠️ write these first and watch them fail

- [X] T014 [P] [US1] **The first test of the feature**, in `test/dominio/demostracion/la_edicion_no_alcanza_atras_test.dart`: generate a demo month from version 1 of a structure, confirm an edit that creates version 2, and assert the demo month is identical **field by field** afterwards (invariant I4, FR-006). The plan says to write this one first, because this feature's whole defensibility rests on his signature being on something that cannot move
- [X] T015 [P] [US1] Write `firebase/functions/test/demostracion.test.js`: the five refusals of S1–S5 — not a coach, a fourth structure in a full category, a repeated `componenteAcentuado` in the same category, an ATR phase where `categoria.usaAtr` is false, and a client-supplied `confirmadaEn` or `confirmadaPor` being ignored rather than trusted. **The control**: a valid confirmation by the coach succeeds, in the same file
- [X] T016 [P] [US1] Write `firebase/functions/test/demostracion_transaccion.test.js`: confirming an edit flips `vigente` on the old version and creates the new one **in one transaction** (S6). Assert the two states that must be impossible: two `vigente` versions at once, and none
- [X] T017 [P] [US1] Write the rules test `firebase/test/reglas_estructuras_demostracion.test.js`: no client writes `estructurasDeDemostracion` — **not the swimmer and not the coach** (R2). **The control**: both can read it (R1), asserted as successes in the same file, because a suite of pure refusals passes with no rules loaded
- [X] T018 [P] [US1] Write `test/ui/generacion/catalogo_del_entrenador_test.dart`: with nothing confirmed, every category says it has nothing to offer yet (US1 scenario 1); with two confirmed, the category is reported as not offerable; with three, it is. **The negative control**: with the catalogue unreadable, the screen is **not** the same screen as "nothing confirmed yet" (FR-005, SC-008)

### Implementation for User Story 1

- [X] T019 [US1] Add the `estructurasDeDemostracion` rules to `firebase/firestore.rules`: `allow read: if autenticado()` (R1 — deliberate, and comment the reason: the swimmer being served belongs to no community, so no membership predicate can admit her), and `create`, `update`, `delete` all `false` (R2), with the comment pointing at `consentimientos` for the precedent
- [X] T020 [US1] Create `firebase/functions/src/demostracion.ts` with `confirmarEstructura`, honouring S1–S7: coach only; `confirmadaEn` from the server clock and `confirmadaPor` from his profile, never from the request; refuse a fourth, refuse a repeated accent, refuse a phase where the engine forbids one; the edit is one transaction; and **it generates nothing** — no methodology, no composition, no audit
- [X] T021 [US1] Export `confirmarEstructura` from `firebase/functions/src/index.ts` as the eighth operation, with the short discussion that file asks for before a new one is written: the catalogue is a signature, a signature the client can write is not one, and the rules cannot check a signature. Point at [research.md](./research.md) D9
- [X] T021a [US1] **Added during implementation, not planned.** Create the drift lock `test/datos/servidor/el_servidor_conoce_las_categorias_test.dart`: it reads `firebase/functions/src/demostracion.ts` and fails if the five mirrored category rows (`usaAtr`, `sesionesPorSemana`), the ATR phases, the strokes or the quota of three stop matching the Dart enums. See the Phase 3 checkpoint below for why the mirror exists
- [X] T022 [P] [US1] Create `RepositorioDemostracionFirestore` in `lib/datos/firestore/demostracion_firestore.dart`: `catalogoDe` reads `estructurasDeDemostracion` filtered by `categoria` and `vigente`, and **maps a thrown read to `NoSePudoLeer` rather than to an empty list** (D2). This single line is the feature's instalment of the defect the project has paid for four times
- [X] T023 [P] [US1] Add the `confirmarEstructura` call to `lib/datos/servidor/`, beside the existing callables, with the same failure handling they use
- [X] T024 [US1] Create `lib/ui/generacion/catalogo_de_demostracion.dart`: the five categories, how many each has confirmed, and for each structure its title, its accented component and the text she will read. He can propose, change and confirm. **It renders the three catalogue states as three different screens** (FR-005)
- [X] T025 [US1] Wire the catalogue into the existing **`Generar`** destination in `lib/ui/hub/contenidos.dart` — **no sixth destination**. Add the comment and the reason, as `quieren_entrar_test.dart` did: confirming what may be generated is generation, and `Destino` has five values whose Spanish labels are measured to fit at 320 px
- [X] T026 [US1] Add `demostracion: _repos.demostracion` to `lib/ui/hub/hub.dart` and construct `RepositorioDemostracionFirestore(db)` in `lib/ui/hub/repositorios_del_hub.dart`

- [X] T022a [US1] **Added during implementation.** Create `test/datos/firestore/el_catalogo_no_se_confunde_con_vacio_test.dart`, the source lock on `RepositorioDemostracionFirestore`: both query filters are present, a thrown read maps to `NoSePudoLeer` and never to an empty list, and `elMioDe` does not return a provisional `null`. Same device as `la_peticion_filtra_por_los_dos_test.dart`: a Firestore query is proven by its filters
- [X] T025a [US1] **Added during implementation.** Create `test/ui/hub/el_cuarto_segmento_cabe_test.dart`: the four segments of `Generar` are there and «Demostración» reads whole at 320 px. It failed first — the label was compressed to 18 px — so the segment row now scrolls horizontally, which also fixes the three segments that were already being squeezed

**Checkpoint**: he can fill a catalogue, the server owns the signature, and no client can forge one. Nothing is offered to anybody yet — and that is correct.

> **Found while implementing the server, 2026-12-06. The design did not say how
> the server could check S5, and the answer is a duplicate.**
>
> `confirmarEstructura` has to refuse a phase where the engine forbids one. That
> is a methodology fact, and `index.ts` says methodology never enters the
> server. Three ways out were weighed:
>
> 1. Trust the client to send `usaAtr`. Then the check is the caller's word about
>    itself, which is what this whole function exists to stop.
> 2. Leave the check to the coach's client and the domain constructor. Then a
>    hand-rolled call can store a structure the engine refuses to compose, and
>    the failure reaches **her** when she chooses it, not **him** when he signs it.
> 3. Mirror the five rows in the server, verbatim, and measure the drift.
>
> The third was taken. `LAS_CATEGORIAS` in `demostracion.ts` copies two facts per
> category — `usaAtr` and `sesionesPorSemana` — and T021a reads that file and
> fails if they stop matching `Categoria`. Nothing is computed there. The mirror
> also closes FR-016, which nothing on the server could check before.
>
> **What is deliberately not mirrored**: the session length against the
> category's minimum volume. That needs `EstimacionDuracion`, which is real
> computation, so it stays in the domain constructor. The honest cost is that a
> hand-rolled call could still store a structure whose sessions are too short,
> and the domain would refuse to build it.
>
> One more correction, in the same direction as FR-008b's: the server refuses a
> **missing** phase in a category that uses ATR, not only a surplus one. The
> contract's S5 names one direction; the engine refuses both.

---

## Phase 4: User Story 2 — A swimmer with no coach receives her demo month (Priority: P1)

**Goal**: she installs the app, belongs to nobody, is offered three structures for her category, chooses one, and has a month of sessions she can do.

**Independent Test**: with a catalogue confirmed for one category, create an account in that category, choose one structure, and verify a month of sessions is available and doable with no payment detail requested.

**Depends on**: Phase 3 (there is nothing to offer until the catalogue exists).

### Tests for User Story 2 ⚠️ write these first and watch them fail

- [X] T027 [P] [US2] Write `test/dominio/demostracion/armar_el_mes_test.dart`: `armarElMes` is pure and total — no clock, no random, no network — and takes `empieza` as an argument so the test can hold the day still (D7). Assert four microcycles and 28 days (FR-017)
- [X] T028 [P] [US2] Write `test/dominio/demostracion/determinista_test.dart`: the same structure, the same pool length and the same start date compose an **identical** plan twice (D6, FR-015, SC-004). **The control**: changing only `longitudPiscina` changes the plan, so the test is not passing because nothing varies anything
- [X] T029 [P] [US2] Write `test/dominio/demostracion/respeta_la_metodologia_test.dart`: for **all five** categories, the composed month respects the published session frequency and the per-session volume range (FR-016, SC-010, invariant I9). `altoRendimiento` is forty sessions, and the test asserts forty rather than accepting a quietly reduced free tier
- [X] T030 [P] [US2] Write `test/dominio/demostracion/no_la_modela_test.dart`: `MesDeDemostracion` has no field for a model of the swimmer and `armarElMes` takes no argument that could become one (D9, FR-013). **The control**: `EstructuraConfirmada` and `EstructuraDeDemostracion` are different types and neither is assignable to the other
- [X] T031 [P] [US2] Write the rules test `firebase/test/reglas_mes_de_demostracion.test.js`: she creates `mesesDeDemostracion/{suId}` once (**the success — this is the control the whole file depends on**); a second create fails (R4, FR-033); a create at another swimmer's id fails; an update by her fails (R5); a delete by her fails (R6); a coach who is not hers cannot read it (R3)
- [X] T032 [P] [US2] Write `test/ui/nadador/le_ofrecen_el_mes_test.dart`: with no community and three structures for her category, she is offered the demo month; she can tell the three apart **from the list, without opening any** (FR-019); the offer states the duration and what happens at the end **before** she chooses (FR-020). **The control**: a swimmer who already belongs to a community is **not** offered one (FR-025)
- [X] T033 [P] [US2] Write `test/ui/nadador/elige_uno_solo_test.dart`: she chooses one, returns, and cannot choose a second — and the refusal **says why** rather than disabling a button in silence (FR-021, FR-033)
- [X] T034 [P] [US2] Write `test/ui/nadador/sin_pedir_pago_test.dart`: walk every screen of the demo flow and assert zero payment fields (FR-022, SC-005). It can be written now and must still pass when feature 015 exists
- [X] T035 [P] [US2] Write `test/ui/nadador/eligiendo_sin_red_test.dart`: a choice that depends on the network has a deadline, and one that did not reach the server **does not look as though it had** (FR-024). The same defect features 003 and 011 already closed

### Implementation for User Story 2

- [X] T036 [US2] Create `armarElMes` in `lib/dominio/demostracion/armar_el_mes.dart`: structure plus her profile plus a start date gives a `MesDeDemostracion`, composed by the existing `Generador` from a `PeticionGeneracion` built out of the structure's `componenteAcentuado`, its `faseAtr` (null where forbidden), `diasPorSemana`, `duracionSesionMinutos`, and **her** `longitudPiscina`. No Flutter import, no Firebase import
- [X] T037 [US2] The composed `Plan` keeps `OrigenPlan.automatico` and is born `publicado` and immutable (research D6). Doc-comment why the enum is not extended: `origen` records **how it was composed**, and the demo-ness is a fact about the wrapper
- [X] T038 [US2] Add the `mesesDeDemostracion/{nadadorId}` rules to `firebase/firestore.rules`: read by `soyEseNadador(nadadorId) || esDeMiComunidad(nadadorId)` composed with the consent gate exactly as `registros` is (R3); `allow create: if soyEseNadador(nadadorId)` (R4); `allow update: if false` (R5 — comment that this is how FR-029 is kept, from the first second rather than the last); `allow delete: if false` (R6)
- [X] T039 [US2] Add the `mesesDeDemostracion/{nadadorId}/sesiones/{sesionId}` rules: create requires the parent to be hers, update and delete `false` (R7). Each session carries `fecha`, because R8 reads it
- [X] T040 [US2] Implement `elMioDe` and `guardarElMes` in `lib/datos/firestore/demostracion_firestore.dart`: `elMioDe` **throws** on a read failure and returns `null` only for a genuine absence (D4); `guardarElMes` writes the month and its sessions and throws `YaTieneSuMes` on collision (D5)
- [X] T041 [US2] Create `lib/ui/nadador/elegir_el_mes.dart`: the three structures with title, accented component and her text, readable without opening any of them; the duration and the end stated before she chooses; one choice, and a refusal that explains itself
- [X] T042 [US2] Modify `lib/ui/nadador/sin_plan_todavia.dart` so that `NoHaPedido()` with an offerable catalogue shows the offer instead of the refusal — and the three catalogue states stay three different screens (FR-004, FR-005)
- [X] T043 [P] [US2] Add the line that says it is for her category, in `lib/ui/nadador/elegir_el_mes.dart` and wherever the month is shown afterwards: her demo plan states it is a plan **for her category**, was not designed for her in particular, and carries his name (FR-013, FR-009a, SC-006)
- [X] T044 [US2] Wire the offer into `lib/ui/nadador/pantalla_mi_progreso.dart`, `lib/ui/nadador/pantalla_sesion_del_dia.dart` and `lib/ui/hub/home_del_nadador.dart` — the three screens that show `SinPlanTodavia` today. Feature 012 found there were four, not two, and that the fourth was the first screen she sees
- [X] T045 [US2] Verify she can act on it exactly as a swimmer with a coach does — today's session, marked done, RPE, observations, discomfort recorded apart — by reading her records through the existing path with `planId` set to her demo month's id (FR-023)

**Checkpoint**: a stranger can install the app and train. This is the feature.

> **Phase 4 done, 2026-12-06. Four things the code decided, and two defects the tests caught.**
> 
> **1. Four microcycles out of a generator that composes one.** `Generador.generar`
> composes a single microcycle, so `armarElMes` calls it four times, one per week's dates,
> and re-ids the result `mc-1..mc-4`. The four differ only in their dates, and that is
> deliberate: a confirmed structure contains nothing that varies week to week, so
> inventing a weekly progression would be writing methodology the engine does not have.
> 
> **2. The demo plan's id is her own id.** There is no document in `planes/` for a demo
> month — the plan lives inside `mesesDeDemostracion/{nadadorId}` — and her records must
> carry a `planId` that something can find. The month's id is hers, so the plan's is too.
> T051 depends on this: it is how the date guard knows where to look.
> 
> **3. Session ids are the domain's, not Firestore's.** `entrena_como_cualquiera_test.dart`
> (T045) caught this: the freshly composed month had sessions with no id — Firestore
> assigned them on write — so between choosing her month and reading it back, marking
> today's session wrote a record with `sesionId: ''`: pointing at nothing, invisible in her
> progress, with no way for her to know. `idDeSesionDeDemostracion` now lives in
> `mes_de_demostracion.dart` and `armarElMes` numbers them. Determinism (FR-015) is what
> makes that decidable in the domain at all.
> 
> **4. `EstadoNadador.plan` returns her demo month's plan.** Without that one line, choosing
> her month changed no screen: the four that tell her she has no plan read `plan`, and hers
> would have been saved in Firestore and invisible.
> 
> **The deadline moved to the data layer, and feature 003's lock is why.**
> `nada_de_la_red_le_llega_test.dart` forbids the word `timeout` anywhere under
> `lib/ui/nadador` and forbids a retry button in anything a swimmer reads. The first
> attempt put FR-024's deadlines in `EstadoNadador` and a **Volver a intentarlo** button on
> the unreadable-catalogue screen, and the lock caught both in one run. It was right both
> times:
> 
> - the deadline is plumbing, and this project's other three live in the data layer, so
>   `DemostracionConPlazo` wraps the repository — in production and in the test helper —
>   and a timeout comes back as `NoSePudoLeer` (read) or `SinRespuestaDelServidor` (write);
> - the retry is the app's work, so the screen re-reads on every entry while there is no
>   complete catalogue, and `le_ofrecen_el_mes_test.dart` proves the app does it rather
>   than just proving the button is gone.
> 
> **`LeDijeronQueNo` is offered the month, and T042 only named `NoHaPedido`.** FR-018 says
> "a swimmer who belongs to no community", and she belongs to none: she asked and was
> refused. Leaving her out would return her to the dead end this feature exists to remove,
> with the aggravation that she was already told no once. The case that stays out is the
> swimmer who was **removed** from a community (`pertenenciaTerminadaEn`): she had a real
> plan made for her, and what she needs to read is since when she is not there (FR-026),
> not a trial offer.
> 
> **She is asked for her pool length**, with the same two chips as the request screen and
> the same default of 25. It is the one profile field FR-015 lets vary the plan, and
> guessing it would silently give a 50 m swimmer the wrong plan.

---

## Phase 5: User Story 3 — The month ends and nothing of hers is lost (Priority: P2)

**Goal**: the plan and everything she recorded stay readable and exportable. What stops is new training, not reaching her own past.

**Independent Test**: generate a demo month, record against it, advance past its end, and verify the plan and every record are still readable and exportable, and that her membership is untouched.

### Tests for User Story 3 ⚠️ write these first and watch them fail

- [X] T046 [P] [US3] Write `test/dominio/demostracion/vencer_no_borra_test.dart`: past `termina`, `haTerminado` is true, the plan is unchanged, and **nothing was written** — the document is identical to what it was at birth (FR-029, R5)
- [X] T047 [P] [US3] Write `test/ui/nadador/mes_vencido_test.dart`: she is warned before it ends and told clearly once it has, with what she can do next (FR-032). **The control**: a month that has **not** ended shows neither message
- [X] T048 [P] [US3] Write `test/dominio/demostracion/exportar_test.dart`: the export contains the plan and 100% of the sessions, RPE values and observations she recorded (FR-030, SC-003)
- [X] T049 [P] [US3] Write `test/dominio/demostracion/la_pertenencia_no_se_toca_test.dart`: read her `Nadador` before and after expiry and compare **field by field** (FR-031, SC-009, invariant I10). The project's own warning applies: the swimmer who was removed from a group was being told she had never joined one
- [X] T050 [P] [US3] Write the rules test for R8 in `firebase/test/reglas_registros_de_demostracion.test.js` — **the walk that closes a defect rather than adding a feature**: a record for **today's** demo session succeeds (the control, without which the file proves nothing); a record for a demo session dated **tomorrow** fails; a record naming a `sesionId` that does not exist in her demo month fails. The third one would have passed before this feature, in both collections

### Implementation for User Story 3

- [X] T051 [US3] Correct `elDiaDeLaSesionYaLlego` in `firebase/firestore.rules` so it resolves the session under `mesesDeDemostracion/{planId}/sesiones/{sesionId}` as well as under `planes/{planId}/sesiones/{sesionId}`, and **for the demo path a missing session document is a refusal, not a pass** (R8). Keep the existing leniency **only** on the `planes` path, with its comment and its pointer to feature 009's gap
- [X] T052 [US3] Record in this file, beside this line, whether the `planes` leniency is still there and why. Feature 009's gap is not closed by this feature, and claiming otherwise would be worse than leaving it written down
- [X] T053 [US3] Add the end-of-month messages to `lib/ui/nadador/` — the warning before, and the plain statement after with what she can do next (FR-032) — reading `haTerminado(hoy)` and never a stored flag
- [X] T054 [US3] Extend the export path so a demo month exports like a plan does (FR-030), reusing `RepositorioPlanes.exportar`'s format rather than inventing a second one

> **T052, answered on 2026-12-06: the `planes` leniency is still there, and here is why.**
> 
> `elDiaDeLaSesionYaLlego` now splits in two, and the two halves are deliberately not
> symmetrical:
> 
> - **`mesesDeDemostracion` is strict.** A session document that is not there is a refusal.
>   It can be strict because `guardarElMes` writes the month and all its sessions in one
>   atomic batch, so a month saved without sessions cannot exist; if one is ever seen, what
>   there is is broken data, not a swimmer training.
> - **`planes` stays lenient**, with its original comment and its pointer to feature 009's
>   gap. Generated plans still reach Firestore without their sessions — only the editor
>   writes them, one at a time — so requiring them would leave feature 003's swimmers unable
>   to record anything. **This feature does not close that gap**, and saying it did would be
>   worse than leaving it written down.
> 
> `reglas_registros_de_demostracion.test.js` pins both halves, and one of its tests exists
> only to go red the day feature 009's gap is closed, so somebody comes here and deletes it
> by hand.
> 
> **What the demo path costs**: one extra `exists` on every record create, including for
> swimmers who have no demo month. The same price the consent gate has accepted since
> feature 004, and for the reason written there.
> 
> **And what it closed.** Before this, the guard only knew how to look under
> `planes/{planId}/sesiones`, a demo month has no document there, and the leniency then let
> **any** record of a demo month through with any date at all. The domain lock was still
> on, so the app could not do it; a request written by hand could.

**Checkpoint**: the half of principle VI that is expensive to get wrong is covered.

---

## Phase 6: User Story 4 — She joins a coach while the demo is running (Priority: P3)

**Goal**: joining does not destroy her demo month, and when both cover today the coach's plan wins, identically on every reading.

**Independent Test**: with a running demo month, join a community, have the coach publish a plan covering today, and verify all four screens that can show a session give the same answer.

### Tests for User Story 4 ⚠️ write these first and watch them fail

- [X] T055 [P] [US4] Write `test/dominio/demostracion/que_toca_hoy_test.dart`: `queTocaHoy` returns `ElDelEntrenador` when a published plan of his covers today, `ElDeDemostracion` when only the demo does, `ElDeDemostracionVencido` when the demo covers today but `hoy` is past `termina`, and `Nada` otherwise (D8, FR-036). **The control**: with both present, the coach's plan wins — asserted, not assumed
- [X] T056 [P] [US4] Write `test/dominio/demostracion/unirse_no_lo_destruye_test.dart`: joining a community does not delete, hide or stop a running demo month (FR-035); leaving does not grant a new one (FR-037)
- [X] T057 [P] [US4] Write `test/ui/hub/la_demostracion_esta_cableada_test.dart` — **the fifth watched time.** A source-reading test asserting that the catalogue is constructed in `repositorios_del_hub.dart`, passed through `hub.dart` and `contenidos.dart`, reaches the three swimmer screens, and that **each screen that can show a session calls `queTocaHoy`**. Carry the anti-vacuity assertion of `la_comunidad_esta_cableada_test.dart`, so renaming a file cannot leave the locks passing over text that no longer exists

### Implementation for User Story 4

- [X] T058 [US4] Create `queTocaHoy` in `lib/dominio/demostracion/que_toca_hoy.dart`, returning the sealed `QueToca`. Pure, takes `hoy`. One function, one place, every screen calls it (D8)
- [X] T059 [US4] Replace every screen's own "which plan is current" decision with a call to `queTocaHoy`: `pantalla_sesion_del_dia.dart`, `pantalla_mi_progreso.dart`, `home_del_nadador.dart` and `mi_macrociclo` (which reaches it through the session of the day)
- [X] T060 [US4] Verify nothing in this feature writes to `nadadores` or touches `comunidadId`, so FR-031 and FR-037 hold by construction rather than by a rule somebody has to remember

> **Phase 6 done, 2026-12-06. Two deviations from the plan, both for the better.**
> 
> **1. The function is `quePlanToca`, not `queTocaHoy`.** That name was already taken, by a
> different question: `calculo/sesion_del_dia.dart` resolves *which session* is on inside a
> plan, and this one resolves *which plan*. The screens need both, and two same-named
> top-level functions cannot be imported together without a prefix. The file keeps the name
> the task list gave it.
> 
> **2. It is called from one place, not from four.** D8 asked for every screen that can show
> a session to call it. Wiring it showed something better: `EstadoNadador` calls it, and the
> four screens read `estado.plan`, so no screen *can* forget to ask. The lock changed shape
> accordingly — instead of checking four calls, `la_demostracion_esta_cableada_test.dart`
> checks that there is **one** and that no screen decides on its own, by reading every file
> under `lib/ui/nadador`, `lib/ui/hub` and `lib/ui/macrociclo` for `miMes?.plan`,
> `miMes!.plan`, `?? estado.miMes` or a second `quePlanToca(` call. It carries an
> anti-vacuity control.
> 
> **What `quePlanToca` replaced was wrong in the case that matters.** `plan` used to be
> `_plan ?? _miMes?.plan`, which is right in both easy cases and wrong where it counts: a
> coach's plan that already ended plus a running demo month showed her the ended plan.
> 
> **"Covers today" is the plan's span, not "has a session today".** A rest day inside his
> plan is still a day of his plan. The other reading would give her the demo month's session
> on the days he programmes nothing — half a week of one programme and half of another.
> 
> **`ElDeDemostracionVencido` is its own case and not `Nada`**, because there is a plan there
> and there is what she recorded, and FR-030 says she keeps reading and exporting both. A
> `Nada` would erase her own past from the screen.
> 
> **T060 is a lock, not a reading.** `la_pertenencia_no_se_toca_test.dart` now also reads
> `firebase/functions/src/demostracion.ts` — the only place in this feature that writes with
> admin privileges, so the only place where a write to `nadadores` would not be stopped by a
> rule — and the rules file, to confirm the feature added two collections and one read-only
> function and nothing else.

**Checkpoint**: all four stories work independently.

---

## Phase 7: Minors, erasure and the local path

**Purpose**: the requirements that run across every story, and the one that decided the whole architecture.

- [X] T061 [P] Write `test/dominio/demostracion/puerta_cerrada_test.dart` first: with `PuertaDeConsentimiento.puedeSalir` false, the month is composed and stored locally and **zero fields reach the server** (FR-026, SC-007). **The control**: with the gate open, it does reach the server — otherwise the test passes because nothing is ever sent
- [X] T062 Create `RepositorioDemostracionLocal` in `lib/datos/local/demostracion_local.dart` over `AlmacenLocal`, one JSON document, the same shape `RegistrosLocales` uses. With the gate shut this is where her month lives
- [X] T063 Record in this file, beside this line, the cost research D7 states: with the gate shut there is no server document, so FR-033 is enforced by the device and a reinstall defeats it. The alternative is sending a minor's category to the server before her guardian authorised. **Written down, not fixed**, because the fix is the worse thing
- [X] T064 [P] Write `firebase/functions/test/suprimir_el_mes.test.js` first: after `suprimirMisDatos`, `mesesDeDemostracion/{suId}` and its `sesiones` are gone and nothing anywhere counts a demo month against her (S8, FR-034a)
- [X] T065 Extend `suprimirMisDatos` in `firebase/functions/src/datos_personales.ts` to delete `mesesDeDemostracion/{nadadorId}` and its `sesiones` subcollection
- [X] T066 [P] Write `test/dominio/demostracion/sin_rastro_en_registros_test.dart`: no name, mark, identifier or category of a swimmer appears in logs or analytics as a result of this feature (FR-028)
- [X] T067 Verify FR-027 by diffing `lib/dominio/consentimiento/consentimiento.dart`: `enum Alcance` has no new value and no existing one changed meaning, so no family who has already consented is asked again. Feature 004 left that warning in a comment; this is the check that it was heeded

---

> **T063, answered on 2026-12-06: the cost of the closed gate, written down and not fixed.**
> 
> With the consent gate shut, her demo month is composed on her device, stored on her device,
> and **no field of hers reaches the server** (`DemostracionConPuerta`, FR-026, SC-007). That
> is the whole reason `armarElMes` is a pure domain function and not a server one: composing
> it on the server would mean sending a minor's category before her guardian authorised
> anything.
> 
> **The price**: with no server document, "one and only one per account" is enforced by the
> device, and reinstalling the app defeats it. A minor whose guardian has not authorised can
> wipe the app and get a second demo month.
> 
> **It stays.** The alternative is sending a minor's data to the server before her guardian
> authorised it, in order to count her months — using data the law says we may not hold yet
> to enforce a commercial limit. The fix is the worse thing, which is research D7's own
> conclusion, and it is written here rather than quietly accepted.
> 
> **What was added beyond the task, and why.** T062 asked only for the local repository.
> `DemostracionConPuerta` also carries `subirLoRetenido`, so that when the guardian does
> authorise, her month goes up **as it is** rather than being recomposed — recomposing would
> give the same plan (it is deterministic) with a different start date, and then what she had
> already swum would not line up. That is not a new mechanism: it is feature 003's retention
> and feature 008's `reintentarLoRetenido`, reused (principle VII).
> 
> **And one thing it deliberately does not do**: swallow a network failure the way the outbox
> does for a record. FR-024 says a choice that did not reach the server must not look as
> though it had, so the failure propagates to her — while the local copy stays, so nothing is
> lost and "volver a mirar" resolves it.

> **The code review, 2026-12-06. Seven findings, all fixed, and four of them were one bug.**
> 
> The four that mattered had a single root cause nobody had looked at: **`hub.dart` keeps all
> five destinations alive in an `IndexedStack`**. So the three screens that offer the month are
> mounted at the same time, and none of them is ever remounted.
> 
> 1. **The catalogue was read from `ElegirElMes.initState`.** That screen only mounts when she
>    has no plan, so **a swimmer whose coach published one never loaded her demo month at all**:
>    `quePlanToca` always got `demostracion: null`, making `ElDelEntrenador.demostracion` —
>    written for FR-035 — permanently null, hiding her running month and swallowing FR-032's
>    end-of-month notice. The read moved to `hub.dart`, after `abrirComo`, for every swimmer.
>    One document read for anyone who has no month.
> 2. **The retry did not exist.** The button was removed for feature 003's lock and the screen
>    told her «vuelve a entrar … y lo miramos otra vez» — but re-entering never remounted the
>    widget, so a failed read left her stuck until she killed the app. The sentence was a lie.
>    The retry now lives in `EstadoNadador.sincronizar`, **and only retries what failed**: a
>    catalogue that answered is not asked again. The lock test passed only because its helper
>    pumped an empty tree to force a remount — the signal was there and went unread.
> 3. **Three copies of the pool length.** `_piscina` was widget state, so marking «50 metros»
>    on Home and choosing on Ver Plan composed her month at 25 **in silence** — and pool length
>    is the one profile field FR-015 lets vary the plan, on a month that is immutable and one
>    per account. It lives in `EstadoNadador` now, and `ElegirElMes` is a `StatelessWidget`.
> 4. **`subirLoRetenido` was written, tested and never called.** A minor whose guardian
>    authorised later never got her month uploaded. That is the defect `alVolverLaRed` cost
>    seven features; `RepositoriosDelHub.subirElMesRetenido` is called from `hub.dart` beside
>    the read, the same moment `peticion_del_nadador` retries its own.
> 
> And three smaller ones: the `ya-habias-elegido` refusal was unreachable (it lived on the
> list of three, which is no longer on screen once a month exists — it moved to `_YaEsTuyo`);
> `ver-mi-mes` was a permanently disabled button, which this project's own standard calls a
> defect, replaced by a line saying where her session is; and the start date was built from
> **three separate clock reads**, which at 23:59:59.9 on 30 November yields `2026-11-01` — a
> month in the past, every session already due, and both date guards accepting all of them at
> once. One read now, with a regression test that flips the clock between calls.
> 
> **Fixing (1) exposed a text that was false and had never been reachable**: «puedes pedir
> entrar en la comunidad de un entrenador», shown to a swimmer who is already in one. It now
> branches on `queLeTocaHoy is ElDelEntrenador`.
> 
> `la_demostracion_esta_cableada_test.dart` grew four assertions so none of this comes back:
> the hub reads and uploads, `elegir_el_mes.dart` has no `initState` and no
> `addPostFrameCallback`, the retry is inside `sincronizar`, and the pool lives in the state.

> **Deployed and walked, 2026-12-07. What the device found that 2 587 tests did not.**
> 
> Rules, functions and hosting went to `swimming-app-ab45f` with the branch unmerged, so the
> coach could confirm a catalogue and walk it. The first thing he did — confirm one structure
> in Iniciación — broke, and the screen told him «Una de las estructuras guardadas no se pudo
> reconstruir» with the id of what he had just signed.
> 
> **1. The catalogue was unreadable, all of it.** This project stores enums two ways, and both
> are right where they are: `planAJson` writes the display name (`'Iniciación'`, `'CI'`,
> `'Acumulación'`) and the eighth server operation writes the key (`'iniciacion'`,
> `'combinado'`, `'acumulacion'`), because its tables are keyed that way and the drift lock
> pins them against `Categoria.values.name`. The reader used `porNombre` on what the server
> writes with `name`. Neither convention was wrong; what was missing was that they agree.
> Every confirmed structure came back unreadable — Iniciación, Tecnificación and Alto
> Rendimiento on the accent and the space, the three ATR categories on the phase as well.
> 
> **No test saw it, and the reason is worth writing down**: the Firestore repository cannot
> run under `flutter test` (platform channels), the in-memory double stores objects rather
> than documents, and the drift lock compares the server's tables to the domain **without
> passing a single document through the reader**. All three pieces were tested and the seam
> between them had no owner. It has one now:
> `estructuraDeDemostracionDesdeJson`, pure, fed the document exactly as
> `confirmarEstructuraDe` writes it, for five categories, three phases and six strokes.
> Mutated back to the old reader, 15 of that file's 22 tests go red.
> 
> **2. Filling fifteen structures by hand is what kept the catalogue empty.**
> `tresPropuestasPara` draws the three accents from the methodology rather than a list
> invented here: where ATR applies, one per phase accenting what that phase names first — so
> speed appears only in Realización, the one phase that gives it volume, and the invariant
> forbidding it in Acumulación cannot be violated from the button; where it does not, the
> three objectives of Acumulación, which is what those categories train.
> 
> The button **fills the form and signs nothing**, which is principle IV entire and what
> FR-002 says in as many words: a proposal that cannot be seen or corrected is not a
> proposal, it is a decision. It offers the one missing by accent, and never more than fit,
> because a button that ends in a refusal from the server is worse than no button.
> `tres_propuestas_test.dart` composes the real month with all fifteen and checks the three
> of each category are three different months.
> 
> **3. One fix outside this feature, kept on this branch.** The HUB showed icons with no
> labels on every phone. Feature 007 had reasoned it out — "Ver Plan needs 100 px, the five
> want 500, no phone reaches that" — and **those 100 px were the test font**: under
> `flutter test` every character is a square of the font size, which is why *Ver Plan* and
> *Análisis* both measured exactly 100.0. Measured in a browser with a real font the widest
> of the five is *Ver Plan* at **42.7 px**. They fit on every phone, down to 320. The rule is
> unchanged and feature 005's 13 px floor is untouched; what changed is that the decision is
> now **measured**, at the text scale that person has set — which also fixes what a fixed
> number could not: at 200% they stop fitting on the same phone and the bar yields on its
> own.

## Phase 8: Polish & Cross-Cutting Concerns

- [X] T068 Run `flutter analyze` and `flutter test` and record the counts beside T001's baseline
- [X] T069 Run the rules and functions suites and record the counts beside T001's baseline
- [X] T070 **Run the negative control** (quickstart V11): delete the `mesesDeDemostracion` block from `firebase/firestore.rules`, run the rules suite, and **write the number of tests that still pass** in this file. Feature 012's number was 5 of 10. If this one is not close to zero, the suite measures less than it claims and that is a finding
- [X] T071 Add `firebase/firestore.indexes.json` entries only if the catalogue query actually needs one. Research says a single equality filter is served by the single-field index; if the chooser ends up ordering by something, it needs an entry

  > **T068 and T069 — the four gates, 2026-12-07, with everything the walk found:**
  > `flutter analyze` — **no issues found**.
  > `flutter test` — **2667 passing**, 0 failing (baseline 2288: **+379**).
  > `npm --prefix firebase test` (the rules) — **269 tests, 269 pass**, 0 fail (baseline 224: **+45**).
  > `npm --prefix firebase/functions test` — **118 tests, 118 pass**, 0 fail (baseline 66: **+52**).
  >
  > The rules number was the one to watch, and it grew by 45 on a feature whose whole
  > counting rule is a Firestore rule. T070 measures whether the growth is real.

  > **T070 — the negative control, run twice, and the second one is the useful one.**
  >
  > **Control 1, as the task specifies**: delete the whole `mesesDeDemostracion` block from
  > `firebase/firestore.rules` and run the suite. Result: **263 of 269 still pass**. Inside
  > `reglas_mes_de_demostracion.test.js` itself, **14 of its 20 tests still pass**.
  >
  > **That is a finding, and it is the same one feature 012 wrote down** (its number was 5 of
  > 10). The cause is structural, not a defect of the suite: with no rule at all,
  > deny-by-default refuses everything, so **every `assertFails` passes**. A file of pure
  > negatives cannot tell a working rule from an absent one.
  >
  > What the control does confirm is that the mitigation is in the right place: the six that
  > went red are exactly the six `assertSucceeds` cases — *«ella crea su mes»*, *«y sus
  > sesiones, con su fecha»*, *«CONTROL: con el consentimiento vigente, si»*, *«ni se tocan
  > sus sesiones una vez escritas»*, *«ella lee el suyo»* and *«su entrenador lo lee, si es
  > suya»*. The file's own header says the first one is what holds it up, and the control
  > proves that is true: while those six are green the rules are loaded, and only then do the
  > fourteen refusals mean anything.
  >
  > **Control 2, a mutation, for this feature's own new logic**: replace the body of
  > `elDiaDeLaSesionDeDemostracionYaLlego` with `return true;`. Result: **exactly the seven**
  > negatives of `reglas_registros_de_demostracion.test.js` go red — the session tomorrow,
  > the one three weeks out, the edit, the invented `sesionId`, the month with no sessions,
  > the unreadable date and the missing `fecha` field — and every control stays green,
  > including the two that prove the `planes` leniency survives. That is the shape feature
  > 009 used for the same guard, and here it measures what it claims to.

  > **T071 — no index entry is needed, and here is the check.**
  >
  > The catalogue query is two equality filters and no ordering:
  > `.where('categoria', ==).where('vigente', ==)`. Firestore serves multiple equality
  > filters from single-field indexes, so `firestore.indexes.json` stays as it is
  > (`"indexes": []`). The sessions read is `.orderBy(FieldPath.documentId)` with no filter,
  > served by the built-in `__name__` index.
  >
  > **What would change this**: ordering the chooser by anything — a date, a title, the
  > accented component — on top of those two filters. Research said as much; the only
  > difference is that the query ended up with two equality filters instead of one, and that
  > does not cross the line.
- [X] T072 [P] Update `docs/ROADMAP.md`: mark 013 as merged and 014 as next, in the commit of its own that the file's own closing rule requires
- [X] T073 Walk [quickstart.md](./quickstart.md) end to end — V0 through V11 — in the app, against the emulators. Fill in the real SC-001 timing, the real control numbers, and the section **"What the walk found that the tests did not"**. In feature 012 that section found four screens where there were thought to be two

  > **Blocked on the coach, 2026-12-06 — and neither is blocked on code.**
  >
  > **T072 is done as of 2026-12-07**, in a commit of its own: PR #23 merged, so
  > "Merged" is now true. The entry for 013 also records what the feature
  > decided about the three questions it was left holding —per account, what
  > happens joining a coach mid-month, and the same three per category— and says
  > which of them are still unwalked.
  >
  > **T073 is done as of 2026-12-07.** V0-V6 and V11 walked on a Pixel 7 against
  > the emulators (V8 on 2026-12-07 already); V7, V9 and V10 are not walked and the
  > quickstart says so. It found what no test could: **no account ever gets a
  > category**, so the chooser never appears for a real person, and **the consent
  > gate holds adults for ever** while the screen blames the network. Both are
  > written up under "What the walk found that the tests did not", with the
  > evidence that establishes each cause.
  >
  > **T072** marks 013 **merged**, and it is not: the PR is open by his own instruction —
  > one PR per feature, kept open until the feature is complete, merged when he says. Writing
  > "Merged" before it is would be exactly the kind of claim this project keeps writing locks
  > against. It goes in its own commit after the merge, as the file's own closing rule
  > requires.
  >
  > **T073** is the walk on a device, against the emulators. Every feature of this project
  > that walked its own quickstart found something the tests did not — feature 012 found four
  > screens where two were thought to exist, and the Pixel 7 walk of 011 found four defects
  > that all looked like app bugs. It cannot be substituted by a test run, and the
  > "What the walk found that the tests did not" section of `quickstart.md` is still empty
  > for that reason.
- [X] T074 Re-read the Constitution Check in [plan.md](./plan.md) against what was actually built and add the dated "Re-read against what was built" section, as features 009 and 012 did. A gate that is only true at planning time is not a gate

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: no dependencies
- **Phase 2 (Foundational)**: after Setup. **Blocks every story**
- **Phase 3 (US1)**: after Phase 2
- **Phase 4 (US2)**: after Phase 3 — **a real dependency, not a courtesy**: there is nothing to offer her until he has confirmed a catalogue
- **Phase 5 (US3)**: after Phase 4 (a month has to exist before it can end)
- **Phase 6 (US4)**: after Phase 4 (she has to hold a month before a coach's plan can compete with it)
- **Phase 7**: T061–T063 after Phase 4; T064–T065 can start after Phase 2
- **Phase 8**: after everything intended for this feature

### User Story Dependencies

- **US1 (P1)**: independent. Deliverable on its own — he can fill a catalogue and nothing is offered yet
- **US2 (P1)**: depends on US1. This is the one real inter-story dependency in the feature
- **US3 (P2)**: depends on US2
- **US4 (P3)**: depends on US2. Independent of US3

### Within Each Story

Tests first, and watched failing. Then domain, then rules, then data, then interface, then wiring. The wiring is last and it is **not** optional: this project has four features' worth of correct code nobody called.

### Parallel Opportunities

- T002, T003 together
- T004, T006, T008, T011, T012 together (different files, no dependency)
- T014–T018 together — all five US1 tests, all different files
- T027–T035 together — all nine US2 tests
- T046–T050 together — all five US3 tests
- T055–T057 together
- T061, T064, T066 together

---

## Parallel Example: User Story 2

```bash
# All nine tests of US2 at once — different files, no shared state:
Task: "armar_el_mes_test.dart — pure, total, four microcycles, 28 days"
Task: "determinista_test.dart — same input twice, identical; pool length varies it"
Task: "respeta_la_metodologia_test.dart — all five categories, frequency and volume"
Task: "no_la_modela_test.dart — no model of her, and the two types are not assignable"
Task: "reglas_mes_de_demostracion.test.js — one per account, no update, no delete"
Task: "le_ofrecen_el_mes_test.dart — the offer, and a swimmer with a coach is not offered"
Task: "elige_uno_solo_test.dart — one choice, and the refusal says why"
Task: "sin_pedir_pago_test.dart — zero payment fields"
Task: "eligiendo_sin_red_test.dart — a deadline, and no false success"
```

---

## Implementation Strategy

### MVP

**US1 alone is a shippable increment**, and an honest one: he fills the catalogue, the
server owns his signature, no client can forge one, and nothing is offered to anybody yet.
Stop there and validate before building the door.

But **US1 + US2 is the feature**. US1 without US2 is a catalogue nobody reads; principle VI
would still be unsatisfied, because the waiting room would still be a waiting room.

### Incremental Delivery

1. Phases 1–2 → the types, the doubles, the seed
2. Phase 3 (US1) → **stop and validate**: V0, V1, V2
3. Phase 4 (US2) → **stop and validate**: V3, V4, V5. The app now has a door
4. Phase 5 (US3) → V6, V7. The end of the month is honest
5. Phase 6 (US4) → V9. Meeting a coach does not cost her anything
6. Phase 7 → V8, V10. Minors and erasure
7. Phase 8 → V11 and the walk

### The two tasks to not leave for last

- **T014**, because his signature has to be on something that cannot move, and everything
  else assumes it.
- **T051**, the date guard, because until it is fixed every record against a demo month is
  passing a check that failed to read. It sits in US3 by dependency, not by importance.

---

## Notes

- `[P]` = different files, no dependency on an unfinished task
- Tests first is not a style here; principle III makes it non-negotiable, and each lock gets
  its negative control **run**, not just written
- Commit after each task or logical group
- Stop at any checkpoint and validate the story on its own
- Three things this feature must not do, and they are easy to do by accident: write to
  `planes`, write to `nadadores`, or put a fourth value in `OrigenPlan`
