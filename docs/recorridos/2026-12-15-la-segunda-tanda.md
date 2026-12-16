# Recorrido de la 023 — la segunda tanda de correcciones

**Fecha:** 2026-12-15 · **Rama:** `023-second-corrections-batch`
**Quién recorrió:** yo, sobre la PWA contra los emuladores sembrados.
**Lo que falta:** su propio recorrido (T088), que es el que cierra la tanda.

---

## Qué se comprobó, y qué dijo la app

| | Qué | Resultado |
|---|---|---|
| V1 | Una cuenta nueva sin comunidad entra y **no puede pedir** | ✅ «Todavía no hay quien lea tu solicitud», y **sin formulario** |
| V2 | Lucía Mesa (Iniciación) **sí puede pedir** | ✅ Formulario entero, con su estilo y su prueba puestos |
| V3 | Ella elige **un día cualquiera** de competencia | ✅ «Compito el 26/01/2027» |
| V4 | Un plan de **45 minutos** en Precompetitivo se genera | ✅ 2000 m, 3 sesiones |
| V5 | Firmar desde «Ver Planes» **aterriza** | ✅ Sigue «Aprobado» tras recargar la página |
| V6 | Borrar un plan **entregado** | ✅ Se fue, con sus sesiones |
| V7 | La confirmación dice **qué se pierde** | ✅ «con sus sesiones. Está entregado: quien lo esté siguiendo se queda sin él» |
| V8 | Un plan con bloqueantes **se niega y lo dice** | ✅ «No se puede aprobar», los dos nombrados, botón deshabilitado |
| V9 | El selector de fecha del alta esconde el botón | ❌ **No reproducido** |

---

## Lo que el recorrido encontró y las pruebas no

**Tres defectos, y los tres míos, de esta misma tanda.** Vale la pena decirlo
así: las pruebas de US1 a US6 estaban todas en verde cuando estos aparecieron.

### 1. Firmar un plan recién generado fallaba

Lo que llega a la pantalla desde «Revisar y entregar» es el plan que el editor
tiene en memoria: se generó, se revisó y **nunca se guardó**, así que no tiene
identificador. Firmarlo daba «Un plan aprobado debe tener identificador» —
correcto, y dicho, que es lo que US1 vino a arreglar— pero es un detalle de
almacenamiento, no algo que él tenga que entender para firmar su propio plan.

La cola del entrenador ya lo había resuelto en la 018, y su prueba se llama
«**el borrador se guarda antes de firmarlo**». Ahora se hace igual aquí: si no
tiene identificador, nace como borrador y después se firma.

### 2. La confirmación de borrado inventaba un número

Decía «y sus **0** sesiones» de un plan entregado que tenía doce, porque la
lista lee el documento del plan y no su subcolección. Es el mismo defecto que
esta tanda lleva cerrando, cometido en la frase que existe justamente para que
su decisión sea honesta. Y era peor que callar: **un cero tranquiliza.**

Ahora el número solo aparece cuando se sabe.

### 3. Borrar un plan entregado fallaba entero

Se aflojó el borrado del documento del plan y **no el de sus sesiones**, que es
lo que el repositorio borra primero porque Firestore no borra subcolecciones.
Resultado: un «no se pudo» sobre algo que la app acababa de ofrecer.

La regla de sesiones se partió en dos: `create, update` siguen cerrados para un
plan firmado —eso es el FR-025 de la 001— y `delete` se abre por separado. Un
`allow write` abierto habría conseguido lo mismo y habría derogado el FR-025 de
paso; hay una prueba de reglas puesta para que nadie lo haga.

---

## El hallazgo 7, no reproducido

Su hallazgo: «al cerrar el widget, se distorsiona el tamaño de la página y queda
oculto el botón de continuar», entrando por el botón de editar.

**Lo que se midió, y no reprodujo en ninguno:**

- Cerrando el selector normal, en pantalla de 900 de alto.
- Cerrando el selector **por segunda vez**, por el botón que ya lleva fecha.
- En pantalla de 600 de alto con 300 px de inset por abajo, que es lo más
  parecido a un teclado abierto que se puede hacer en una prueba.
- En el navegador, a 375×812, **por el lápiz del selector** —el modo de
  escribir la fecha, que es lo que abre el teclado— dos veces seguidas.

El botón siguió donde se podía tocar en los cuatro casos, y el alta avanzó.

**No se tocó el layout.** Tiene la forma que debería impedirlo y mide bien;
cambiarlo por una descripción sería adivinar. Lo que quedaron son **tres
pruebas que fijan la propiedad y no la causa**: pase lo que pase con el
selector, el botón tiene que seguir donde se pueda tocar. Siguen valiendo el
día que la causa resulte ser otra.

**Lo único que no se pudo reproducir aquí es un teclado de Android de verdad en
una PWA**, que es donde él lo vio. Eso queda para su recorrido.

---

## Una corrección a lo que le conté del recorrido de la 017

Lucía Mesa **sí tenía categoría** en la siembra. Cuando la pantalla de
macrociclo dijo «falta la categoría» en aquel recorrido, se lo reporté como la
compuerta funcionando bien sobre una ficha incompleta a propósito. **No lo era:
su ficha estaba completa y la app no sabía leerla.** Era este mismo fallo, visto
y mal archivado.

---

## Algo menor que se vio de paso

El cartel rojo de «Running in emulator mode» tapa la mitad de abajo del botón
«Continuar» en el alta. Es de los emuladores y no sale en producción, así que no
se tocó. Se anota por si él lo ve en sus propias pruebas y lo toma por un
defecto de la app.
