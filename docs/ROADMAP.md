# Roadmap

Principle VII of the constitution says the four product areas — plans, progress,
video, community — are **not** built in parallel, and that "the order is declared in
the roadmap and respected". This file is that declaration.

It exists because the order was once agreed in conversation and nowhere else, and it
was lost. A roadmap that lives in a chat is not a roadmap.

## The order

| Feature | What it delivers | Status |
|---|---|---|
| **001** Plan editor and audit engine | Hybrid notation input, the eleven audit criteria, the `borrador → aprobado → publicado` lifecycle | Merged |
| **002** Deterministic microcycle generator | Eleven inputs in, a squared week out; same inputs, same plan; no language model | Merged |
| **003** The swimmer consumes the plan | Today's session offline, marked done, RPE, observations, discomfort apart, and the coach reads it | Merged |
| **004** Accounts, roles and verifiable guardian consent | Identity, the two roles, the consent gate that keeps a minor's data on the device until a guardian authorises | Merged |
| **005** Visual theme and component system | One place for colour, type, spacing and the repeated components; light and dark; measured contrast | Merged |
| **006** Account sign-up and consent at registration | Name, exact age and country in short steps; T&C accepted on the way in; the minor's guardian is asked for consent | Merged |
| **007** The HUB and the two journeys | Five tabs — `Generar`, `Ver Plan`, `Home`, `Análisis`, `Ajustes` — arranged per role, plus Home and the settings screen where a person governs their own account | Merged |
| **008** The swimmer's request | A checklist that becomes a draft, the draft reaches the coach's queue, and nothing leaves without his signature | Merged |
| **009** Ver Plan and progression | The macrocycle, confirmed once and delivered whole; the swimmer annotates it as they go, and a readjustment versions what changed | Merged |
| **010** Análisis | The detailed journey, and asking the coach for feedback | Merged |
| **011** Repairs to the swimmer's journey | The send that retries by itself, and the four defects the walks recorded | Merged |
| **012** The coach → swimmer relation | Each coach reads only his own swimmers, which is the door into the community area | Merged |
| **013** The demo month | A stranger gets one month of planning free: three structures offered for her category, she picks one, and it turns read-only when the month ends | Merged |
| **014** The session generator | What the engine produces has to be trainable, true to the phase that was asked for, and explainable part by part | Merged |
| **015** The composite repetition | One repetition made of stretches — `25 Rozando superficie + 25N`, `35N + 15A3` — so technique transfers to full swimming inside a single 50 | **Merged** |
| **016** Visual theme, second pass | The surface, shadow and tint system the coach asked for; the technique grouped into one line; the explanation as a dialog instead of a drawer | **Merged** |
| **018** The corrections batch | Ten findings — five of his journey, one of the notation, two of the demo month, one duplicated ordering, one about implements | **Merged** |
| **017** The macrocycle from the generator | Asking for the whole macrocycle with its dates instead of two weeks, with phase length following the competition date | **Merged** 2026-12-16 — 62 of 62 tasks plus A4, both walks done, 3479 tests, rules untouched at 279; three findings below, two of them fixed in 023 |
| **023** The second corrections batch | Eight findings of his walk of 2026-12-15 — the signature that never landed, the category lost on reading, the adult treated as a minor, plans delivered to nobody, the volume that blocked instead of warning, the four fixed deadlines — plus six of the twelve he found walking the deployed PWA on 2026-12-16 | **Merged** 2026-12-16 — 7 of 7 stories and 8 of 8 added tasks, 3566 tests, rules 284; one finding of his not reproduced and left alone, and his finding 10 measured out into 024 |
| **024** The plan can be read before it is signed | Findings 5, 11 and 10 of his walk of 2026-12-16: the structure opened down to the session, before signing and after delivering, and a refusal to start a macrocycle that leads to completing the record instead of ending there | **Merged** 2026-12-17 — 47 of 47 tasks, four stories and the ten-control measurement phase, 3602 tests and rules untouched at 284; two controls reported NOT MEASURED with their reason, and a third fired only after the measurement found an assertion that had been deleted |
| **025** The session says what it means | Findings 1 and 2: what each drill name and intensity abbreviation *means*, not only how it is performed; and a grouped line that states the repetitions it actually holds. Measuring finding 2 found it is not a readability problem — the line already groups, but prints one series' count for several, so three `2×25` read as `2×25` | **Merged** 2026-12-17 — 46 of 46 tasks, three stories and the ten-control measurement phase, 3649 tests and rules untouched at 284. One control reported NOT MEASURED, predicted in advance: the fixture version of the FR-001b assertion stays green with the defect restored, which is the argument for pairing the two numbers. The glossary house had stood empty since feature 002 — the feature is its door, not a new table. **The hand walk found three things 3649 tests did not**, all the same shape: the session view never received the vocabulary, the Navigator sat between it and every pushed screen, and the US3 worklist reached no screen at all |
| **026** Análisis leads with today | Finding 3: the first session he meets is today's, or the next one, with the trained ones following most recent first. **Measuring reversed the premise**: the spec said Análisis leads with the oldest session, and it has ordered descending by date since feature 010 — so it led with the session furthest in the future. On day one of a derived macrocycle today's session was row **42 of 42**; two weeks in, 36 of 42 | **Merged** 2026-12-20 as #36 — 49 of 49 tasks, three stories and the eleven-control measurement phase, 3696 tests and rules untouched at 284. The shared «which session is now» rule gained a second door instead of a second copy, and control 2 fired only after a structural guard was written: a locally rewritten copy of that rule left all 2328 tests passing, which is the feature 009 defect in miniature — a duplicate that is right today is still a duplicate. **The app already opened at today for the swimmer, and had since M19**; the coach's screen never did, which is the same shape as feature 025's glossary. **The hand walk found a defect of this feature that 3694 tests did not**: with the whole plan in the past, the leading session carried «La próxima» — the marking had two states and the rule has three, and the test for it only measured past sessions that do not lead. Fixed and measured as control 12. The walk also records, untouched, that a swimmer the coach creates never enters his own list |
| **027** The demo does not mix with the real thing | Finding 12, and measuring moved it to his side of the app: his counters stop crediting a plan he did not write, a trial-month molestia reaches his reading labelled for what it is, and what she trains says what it is | **Merged** (PR 37) — 51 of 51 tasks. 3734 passing, rules 284 unmoved. All 12 controls fired; two corrected the tests rather than the code. The walk saw her side and **could not see his**: his test account has no coach role, which is his to grant |
| **019** Video | Uploading, watching and retention, on the consent scope modelled since 004. **Measuring found the premise half wrong before the spec was written**: the scope was modelled but never requested, so no family has ever consented to video — this feature does go back to them, for the missing scope only | **Merged** (PR 38) — 74 of 74 tasks. 3793 Dart passing and 1 skipped, Firestore rules **284 → 304 on purpose**, a Storage suite that did not exist now at 17, functions 125. There was no storage of any kind: the rules file, the emulator, the bucket section and one dependency are all new, and the rules file was written denying everything. **Three of the twelve controls did not fire, and all three were blind tests rather than wrong code** — most tellingly control 11, where collapsing `in` to `== null` left 301 rules tests green because none had ever sent a document with the key explicitly null: a distinction written, commented and carried through a refusal being lifted, never once measured. The three refusals to lift turned out to be **five**. Two things live outside this repository and no test reaches either; the guard says so in its own failure message. No walkthrough: deferred to the shared one for 019–022 |
| **019b** The half of 019 that was never reachable | **Numbered 019b rather than 023 on purpose**: calling it a new feature would hide that 019 was called done without being done. Four mechanisms existed in `lib/` with exactly one end each — uploading had no caller, `pedirElAlcanceDeVideo` had no screen, so **no family had ever been able to authorise video of their daughter**, listing and viewing had no read path at all, and `vistoEn` never went from absent to a time. To upload you wrote to Firestore by hand; to watch you opened the Firebase console | **Merged** (PR 40) — 52 of 52 tasks. 3935 + 1 → **3989 Dart passing and 1 skipped**, Firestore rules **326 → 328** for one reason only (the `vistoEn: null` document and its paired positive), Storage 17 unmoved, functions 191 unmoved: **no server function**, because the rule enforcing I4 is already deployed and a function would arrive with admin credentials that do not pass through rules. Its gate asserts that **principle VII can be measured** — that every mechanism in `lib/` has both ends — and on first run it failed naming all four, which is what a gate on existing code should do. **Eleven of twelve controls fired; the twelfth was a blind test inside the gate itself.** Its lasting finding: collapsing `in` to `== null` left fourteen rules tests green because in nine features **no test had ever sent a document with the key explicitly null**. Every feature since sends one from day one, and 021 and 022 both measured the collapse breaking tests immediately |
| **020** Subscription and payment | The free limit, the two paid tiers, the gateway, and cancelling as easily as subscribing | **Merged** (PR 39) — 93 of 93 tasks. 3906 Dart passing and 1 skipped, Firestore rules **287 → 320 on purpose**, Storage 17 unmoved, functions **125 → 157**. The single source of truth absorbed four constants that feature 013 had put in three files, because a source of truth born beside the figures it replaces is a lie from the first commit; and the server needed the same figures, which the plan had not named, so its copy is **generated** from the Dart with a test that regenerates and compares. Wompi has **no native recurring charge** — measured from its current documentation, not from memory — so the renewal is built here, which is why the project now has its first and only scheduled job, carrying both the charge and the warning; a lock fails on a second one. **Ten of the twelve controls fired.** Control 5 behaved exactly as predicted: removing the transaction left all 157 green, because two awaits from one process serialise, so the test was seeded with eight concurrent payments and the race became real. Control 1 found a blind spot rather than a bug — a hardcoded but currently correct price passed all nine behavioural assertions and only the code locks caught it. And this feature found that **019 had no Firestore rule for its own `videos` collection**: the client write fell through to the deny-all, and since the Storage rule reads that document, the whole feature was dead in production with 304 tests green. Fixed here with its own suite. Two things cannot be proved in this repository and a guard says so in its own failure message. No walkthrough: deferred to the shared one for 019–022 |
| **021** The virtual meeting | Premium's live half: one slot a month, booked and held | **Merged** (PR 41) — 52 of 52 tasks. 4057 Dart passing and 1 skipped, Firestore rules **328 → 352 on purpose**, Storage 17 unmoved, functions 191 unmoved: **no dependency, no server function and no client transaction were added**, and principle VII's box is explicitly empty rather than blank. The hold is a rule requiring `reservadaPor` to go from absent to a value once, asking `in` and never `== null` — the distinction 019b closed the day before, so the null-keyed document is sent here from day one, and collapsing the predicate broke two tests rather than leaving fourteen green. **A claim in this feature's own spec was wrong and the correction is marked in place**: Premium cannot be sold past its cap, which is enforced inside a server transaction; what was missing was that nobody read the count from the client, so no screen said how many places remain. That reframed D4 from enforcement to disclosure. **A real defect was found by building rather than by reasoning**: the spent-meeting record stamped the booking instant while the count read the slot's month, so a November booking for a December slot was invisible to December. Eleven of twelve controls fired; the gate's own instrument was measured on all three of its ends and had no blind entry. **One control is reported NOT MEASURED with its reason** — the screen bank reaches neither new screen, so neither has been checked for overflow, dark mode or 200% font. **022 fixed that instrument rather than repeating the report**, and doing so immediately found two real defects in its own screens that no unit test here could see — so 021's two screens are still unchecked, and that is now a known gap with a known fix rather than an open question. No walkthrough: deferred to the shared one for 019–022, which carries the one thing no test here reaches — that a pasted link opens a room both parties can reach |
| **022** The in-person session | A single paid booking, quoted by travel rather than listed | **Merged** (PR 42) — 68 of 68 tasks. 4160 Dart passing and 1 skipped, Firestore rules **352 → 393 for two reasons and only two** (`horasAbiertas`, `citasPresenciales`), Storage 17 unmoved, functions **191 → 200 for one reason**: `iniciarElPago` learning the quoted amount. **No new function and no new scheduled job** — still exactly one — so the instance cap was never touched. The central decision is that **the hold expires by being read, not by being swept**: a sweep is blocked twice, both measured, and the cost it accepts is that a stale field survives, so nothing trusts that `sostenidaHasta` is present, only comparing it to now. The amount is read from the hour's document **by token**, and FR-008 is defended by there being no `centavos` parameter at all. **All twelve controls fired — nothing reported NOT MEASURED, the first time since 019** — including the four the plan predicted would stay green, because each prediction was about the suite and each suite was built to defeat it: the clock is moved rather than waited on, the eight-way race was copied from 021, a booking is rescheduled twice, and a tampered amount is actually sent. **Control 11's first run is recorded as a mismeasurement rather than a result**: it reported nothing fired because the script pointed at a path that does not exist, so the mutation never happened. **Building it found six defects that reasoning did not** — the floor written in centavos against a source of truth in pesos (the budgeted two-layers-disagree risk landing in the figures), a reschedule path that never read `devueltaEn`, two screens overflowing as a bare column, neither carrying a single card, a literal `Duration(days: 60)` in a widget, and an inherited lock measuring its own comments. **Two of the six only the screen bank could see.** No walkthrough of its own: covered by the shared one for 019–022, plus two small notes for what no suite reaches — that real money moves once for the right amount, and that two people actually meet |
| **028** The coach enrols a swimmer | The one direction that did not exist: he invites, rather than waiting to be asked. Measured 2026-12-24 — zero `inscribir` anywhere in `lib/`, while the reverse path was complete and wired (she requests, he accepts at `hub.dart:273`) | **In review** (PR 46) — 65 of 65 tasks, **not merged: the coach gives the word**. 4323 Dart passing and 1 skipped, Firestore rules **410 → 433 for two reasons and only two** (the repaired `create`, the origin/code/address fields), Storage 17 unmoved, functions **200 → 232**. No new `onSchedule` — still exactly one — and the instance cap untouched. **Half of it is a repair, and it had to land first: FR-013 of 012 was merged and the rules made it impossible.** The `create` on `nadadores` required the profile *not* to carry `comunidadId`, membership **is** `comunidadId`, and his list queries that field — so a profile he created was guaranteed by rule to be invisible to him. It had been a footnote in walkthroughs for weeks. The only test covering it wrote `{ nombre: 'Ana' }` **without** the field and asserted it passed, and every test needing a swimmer of his seeded membership through the **admin** SDK, which does not go through rules: **no client had ever attached a membership**. The four decisions were answered — one record carrying its `origen`, **one grant with a second caller** (FR-008a), both channels with the hand-over code primary because it stores no contact detail of hers, a 30-day window that is a **retention limit and not scarcity**, and silent expiry that **deletes** the address while **leaving the profile**, which is his work. Writing the rules exposed a real hole the new path opened: she could have forged her own request as an invitation and had `aceptarInvitacion` grant it, joining his community on her own — closed by `noSeLaForja()`. Of twelve controls, eight fired first try; **control 5 found there was no uniqueness to remove** (a collision would have handed one person another's invitation in silence) **and that the server never stripped hyphens, so the Dart fix was not on the real path at all**; **control 11 found its own assertion watched one spelling**; 4 and 7 were blind tests. Feeding the screen bank found **three real defects**, the third feature running. FR-008b verified mechanically: `git diff --stat` over the existing path's suites is empty. **Two walkthroughs written and not walked** — the channels fail differently |
| **029** The half of 022 that has no client end | **Numbered after 028 but it is 022 being finished, not a new idea.** The in-person booking held the hour and stopped there: `pedirUnaCita` created no payment request, nothing in `lib/` called `iniciarElPago` for an appointment, and `confirmarLaCita` existed in the port and the adapter with **no caller anywhere**. The other half of the same gap: `EstadoNadador.miCita` was read by one screen and **set by nobody**, and the port had eight members of which **none read a swimmer's appointment**, so a confirmed appointment vanished on reload. **And a sixth end this row never recorded, found by measuring: an appointment was FREE.** The `create` rule on `citasPresenciales` asked only that the swimmer be herself, that the amount be an integer and that the timestamp be now — **nothing tied it to a payment**, so a client could write any amount having paid zero; and branch 2 of the `horasAbiertas` update let whoever held an hour mark it reserved **with no payment checked at all**. It was **asserted as correct** by a passing test. 433 rules were green over a door that gave the product away, and nobody saw it because nothing in `lib/` had ever called the path | **Built on branch `029-la-cita`, PR not yet opened.** The free door closed first, because adding the payment path over an open one would have been **worse than the gap**. The webhook now decides what was bought **before anything acts**, and an unrecognised purchase is **recorded and surfaced, never thrown** — after `APPROVED` a throw makes it irrecoverable for good. A separate callable pays for an appointment, gated on **holding the hour** rather than on being the coach, because the hold **is** the authorisation. The race the lock cannot prevent ends resolved: **no appointment in conflict**, the orphaned payment recorded with **which payment** and **no destination of any kind**, two ways out, and **booking another time charges nothing further**. **All twelve controls fire**; three only after being fixed, and **none of the three was the product** — one mutation landed without removing what it measured, one counter matched a field's *name* while the value came from nowhere, and one test **reimplemented the transaction it was meant to check**. Rules **433 → 454**, functions **232 → 259**, Dart **4323 → 4440**, Storage **unmoved at 17**. **Two counts in the plan's own prediction were narrower than its own design** (F19), and **FR-020's mechanical check does not come out empty** (F20): a port with fourteen hand-written doubles cannot gain a member without touching fourteen test files, stubs only, no assertion changed |

**Four features were inserted on 2026-12-09 and video, payment, the meeting and
the in-person session each moved back four.** The coach asked for the order
hardest-first and that is what 015 to 018 are, in that sense. The reason the
order is also the right dependency order is that the ones below lean on the one
above: grouping the technique into a line and the explanation dialog both have to
read a repetition made of stretches, so building them before 015 is building them
twice. He was told explicitly that **018 is what breaks his own walk in the PWA**
and chose this order anyway.

**On 2026-12-09, after 016 was merged, he brought 018 forward ahead of 017.** The
rows above are in the order they will be built, so 018 now sits before 017 and
the numbers no longer run in sequence. He had been told from the start that 018
is what breaks his own walk in the PWA, chose hardest-first for 015 and 016
anyway, and once those were done chose to repair his own journey before widening
the generator. Principle VII asks for the order to be declared here rather than
agreed in a conversation, which is why this paragraph exists at all.

A number is only a position. The prices and tier quotas the constitution forbids
this repository from holding now wait for **020**, not 015.

## What each of the later ones is waiting on

**009 turned out to be smaller than it looked, for one reason.** It was written
here as needing both `Macrociclo` and `Mesociclo`, since the domain had
`Microciclo` and nothing above it. Reading the code found that **a `Plan` is
already a mesocycle** — one ATR phase, several microcycles, its own lifecycle,
audit, version lineage and methodology stamp. The project had been building
mesocycles since feature 001 and calling them plans, so only the level above was
new.

The progressive reveal was dropped, and by the coach's own decision: the swimmer
gets the whole macrocycle from day one, because seeing the whole road is worth
more than the suspense of unlocking it. Section 18's staged construction was
revisited at the same time and the constitution was amended to v2.0.0 — what it
requires is the decision point, not the number of phases, and a deterministic
engine does not degrade over a long output the way a language model does. So one
confirmation remains, on the structure, and the rest derives.

**007 left something unfinished and 010 finished it.**
Records have been written to Firestore since feature 003 and, until 007, nothing
ever read them back: `RegistrosLocales` reads the device's own store, so the
coach only ever saw what his own phone had written. Feature 007 built
`RegistrosFirestore` because a Home number needed it.

Feature 009 closed the swimmer's half of that, because walking it on a phone
made the gap impossible to ignore: her screen read the device alone, so changing
phone or reinstalling set her count back to zero under a sentence promising the
opposite. `RegistrosDeLasDosPartes` now reads both sides, local winning, and
writing still never waits on the network. **What was left for 010 was the
coach's side**: his full reading of what his swimmers answer, which is the
`Análisis`.

**010 answered the video question, and shaped it rather than building it.** The
coach's decision on Q1 was to have everything ready now even though uploading is
not required yet: the request carries a `video` field, the server carries the
gate in front of it, and neither is reachable. The constructor refuses a non-null
video, the rule refuses a create that carries the key, and the interface never
mentions it — a test over every file in `lib/ui` keeps it that way. The reason is
the comment feature 004 left beside the consent scopes: discovering later that
video needs a scope of its own would mean asking every family again. That later
feature is 019: it removes two refusals and nothing else has to change.

**010 delivered the coach's side of the reading.** `Análisis` had carried a
`TodaviaNo(feature: '010')` since feature 007 — a bounded promise with the number
of the feature that would keep it written inside — and there is now no `todavía
no` left anywhere in the HUB. He reads what his swimmers answered beside the
session that produced it, from `registrosParaElEntrenador`, which is the server
reader and deliberately **not** `RegistrosDeLasDosPartes`: his device never wrote
her answers, so "local wins" has nothing to win with, and if it had something it
would be his own test records from feature 003 mixed into hers.

**What 010 declared missing, and did not invent: the coach → swimmer link.**
FR-024 originally said a coach reads only his own swimmers. There is no such
relation in the product — `Nadador` has no owner and the rule says
`esEntrenador()`, full stop — and the constitution describes a community led by
*a* coach, singular, so the rule is right for what exists. The requirement could
not be met, so it was amended with the reason recorded next to it, and
`firebase/test/reglas_analisis.test.js` carries a test that asserts a **second**
coach account reads the first coach's swimmer and **succeeds**, saying in its own
text why. The day a second coach exists, that test is the first thing that fails.

Closing it is a feature of its own — 012 — and it belongs with whatever first
needs more than one coach, the community area of principle VII. It was recorded
here the way feature 003's identity gap was recorded until 004 closed it.


**What the 010 walk found, and what it cost.** The walk on the Pixel 7 found
five defects before C1 was through, and none of them was reachable from a Dart
test — the same lesson feature 009 paid for. Three were 010's own and are fixed;
two belonged to earlier features.

The one worth repeating here, because it is the shape this project keeps
meeting: **every record that had reached the server was unreadable**.
`FieldValue.serverTimestamp()` writes `recibidoEn` as a `Timestamp` and the
deserialiser read it as a string, so the exception escaped up through
`registrosDelLinaje` and the swimmer's screen kept saying "0 de 39" with her
answer already in Firestore. The coach's `Análisis` reads through the same
repository, so it would have broken the moment anyone answered for real. The app
had already named this defect, mirrored, in `molestias_firestore.dart`.

The second: the HUB picked a swimmer's plan as **the last of her published
assignments**, which meant "the plan she was given" until feature 009 made every
mesocycle an assigned plan. It then became whichever the query returned last —
arbitrary, not merely wrong. Fixed with `elPlanDeAhora`: the plan that contains
today, then the next to start, then the last to have ended.

Left for 011, diagnosed in `specs/010-analysis-and-feedback/tasks.md`: the
pending list counts a session the swimmer answered with "I did not do it".
`ProgresoEnElMacrociclo.pendientes` excludes only `hechas`, and the class's own
documentation forbids exactly that conflation.

**The deferred manual checks, and what walking them cost.** C1 and C2 of feature
003 had been waiting since there was nowhere to deploy. Walking them found three
more defects, all one shape — **the Firestore SDK does not throw when there is
no network, it leaves the Future open**, and a `catch` cannot catch a Future
that never completes. Offline, `Ver Plan` spun forever with the plan sitting in
the device's own cache; marking a session spun forever with the record already
saved; and once the screen stopped waiting, two overlapping syncs sent the same
record twice.

So the rule, said whole: **what hangs on the network gets a deadline.** Reads
fall back to the device's cache on timeout and only on timeout — a
`permission-denied` still rises, because the cache does not go through the rules
and covering a refusal with it would turn a bad rule into a screen that works.
A short memory of a server that did not answer keeps a screen's chained reads
from each paying the wait. And the outbox's send has a deadline too, which makes
possible the probe `estado_de_red.dart` described from the beginning: "a write
is attempted and one sees whether it arrives".

C1 passes now. C2 passes through step 4. Step 5 — "restore the network and wait
without touching anything" — does not: the record arrives and the notice goes,
but only when the app is next opened. `Sincronizador.alVolverLaRed` exists, is
tested, and **nothing in `lib/` listens to it**; and the probe behind it could
not have fired anyway. Wiring it is a change with a decision inside it, so it
was recorded rather than bolted on, and **it is now feature 011**. The checks
themselves — T071 here, T088 and T089 of feature 004 — stay open until after
feature 019, by the coach's decision: they are walked together, on a real device,
once there is more to walk in one trip.

## What 011 onward carry

**They are three and not one, and that is principle VII, not taste.** Video and
community are two of the four product areas, and the principle forbids opening
them in parallel — for the reason it states itself: one person holds this up,
and four open fronts is the surest way to finish none. Closing the network
trigger is repair work on an area already built; the relation and the video each
open an area. So they go in that order, declared here.

### 011 — Repairs to the swimmer's journey

**Built, and the headline is the shape, not the fix.** Two of the four defects were the
same mistake: something correct, built, tested, and **never connected**.
`Sincronizador.alVolverLaRed` had a test and no listener, for seven features.
`ProgresoEnElMacrociclo.sinContestar` had the exact rule the pending list needed, had
tests asserting that done, refused and unanswered partition the past sessions, and
nothing in `lib/` ever called it. A green suite says nothing about whether a part is
fitted.

**The approach: the attempt is the probe.** Nothing is asked about the network any more.
The outbox keeps trying what is queued, and the result of trying is the only true answer
— it tests the whole path to the server rather than the first hop out of the phone. That
is what `estado_de_red.dart` had said the detection should be since feature 003, written
directly above a line that did the opposite: `sondear: () async => datos != null`, which
asks whether Firestore initialised and is true with the airplane on. The value never
changed, so the stream never emitted, so the trigger could never fire — and nothing
listened to it anyway. Two independent failures, either one sufficient.

Nothing is probed while the queue is empty, because there is nothing to attempt. The
cost, which the spec required as a number: **66 attempts in the first hour** with one
record queued and no network — six quick ones while the wait grows, then one a minute —
zero reads, zero billable operations, and zero of everything with an empty queue.

**No new dependency.** "Detect connectivity" is the sentence that ends in a connectivity
package, and the one it would answer is the wrong question: the OS knows whether an
interface exists, and a pool with wifi that does not reach the internet is the normal
case here. The refusal is checked by a gate, not remembered: `git diff` on the pubspec
must be empty.

**What the work found that the planning did not.** `EnvioPendiente`'s retry wait
**overflowed**: `1 << 64` is zero, so past about sixty-four attempts the wait became zero
seconds — the tight loop that code exists to prevent. It had been unreachable since
feature 003 precisely because nothing retried without the swimmer opening the app, and
the first simulated hour of this feature found it by hanging the suite. The gate in front
of the send also had to go rather than be rewired: with the attempt as the probe, a gate
that consults the probe before attempting deadlocks.

**Four existing tests encoded the defects and were inverted**, each with the reason
written where it happened. One of them justified itself with a comment contradicting the
documentation three lines above it in the production file. Another asserted that the
**consent gate is skipped** when there is no network; it now asserts the opposite, and
principle V is stronger for it.

**It removes the causes; it closes no scenario.** C1 and C2 of feature 003 and C7 and C8
of feature 004 — T071, T088 and T089 — are walked together after feature 019, by the
coach's decision. What a phone adds to C2 is the part no test reaches: a real radio, a
real airplane mode, and a real walk out of a building.

### 012 — The coach → swimmer relation

Feature 010 declared this missing rather than inventing it. FR-024 said a coach
reads only his own swimmers; there is no such relation in the product — a
`Nadador` has no owner and the rule says `esEntrenador()`, full stop — so the
requirement was amended with the reason recorded beside it, and
`firebase/test/reglas_analisis.test.js` carries a test asserting that a **second**
coach account reads the first coach's swimmer and **succeeds**, saying in its own
text why. That test is this feature's starting point: the day the relation
exists, it is the first thing that has to be rewritten, and until then it is an
honest description of what the product does.

It is the door into the community area of principle VII, which is why it comes
before video rather than after: a video belongs to a swimmer, and who may watch
it is a question with no answer until this exists.

#### What was built

**Membership lives in one place**: `comunidadId` on the swimmer's own profile,
written only by the server. No `membresias` collection, no copy on records,
plans or requests — because the copy is the thing that cannot be unmade when a
membership ends, and ending one has to cut the reading immediately.

The relation is born in three steps the coach controls. He names his community
in Settings; she asks while creating her account, from a list that shows his
name; the request waits in the queue feature 008 already built, and **nothing
happens without his signature**. Meanwhile she uses the app normally and the
screen where her plan would be tells her where she stands.

**The boundary is the point.** The rule that said `esEntrenador()` now asks
whose swimmer this is, across six collections, and the test that asserted a
second coach could read the first coach's swimmer has been inverted — the
second time this product closes something it had declared rather than hidden.
The rules suite grew from 174 tests to 223.

**What the five rewritten queries cost.** Every query the coach makes used to
read a whole collection, which worked because any coach could read anyone.
Rules do not filter: a query is proved by its filters or refused entire. So all
five — his swimmer list, who has answered, who has a macrocycle, the request
queue, the assignments — now carry the list of his swimmers in their filters.
A sixth was found during the work, in `molestias_firestore.dart`, and it was
the worst of them: it swallowed its own failure, so with the boundary in place
it would have answered "nobody reported a discomfort" for ever, silently.

The cost is one query for "who are mine" plus one per batch of thirty, with no
caching — **two queries where feature 007's decision D10 bought one**, and a
full refresh makes eight where it made four. D10 existed to avoid N; this is
not N, and at this scale the trade is the same one the consent gate accepted in
feature 004.

**What is not closed**: `planes`. A plan carries no owner — only
`nadadoresIds`, empty in a draft, and a draft is exactly what its author must
be able to read — so the rule has nothing to ask, and giving plans an owner
means migrating documents that already exist. What leaks is the coach's
training design, not a fact about a swimmer: who was given which plan lives in
`asignaciones`, and that is closed. Her boundary is complete; his is half, and
the limitation is asserted in a test rather than left unsaid.

### 013 — The demo month

**Why it goes first: the app has no door.** A swimmer who installs it today
belongs to no community, so `DondeEsta` answers `NoHaPedido` and every screen
that would hold a plan tells her she has not joined a coach. That is correct,
and it is also the entire product, withheld. This app is deliberately
independent of any one club — anyone who likes to swim should be able to use it
— and that sentence is not true while the only way in is knowing a coach
personally.

It is also not a new front, which is why principle VII permits it here: plans
is an area open since feature 001 and this completes it. Video opens an area;
this does not.

**What it is.** One month of planning, free, chosen from three structures
offered for her category. She picks one, and only one. Generation has been
deterministic since feature 002, so the three are not mock-ups — they are the
engine's real output for three structures **the coach confirmed in advance**,
once, per category.

That advance confirmation is the whole of principle IV here. Steps 2 and 3 of
section 4 — modelling the test and modelling the swimmer — stay his; he gives
them on the structure before anyone arrives, which is exactly what the v2.0.0
amendment permits for a deterministic engine. A demo month that picked its own
structure would be the software taking his decision.

**When the month ends it becomes read-only**, and that is not this feature's
decision to make: principle VI already made it. Her month, her records and her
own log stay hers.

**What it decided**, now that it is built. The month is counted **per account**:
`mesesDeDemostracion/{nadadorId}` is keyed by uid, so deleting an account and
making another is still the way around it, and that limit is known rather than
closed. If she **joins a coach halfway through**, his plan wins on the days it
covers and her month keeps running underneath — one pure function,
`quePlanToca`, called from one place, so the four screens cannot disagree. And
the three structures are the **same three for everyone in her category**: the
coach confirms them once per category, which is what keeps principle IV intact.

Two of those three are decided in code and asserted in tests but **not yet
walked on a device** — joining a coach mid-month is V9 of the quickstart, still
pending with V6.

### 014 — The session generator

**What the walk of 2026-12-07 found.** A stranger opened her trial month and read a
session the app itself described as «Técnica y drills a muy baja intensidad;
recuperación» with `25 Nado Libre (Máx)` inside it. Two causes, both located:
the phase's intensity split is applied to **each session** instead of to the
block, so every session of the week comes out alike and a technique session
carries sprints; and a session is described by its dominant zone rather than by
what it holds, so the label contradicts the content.

**Why it goes before video and payment.** Both of those sell what this one
produces. Video is feedback on a session; payment sells planning. Shipping
either on top of an engine whose output contradicts itself would be selling the
defect.

**What he stated, on 2026-12-07.** How the weeks of a mesocycle progress, read
out of his own `Macrociclo - Precompetitivo Agosto.xlsx` where it had been
applied for fourteen weeks without being written down as a rule: Accumulation
rises with a pull-back every fourth week and its ceiling rises with it,
Transformation holds, Realisation tapers. A generated Accumulation month now
reproduces his August weeks, down to holding no AT and no Máx at all.

**What the two open inputs turned into, on 2026-12-08 and 2026-12-09.** Both
were put to him rather than guessed, and both came back as decisions:

- **The intervals have two forms, not one.** With a measured critical speed —
  her own 200 and 400, section 9, no new field — a send-off is computed. Without
  it **none is written, and none ever will be**: "Esos ritmos no estarán. Solo
  se trabajará con tiempos de descanso indicando el esfuerzo (subjetivo) al que
  se debe realizar el ejercicio." The reason is his own: the `A2` on his sheet
  belongs to the few swimmers it was written for, and every athlete must have
  their own. A rest and an effort need no pace, and the effort scale is the
  zones' own RPE — the same 1-to-10 she answers her session on.
- **How a set is written.** `650 O. KICK`, `11×50` and a lone `575` are gone and
  locked out. A continuous swim is written **closed** — `300 Nado Libre (A1)`,
  not `6×50` — and repetitions stay where the repetition is the stimulus:
  technique, the main set, and the velocity bands. Sets come out **even**,
  because in a 50 m pool an odd count leaves her at the far end from her things.

**What he judged, line by line, against his own `Sem 04-08 Ago`.** The generated
week was put beside his sheet (`docs/recorridos/2026-12-09-semana-generada-contra-su-hoja.md`)
and he ruled on six differences. All six landed: the technique follows the pool
length, the drills are shared out four ways with matching counts, the main set
follows the target event, the pre-set label stays as it is, the initial part may
close with a stronger A2/A3 stimulus, and **the technical objective states the
fact and not an intention** — `Técnica de Mariposa`, with the sentence that says
*why* left for him, which is principle IV in one line.

Two of the six — the technique by pool length and the stronger ending — need a
repetition made of stretches, and that is what **015** is for.

**What it does not touch.** Nothing already composed. A demo month is born
published and never rewritten, and feature 013 promised the swimmer that her
month does not change by itself. The correction reaches what is composed from
the moment it lands.

### 015 — The composite repetition

**The order from here is his, given on 2026-12-09, hardest first.** He was told
the corrections batch is what breaks his own walk and chose this order anyway,
because the ones below lean on the one above: grouping the technique into a line
and the explanation dialog both have to read a series with stretches, so doing
them first is doing them twice.

**What it is.** Today a `Serie` is homogeneous: one distance, one zone, one
exercise. He writes repetitions made of stretches:

```
6x50 L (25 Rozando superficie + 25N)
4x50 (25A3 + 25A1)
4x50 (35N + 15A3)
```

The first is how he transfers a drill into full swimming — "esto lo utilizo
mucho en transferencia de ejercicios al nado completo". The last two are how a
parte inicial ends when it has to prepare the body for the central block, and
note that `35N + 15A3` is not a half: the split is arbitrary metres inside one
repetition.

**Why it is the largest piece on the list.** It is the only one that can break
something already delivered. It touches the entity, the parser and renderer of
002 **with their round trip**, the audit that counts metres per zone, the
generator, and the screen. Feature 002's FR-004 — his names exactly as the
Library writes them — and the notation contract are what the tests have to keep
proving.

**What it unlocks, and both are his judgements from 2026-12-09.**

- **Technique follows the pool length.** In a 50 m pool the technique is 50 m. In
  a 25 m pool it varies between `2×25` and `25`, and that applies to
  Tecnificación, Precompetitivo and above; **Iniciación may use 25s**.
- **The initial part may end on a stronger stimulus.** "Para muchas sesiones la
  parte inicial la finalizo con un estímulo más fuerte A2/A3 para preparar el
  cuerpo para la parte central y me gusta más de esta manera así que podemos
  priorizarlo así."

**What this does not assume.** His August sheet closes the initial part with a
`100 Nado Espalda continuo (A1)` and the engine does not copy that, because he
said not to: "No siempre lo hago así, no nos podemos fiar 100% de la hoja que
hay de muestra, así que me debes preguntar."

### 016 — Visual theme, second pass

**Why a second pass and not a repair.** Feature 005 built the place where colour,
type and spacing live, and the lock that forbids colour literals outside
`paleta.dart`. What it did not settle is how a screen should feel. His three
complaints on 2026-12-09: the style is not pleasant, almost everything is black
and white with too much text, and it reads saturated.

**The reference is his own other app**, *Dulce Nota*, which he showed as four
screenshots. **The screenshots are not in this repository on purpose**: they
carry real customer names and his revenue figures, and this repository is public
by his decision. What transfers is not his screens but the rules, and these are
them:

- A very light grey background. **White cards with a barely perceptible shadow**
  and ~16–20 corners. No borders.
- **One accent colour** for the primary button, the active nav pill, icons and
  links. Colour **only means** — up and down — and never decorates.
- **An icon inside a rounded square tinted at 10–15% of the accent**, with title
  and subtitle beside it. That is the row pattern, and it is what makes a list
  readable at a glance.
- **The big number is the subject**; its label small and grey above it.
- Primary button filled, secondary outlined in the same accent.
- Section titles **outside** the card, not inside it.
- Generous separation between cards, and two type sizes per screen rather than
  five.

**Two things deliberately not copied.** His green and red mean money; here colour
has to mean **zone**, and the methodology already has seven of those. And his
screenshots are a phone: the PWA also runs on a desktop, so the system has to say
what happens when there is width to spare.

**The accent is decided: it stays the blue the app already has.** He settled it
on 2026-12-09. `Paleta.marino` — `#13395E` — is the accent, and nothing about the
identity changes; what changes is how much of a screen it touches and where.
Green and red keep the one job they have, which is "improved / got worse" in
`Análisis`, and they never decorate.

That also keeps the zone ramp intact. The seven zones are already one blue ramp
from `#D8E6F0` at A1 to `#17405E` at Explosivo, so zone and accent come out of
the same family, and a session reads as one picture instead of seven colours
competing with a button.

**Two pieces of 014's reading move here**, because both are presentation and the
theme would rewrite them anyway:

- **The technique grouped into one line** with the names enumerated below, as he
  writes it: `8×50 TEC E` and then the four exercises. "Leer tantas líneas hace
  que uno abandone cuando ve tanto texto." This is done **at reading time, not in
  the generator**: collapsing the four series into one would lose the Library's
  exact names and break FR-004 of 002. The domain keeps the four, the screen
  shows one line.
- **The explanation as a dialog over the screen** instead of a drawer, "para que
  la atención se centre sólo en leer la explicación", and written in more detail,
  because some readers do not know what a term means and this is where they
  should learn it.

### 017 — The macrocycle from the generator

**What it is.** The generator only lets him ask for two weeks. It should let him
ask for the whole macrocycle and adjust its dates.

**Why it is not a repair.** Feature 009 already builds macrocycles; this opens
that capability from another door and makes phase length follow the competition
date, which the methodology already discusses and the app already proposes.
It touches `derivar_macrociclo`, the request screen and the phase durations.

### 018 — The corrections batch

Ten findings, all his. The first five come from the PWA walk of 2026-12-09, and
the first four break his own journey. The sixth is the notation, assigned here by
him while 015 was being planned. The seventh and eighth were found by the
controls while 014 was being closed. The ninth was found while writing 015, and
the tenth is the implements answer, which reaches further than the question that
produced it.

The count was wrong in this section until 016 closed: it said eight while the row
above said ten, because findings 9 and 10 were appended without the lead sentence
being rewritten. That is the same shape as the defect this batch keeps finding — a
second place to read a fact, and the first one left behind.

**His journey.**

1. **A generated plan is never saved.** `_abrirGenerado` opens it in the editor
   and nothing persists it, so it never appears in `Ver Plan` — and that is also
   why it has no delete button: the button exists and is offered only to a saved
   plan. One defect, not two. It is the fifth time this shape appears: a feature
   adds a second source of plan and the paths that only knew the first are left
   behind.
2. **Diagnosis and limitations are free text.** The catalogue already exists —
   every Library exercise carries its «error que corrige» field, with
   `indice_terminos.dart` on top — so the screen should offer a list instead of
   asking the engine to guess from prose.
3. **An accepted swimmer is missing from the `Nadadores` tab** of `Ver Plan`,
   though they appear in `Análisis`. **Diagnosed while 018 was specified, and it
   is not a filter.** Both screens run the same query; what differs is when. The
   HUB keeps every destination alive in an `IndexedStack`, and each reads its
   list once, in `initState`, with no stream and no re-read — so a destination
   visited before the change holds the old list and one opened afterwards does
   not. It is every kept-alive list, not one tab's filter.
4. **The coach's Home does not alert on a new join request.**

**The swimmer's journey.**

5. **The gate says the coach must complete her category when the category is
   already set.** It requires category **and** target event; sign-up stores the
   category and not the event, and the message blames both. **And the gate is
   circular**, found while 018 was specified: the screen it guards asks her, as
   its own first two questions, the target style and the target event. It refuses
   her entry to the screen that would fill the field it is waiting for, and
   blames the coach for it. **He settled it on 2026-12-09**: a complete profile
   is name and category, and both the event and the style belong to the request
   she answers.

**The notation**, found while planning 015 and assigned here by him on
2026-12-09.

6. **The glossary must accept his synonyms.** He writes *"Rozando superficie"*;
   the Library spells that exercise `ROZAR SUPERFICIE`. FR-004 of feature 002
   requires the Library's own spelling to be preserved, and that stays — what
   changes is that the glossary should **recognise** his inflection and resolve
   it to the Library entry, rather than failing to match it. He decided this on
   2026-12-09: *"El glosario debe aceptar los sinónimos."*

   It travels with a second finding that makes it worse: **an exercise absent
   from the Library is dropped in silence when written in mixed case**, and
   reported only when written in capitals. The suspicious-word check at
   `analizador.dart:565` only considers tokens that are entirely uppercase. So
   today a near-miss spelling of a real exercise does not produce a correction
   and does not produce a warning either — the drill simply vanishes from the
   session. Synonyms fix the match; this fixes the silence, and neither is worth
   doing without the other.

**The demo month**, found by the controls while 014 was being closed, and
assigned here by him on 2026-12-09.

7. **Two of the three demo proposals are the same month** in Iniciación and
   Tecnificación, series for series. It was invisible because the control
   compared labels: the technical objective carried the accentuated component
   inside it, so three identical plans with three different sentences passed as
   three.
8. **The accentuated component names the microcycle and changes nothing that is
   swum.** Without ATR the zone split does not move with it.

Both are honesty defects before they are anything else: offering a choice between
three that train the same is the invented scarcity principle VI forbids. They are
measured where they happen — `tres_propuestas_test.dart` and
`determinista_test.dart` — each with a note saying what to raise the day they
differ.

9. **`ordenDeZonas` duplicates the `Zona` enum's own declaration order.** The
   list in `lib/dominio/generacion/reparto.dart` repeats, by hand, the order in
   which `lib/dominio/metodologia/zonas.dart` declares its seven zones. Today
   the two agree exactly. Reordering or inserting a zone in the enum would make
   them diverge with nothing failing, and the readers that compare hardness —
   rest suggestion, the strong ending, the softest zone of a part — would
   quietly disagree with the readers that use the enum's index. Found while
   writing feature 015's `N` resolution, which uses the enum's order directly
   because importing the generation layer into the entities would be backwards.

10. **The generator never writes an implement, and he uses them heavily.** Asked
    on 2026-12-09 whether a stretch carries implements, he answered about where
    implements go instead, and the answer reaches much further than the
    question: *«Implementos se utilizan mucho: En ejercicios de solo patada el
    90% de las veces es con aletas, lo mismo en ejercicios de solo brazada y lo
    demás se distribuye en el bloque central.»* Every generated session today
    carries zero implements — `generador.dart` never sets the field; the only two
    places that touch it copy what was already there.

    **What blocks it is data, not code, and the first step is his.** The Library
    has no field saying whether an exercise is kick-only or arm-only, and the
    name cannot stand in — measured while 018 was specified: seven exercises
    carry "PATADA" in the name, but `CLAVADO + SUB + 6 BRAZADAS` is not an arm
    drill and `BRAZADA CORTA – CODOS JUNTOS` is full swimming with a short
    stroke. Matching on names would both invent and miss. The generator writes
    only `Modificador.recuperacion`, so there is nothing to deduce the family
    from either. Classifying the **seventy** exercises is the coach's judgement
    that principle IV reserves for him.

    **He settled the rest on 2026-12-09, and the 90% stopped being a
    percentage**: fins on kick-only work except breaststroke kick, where the fin
    fights the kick; paddles on arm-only work, because his "lo mismo" was the
    pattern and not the implement; and nothing automatic in the central block —
    fins, paddles, small paddles, pull buoy and snorkel belong there, fins
    included even in full stroke, and he places them himself. So the rule is
    deterministic by construction, reading his classification and the style.

    Not folded into feature 015: implements live at series level and the
    composite repetition does not touch them. Recorded here so it is not lost.

**What building it found, 2026-12-12.** Nine of the ten are closed. What follows
is what measurement added to the descriptions above, kept because the
descriptions were written from the walk and the code had more to say.

- **Finding 3 had a third stale list that nobody had named**, found by probing
  `lib/` rather than by reading the walk: `planes_del_entrenador.dart:94` caches
  `List<Nadador>` for the filter chips of the Planes tab. So after accepting a
  swimmer he could not filter his plans by her either. And the mechanism to fix
  it already existed and was half-wired: feature 012 built
  `_vecesQueCambioLaComunidad`, spent it on `Análisis` alone, and wrote **no test
  mentioning it**. That is why seven features passed.
- **Finding 5 was two definitions, not one circular gate.** `_fichaCompleta`
  demanded category and event; `Nadador.faltas` demanded name, category and
  style. The same profile was complete for him and incomplete for her depending
  on who asked. And the justification written into `faltas` — «sin él no se
  puede validar la distribución de estilos» — was false: the criterion reads
  `plan.estiloObjetivo`, which comes from the request.
- **Finding 6 was two defects seen as one**, and removing the uppercase filter
  outright over-reported on his own corpus — `continuo` and `c/brazo` began
  being flagged as absent from the Library. The filter was a vocabulary in
  disguise. What replaced it does not look at how he types.
- **Finding 8 is a trap, not a defect.** The hand-written order and the enum
  agree today, exactly. Counted properly it had 37 uses across twelve files, not
  ten; removing it made nine files stop importing `reparto.dart` altogether.
- **Finding 10's design changed on his word of 2026-12-12**: his marks are the
  implement, not a family to derive one from. 31 with fins, 3 with paddles, 36
  with none, decided one by one. He applied his own breaststroke exception by
  hand — `FLECHA` carries fins in three styles and nothing in breaststroke — so
  no code deduces it.
- **Finding 7 is the one left open**, and on purpose: making the accented
  component move what is swum means deciding what each of Técnica, Economía de
  nado and Base aeróbica changes, and principles I and IV reserve that for him.
  Asked, not guessed.

**Two things found while building that are NOT among the ten**, recorded here
rather than fixed, because both are his to decide:

- **`PriorizacionEstilos` has no row for backstroke.** It declares freestyle,
  breaststroke and butterfly; backstroke appears only as a complementary style.
  So a swimmer whose target is backstroke gets a plan the audit refuses to
  approve, with a message about a missing prioritisation. Section 13 is his, and
  inventing a row would be software deciding methodology.
- **`continuo` and `c/brazo` are his and the glossary does not know them.** They
  were being dropped in silence before this feature and now pass in silence
  deliberately, because the series that carry them declare a style. Whether they
  belong in the glossary is his vocabulary.

**Three more that the PWA walk of 2026-12-12 found**, none of them among the
ten and none fixed here. The walk itself is in
`docs/recorridos/2026-12-12-la-tanda-de-correcciones.md`.

- **Asking to join a community is not visible until the screen is reloaded.**
  The request is written — verified in Firestore, state `esperando` — but
  `Ajustes` → `Con quién entrenas` keeps saying she is with no coach and keeps
  offering the same button. The cause is not that screen: `UnAjuste.abrir`
  builds its `child` **once**, when the row is tapped, so no settings
  sub-screen rebuilds while it is open. The hub does its part correctly. This is
  the **ninth** occurrence of the shape this whole feature is about, and the
  first one in a screen 018 never touched.
- **Categories seeded without their accent do not decode.**
  `Categoria.porNombre` compares against `categoria.nombre.toLowerCase()`, so
  it wants `iniciación` and `tecnificación` **with the accent**;
  `sembrar-emulador.js` writes them without one and they come back `null`.
  `precompetitivo` works by luck. Since US3 the category is the only thing that
  closes the gate, so every seeded Iniciación and Tecnificación swimmer reads as
  having no category. Two sides: the seed writes a form the app itself never
  writes, and `porNombre` tolerates neither a missing accent nor the enum's own
  `name` — `Estilo.porNombre` has an equivalence table and `Categoria` has none.
- **With the server unreachable, a signed-in coach is shown the sign-up
  wizard.** Stopping the emulators and reloading gives «Paso 1 de 6 — ¿Cómo te
  llamas?», blank. **The decision not to let him through is deliberate and
  argued in `puerta_del_perfil.dart`** — letting through assumes the profile is
  complete, and that is the assumption that would skip a minor's consent — so
  the decision stands. What is missing is one line saying it could not be read,
  so «there is no profile» and «it could not be read» stop looking alike. It is
  the distinction the Home learned in US2.

**The quickstart needs two corrections**, both found by walking it: V1 step 6
promises a refusal «with the reason the repository gives», but the control is
not offered at all (H12), so there is no reason to read; and V2 step 7 asks for
the emulators to be stopped and the Home reloaded, which cannot happen, because
with them stopped the Home is never reached.

**Five more from the Pixel 7 walk of 2026-12-12**, on the `Pixel_7` AVD against
the same emulators. V1, V2, V4, V6 and V8 behaved exactly as on the web, and the
016 theme reads well on a phone. These are the things only a narrow screen shows:

- **The sub-tab strips scroll sideways and nothing says so.** Opening `Generar`
  on a phone shows `Generador | Editor | Solicitudes` and **no «Demostración»**.
  It is reachable by dragging, but there is no arrow, fade or clipped edge to
  suggest it, and dragging pushes the selected segment off-screen so you cannot
  tell which tab you are on. It happens three times: `Generar`'s four segments,
  `Sesión 1 | 2 | 3`, and arriving from «Verlas», where the selected
  «Solicitudes» is clipped against the edge. **What it costs: confirming the demo
  month's structures lives in that fourth tab**, and principle IV reserves that
  act for him. From a phone it is not there.
- **Floating buttons cover content.** «Generar la semana» covers the right half
  of the «Lesiones o limitaciones» field and its helper text; «Nuevo perfil»
  covers a swimmer's row; and «Generar la semana» paints **over the catalogue
  dialog's modal scrim**. At 800 px on the web there was room and none of it
  showed.
- **The waiting-request count is read at load, not live.** Measured both ways:
  with the app open the request arrived and the Home said nothing; restarting the
  app, the notice appeared. `_contarLosIngresos()` runs in `_cargar` and after
  resolving one, and nowhere else. This does not contradict US2 — what US2 fixed
  is that the notice exists and that accepting wakes every list — but the
  quickstart implies it is announced as it arrives.
- **An unhandled `INVALID_REFRESH_TOKEN` at start.** The stored session pointed
  at a user the auth emulator no longer had (re-seeding changes uids) and it came
  out as an `Unhandled Exception` in the log. The app recovers to the sign-in
  screen on its own, so nothing looks broken, but it is an uncaught exception
  rather than a handled failure. The same shape would occur with an account
  deleted server-side.
- **The composite repetition carries the implement onto its plain half.** A
  generated `2x50` whose tramos are `[25 m FLECHA (Libre), 25 m plain swimming]`
  carries `[aletas]` for the whole series: feature 015 splits the series into
  tramos and copies `serie.implementos` unchanged (`generador.dart:657`), so the
  exercise moves into a tramo and the implement stays on everything. It is
  defensible — nobody takes fins off mid-repetition — but **nobody decided it**:
  015 built the transform, 018 added the fact, and the transform carries it
  without asking whether it still applies. With paddles and a sprint stretch the
  question weighs more. **This is a third question for the coach**, alongside the
  five General exercises and the modifier-made kick series.

**What the Pixel 7 walk did not test**: the phone's soft keyboard. Text was
injected with `adb input text`, which does not open it, so whether the editor
survives the keyboard without covering the field **is unmeasured**.

**Two more from the first Hosting deploy, 2026-12-12.** The app was built with
`flutter build web --release` and deployed with `firebase deploy --only hosting`
to https://swimming-app-ab45f.web.app. The deploy itself is correct: 43 files,
the SPA rewrite answers a made-up deep path with `index.html`, the security
headers (`X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`,
`Referrer-Policy: same-origin`) and the `no-cache` rules are all served, the
sign-in screen renders and the console is clean. What is **not** right is that
it is not a PWA yet:

- **No service worker registers, so there is no offline and no install
  prompt.** `navigator.serviceWorker.getRegistrations()` comes back empty after
  a full load and a reload, and `caches.keys()` is empty too. The file is
  served — `/flutter_service_worker.js` answers 200 — but nothing registers it:
  Flutter's own service worker is deprecated (the generated
  `flutter_bootstrap.js` says so in a comment beside `serviceWorkerVersion`)
  and this Flutter version no longer registers it by default.

  **Why it matters here specifically.** Features 003 and 011 promise that what
  she writes at the poolside is kept on the phone and goes out when there is
  signal, and the swimmer's screen says so in those words. With no service
  worker that promise is **half kept on the web**: the data she already typed
  survives, because it is in local storage, but **she cannot open the app at
  all without signal**, so she never reaches the screen that holds it. On the
  Android build this does not apply.

  Deciding what to do is not mechanical, because the built-in one is on its way
  out: either register it anyway while it exists, or write a small one of our
  own. That is a decision, not a fix.

