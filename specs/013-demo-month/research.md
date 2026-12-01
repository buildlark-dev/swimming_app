# Research: The demo month

**Feature**: 013 | **Date**: 2026-12-01 | **Plan**: [plan.md](./plan.md)

The spec left no `[NEEDS CLARIFICATION]` markers — the three it had were answered by the
coach on 2026-12-01 and are recorded in its Clarifications section. So this document is not
a list of unknowns; it is the list of **technical decisions this feature cannot avoid
making**, each one taken against something already in the code rather than against a
preference.

---

## D1 — The demo month is generated on the swimmer's device

**Decision**: the month is composed in Dart, on her phone, by the existing `Generador`, from
a recipe the coach confirmed. The server never generates a plan.

**Rationale**: three facts, and the third is the one that settles it.

1. **The server is not allowed to know the methodology.** Principle II puts the domain in
   pure Dart, and `firebase/functions/src/index.ts` already states the boundary in its own
   header: *"What never enters here: methodology, plan generation, auditing, or any domain
   rule. Those live in Dart, in `lib/dominio/`."* Generating a month on the server would
   either port the engine to TypeScript or create a second engine, and a second engine is
   two answers to one question.
2. **Her pool length must be allowed to vary the plan.** The spec's own assumption says so,
   and FR-015 requires every difference between two demo months to be traceable to a named
   field of her profile. A frozen, pre-generated month cannot do that.
3. **SC-007 makes it decisive.** For a minor whose guardian has not authorised, *zero*
   fields of her demo month may reach the server. A server-generated month is a round trip
   with her category in it. So server generation would make the demo month impossible for
   precisely the swimmers the consent gate exists to protect — the free tier would have a
   door that is shut to children, which is the opposite of what principle VI asked for.

**Alternatives considered**:

- **A Cloud Function generates it.** Rejected on all three counts above. It is the design
  that looks safest at first glance, which is why it is written down here as rejected rather
  than left unmentioned.
- **The coach confirms a complete, already-generated month and the server copies it, shifting
  dates.** Tempting, because date arithmetic is not methodology and the boundary would hold.
  Rejected because of fact 2: a frozen month cannot honour her pool length, and the
  alternative — one confirmed structure per category *per pool length* — doubles the
  catalogue he has to maintain and makes "three options" mean six.

**Consequence to carry into tasks**: determinism (FR-015, SC-004) is now a property of the
engine plus the recipe, and the test for it is a domain test that composes the same recipe
twice and compares, not an integration test.

---

## D2 — The demo month lives in `mesesDeDemostracion/{nadadorId}`, not in `planes`

**Decision**: a new collection, one document per swimmer, document id equal to her
`nadadorId`, with her sessions in a subcollection. She may create it once. No client update,
ever.

**Rationale**: the rule on `planes` is not a formality, it is principle IV compiled.
`allow create: if esEntrenador() && request.resource.data.estado == 'borrador'`, and
`esLaAprobacion()` requires `esEntrenador()`. For her device to put a usable month into
`planes` it would need three holes at once: create, an approval it is not entitled to make,
and a matching `asignaciones` document. That is three concessions in the one collection whose
rule means *a plan a swimmer follows was signed by her coach*.

A separate collection costs one thing — a rules function that has to look in two places
(D4) — and buys three:

- **FR-033 and FR-034 stop being a counter and become a rule.** The document id is her
  `nadadorId`, so "one demo month, ever, per account" is `allow create` on a document that
  either exists or does not. There is nothing to increment and nothing to tamper with.
- **FR-029 stops being a flag.** Nothing is written when the month ends. `termina` is stored
  at birth; "it has ended" is `hoy.isAfter(termina)`, computed. So read-only is structural:
  the rule is `allow update: if false` from the first second, not from the last.
- **FR-034a is free.** Deleting the account deletes the document, because the document *is*
  keyed to the account. No residue, nothing that outlives the deletion the app already
  offers in Ajustes.

**Alternatives considered**:

- **In `planes`, with a widened create rule.** Rejected above.
- **In `planes`, created by a Cloud Function on her behalf.** Rejected: the function would
  have to receive the composed month from her device and write it as the coach, which means
  the server signs for him on a stranger's request — the exact thing principle IV forbids,
  dressed as plumbing. And it breaks SC-007 outright.
