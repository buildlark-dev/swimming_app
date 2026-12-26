# El código que se entrega en mano

**Fecha de apertura:** 2026-12-25 · **Feature:** 028 · **Canal:** el código

## Por qué este recorrido existe

Una invitación **sale del producto hacia una persona de verdad**, y eso no lo
prueba ninguna suite. Están en verde: `flutter analyze` limpio, 4323 pruebas
Dart pasando y 1 saltada, 433 reglas de Firestore, 17 de Storage y 232 pruebas
de funciones. **Nada de eso comprueba lo que hay aquí abajo.**

Y esta feature **no hereda ninguna excepción**: la acotada de las 019–022 se
agotó con el recorrido del 2026-12-24, que se caminó dos veces, dio diez
hallazgos y se fusionó en el PR 45.

## Por qué son dos recorridos y no uno

Porque los dos canales fallan de formas que no se parecen. Un código se lee mal,
se teclea mal o acaba en manos de otra persona; un correo no llega, cae en spam
o llega con el enlace roto. Mezclarlos haría que un fallo de uno se leyera como
un fallo del otro. El del correo está en
[2026-12-25-la-invitacion-por-correo.md](2026-12-25-la-invitacion-por-correo.md).

## Antes de empezar

- El emulador Pixel 7, o un teléfono de verdad.
- Una cuenta de entrenador y **otra cuenta distinta** para hacer de nadadora.
  Mejor dos: una para ella y otra para alguien que no es ella.
- **Apunta el código en papel al emitirlo**, porque al cerrar la pantalla ya no
  se vuelve a enseñar.

---

## 1. Él crea la ficha y la ve en su lista

Esta es **la reparación**, y es lo primero porque nada funciona sin ella. Hasta
hoy la regla garantizaba que una ficha creada por él fuera invisible para él.

- [ ] En «Planes», crea una ficha con el campo **Su nombre** y pulsa **Crear su
      ficha**.
- [ ] **Aparece en su lista de nadadoras sin salir y volver a entrar.** Si no
      aparece hasta reiniciar, es el defecto que el recorrido del 2026-12-24
      encontró cuatro veces, y es un hallazgo.
- [ ] Puedes planificarle desde ya, aunque ella todavía no tenga cuenta.

## 2. Emitir el código

- [ ] Con la ficha creada, aparecen **dos** botones de invitar.
- [ ] **El del código es el que pesa más** —relleno— y el del correo va con
      borde. Si están al revés, es un hallazgo: el camino del código no guarda
      ningún dato de contacto suyo, y por eso es el de por defecto.
- [ ] Pulsa **Darle un código en mano**. Sale el código, con la advertencia de
      que **quien lo tenga puede usarlo**.
- [ ] **Apúntalo.** Y mira que se lea bien de un vistazo: no lleva vocales ni
      O/0/I/1/L a propósito, justo para que no se confundan al dictarlo.
- [ ] La invitación aparece en **sus invitaciones pendientes**, con la **fecha**
      en que la emitió. Esa fecha es lo único que le avisa de que una se está
      quedando rancia, porque caducar es silencioso.

## 3. Leerlo mal y teclearlo mal

Aquí es donde el canal falla de verdad, y es lo que ninguna suite alcanza.

- [ ] Dicta el código en voz alta a otra persona y que lo teclee. **¿Se
      confundió alguna letra?** Si pasó, apunta cuál: es un hallazgo sobre el
      alfabeto, no sobre quien lo tecleó.
- [ ] Tecléalo **en minúsculas**. Tiene que entrar igual.
- [ ] Tecléalo **agrupado con guiones** —`BCDF-GHJK-MN`—, que es como lo escribe
      quien lo recibe dictado. Tiene que entrar igual. Si dice «no encontramos
      esa invitación», es un hallazgo: el código se recibió bien.
- [ ] Tecléalo con un espacio de más. Igual.
- [ ] Ahora tecléalo **mal de verdad**, cambiando una letra. Tiene que decir
      **no encontramos esa invitación**, que es lo correcto: eso sí fue un error
      de tecleo.

## 4. Canjearlo

- [ ] Desde la cuenta de ella: **Ajustes → Con quién entrenas → Tengo un
      código**.
- [ ] Mete el código y pulsa **Entrar en su comunidad**.
- [ ] **Ella queda dentro de su comunidad.**
- [ ] Y en la lista de él **sigue habiendo UNA sola nadadora**, no dos. Esto es
      lo más importante de todo el recorrido: la ficha que él creó y la cuenta
      de ella son dos cosas distintas, y canjear tiene que **atarlas**, no
      crear una segunda. Si aparecen dos, para y avisa.
- [ ] La invitación desaparece de sus pendientes.

## 5. Canjear uno ya canjeado

- [ ] Con el mismo código, desde otra cuenta, vuelve a intentarlo.
- [ ] No la mete en ningún sitio, y **no concede la pertenencia dos veces**.

## 6. Canjear uno caducado, que es la celda que mide algo

La ventana son **30 días**. Para no esperar un mes, cambia la fecha del teléfono
hacia delante, o pídele a quien tenga acceso al emulador de Firestore que mueva
`caducaEn` hacia atrás.

- [ ] Emite otro código, haz que caduque y cánjealo.
- [ ] **Tiene que decir que CADUCÓ.** Si dice «no es válido», «código
      incorrecto» o cualquier cosa que suene a error suyo, **es un hallazgo
      serio**: quien lo tiene no hizo nada mal, y una respuesta equivocada la
      manda a preguntarle al entrenador la pregunta equivocada —«me diste un
      código malo» en vez de «se me pasó el plazo»—.
- [ ] Y **nadie recibió aviso de que caducó**, ni ella ni él. Eso está
      aceptado y escrito: la mitigación es la fecha de la lista del paso 2.

## 7. Dárselo a la persona equivocada

- [ ] Emite un código para la ficha de Ana y **cánjealo desde la cuenta de otra
      persona**.
- [ ] **Entra, y eso es correcto.** Un código es al portador: es el precio
      aceptado de entregar algo en mano, no un fallo. La pantalla no puede saber
      quién lo teclea, así que no finge saberlo, y por eso la advertencia del
      paso 2 existe.
- [ ] Lo que sí hay que mirar: **¿la advertencia se entiende?** Si al leerla no
      queda claro que hay que dárselo solo a ella o a su acudiente, es un
      hallazgo de redacción.

## 8. Lo que él NO puede ver mientras ella no acepte

- [ ] En sus invitaciones pendientes **no aparece nada de ella** que él no
      supiera ya: ni si la abrió, ni desde dónde, ni ninguna dirección.
- [ ] Lo que aparece es el nombre que **él mismo escribió** y la fecha.

## 9. Retirar

- [ ] Emite un código y pulsa **Retirar la invitación**.
- [ ] Desaparece de sus pendientes.
- [ ] Cánjealo: tiene que decir que **el entrenador la retiró**, y no que caducó
      ni que no existe. Son tres cosas distintas y cada una manda a una
      conversación distinta.

## 10. Lo que no se puede hacer

- [ ] Invita a una ficha que **ya es de otra comunidad**. Tiene que negarse **a
      él, al invitar**, y no dejar que lo descubra ella al aceptar: quien puede
      resolverlo es él.
- [ ] Él no puede invitarse a sí mismo.

---

## Hallazgos

_(Se rellena al caminarlo. Cada uno con lo que se vio, no con lo que se supone.)_

| # | Paso | Qué pasó | Gravedad |
|---|------|----------|----------|
|   |      |          |          |