- **The web shell and the manifest are the stock Flutter template.**
  `web/manifest.json` says `"name": "natacion_app"`, `"short_name":
  "natacion_app"` and `"description": "A new Flutter project."`;
  `web/index.html` carries `<title>natacion_app</title>`, `<meta
  name="description" content="A new Flutter project.">` and
  `apple-mobile-web-app-title: natacion_app`. The app sets its real title at
  runtime — the tab reads «Planificación de natación» once it boots — but the
  first paint, the installed icon's label on a phone and the iOS home-screen
  name all read `natacion_app`.

  Left as found on purpose: it is user-visible text and the name the app
  installs under is his to choose, not something to decide while deploying.


### 019 — Video

**What 012 hands it.** "Who may watch a swimmer's video" was a question with no
place to get an answer; now it has one. A video belongs to a swimmer, a swimmer
belongs to at most one community, and `esDeMiComunidad()` in
`firebase/firestore.rules` is the single predicate that answers it — the same
one the six tightened collections already use, so video does not invent a
seventh way of asking.

Three things 012 settled that video would otherwise have had to settle itself:
**membership lives in one place**, so revoking it cuts access to the video in
the next query rather than requiring a sweep; **a query is proved by its
filters**, so the listing of a swimmer's videos has to carry her id, the way
the other six now do; and **the consent gate composes rather than being
replaced** — `Alcance.video` still decides whether the file may exist at all,
and membership decides only who may watch one that may.

