# feat(023): the second corrections batch

Eight findings from the coach's own walk of 2026-12-15, written down in his
words first in `docs/recorridos/2026-12-15-los-nueve-hallazgos-del-entrenador.md`.
The ninth was fixed inside feature 017 as A4.

## What was wrong, and what it cost him

**His signature never landed.** Approving from «Ver Planes» or from the
generator changed nothing: the screen approved in memory, told him the plan was
«aprobado … Queda bloqueado contra edición», and wrote nothing. He came back the
next day to a draft.

**His swimmers' categories were lost on reading.** The onboarding asked for the
category, refused to let anyone past without it, and the server stored it —
then the app could not read it back. Three of five categories came back null
and two survived by coincidence of spelling, so a swimmer with a complete
record was told her coach had to complete it.

**Every adult he enrolled was a minor.** The age rule was right and had nothing
to work with: the record he fills had nowhere to put a date of birth.

**Plans could be delivered to nobody**, and once approved there was no way to
remove them.

**Precompetitive refused 60-minute sessions**, because the minimum volume was a
blocking impediment and the pace table was half of reality.

**A swimmer could only name four deadlines**, so a competition six weeks out had
nowhere to go.

## What this branch does

| Story | Change |
|---|---|
| US1 | The approval is persisted, and the message follows the write instead of preceding it |
| US2 | Reading accepts both spellings as a migration path; the gate asks about the coach, not about the record |
| US3 | The coach's form has a date of birth, typed rather than picked |
| US4 | Delivering requires a swimmer; any plan can be deleted, with a confirmation that names what is lost |
| US5 | The volume warns instead of blocking, on the pace table he confirmed |
| US6 | She can name the exact day |
| US7 | Measured in four conditions and **not reproduced**; nothing was changed on a guess |

## Three things worth reading the diff for

**FR-010 was discharged by refuting its own hypothesis.** The spec was written
around a suspect — feature 015's composite repetition producing an audit
impediment — and required measuring rather than believing. Measured, a generated
plan approves cleanly with a composite inserted. Abandoning the hypothesis is
what found the real cause.

**Twelve negative controls were declared and twelve fired.** The sharpest is
T008: keep the snackbar, remove the write, and three storage tests fall while
**thirteen** others in the same directory keep passing — every one of them a test
that reads the screen. That is the condition that hid this for weeks, reproduced
on purpose. Feature 017 closed at seven of eleven and named the four that did
not fire; this batch has none to name.

**Deleting is not editing, and the distinction is measured.** FR-025 of feature
001 says a signed plan is not modified, and it is not ours to repeal. The
Firestore rules now allow deleting a signed plan and its sessions while still
forbidding modification, and a control that loosens the *edit* path makes three
rules tests fail — including this batch's own, falling beside feature 001's two
originals.

## What the walk found that the tests did not

Three defects, all of them introduced by this batch, all found by walking the
PWA against the emulators with every story's tests green:

1. Signing a freshly generated plan failed, because it had never been saved.
   Fixed the way feature 018's queue already did it: the draft is born before it
   is signed.
2. The deletion confirmation said «y sus **0** sesiones» of a delivered plan
   that had twelve, because the list does not load the sessions subcollection.
   The number now appears only when it is known — **a zero reassures**, which
   makes it worse than silence.
3. Deleting a delivered plan failed entirely, because the sessions are deleted
   first and their rule was still closed. The rule is now split: `create,
   update` stay closed for a signed plan, `delete` opens separately.

## Scope corrections made in the open

`sePuedeBorrar` was briefly `true` for everything, which made feature 017's
expiry test fire and its sentence was removed as instructed. **That was wrong
and both were restored.** His decision is about state; the macrocycle
restriction is referential integrity, and lifting it would have left a
macrocycle pointing at a plan that does not exist. Feature 017's T049 is still
in place, watching for the day the rest goes.

Storage and the Ley 1581 export were one function wanting opposite things.
Unifying the writer put `altoRendimiento` into what a swimmer downloads — a
programmer's identifier in place of her data. An existing test caught it.