- **Not stored at all, recomputed from the structure on every read.** Genuinely attractive:
  deterministic generation means the month is a pure function of (structure, her profile,
  start date). Rejected because her **records** need a stable session identity to point at,
  and because FR-030 requires the plan to stay readable after the month ends — which would
  mean keeping the structure forever and recomputing a month from a version of a structure
  that may no longer be offered. Storing it once is smaller than storing the ability to
  rebuild it.

---

## D3 — What the coach signs is the structure, and the catalogue is server-write-only

**Decision**: `estructurasDeDemostracion` is written only by a new callable,
`confirmarEstructura`. The client — his client included — cannot write it. Anyone signed in
can read it.

**Rationale**: the precedent is already in the repo and the reasoning is already written
down. `consentimientos` is server-write-only because *"si el cliente pudiera escribir aqui,
las dos garantias serian declaraciones suyas"*, and `usuarios/{uid}` is server-write-only,
which is why `guardarPerfil` exists at all. A confirmed structure carries exactly that kind
of claim: *the coach signed this, at this moment, in this version*. If his device writes the
confirmation, the confirmation is his device's word for it.

**Why read is open to anyone authenticated**: FR-009. The swimmer being served is by
definition in no community, so no membership predicate can let her in. This is the one place
where the feature gives something away on purpose, and FR-009a is the condition attached —
his name travels with it. Feature 012's own notes recorded that a coach's training design is
what still escapes through `planes`; here it escapes deliberately, which is what a shop
window is.

**Alternatives considered**:

- **Client-written, rules-validated.** Rejected: the rules can check shape, not signature.
- **Read restricted to swimmers with no community.** Rejected as false comfort — every
  swimmer can leave a community, so the predicate protects nothing and costs a read.

---

## D4 — `elDiaDeLaSesionYaLlego` must look in both places, and this is a defect being closed

**Decision**: the rules function that guards `registros` learns to resolve a session under
`mesesDeDemostracion/{planId}/sesiones/{sesionId}` as well as
`planes/{planId}/sesiones/{sesionId}`.

**Rationale**: the function as written ends with
`return fecha == '' || partes.size() != 3 || ...` — that is, **when it cannot find the
session, it allows the write.** Its own comment admits this and names the reason: generated
plans reach Firestore without their sessions, so requiring existence would break feature
003's records. The gap is recorded as a defect in feature 009's `tasks.md`.

If this feature does nothing, every record against a demo month passes the date guard by
the same accident, and the project's most expensive recurring defect — *a value that could
not be read is not an absent value*, paid for four times already (`alVolverLaRed`,
`sinContestar`, `molestias_firestore`, the pending list) — gets a fifth instalment with a
new name.

Demo sessions **are** written to Firestore at the moment the month is created, so for them
the guard can be strict. The task is: resolve in both collections, keep the existing
leniency only for the `planes` path where the known gap lives, and prove the demo path with
an `assertFails` on a record dated tomorrow.

**Alternatives considered**:

- **Give demo records their own collection.** Rejected: her records must be the same records
  a coach reads later (FR-023, US4), and splitting them would mean two export paths and two
  analysis paths for the same swimmer.
- **Leave the leniency.** Rejected: it is the defect class the project has decided to stop
  paying for.

---

## D5 — No sixth destination, for either of them

**Decision**: the coach's catalogue lives inside the existing `Generar` destination. The
swimmer's offer appears where `SinPlanTodavia` is shown today.

**Rationale**: `Destino` has five values and the feature 007 lock measures that their five
Spanish labels fit at 320 px — *"«Ver Plan» necesita 100 px"*. Feature 012 faced the same
question for join requests and wrote the answer in `quieren_entrar_test.dart`: *"**No es un
sexto destino.** La feature 008 ya decidió que lo que los nadadores piden llega a la cola
del entrenador, dentro de `Generar`"*. Confirming what may be generated is generation; it
goes in the same place.

For the swimmer, `SinPlanTodavia` is already the one widget that answers "you have no plan
yet", and feature 012 already found the trap: there were **four** screens saying it, not
two, and the fourth was the first screen she sees. The wiring lock
(`la_comunidad_esta_cableada_test.dart`) exists because of that. This feature adds its own
lock in the same shape.

---

## D6 — `OrigenPlan` is not extended; provenance lives on the demo document