Feature 010 shaped it and refused to build it, by the coach's decision on Q1:
the request already carries a `video` field, the server carries the gate in
front of it, and neither is reachable. The constructor refuses a non-null video,
the rule refuses a create that carries the key, and the interface never mentions
it — a test over every file in `lib/ui` keeps it that way.

`Alcance.video` has been modelled since feature 004 and used nowhere. That was
the point: the comment feature 004 left beside the consent scopes says that
discovering later that video needs a scope of its own would mean asking every
family again.

**The sentence that used to stand here was half wrong, and measuring found it
before the spec was written.** It said this feature "removes two refusals and
activates a scope that is already consented; it does not go back to the
families." The scope was never consented by anybody. `emitirSolicitud` falls
back to `['datosDeEntrenamiento']` when given no scopes, and the only place in
the app that ever asked for consent passed none — so every live consent covers
training data and nothing else.

So this feature does go back to the families, for the missing scope only. What
004 bought is narrower than the old sentence claimed and is exactly what held:
adding `video` to an existing consent does not reissue the training-data grant
or invalidate anything, and the original date survives untouched. 004's comment
warned about having to ask for **everything** again. That is what was avoided.
Asking for the new one could not be.

There were three refusals named here, and there turned out to be **five**: the
constructor, the Firestore rule and the UI lock, plus copies in the in-memory
repository and in the test double that imitates the server. Finding them one
failing test at a time is the expensive part, and the next feature in this area
should know they were spread.

