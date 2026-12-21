# Contract — The counting query

## `RepositorioRegistros.nadadoresConRegistros()`

**One interface, three implementations, and the compiler is the lock.** Changing
this signature makes every implementation that does not follow fail to compile.
That is deliberate: it is the one guard a test cannot give, because a test can be
green while an implementation nobody remembered still answers the old way — the
defect feature 023 paid for in the swimmer profile, «dos escritores que no se
conocían».

| Piece | File |
|---|---|
| Interface | `lib/dominio/repositorios/repositorios.dart` |
| Firestore | `lib/datos/firestore/registros_firestore.dart` |
| Local | `lib/datos/local/repositorios_locales.dart` |
| Both parts | `lib/datos/registros_de_las_dos_partes.dart` — delegates to local |

### What it must answer

For each swimmer of this coach who has any record: **which plans she has records
for**. Not whether she has any.

### What it must not do

- **Must not add a read.** The documents are already fetched; `planId` is already
  in them. One query per batch of 30, as today.
- **Must not query per swimmer.** That is N reads and a regression of decision
  D10, which the file's own comment reasons against. Named here so nobody reaches
  for it as "simpler".
- **Must not drop the per-coach filter.** `mios` / `quienes` stays: the server
  rejects an unfiltered query, and feature 012 put that boundary there.
- **Must not turn a read failure into an empty answer.** The existing failure
  behaviour is kept exactly, including `quienesReportaron`'s `catch`, whose
  reason is written in its file: «que no se puedan leer no quiere decir que no
  haya».

### Invariants

- A swimmer with records appears with **at least one** plan id.
- A swimmer with no records **does not appear**. Absent, never mapped to an empty
  set.
- The local and the remote implementations **agree** on the same seeded records.
  The compiler pins the shape; **this is the half it cannot see**, and it needs
  one test.

## `ResumenDelEntrenador.de(...)`

`enUso` contains a published plan **iff** some swimmer it is assigned to has a
record **whose plan is that plan**.

- Derived at construction, never stored. A kept count can disagree with what it
  counts, which is the 009 defect.
- Every other counter — `esperando`, `porCorregir`, `sinAsignar` — is unchanged.
  A swimmer with no demo changes nothing anywhere: this feature touches only
  cases that involve one.
