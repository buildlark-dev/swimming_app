# Contract — the stretch list in the notation

**Feature**: `015-composite-repetition`

This is the interface feature 001 established: the coach types, the app reads,
the app writes back. The contract is that reading and writing are inverse. Every
row below is a test.

## Grammar

```
serie      := reps? distancia estilo? tramos? resto
tramos     := "(" tramo ( "+" tramo )+ ")"
tramo      := distancia ( zona | ejercicio | "N" )*
```

A parenthesis group is a `tramos` group **only** when its content holds at least
one distance: a number that is not a zone abbreviation. Otherwise it is a zone,
as it has been since feature 001.

`tramos` requires two or more stretches. `(50N)` inside a `4x50` is the simple
form, not a one-stretch composite.

## Reads

| Input | Series | Stretches |
|---|---|---|
| `6x50 L (25 ROZAR SUPERFICIE + 25N)` | 6×50, Libre | `25 ROZAR SUPERFICIE` · `25 N` |
| `4x50 (25A3 + 25A1)` | 4×50 | `25 A3` · `25 A1` |
| `4x50 (35N + 15A3)` | 4×50 | `35 N` · `15 A3` |
| `4x100 (25 PN + 25 BR + 50N)` | 4×100 | three stretches |
| `200 N (A1)` | 1×200, zone A1 | none — unchanged from today |
| `6x50 L (A2)` | 6×50, Libre, zone A2 | none — unchanged from today |

## Refuses, loudly

| Input | Why | What the coach sees |
|---|---|---|
| `4x50 (25A3 + 20A1)` | 45 ≠ 50 | A pending fragment naming the sum and the repetition distance |
| `4x50 (25A3 + )` | unclosed stretch | A pending fragment, never a dropped stretch (FR-011) |
| `4x50 (25 NO EXISTE + 25N)` | not in the Library | A pending fragment, whatever the capitalisation (research Decision 6) |
| `4x50 (0N + 50A1)` | zero-metre stretch | A pending fragment (invariant T1) |

**The capitalisation row is the one that matters.** Today
`(25 Rozando superficie + 25N)` is dropped in silence and
`(25 ROZANDO SUPERFICIE + 25N)` is reported. The stretch parser MUST report
both.

## Writes

| Series | Output |
|---|---|
| 6×50 Libre, `25 ROZAR SUPERFICIE` · `25 N` | `6×50 L (25 ROZAR SUPERFICIE + 25N)` |
| 4×50, `25 A3` · `25 A1` | `4×50 (25A3 + 25A1)` |
| 4×50, `35 N` · `15 A3` | `4×50 (35N + 15A3)` |
| 4×50, zone A1, no stretches | `4×50 (A1)` — unchanged from today |

A stretch written `N` renders as `N`, never as the zone it resolved to. That is
what makes the round trip his line and not ours.

## Round trip

For every row of **Reads** and **Writes**: read → render → read MUST produce an
identical series. Feature 002 already holds this contract for the homogeneous
form; this extends it, and criterion 11 is what enforces it in a real plan.

## The negative control

Feed each of his three lines to the parser with the stretch support removed. The
first MUST come back as plain full swimming with the drill gone, and the other
two MUST come back as 200 m of A3. That is what the app does today, measured on
2026-12-09, and a test that cannot reproduce it is not testing anything.