**It now also carries a price.** Basic includes one feedback video a month and
Premium three, so what this feature builds is not a file upload — it is the
unit the subscription sells. The count that does not roll over at the end of a
month is a rule about a month, and it belongs with 020.

**Decided on 2026-12-22, by the coach.** She uploads and he answers at the
pool: 010's "there is no written answer" stands, no reply channel is built, and
what 020 will count is an upload of hers that he watched. One retention period,
the same for every swimmer, in one place in code — which is also what keeps
this project free of its first scheduled job, since a single period lets the
bucket destroy by age. And deleting **destroys**; 027's decision to set the
demo month aside stands for the month and is a different thing.

One thing here is the spec's reading rather than his answer, and is labelled as
such wherever it appears: that revoking the scope destroys videos already
stored, not only stops new ones. He answered about deleting and was never asked
about revoking. Overturning it is one call in one place.

**Done.** Expiry closes in the Storage rule by comparing `terminaEn` with the
request time — true the instant it passes, with nothing running — and the
bucket's lifecycle rule destroys by age. Deletion on request, on revocation and
through `suprimirMisDatos` all go through one function, because two deletion
paths that do not know about each other is this project's recurring defect in
its most expensive form.

Two things live outside this repository and no test can reach either: the
bucket lifecycle rule, which must match the period in code, and the IAM grant
that lets Storage rules read Firestore, without which every video request fails
in production while the suite passes green. Both are written down in
`docs/metodologia/2026-12-22-lo-que-vive-fuera-del-repo.md`, and the code-side
guard says in its own failure message that it cannot check them.