## A correction to the 017 walk

Lucía Mesa **had** her category all along. The report that the macrocycle screen
correctly refused her on a deliberately incomplete record was this bug, seen and
misfiled.

## Phase 10 — what his own walk of the deployed PWA found

He walked the deployed app from his phone and reported twelve more findings.
Six were sorted into this batch, which is where the eight `A` tasks come from;
the rest are written up with their classification in
`docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`. The
measurements are in `research.md`. Three things are worth stating here because
they changed what the batch is.

### One defect wearing three faces, and all three are the project's own shape

A fact with two homes, or with a home nobody writes to:

- **A1, A3** (his finding 8). `listar()` reads a plan's document and not its
  sessions subcollection, and the detail screen was opened with the list's copy:
  «0 m, 0 sesiones» of a plan that has twelve. The in-memory double was
  returning whole plans, so **no UI test could see it** — the bug existed only
  against Firestore. Making the double honest cost exactly one test of 3532, and
  that test was leaning on the lie.
- **A4** (his finding 6). The plan's identifier lived in `_planId` while the
  plan that travels to be signed was built from `_planGenerado`, which kept
  none. Measured: `planId=plan-1  planRevisado.id=null`. A plan with no
  identifier is born as a draft before being signed, so every signature left one
  plan too many. In the coach's queue, the same shape produced a *new* plan and
  orphaned the one the petition already pointed at.
- **A7** (his finding 9). `PantallaPlan` takes the set of who may receive a
  plan, defaulting to empty, chosen fail-closed on purpose. **Neither route
  passed it.** The delivery dialog marked everybody as lacking consent, adult or
  child, before the server was ever asked. It does not look like a wrong value;
  it looks like a permanently closed door that looks like policy.

### A8: his finding 10 is sorted out of this batch

The task fixed the criterion before measuring. The reading is sound — records in
either spelling come back whole, `Estilo.combinado` included, which is where
US2's defect would have hidden. And a record as sign-up leaves it is missing
exactly the two fields the gate asks for: `perfil.ts` writes name, date of birth
and category, never the event or the target style. **So the gate is telling the
truth**, and finding 10 belongs with findings 5 and 11, outside this batch.

### One divergence found, recorded and not decided

The client and the server answer «is this person an adult?» differently.
`edad.dart` prefers the date of birth and falls back to
`declaraSerMayorDeEdad` for pre-006 accounts (decision D2); `esMayorDeEdad` in
`firestore.rules` reads only `fechaNacimiento`. A swimmer who self-registered
declaring adulthood with no date would be offered a checkbox the server refuses.
It is narrow, and both ways out cost something, so it is his call. What needed
no decision was done: the dialog now names **what** is missing instead of
sending him to ask a guardian who may not exist.

### Two of my own tests were measuring the wrong thing

Both were caught the same way — by removing the behaviour and watching nothing
happen. The double-tap test looked for the button by text and passed with the
lock removed, because while signing the label reads «Firmando…». The join-message
test looked for the community name anywhere on screen and passed with the
message removed, because the «Lo que pediste» card names it too.

## Verification

- `flutter analyze` — clean
- `flutter test` — **3566 passing, 1 skipped** (3479 at the branch point)
- `cd firebase; npm test` — **284 passing, 0 failing** (279 at the branch point;
  two deletion prohibitions replaced by their opposites, seven added)
- PWA walk against seeded emulators — V1 to V8 confirmed by hand, V9 not
  reproduced
- Deployed to production once, mid-batch, and verified against the live site
  rather than the log: the served `main.dart.js` matched the local build by
  checksum. **Production is behind this branch on purpose** — it still serves the
  build from before the eight added tasks, and stays there until the findings
  that are not in this batch are fixed too. His decision.
- Walks written up in `docs/recorridos/2026-12-15-la-segunda-tanda.md` and
  `docs/recorridos/2026-12-16-los-doce-hallazgos-del-entrenador.md`

**Still open, by his instruction:** the features that pick up findings 1, 2, 3,
5, 10, 11 and 12 are not created yet.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
