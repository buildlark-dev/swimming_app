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

## The walk

Left empty on purpose, like feature 013's was. It gets filled when the feature is walked —
with what the walk found that the tests did not, which is the part that has been worth more
than the tests every time.