### 020 — Subscription and payment

**What it is not: a gateway integration.** A gateway tokenises a card and
charges it, and that is the last and smallest part of this. Everything
principle VI requires is this feature's own work: the free limit and the prices
in **one** place in code, the price shown whole before any payment detail is
asked, a warning before every renewal, and cancelling in no more taps than
subscribing. None of that arrives with an SDK.

**Who pays, and the shape that follows.** The families pay, directly, by the
coach's decision. Most swimmers are minors, so the payer is a guardian — and a
guardian has no account, which feature 004 settled once already: `canjear` is
public precisely because the person consenting is not a user. The subscription
takes that same shape. It is a reuse, not an invention.

**What must not happen when a subscription lapses: `comunidadId` must not
change.** Ejecting her would stop the coach reading her and would make her own
screen say she is no longer in the community, with a date — and nobody removed
her. Lapsing stops the delivery of new plans and nothing else. It is the least
destructive reading of principle VI and the only honest one, and it keeps 012's
boundary untouched.

What it still has to decide: what a lapsed account may still see of a plan it
paid for, whether a tier change takes effect at once or at renewal, and what
happens to an unused video at the end of a month in which the swimmer was
charged.

### 021 — The virtual meeting

Premium's live half, and the only thing on either tier that consumes a fixed
hour of the coach's week. One a month, so this is a calendar with a single slot
and a hold on it, not a scheduling product.

