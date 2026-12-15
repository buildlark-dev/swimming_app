# Phase 1 — Contracts

**Feature**: 017, the macrocycle from the generator

This app exposes no public API. Its contracts are three: what the domain promises
the UI, what the repository promises the domain, and what the Firestore rules
promise everyone. Only the parts this feature changes are written here.

---

## 1. Domain → UI: the span, the shortfall, the leftover

### The span asked for

```
PeticionGeneracion gains: what span is being asked for
  · a handful of days   — today's behaviour, the default
  · a whole macrocycle
```

**Promise**: a request that does not say otherwise behaves exactly as it does
today. *Locked by*: the existing generator tests continue to pass untouched.

### The shortfall

```
given a competition date and today
  → how many weeks there are
  → how many weeks the phases ask for
  → whether it is short
```

**Promises**:

- It names **both numbers**, not just that something is wrong. A message saying
  only "no cabe" fails this contract.
- It is **computed, never stored** (data-model).
- It does **not** choose what to do about it. Choosing is FR-011b's prohibition.

*Locked by*: a test that asserts both numbers appear; its control removes the
statement and must fail **while the per-block Issurin warnings still pass** —
proving the two are different assertions.

### The leftover weeks

```
given a span that the ready-made shapes do not account for
  → realización keeps its cap
  → transformación keeps its cap
  → acumulación absorbs the rest
```

**Promise**: this is already true (`esqueleto_propuesto.dart:193-211`); the
contract exists so it stays true.

*Locked by*: a test that gives a span between two offered spans and asserts the
three block lengths. Its control reorders the assignments and must fail, **and
only it** — if other tests fail too, the lock is measuring something broader than
it claims.

---

## 2. Repository → domain: the in-flight read

```
RepositorioMacrociclos gains:
  the macrocycles a coach's swimmer has, DRAFTS INCLUDED
```

**Promises**:

- **One query** for what the screen needs, never one per swimmer.
- Returns drafts, which is the whole point — `deNadador` cannot.
- **Does not change `deNadador`.** Its delivered-only scope is load-bearing: the
  Firestore rule rejects any query that does not say «entregado», and widening it
  would break the swimmer's screen. Its documentation says so.

*Locked by*: a test that a draft is visible through the new method and **not**
through `deNadador`. The second half is the part that matters — without it,
nothing stops someone later satisfying this contract by widening the old method.

---

## 3. Firestore rules: who may read a draft macrocycle

```
allow read: a coach, for macrocycles of swimmers in his own community,
            delivered or not
deny:       a swimmer reading anything of another's
deny:       a swimmer reading an undelivered macrocycle, including her own
```

The last line is deliberate and is not an oversight: a draft is work the coach
has not signed, and principle IV says nothing reaches a swimmer without his
signature. A swimmer who could read her own draft would be reading an unsigned
plan.

*Locked by*: rules tests on the emulators, each with a measured negative control
— the control loosens the rule and the denial test must fail.

---

## 4. UI → UI: what does not change

Contracts kept by **not** doing things. Each gets a lock, because a promise
nobody tests is a sentence.

| Promise | Lock |
|---|---|
| The `Generar` strip keeps **four** segments | a test counting them; the fifth would be clipped on a Pixel 7 (research §5) |
| The structure screen is **entered**, not forked | a test that both doors reach the same screen type |
| **One** confirmation, from either door | a test counting confirmations on the generator's path and finding the same number as the other door's |
| Nothing derives before confirming | a test that backing out leaves the repositories untouched |
| What is derived is born `borrador` and marked with how | a test on the new door's output, not a reading of the code |
