# Quickstart — seeing the generator produce something trainable

What to run, what to look at, and **what to hold it against**. The last one matters most:
this feature has a reference that exists, and the point is not that the output passes a
test — it is that a week of it is recognisable as one of his.

## Prerequisites

```powershell
flutter pub get
```

For the walkthrough in the app:

```powershell
firebase emulators:start --only firestore,auth,functions --project demo-natacion
```

```powershell
npm --prefix firebase/functions run sembrar-emulador
```

The seed leaves a coach, a swimmer with a community, and `nadadora.demo@ejemplo.test` —
a stranger with no coach, which is who reads a generated session first.

## The reference

`Macrociclo - Precompetitivo Agosto.xlsx`, sheet **Sem 04-08 Ago**, in the coach's
`Planificación` folder. That is one Accumulation week of Precompetitivo, which is the same
thing the trial month composes. Keep it open.

What it looks like, so it can be compared without opening it:

| | |
|---|---|
| Shape | Inicial 40% · Central 50% · Final 10% |
| Initial | technique, rotating style, 8×50 with its interval |
| Central | pre-set of drills, then `6×100 Nado Libre A2 / 1'40"` |
| Final | `200 Nado Libre REC` |
| Zones | A1-A2, RPE 2-3. **No AT, no Máx** |

---

## V1 — The week adds up, and no session contradicts itself (US1)

```powershell
flutter test test/dominio/generacion
```

**Expected**: for every category and every phase, no session holds intensity work that
contradicts its own declared purpose, and the week's totals land on the week's target.

**What to look at by hand**: compose an Accumulation microcycle for Precompetitivo and read
the four sessions side by side. They must **not** be the same session four times, and none
of them may hold Máx. That is the single sentence this whole feature exists for.

**The control**: put the phase's split back on each session and run it again. Tests must
fail, and the count is recorded in the task. A control that does not fail is a test that was
never measuring.

---

## V2 — The description is true (US2)

```powershell
flutter test test/dominio/generacion/la_descripcion_no_miente_test.dart
```

**Expected**: a session with only A1 and A2 is described as such; a session with any Máx
says so, whatever the dominant band is by metres.

**What to look at by hand**: the session that used to say *"Técnica y drills a muy baja
intensidad; recuperación · Fase Acumulación"* while holding `25 Nado Libre (Máx)`. Either
the Máx is gone (V1 did its job) or the sentence names it. Both are correct; the old pair
is not.

---

## V3 — Each part explains itself (US3)

In the app, as `nadadora.demo@ejemplo.test`: **Ver Plan** → open a part of today's session.

**Expected**: what the part is for, why its series are there, and what it should feel like.
In Spanish, with the Library's exercise names exactly as the Library writes them.

**What must not be there**: any sentence about her. No "your catch is weak", no "you should
feel comfortable at your level". The engine has not seen her swim, and the whole trial month
is built on saying so out loud.

**Offline**: turn the network off and open a part again. It still reads — the inputs are on
the device.

---

## V4 — A session shaped like one of his (US4)

**Expected**: every series states its interval, each session of the week has a technical
focus of its own, and the styles rotate.

**What to hold it against**: the reference above. Put a generated Accumulation week of
Precompetitivo next to **Sem 04-08 Ago** and ask the question that matters — *is this the
same kind of week?* It is the one check in this feature a test cannot settle (SC-009), and
it is the coach's to answer.

---

## V5 — The weeks go somewhere (US5)

```powershell
flutter test test/dominio/metodologia/progresion_del_mesociclo_test.dart
```

**Expected**, per phase:

| Phase | Volume | Ceiling |
|---|---|---|
| Accumulation | rises 5%, 5%, falls 5%, repeating | rises |
| Transformation | held | held |
| Realisation | falls (taper) | held |

**What to look at by hand**: compose a four-week Accumulation for Precompetitivo and read
the volumes. They should walk his numbers — 1900 · 2000 · 2100 · 2000 — and the fourth week
should be the **only** one that reaches A3, in a single session. If the fourth week looks
like the easiest of the four, the rule was implemented upside down.