**What the meeting is for**, in the coach's words: to talk the plan through, to
answer what the training raised, and to spend some time with the athlete. That
last part is why it cannot be replaced by a longer video — the tier sells the
interaction, not the minutes.

It is sized by one person's week rather than by operations per day. A tier that
can be sold without bound and delivered only in person has to be capped, and the
cap belongs in the same single source of truth as the prices.

> **Corrected 2026-12-24, measured during 021.** This paragraph credited the
> sizing to principle VIII, "for reads". **Principle VIII is Internal Load
> Control and none of the eight principles mentions reads at all.** The real
> anchor is principle VI, which requires that a cap be *real* — and the measuring
> that found this also found that the cap already is real and enforced
> server-side, while nothing showed it to a family before payment. Left visible
> rather than quietly rewritten: a wrong attribution that reads plausibly is how
> a later feature inherits the wrong reason.

### 022 — The in-person session

A single paid booking, not a subscription, priced from $80.000 COP upward by
travel.

**It needs less code than anything else on this list**, and it can run outside
the app entirely until there is demand for it: the coach quotes the trip and a
payment link settles it. It is recorded here so it is not forgotten, not
because it is next.
> **Corrected 2026-12-24, measured while building it.** The sentence above is
> **wrong**, and it was wrong for a reason worth keeping: nobody had asked what
> the booking screen would be. D1's answer — a calendar with free hours, like
> booking a doctor — put it ahead of 021's reservation path and **in one respect
> larger**, because 021 offers a flat list while this needs a calendar, a hold
> between organising and paying, a quote per trip, and a reschedule count. What
> it actually took: **68 tasks, 103 new Dart tests, 41 new Firestore rules and 9
> new function tests**, against 021's 52 tasks.
>
> The "it can run outside the app" half was never tested, because D0 answered the
> other way: pay inside the app. **That makes this the project's first real
> charge.**
>
> Left visible rather than rewritten, for the same reason as the principle VIII
> correction above: a sizing claim that reads plausibly is how a later feature
> inherits a schedule nobody measured.


