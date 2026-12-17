# The plan can be read before it is signed

Closes findings 5, 11 and 10 of his walk of 2026-12-16 against the deployed PWA.

Three points of one route: starting a macrocycle (10), seeing what the generator
produced (11), and reviewing a requested plan before answering it (5). All three
ended the same way — he signs, or cannot start, without the thing in front of
him. One feature because they live in the same widgets; three branches touching
the same files is the conflict this project does not need.

**A signature over invisible content is worse than a signature that was not
saved.** 023 made the signature land. This one makes him know what he signed.

## What changed

**US1 — the sessions can be read before the signature.** The macrocycle review
screen grows a second expansion under each mesocycle, next to the audit that was
already there: mesocycle → microcycle → session, with the session opening
superimposed over the listing, as he asked. The plan screen gets the same from
its microcycles. Both say so when he has opened none — **and both still let him
sign** (FR-009). The notice informs; it does not take the decision away.

**US2 — a failed read stops wearing the face of an answer.** Two live defects the
spec did not know about: `if (plan != null) mesociclos.add(plan)` made a
mesocycle that failed to read **disappear**, and `if (macrociclo == null)
return;` left the button doing nothing at all. Reading the mesocycles moved into
`leerLosMesociclos`, which reports which positions failed, and the screen says
«no se pudo leer» above the ones it did read — the FR-008 distinction this
project has already paid for once.

**US3 — the queue details the plan it is asking him to approve.** The request
screen now lists its microcycles and their sessions, above the audit, each
openable before answering. **No mesocycle level**, because a plan born of a
request has `macrocicloId == null`; that narrowing is written at the end of the
spec.

**US4 — the refusal leads somewhere.** The gate is untouched and still reads the
single rule: 023 measured that sign-up writes a swimmer's name, date of birth and
category and never the target event or style, so asking for them is correct. What
was missing was an exit. The notice carries an action that collects the two
fields, saves them, and **continues into the structure** — his own sentence says
the definition happens inside the start.

## How the controls were measured

Ten controls, each removed and the named test run. **Eight fire. Two are reported
NOT MEASURED with their reason** rather than quietly ticked, and the full table is
in `research.md`.

**T040 is the one that justifies the phase.** It did not fire at first, and the
code was not why: the FR-007 assertion had been deleted along with a test file
that could not run, so a `TextField` could be dropped inside an opened session
and nothing said a word. The suite was green and a stated requirement had no
guard. A test was added and the control fires.

**T034's prediction was half wrong.** research.md predicted nothing would fall;
one test did — but it dismisses the session with a `Navigator.pop` written for a
sheet, so it measures the FR-009 notice and says nothing about position. The
finding stands, reported NOT MEASURED, and no test was weakened to force it.

**T037 did not fire for a reason already written down.** 416 tests passed with
the silent-macrocycle defect restored: `montarHub` never sets `firestore`, so
that route cannot be driven from a test. Its sibling T036 fires, because the
reading was extracted precisely so it could be measured.

## What this does not touch

Reading a plan by id (023 A1/A3). Answering an already-answered request (023 A4).
The macrocycle gate (FR-014). Deleting a mesocycle. Editing a signed plan. And
the missing week in the derivation — 12 weeks giving 11 microcycles — which
belongs to feature 009 and needs its own decision.

## Verification

- `flutter analyze` clean.
- `flutter test`: **3602 passing, 1 skipped** — up from 3566, nothing existing moved.
- Firestore rules: **284 of 284**, untouched, as expected for a feature that
  changes no rule.
- Walked by hand against the seeded emulators, all four stories, written up in
  `docs/recorridos/2026-12-16-el-plan-se-puede-leer-antes-de-firmarlo.md`. Two
  things came out of the walk that are **not** fixed here and are recorded as
  seen: a new profile that did not appear in the list, which needs measuring
  before it is called a defect, and a part whose metres do not match its series,
  which is finding 2 and already belongs to feature 025.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
