# Phase 0 — Research: the composite repetition

**Date**: 2026-12-09 · **Feature**: `015-composite-repetition`

Nothing here is reasoned from memory. Every claim about current behaviour was
measured by running his own three lines through the real parser and renderer
against the real Library.

## What the app does today with his three lines

A probe fed each line to `Analizador` with the real Library loaded, then rendered
the result back:

| He writes | The app stores | It renders back |
|---|---|---|
| `6x50 L (25 Rozando superficie + 25N)` | `6×50`, Libre, **zone null, no exercise** | `6×50 Nado Libre` |
| `4x50 (25A3 + 25A1)` | `4×50`, **zone A3**, 200 m | `4×50 (A3)` |
| `4x50 (35N + 15A3)` | `4×50`, **zone A3**, 200 m | `4×50 (A3)` |
| `200 N (A1)` | `1×200`, zone A1 | `200 (A1)` — correct today |

**Three measured defects, and all three are silent.**

1. **The drill disappears.** The first line comes back as plain full swimming
   with **zero pending fragments**. The exercise is not reported as ambiguous,
   not reported as missing — it is simply gone, and the coach gets no warning
   that the app did not keep what he typed.
2. **Two zones collapse into the first one.** `25A3 + 25A1` stores A3 for all
   200 m. I expected the last to win; the first does. Either way the plan now
   claims 200 m of A3 where 100 m of it is A1.
3. **The third line is wrong in the dangerous direction.** `35N + 15A3` stores
   A3 for the whole 200 m, so 140 m of easy swimming are counted as threshold
   work. A phase distribution computed from that over-reports hard volume, which
   is the kind of error that shows up in a swimmer's legs rather than on a
   screen.

This is why User Story 1 is P1 and why the feature is first in the roadmap order.
The failure mode is not a crash; it is a plan that reads plausibly and is not
what the coach wrote.

## Decision 1 — Parentheses already mean something, and the parser must tell them apart

**Finding**: `(A1)` is the established way to write a zone — the parser has a
comment at `analizador.dart:102` recording a bug where `1)` from `(A1)` was
mistaken for list numbering. So `(...)` is taken.

**Finding**: `_partirPorMasDeNivelSuperior` (`analizador.dart:177`) already
splits a line on top-level `+` while tracking parenthesis depth, so a `+` inside
parentheses is **already protected** from becoming a separate series. The
groundwork is there.

**Decision**: a parenthesis group is a stretch list when its content holds at
least one distance — a number that is not a zone abbreviation. `(A1)` has none
and stays a zone. `(25A3 + 25A1)`, `(35N + 15A3)` and
`(25 Rozar superficie + 25N)` each do.

**Rationale**: it is decidable from the content alone, needs no new punctuation
from the coach, and cannot misread any line that parses correctly today.

**Alternatives rejected**: a new delimiter such as `[...]` — he does not write
it, and feature 001's whole premise is reading his notation rather than teaching
him ours. Requiring a keyword such as `TRAMOS` — same objection, louder.

## Decision 2 — Where the stretches live

**Decision**: `Serie` gains `List<Tramo> tramos`, default empty. An empty list is
exactly the homogeneous series the app has had since feature 001, with no
behaviour change anywhere.

**Rationale**: FR-003 requires the existing form to keep working untouched, and
twelve files read `serie.zona`. An additive field leaves every one of them
correct for every series written before this feature.

**Alternatives rejected**: making `Serie` abstract with two subclasses — it
would touch every construction site and every `copiarCon` caller for no gain.
Representing a composite as several series with a "do not split" marker — that
is what the data would mean, not what a repetition is, and audit criterion 11
would have to learn to ignore the marker.

## Decision 3 — How the numbers get told the truth

**Finding**: `agregacion_plan.dart:44` reads
`acumulado[serie.zona] += serie.metros`, one zone for every metre.
`sesion.todasLasSeries` flattens the parts away, so a counter has no idea which
part a series came from.

**Decision**: `Serie` exposes one derived breakdown — the metres it contributes,
split by zone and by whether they are technical work — and `metrosPorZona`, the
technical percentage and `metrosSinZona` all read it instead of reading `.zona`
and `.metros` directly. For a series with no stretches the breakdown is a single
entry, which is today's behaviour expressed through the new path.

**Rationale**: one place to get right rather than twelve. The readers that only
*display* a zone (the zone chip, the editor's notice panel) keep reading `.zona`
and show the series' own band, which is the right thing on a label.

**Negative control this needs**: remove the per-stretch breakdown from the
aggregation and a composite must report its metres under one zone. If that test
still passes, the aggregation is not reading the breakdown.

## Decision 4 — What `N` resolves to, and when

He decided on 2026-12-09 that `N` means full swimming at the softest zone the
part carries. That raises a timing question the spec does not answer: resolved
when, since a part's softest zone is a property of the part and not of the
series?

**Finding**: counting happens over `todasLasSeries`, which has no part. Making
the count ask the part would mean rewriting the aggregation, the audit and every
other counter to walk parts — the opposite of Decision 3's one-place rule.

**Decision**: a stretch stores both facts: that it was written `N`, and the zone
that `N` resolved to when the part was built or re-read. Counting uses the stored
zone; rendering uses the `N` flag, so his line comes back as he wrote it.

**The cost, stated rather than hidden**: if a part is edited so that its softest
zone changes, a stored `N` zone is stale until the part is re-read. The editor
re-analyses a part's text as a whole, so typing anywhere in that part fixes it,
and the generator resolves at composition. The window is an edit that changes the
part's softest zone through some path that does not re-analyse the part. A test
has to cover that window rather than assume it away.

**Alternative rejected**: resolving at read time from the part — correct in
principle, and it would force every counter in the app to carry part context for
one stretch kind.

## Decision 5 — Storage

**Decision**: the stored form gains a `tramos` key. Absent means no stretches.
Reading a document written before this feature produces an empty list.

**Rationale**: FR-028 requires plans composed before this change to read, render
and audit identically, and an absent key is the only form that guarantees it
without a migration. Nothing in Firestore has to be rewritten, which also
honours feature 013's promise that a demo month does not change by itself.

## Decision 6 — Two things found on the way that are not this feature's to fix

**An exercise written in mixed case and absent from the Library is dropped in
silence.** `(25 Rozando superficie + 25N)` produced no pending fragment;
`(25 ROZANDO SUPERFICIE + 25N)` produced one. The suspicious-word check at
`analizador.dart:565` only considers tokens that are entirely uppercase. This is
a pre-existing defect of feature 002's parser, it is not caused by composites,
and it would mask exactly the errors this feature needs to surface. **FR-011
cannot be satisfied by relying on the current behaviour**, so the stretch parser
reports an unresolvable stretch itself rather than inheriting that silence.

**His example names an exercise the Library spells differently.** The Library has
`ROZAR SUPERFICIE`; he wrote *"Rozando superficie"*. FR-004 of feature 002
requires the Library's exact spelling, so the plan uses `ROZAR SUPERFICIE` and
the acceptance scenarios are corrected to match. Whether the glossary should
accept his inflection as a synonym is a question for him, not a guess to encode:
it is recorded here and raised in the report rather than decided.

## What needed no research

- **Stretch order** — written order is swum order; that is what makes a transfer
  a transfer.
- **One rest per repetition** — FR-016, and the reason the feature exists.
- **Stretches sum to the distance** — FR-002, and the probe confirms nothing in
  the parser currently checks any such thing, so the check is new code rather
  than a changed behaviour.
