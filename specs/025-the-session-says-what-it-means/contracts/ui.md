# UI contract — 025

Widget keys are a contract. Tasks and tests use these literals; nobody invents a
different one.

## The grouped line

| Key | Where | Holds |
|---|---|---|
| `linea-de-parte-$tipo-$i` | each line of a part, `$tipo` being inicial/central/cierre | the notation and, for a run, the shares |

**Why the line gets a key at all.** Today it has none, and the test that would
have caught the false count could not have been written without one: asserting
on the whole part's text cannot tell which line said what. The key is what lets
a test hold one line's stated repetitions against that same line's metres.

### What the line reads

For a run of one — **unchanged, byte for byte**:

```text
4×25 FLECHA (A1)
```

For a run of several, his form:

```text
6×25 TEC L (A1)
2: O. KICK  2: TEC L  2: BAND
```

- The count is the **combined** one. Three series of `2×25` give six.
- `×` is the multiplication sign, not the letter x, and the line is rendered
  through the 002's `Renderizador` into a `SelectableText`, so tests that look
  for it need `findRichText` where they search by text at all. **Prefer the key.**
- The share before each name is that series' own repetitions.
- The second line stays one string inside the same `SelectableText`: two stacked
  selectable texts are two touch targets and the 016 already rejected that.

## Asking what a word means

| Key | Where | Holds |
|---|---|---|
| `que-significa-$termino` | beside a term in a session | the way to ask |
| `significado-de-$termino` | the answer, overlaid | the meaning, or that it is not explained yet |
| `sin-significado-$termino` | inside the answer | the honest refusal, naming the term |

**For both readers.** No key here is conditioned on `paraElEntrenador`; the
three pieces that are the swimmer's stay the swimmer's and this is not one of
them. A test must open a session **from the coach's side** and find
`que-significa-…`, or the claim is only true in the code.

**Dismissing returns to the same place** (FR-010), which is the behaviour the
024 already established for a session opened over a listing.

## The coach's list of unexplained words

| Key | Where | Holds |
|---|---|---|
| `terminos-sin-significado` | the coach's view | the list |
| `termino-sin-significado-$termino` | one row | one word waiting |
| `todos-los-terminos-explicados` | the same view when none are missing | says so |

**The last one is not decoration.** An empty list and a failed read look
identical, and this project has already paid for that confusion once — FR-008 of
the 024 exists because of it.

## What no key may do

- Offer to edit a session, or any part of one. Signed is immutable (FR-025 of
  the 001), and the 024 added the test that holds it.
- Show a meaning the app composed. There is no key for a generated definition
  because there is no such thing.
- Carry a swimmer's name, a brand or an identifier. These are about words.