## Changing this file

The order is the coach's to change. Moving a feature changes what later specs can
assume, so the change belongs in a commit of its own, not inside a feature's work.

## What 017 found and did not fix

The walk of 2026-12-15 turned up three things. Two belong to 017 and are small;
the third belongs to the derivation and is not 017's to touch.

**1. ~~An incomplete record is discovered after asking, not before.~~ RESOLVED IN 023, and it was not what it looked like.** The swimmer whose record looked incomplete — Lucía Mesa — **had** her category all along. The app could not read it: the onboarding wrote the enum name and the reader looked for the display name, so three of five categories came back null. What was reported here as the gate working correctly on a deliberately incomplete record was that bug, seen and misfiled. Fixed in 023 US2. The original text follows.

**1. An incomplete record is discovered after asking, not before.** Asking for a
macrocycle for a swimmer with no category walks all the way to the structure
screen and only there says «Falta la categoría: sin ella no se puede validar el
volumen». The refusal is right — a macrocycle is not derived for someone the
coach has not modelled — but the «¿Para quién?» list offers her like any other.
The check can be made when the list is painted. **017's own**, because the door
is new.

**2. The floating button covers a name in the swimmer list.** With someone
picked, «Pedir el macrociclo» is drawn over a row and hides the surname. Same
family as the three places 018 found. **017's own**, because the list is new.

