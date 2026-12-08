# Contract: the progression, the roles, and how a session reads

Everything here is pure Dart in `lib/dominio/`. No Flutter, no Firebase, no clock, no
randomness. Same inputs, same outputs, every time (SC-008).

---

## 1. The mesocycle's progression

```
progresionDe(FaseAtr fase) -> ProgresionDelMesociclo
```

Total over `FaseAtr`. Every phase has exactly one, and a phase without one does not compile.

**Guarantees**
- Accumulation rises with a pull-back every fourth week; Transformation holds;
  Realisation falls.
- The ceiling rises in Accumulation and holds in the other two.
- No phase's progression is derived from another's by changing a number.

---

## 2. The week's target

```
objetivoDelMicrociclo({
  required Categoria categoria,
  required FaseAtr? fase,
  required int semana,          // 1-based
  required int deCuantas,
  required int longitudPiscina,
}) -> ResultadoDelObjetivo        // ObjetivoListo | NoSePudoFijarElObjetivo
```

**Guarantees**
- Pure and total: every combination gets an answer, including the refusals.
- `semana` outside `1..deCuantas` is a refusal, not a clamp.
- A category that does not use ATR gets all its volume in A1, as it does today.
- Volume stays inside the category's range, except under Realisation's taper.
- **The envelope property**: for every category, every phase and every length from 2 to 6,
  the per-week targets sum into the phase's published envelope. A pure test, not a comment.

**Refusals** (`NoSePudoFijarElObjetivo`, carrying an `Impedimento`)
- The step would leave the category's volume range.
- The mesocycle is longer than the phase's published range allows and the step would
  compound past the range before it ends.

---

## 3. The week's roles

```
papelesDeLaSemana({
  required ObjetivoDelMicrociclo objetivo,
  required int sesiones,
}) -> ResultadoDeLosPapeles       // PapelesRepartidos | NoSePudoRepartir
```

**Guarantees**
- The roles' metres sum to the week's volume **exactly**. Volume does not flex.
- Weighted by metres, the roles satisfy the week's target within the methodology's
  tolerance.
- A `tecnicaYBase` or `recuperacion` role holds no `at` and no `resistenciaIntensiva`.
  **This is the invariant that makes finding 6 unreproducible.**
- A `calidad` role never follows a `carga` role immediately: *quality first, metabolic load
  after*, applied across the week as the methodology states it for both units.
- Roles come back in calendar order, so the generator keeps putting session *i* on day *i*.

**Refusals**
- The week's target cannot be met without giving a low-intensity role a band it may not
  hold. The engine refuses with the numbers in the message; it does not produce the
  session that contradicts itself.

---

## 4. How a session reads

```
comoSeLeeLaSesion(Sesion sesion) -> LecturaDeLaSesion
  .descripcion : String
  .rpePrevisto : int
```

**Guarantees**
- Derived from the session's own series and from nothing else — not the phase, not the
  accentuated component, not the request.
- Names the hardest band present, whatever its share of metres.
- States no characteristic the content does not support.

**The lock that comes with it**: a test reads the generator's source and fails if
`_zonaDominante` reappears in the description path. The function itself stays — "which band
has the most metres" is a real question — but it stops being the answer to a different one.

---

## 5. What a part is for

```
explicarLaParte({
  required Parte parte,
  required FaseAtr? fase,
  required String componenteAcentuado,
}) -> ExplicacionDeParte
```

**Guarantees**
- Every sentence traces to the zone, the exercise as the Library names it, the phase, the
  accentuated component, or the interval.
- No sentence claims anything about the reader.
- Exercise names are reproduced exactly.
- A part it cannot explain comes back saying so, with the reason. Never a generic
  paragraph, never silence.
- Offline by construction: the inputs are already on the device.

---

## 6. What the request carries now

`PeticionGeneracion` gains the week's position, and nothing else:

```
semanaDelMesociclo : int?     // 1-based; null = a one-off microcycle
semanasDelMesociclo : int?    // null = a one-off microcycle
```

**Guarantees**
- Both null is the behaviour the editor and a hand-written plan have today, unchanged.
- One null and the other not is a validation refusal, not a guess.
- `armarElMes` passes 1..4 of 4; `derivarMacrociclo` passes each mesocycle's own numbering.

---

## 7. What the audit compares against

`CriterioIntensidadesFase` keeps its signature, `evaluar(Plan)`, and gains one branch:

- The plan declares its position in a mesocycle → compare against **that week's target**.
- It does not → compare against the phase's envelope, exactly as today.

**Guarantees**
- No criterion becomes less strict. The envelope is still honoured; what proves it moves
  from a per-plan evaluation to one pure test over every target the engine can produce.
- The other twelve criteria do not change, and `Criterio.evaluar(Plan)` does not change
  for any of them.
