# Una nadadora, y no dos

**Fecha de apertura:** 2026-12-25 · **Feature:** 028 · **Lo que comparten los
dos canales**

## Por qué esto va aparte y es corto

Los dos recorridos —[el del código](2026-12-25-el-codigo-en-mano.md) y
[el del correo](2026-12-25-la-invitacion-por-correo.md)— llevan este paso, y es
el mismo. Está aquí para que no se compruebe a medias en cada uno.

**Es el riesgo presupuestado de esta feature.** El recorrido del 2026-12-24
encontró un defecto que abarcaba dos features enteras: la app escribía el id de
la **ficha** donde la regla compara la cuenta, y **4175 pruebas Dart y 410 de
reglas estaban verdes** sobre dos features muertas, porque todas pasaban un solo
valor para los dos identificadores.

Esta feature vive justo en esa zona, y la colisión no es hipotética:

- quien se da de alta sola: **su ficha es su cuenta**, el mismo valor;
- una ficha que él crea: existe **antes** que cualquier cuenta, así que su id
  **no puede** ser una cuenta;
- y el enlace entre las dos nunca lo había escrito nada. Esta feature es su
  primer escritor.

Las pruebas ahora usan valores visiblemente distintos a propósito, y el control 9
confirmó que igualarlos las rompe. **Pero ninguna suite comprueba lo de abajo.**

---

## Lo que hay que ver, por los dos caminos

Hazlo **una vez con un código y otra con un correo**. No vale hacerlo solo una
vez: lo que se ata es distinto en cada camino.

- [ ] Él crea la ficha de Ana. **Una** aparece en su lista.
- [ ] Ana se da de alta con una cuenta nueva, que no tenía nada.
- [ ] Ana acepta la invitación.
- [ ] **En la lista de él sigue habiendo UNA.** No dos Anas, no «Ana» y «Ana
      (nueva)», no una con plan y otra sin.
- [ ] Si él le había escrito un plan a esa ficha **antes** de invitarla, **ese
      plan sigue ahí y es el de Ana**. Esto es lo que más fácil se rompe: una
      segunda ficha dejaría el plan colgando de la primera y Ana vería la suya
      vacía.
- [ ] Ana ve ese plan desde su cuenta.
- [ ] En Ajustes, Ana ve que pertenece a la comunidad de él, con su nombre.

## Y el caso que lo confunde todo

- [ ] Repítelo con alguien que **ya tenía cuenta y ficha propia** de haberse
      dado de alta sola, y a quien él invita después.
- [ ] Al aceptar, **sigue habiendo una sola ficha suya**: la que ya tenía, ahora
      en la comunidad de él. No una nueva.
- [ ] Si aparecen dos, para y avisa: es el defecto del 2026-12-24 otra vez, y no
      se arregla desde la pantalla.

---

## Hallazgos

| # | Camino | Qué pasó | Gravedad |
|---|--------|----------|----------|
|   |        |          |          |
