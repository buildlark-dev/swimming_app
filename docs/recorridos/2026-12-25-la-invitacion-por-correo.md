# La invitación que viaja por correo

**Fecha de apertura:** 2026-12-25 · **Feature:** 028 · **Canal:** el correo

## Por qué este recorrido es otro y no el mismo

El del código está en
[2026-12-25-el-codigo-en-mano.md](2026-12-25-el-codigo-en-mano.md), y son dos
porque **fallan de formas que no se parecen**. Allí el riesgo es leerlo mal,
teclearlo mal o dárselo a quien no es. Aquí el riesgo es que **no llegue**, que
caiga en spam, o que llegue con el enlace roto.

**La 019b se rompió exactamente ahí**, y el síntoma era indistinguible de un
enlace caducado: el cliente de correo partía el enlace y la persona veía algo
que parecía un plazo vencido. Por eso este recorrido tiene un paso para eso solo.

Y hay una razón más fuerte que el canal: **este camino guarda un dato de
contacto de una persona que no ha consentido nada**. El del código no guarda
ninguno. Así que la mitad final de este recorrido es comprobar que ese dato
**se va de verdad**.

## Antes de empezar

- Dos direcciones de correo tuyas a las que puedas entrar: una para hacer de
  acudiente y otra para mirar.
- Acceso al emulador de Firestore, o a la consola, para el paso 6. **Hay que
  mirar el documento como administrador**, porque una regla puede ocultar un
  campo que sigue ahí, y entonces no se habría comprobado nada.
- **El primer cobro real se revisa aparte**, en
  [2026-12-24-el-primer-cobro-real.md](2026-12-24-el-primer-cobro-real.md). Esto
  no toca dinero.

---

## 1. Emitir por correo

- [ ] Crea una ficha e invita con **Mandárselo por correo**.
- [ ] **El campo del correo no estaba a la vista hasta pulsar ese botón.** Si
      aparece solo, es un hallazgo: un campo de correo a la vista invita a
      rellenarlo, y rellenarlo es guardar un dato de alguien que no ha
      consentido nada.
- [ ] Debajo del campo dice que la dirección **se guarda solo mientras la
      invitación esté pendiente y se borra al aceptarse, retirarse o caducar**.
      Léelo como lo leería un acudiente: ¿queda claro?
- [ ] Mete la dirección y pulsa **Mandar la invitación**.

## 2. Que LLEGUE

- [ ] **¿Llegó?** Apunta cuánto tardó.
- [ ] **¿Cayó en spam?** Míralo a propósito, no solo la bandeja de entrada. Si
      cayó, es un hallazgo y hay que apuntar qué proveedor era.
- [ ] ¿De quién parece venir? El remitente tiene que ser reconocible.

## 3. Que se LEA

- [ ] Ábrelo en el teléfono y en el ordenador.
- [ ] **¿Se entiende de quién es la invitación y a qué comunidad?** El acudiente
      tiene que saber qué comunidad está en juego: es la FR-028 de la 012, y por
      esta vía siempre se sabe porque la invitación la nombra. Si al leerlo no
      queda claro, es un hallazgo.
- [ ] No pide nada que no haga falta.

## 4. Que el enlace SOBREVIVA al cliente de correo

Este paso existe porque la 019b se rompió aquí.

- [ ] Pulsa el enlace desde el cliente de correo del teléfono.
- [ ] Pulsa el enlace desde el webmail en el ordenador.
- [ ] Copia el enlace a mano y pégalo en el navegador.
- [ ] **¿Los tres llevan al mismo sitio y funcionan?** Si uno falla, mira el
      texto del error: si dice algo que suene a caducado cuando acabas de
      emitirlo, **es este defecto y no un plazo**, y hay que apuntarlo así para
      que nadie lo diagnostique mal la próxima vez.

## 5. Aceptarla

- [ ] Ella entra en la comunidad.
- [ ] **En la lista de él hay UNA sola nadadora, no dos.** Igual que en el otro
      recorrido, y por lo mismo: la ficha existía antes que su cuenta, y aceptar
      tiene que atarlas.

## 6. Que la dirección YA NO ESTÉ

La parte que de verdad importa, y la que hay que mirar **como administrador**.

- [ ] Abre el documento de la invitación en el emulador o en la consola.
- [ ] **El campo del correo no está.** No vacío: **ausente**. Si está vacío o
      sigue ahí, es un hallazgo serio: una dirección rancia de una menor es el
      dato todavía ahí.
- [ ] El código tampoco está.
- [ ] Repítelo con una invitación **retirada** y con una **caducada**. Las tres
      formas de cerrarse tienen que borrar igual.
- [ ] Para la caducada: el borrado lo hace el trabajo diario, que corre a las
      **7:00 hora de Bogotá**. O esperas, o lo disparas a mano. Si tienes que
      esperar al día siguiente, apunta la hora a la que lo comprobaste.

## 7. Y la ficha se queda

- [ ] Con una invitación caducada y nunca contestada: **la ficha que él creó
      sigue ahí**, con su nombre y en su comunidad.
- [ ] Eso es lo correcto y no un residuo: es trabajo suyo, quizá con planes
      escritos contra ella, y **una ficha nunca reclamada es el estado final
      esperado de una invitación sin respuesta**.

## 8. La dirección no se escapa a ningún otro sitio

- [ ] La dirección **no aparece en la ficha de la nadadora**.
- [ ] No aparece en ninguna pantalla de él.
- [ ] No se reutiliza en una invitación siguiente: emite otra para la misma
      ficha y comprueba que el campo del correo sale **vacío**, sin recordar la
      anterior.

---

## Hallazgos

_(Se rellena al caminarlo.)_

| # | Paso | Qué pasó | Gravedad |
|---|------|----------|----------|
|   |      |          |          |
