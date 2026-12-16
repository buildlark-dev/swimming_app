# Contracts — the second corrections batch

This batch exposes no new interface. It changes the terms of four that exist,
and one of those terms lives in a Firestore rule rather than in Dart.

## 1. Reading a swimmer record

**Before**: a category written in the enum spelling reads back as absent.
**After**: both spellings read back as the category.
**Verified by**: a round trip over **all five** categories. Two survive today
by a coincidence of spelling, so one case proves nothing.

## 2. Requesting a plan, as a swimmer

**Before**: anybody with a record may send one.
**After**: only somebody who belongs to a community may; everybody else is
told no coach is reading yet.
**Not a payment question**: principle VI says a lapsed subscription does not
end a membership, so the condition is belonging, not paying.

## 3. Approving a plan

**Before**: `PantallaPlan` approves in memory, says the plan is approved and
locked, and writes nothing.
**After**: approval is persisted, from every screen that offers it; refusal is
shown with its reason.
**The contract has two halves and the second is the one that was missing**: a
screen that claims success must have landed it.

## 4. Delivering and deleting a plan

**Delivery** gains a precondition: a swimmer.
**Deletion** loses one: any state, with the cost stated first.

### The rule, which is the real contract here

`firestore.rules` today:

```
allow delete: if esEntrenador() && !planExistenteEsInmutable();
```

An approved or published plan cannot be deleted, so the client cannot satisfy
FR-012 by itself. The rule has to allow **deleting** a signed plan while
continuing to forbid **editing** one — feature 001's FR-025 is not ours to
repeal, and a change that merely dropped the condition would repeal it
silently.

**This is the only part of this batch that touches security**, established by
reading the rule. It needs its own tests in `firebase/test/`, and the existing
279 stay green.

## 5. Estimating whether a session fits

**Before**: a blocking impediment when the category's minimum volume does not
fit the declared minutes.
**After**: a warning that says how much volume does fit, and lets him proceed;
the plan records that he was told.
**Paces**: his five confirmed values, and the pool length at 2% — both declared
as assumptions of ours, in the one place they already live.
