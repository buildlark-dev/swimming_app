# Lo único que ninguna prueba alcanza: que el enlace abra una sala

**Para el recorrido general de las specs 019–022.** La 021 NO lleva recorrido
propio: la spec decidió que cae dentro de la excepción acotada, porque la D1 quitó
la condición que se lo habría ganado —desde este código no se crea ninguna sala—.

Pero la D1 dejó una cosa fuera del alcance de todo el repositorio, y esta nota
existe para que no se pierda entre las demás comprobaciones del recorrido.

## Qué hay que comprobar, y por qué nada de lo construido lo cubre

El entrenador pega su propio enlace de Meet o Zoom, uno por plaza. La app
comprueba que el campo está y que **tiene forma de enlace**. Eso es todo lo que
puede comprobar: no puede saber si la sala existe, si sigue abierta, si admite
invitados, ni si la nadadora podrá entrar sin cuenta.

Se aceptó ese coste a cambio de cero dependencias y cero credenciales. La FR-020
es lo que se le debe a cambio: él puede VER el enlace que pegó antes de que nadie
reserve, porque la validación que no se puede hacer se compensa con la mirada que
sí. Pero mirarlo no prueba que funcione.

## Los cuatro pasos

1. **Él ofrece una plaza y pega un enlace suyo de verdad.** Comprobar que el
   enlace que la app le enseña debajo es **carácter por carácter** el que pegó.
   Un enlace recortado se ve bien y no abre nada.
2. **Ella reserva esa plaza y pulsa «Entrar al encuentro».** Comprobar que se
   abre la sala y no una página de error ni una pestaña en blanco.
3. **Los dos a la vez, en dispositivos distintos.** Que lleguen a la MISMA sala.
   Esto es lo único de toda la feature que depende de una herramienta que no es
   nuestra y de la red.
4. **En el Pixel 7 además:** que la app vuelva bien después de salir a Meet.
   Android puede destruir la actividad mientras la otra app está delante.

## Lo que va a parecer un fallo y no lo es

- **Si él pega un enlace de una sala que ya cerró, la app lo acepta.** No es un
  defecto: es la D1 por escrito. La app comprueba la forma, no la existencia.
- **El aviso dice «el producto no guarda ninguna grabación», no «el encuentro no
  se graba».** La diferencia es deliberada (FR-025): la sala es su Meet, que
  tiene un botón de grabar que la app no ve. Prometer de más sería engañar a la
  familia nosotros, no Google.
- **Las dos pantallas del encuentro no están medidas por el banco de pantallas.**
  Está reportado como NO MEDIDO con su razón: el banco no les suministra sus
  llamadas, así que no las construye. Hay que mirar a ojo el desbordamiento, el
  modo oscuro y la letra al 200%.