**Decision**: the `Plan` inside a demo month keeps `OrigenPlan.automatico`. What makes it a
demo — `estructuraId`, `estructuraVersion`, the coach's name, `empieza`, `termina` — lives on
the `MesDeDemostracion` document that holds it.

**Rationale**: `plan.dart` says `origen` is fixed at creation and never changed because
*"Perderlo borraría la trazabilidad que el principio IV de la constitución exige
(FR-026)"*. Adding a third value means every existing reader of a persisted `Plan` has to
learn it, including documents already in `planes` that were written before it existed. The
demo-ness of a demo month is a fact about the wrapper, not about how the sessions were
composed — and how they were composed is exactly what `origen` records. FR-012 is satisfied:
it *was* generated, and it says so.

---

## D7 — The consent-withheld path, and what "zero fields" costs

**Decision**: when `PuertaDeConsentimiento.puedeSalir` is false, the demo month is composed
and stored through `AlmacenLocal` and never written to Firestore. Reading the catalogue is
still allowed, because reading is not sending.

**Rationale**: this is the existing design, not a new one. `RegistrosLocales` and
`BandejaLocal` already hold a swimmer's work on the device when the gate is shut, and
`AlmacenLocal` is a JSON document per key over `shared_preferences`, with
`borrarColeccion` and an account-wide wipe already built for principle V. A demo month is
one more document.

**What it costs, stated plainly**: with the gate shut, FR-033 ("no second demo month") is
enforced by the device, not by the rules, because there is no server document to collide
with. A reinstall would give her another one. That is the same trade the app already makes
for her records, and it is the honest one: the alternative is sending a minor's category to
the server before her guardian has authorised it, to prevent her getting a second free
month. FR-034a already accepts re-registration as the cost of real deletion; this is the
same cost in a different coat.

---

## D8 — Which plan is current is one pure function, and it gets a wiring lock

**Decision**: `queTocaHoy({Plan? delEntrenador, MesDeDemostracion? demo, required DateTime
hoy})` in `lib/dominio/demostracion/que_toca_hoy.dart`. The coach's published plan wins
(FR-036). Every screen calls it; none reimplements it.

**Rationale**: FR-036 requires the answer to be *identical on every reading*, and this
project's record on that is unambiguous. `alVolverLaRed` had a test and no listener for seven
features. `sinContestar` had the correct rule and nobody called it. Feature 011 had to invent
a lock over `hub.dart` to stop a fourth occurrence, and feature 012's
`la_comunidad_esta_cableada_test.dart` opens with *"Esta es esa cuarta vez vigilada."* A
correct function that one of four screens forgets to call is this defect exactly.

So the lock is part of the feature, not part of the polish: a source-reading test that
asserts each screen that can show a session calls `queTocaHoy`, with the same
anti-vacuity assertion the 012 lock carries, so renaming a file cannot make the lock pass
over text that no longer exists.

---

## D9 — The eighth server operation, declared rather than smuggled

**Decision**: `confirmarEstructura` is added to `firebase/functions/src/index.ts`, bringing
the server's surface to eight operations.

**Rationale**: that file keeps a running account of its own growth — four from feature 004,
a fifth *"because a fifth would get discussed before it got written"*, two more in feature
007 with the discussion pointed at that feature's `research.md`, and four in 012. This is the
discussion for the eighth, and it is short: the catalogue is a signature, a signature the
client can write is not one (D3), and the rules cannot check a signature. Nothing else about
the demo month needs the server, and in particular **no server function generates, composes,
approves or publishes anything**.

`suprimirMisDatos` in `datos_personales.ts` is extended rather than joined: erasure already
knows the collections a swimmer owns, and `mesesDeDemostracion/{nadadorId}` plus its
`sesiones` subcollection is one more. FR-034a is a line in a function that exists, not a new
operation.

---

## What was looked for and not found

- **No scheduled job is needed.** The month ending is a comparison, not an event (D2).
- **No new index is obviously needed.** The catalogue is read by category, one equality
  filter, which Firestore serves from the single-field index. If the chooser ends up
  ordering by anything, `firestore.indexes.json` gains an entry and that is a task.
- **No migration.** Both collections are new and empty, and no existing document changes
  shape. There is no population of demo months to migrate because there have never been any.
- **No new dependency.** Checked against `pubspec.yaml`: the engine, the local store, the
  gate and the clock doubles are all present.