**3. ~~A week of a macrocycle produces no session and nothing says so.~~ RESOLVED IN PR 43, and the case it described does not reproduce.** At fourteen weeks exactly the blocks come out 56/28/14 — multiples of seven — so the truncation never bites and the derivation produces **14 microcycles and 42 sessions**. His structure must have been something else. Where it did bite, measured by sweeping spans from 56 to 180 days: **107 of the 125**, every span that is not a multiple of seven, because accumulation keeps the remainder. **Both halves are closed**: a remainder becomes its own microcycle when it holds enough marked days for the frequency, and the derivation's warnings now ride on `MacrocicloGuardado` so the review screen explains what it absorbed. **FR-014 still says «hasta»**, and should: a remainder below the frequency is still absorbed on purpose, so the ceiling and the outcome can still differ by design rather than by accident. **The threshold the coach first chose could not work, and measuring is what said so** — four calendar days do not guarantee three marked days, and the derivation refused outright at 60 days; it is measured in marked days instead, with no figure to guess. The original text follows.

**3. A week of a macrocycle produces no session and nothing says so.** A
14-week structure with three marked days yields **13 microcycles and 39
sessions** where the arithmetic says 14 and 42; the first block gives 21 where
it should give 24. The reason stays inside the derivation's own warnings and
the review screen does not raise it. This is why FR-014 says «hasta 42» rather
than a flat figure: an exact promise that does not come true is worse than no
promise. **Not 017's** — the derivation is 009's — and it wants a decision of
its own: either the derivation stops losing the week, or it says out loud which
week it dropped and why.

**And one thing that was tested but not walked**: a style the priority table
does not cover (backstroke) warns before deriving. Measured in both directions
in the tests; no seeded swimmer swims backstroke, so no walk.

## What is measured and still open, as of 2026-12-24

**These lived only in a chat until now, which is the thing this file's own opening
says cannot happen.** Each is measured, not suspected, and each says how.

**1. A block of ten weeks cannot be derived at all.** From 111 days the derivation
refuses, and **not for days**: it answers «El escalón de la semana 1 saca el
volumen del rango de Precompetitivo (1800-2200 m por sesión). El motor no recorta:
una semana recortada deja de ser la que la regla pidió.» **It was already true
before PR 43** — 112 days is 70, ten weeks exactly — and measured by stashing that
change and re-running the same sweep; the fix moved the edge one day earlier,
because 111 goes from nine weeks to ten. **This is larger than either defect PR 43
closed**, because it is not a lost week but a macrocycle that cannot be built: a
coach picking a competition date fifteen or more weeks out gets a refusal. The lock
in `la_semana_que_se_pierde_test.dart` stops at 110 days and says why, so nothing
here is silently green. **Not the derivation's week-splitting** — that is now
correct — but the volume ramp's first step, which is 009's.

**2. ~~No coach screen enrols a swimmer.~~ Built, in review (PR 46).** The four
decisions were answered on 2026-12-25 and 028 is 65 of 65 tasks, **not merged**.
What measuring added to the original entry is the part worth keeping: the missing
direction was not only a screen. **FR-013 of feature 012 was merged and the rules
made it impossible** — the `create` on `nadadores` required the profile *not* to
carry `comunidadId`, membership **is** `comunidadId`, and his list queries that
field, so a profile he created was **guaranteed by rule to be invisible to him**.
The one test covering it wrote `{ nombre: 'Ana' }` without the field and asserted
it passed, and every test needing a swimmer of his seeded membership through the
**admin** SDK, which does not go through rules. **In the whole suite no client had
ever attached a membership.** Its row above has the rest.

**3. 021's two screens are still unchecked** for overflow, dark mode and 200% font.
This is no longer an open question: 021 reported it NOT MEASURED because the screen
bank did not supply its callbacks, and **022 fixed that instrument** — finding two
real defects in its own screens as soon as it did, neither of which any unit test
could see. So this is a known gap with a known fix: add 021's two screens to the
bank the way 022 added its four.

**4. The paid half of 022 has no client end, and neither does reading the
appointment back.** Measured on 2026-12-24 by walking it: the booking holds the
hour and stops. Nothing creates a payment request carrying the hour, nothing in
`lib/` calls `iniciarElPago` for an appointment, and `confirmarLaCita` has no
caller at all. `miCita` is read by a screen and set by nobody, and the port has
no member that reads a swimmer's appointment. **The server half is built and
correct** — it takes the amount from the hour's document by token, never from the
input — so this is 019b's shape: one end, with that end's tests green. Declared
above as **029**.

**5. The walk of 2026-12-24 is worth reading for its method, not only its
findings.** It ran twice: six findings on the first pass, **four more on the
re-walk that checked the fixes**, three of those hidden behind the first. Eight of
the ten are fixed in that branch. The one that spans two features: the app wrote
the **ficha** id where the rule compares `request.auth.uid`, so the family's
booking button was dead in both 021 and 022 — and every test of both features
passed the uid in the slot where the app passes the ficha id, which is why 4175
tests and 410 rules tests were green over two dead features. The lock now uses two
genuinely different values.

**And one thing that is closed and was never written here**: the consent link lost
its token when it arrived inside the fragment, so a guardian clicking a PWA-shaped
link was told the link did not work — indistinguishable from a genuinely expired
one, because the three reasons are deliberately not told apart. Found by 020's
first payment-link test, which documented it and left it alone as merged code.
Fixed in PR 43.

---

## What 023 sorted out of itself

He walked the deployed PWA from his phone on 2026-12-16 and reported twelve
findings, written up with his own words first in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`. **Six were
taken into 023 and are fixed.** The other six are declared below as features 024
to 027, with the reasoning for how they were grouped.

Three things this section used to say stopped being true the same day it was
written, and are corrected rather than left standing: the features now exist,
finding 2 **is** measured — it is presentation and not arithmetic, which is what
put it with finding 1 — and findings 3 and 12 became two features rather than one
later batch, for the reason given below.

## 024 to 027 — why the walk of 2026-12-16 became four features and not one

He walked the deployed PWA from his phone on 2026-12-16 and reported twelve
findings, in his own words in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`. Six were taken
into 023 and are fixed. The other six became these four features, and he asked
whether they could be one.

**They could not, and the reason is not size.** Three of them answer questions of
different kinds, and one answers a question the constitution has already
answered.

**024 groups three findings that are one walk.** Findings 10, 11 and 5 are the
same journey stopped in three places — starting a macrocycle, signing what the
generator produced, answering a plan a swimmer requested — and all three end with
him acting on a macrocycle he cannot see. They also live in the same screens, so
splitting them would put three branches on the same widgets. **This is the most
important of the four**: a signature over invisible content is worse than a
signature that was not being saved, because the one that was not saved announced
itself the next morning and this one never does.

**025 groups two findings that are one object.** Findings 1 and 2 are the session
as it is read: what its words mean, and how its repetitions are printed. That
they belong together was **established by measurement, not by resemblance**. The
roadmap required finding 2 to be measured first, because a disagreement between a
part's total and the sum of its series would have meant broken arithmetic
underneath and a different feature entirely. It was measured — an Iniciación
session's initial part reports 250 m and contains exactly `1x100 + 2x25 + 2x25 +
2x25` — and it agrees. So finding 2 is presentation, like finding 1, and nothing
under it needs touching.

**026 is one finding and stays its own feature.** It is a day's work: Análisis
leading with today's session rather than the oldest. It is separate because 027
carries a decision that may take longer than the work, and one PR per feature
means a PR stays open until its feature is complete. Bundling would hold a day's
fix hostage to a constitutional question. Its own small trap is recorded in its
spec: «orden invertido» and «la de hoy o la próxima» are different instructions,
and a plain reversal satisfies the first while failing the second.

**027 is one finding with a question above it.** He wrote that joining a community
should «limpiar la interfaz de los datos de demostración». The constitution says
generated demo content becomes read-only at the end of the month, «igual que al
vencer una suscripción», and principle VI reads expiry as the least destructive
option: not deleted, not held hostage. Principle V makes her training record hers.
So the spec is written for *setting aside* rather than deleting, and that is
governance rather than a judgement call. **If he wants deletion, that is an
amendment, and it comes before a revision of the spec, not inside it.**

### What is not in any of them

The derivation's missing week — a 14-week structure yielding 13 microcycles and
39 sessions where the arithmetic says 14 and 42 — is still 009's and still wants
a decision of its own. It is why FR-014 of feature 017 says «hasta 42» instead of
a flat figure.

And one divergence 023 found and recorded without deciding: the client and the
server do not answer «is this person an adult?» the same way. `edad.dart` prefers
the date of birth and falls back to the declaration kept for accounts created
before feature 006; the server's rule reads only the date of birth. Someone who
self-registered declaring adulthood with no date would be offered a delivery
checkbox the server refuses. **His decision**, and it is narrow — swimmers he
enrols get the date from 023's US3.