Then compose a five-week one. The fifth rises again; the fall is a period and not "the last
week".

**The envelope property**: `objetivo_cumple_el_envolvente_test.dart` sums the targets for
every category × phase × length 2-6 and checks each sum lands inside the published envelope.
This is what replaces auditing the envelope on every plan.

---

## V6 — Nothing already composed changed (FR-037, SC-012)

```powershell
node firebase/functions/tools/envejecer-mes.js --instantanea <nadadorId>
```

Take a snapshot of a demo month composed **before** this feature, open the app, read the
month, and take another. Diff them: identical, field for field. The month is the same; what
the app can now say about it is better.

---

## The whole suite

```powershell
flutter test
```

```powershell
npm --prefix firebase test
```

```powershell
npm --prefix firebase/functions test
```

The last two are regression only: this feature touches no rule and no function.

## The walk — 2026-12-08

A generated Accumulation month for Precompetitivo, dumped in full and read against sheet
**Sem 04-08 Ago** of the coach's macrocycle. 2850 Dart tests were green when this was
written.

### What matches his sheet now

| | His | Generated |
|---|---|---|
| Days | Tue · Thu · Sat | 8/12 · 10/12 · 12/12 |
| Volume, weeks 1→2 | 1900 → 2000 | 1975 → 2075 |
| Bands | A1-A2, RPE 2-3 | A1-A2, RPE 3 |
| Technique style | rotates Lib · Esp · Pec · Mar | rotates Lib · Esp · Pec · Mar |
| Structure | 40 / 50 / 10 | 800 / 975 / 200 |
| Close | `200 Nado Libre REC` | `7×25 REC Nado Libre` |
| AT or Máx | none | none |

The four weeks progress, A3 shows up only in the fourth and only in one session, and the
phase's envelope is never exceeded. That is findings 4, 6 and the whole of the progression.

### What the walk found that the tests did not

**The series are built by arithmetic, not as sets.** This is the rest of finding 7, and no
test in this feature was looking at it:

```
[Inicial 800 m]
  650 O. KICK (A1)          ← one continuous 650 m drill
  3×50 BAND (A1)
[Central 975 m]
  11×50 Nado Libre (A2)     ← eleven fifties
  575 Nado Libre (A2)       ← in week 2, a single 575
```

His reads:

```
300 Nado Libre (A1)
8×50 TEC E / 20"  →  2×ROLIDO · 2×ROLIDO CON 1 BRAZO · 2×MANO AL CIELO · 2×TOCANDO FRENTE
100 Nado Espalda continuo (A1)
6×100 Nado Libre A2 / 1'40"  +  2×50 Nado Espalda A1
```

Three differences, and the cause of all three is the same: `_serie` turns a number of
metres into repetitions by trying 400/200/100/50/25 and taking the first that divides
exactly with twelve reps or fewer — and when nothing fits, it emits **one repetition of the
whole distance**. So a 650 m technical budget becomes `650 O. KICK`.

1. **No warm-up swim.** The initial part is drills from the first metre; his opens with
   `300 Nado Libre` before any technique.
2. **Set sizes nobody writes.** `11×50`, `575`, `650`. A set is 6×100 or 8×50 because that
   is how a set is built, not because the metres divided.
3. **One drill per block instead of a rotation inside the set.** His `8×50 TEC E` cycles
   four different drills inside one set; the engine picks one and repeats it.

**None of this is a regression** — it is what the engine did before this feature too, and
what findings 4 and 7 were pointing at from two sides. What this feature fixed is *which
intensities go where*; what is left is *how a set is written*. It needs the coach to say how
he builds one, the same way the progression did, and it is the natural next slice.

**The intervals are the other half of the same gap** and are already recorded in the spec
as *Open input: the intervals*. A set written as `8×50 / 20"` needs both: the shape and the
rest.
