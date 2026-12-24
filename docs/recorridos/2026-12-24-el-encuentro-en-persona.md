# Que la familia y el entrenador se encuentren de verdad

**Fecha:** 2026-12-24 · **Feature:** 022, la sesión presencial

## Lo que ninguna suite alcanza

La app puede probar que una hora se reserva una sola vez, que el lugar se enseña
antes de pagar y que una cita se traslada como mucho una vez. **No puede probar
que dos personas estén el martes a las diez en la misma piscina.** Eso se comprueba
yendo.

## Lo que hay que mirar al hacerlo

1. **Que la hora dice lo mismo en los dos lados.** Abrir una hora y comparar,
   carácter a carácter, lo que él ve en `ver-la-hora-…` con lo que la familia ve
   en el calendario. Están construidas para enseñar lo mismo, y Flutter recorta el
   texto en silencio, así que una diferencia solo se ve mirándolas juntas.

2. **Que el lugar por defecto es el correcto.** La piscina pública donde él
   trabaja. No es dato personal —es su sitio de trabajo, igual para todas— y por
   eso vive en la fuente única y se enseña sin problema.

3. **Que la dirección de casa NO vuelve a aparecer.** Pedir una cita en casa,
   pagarla, y después pedir otra: **la segunda tiene que volver a preguntar la
   dirección, con el campo vacío.** Si aparece puesta, el lugar se acumuló y eso
   es justo lo que la I25 impide. Dónde va a estar una menor a una hora dada es un
   dato personal de los sensibles.

4. **Que el traslado se entiende antes de necesitarlo.** Las tres reglas se dicen
   antes de pagar y en el mismo sitio que el precio: un traslado, faltar a la
   trasladada cuesta otra cita, y el dinero solo vuelve si él no puede ir.
   **Preguntarle a una familia, después de pagar, qué entendió.** Si no lo sabe
   decir, la pantalla lo dijo en el sitio equivocado aunque el orden sea correcto.

5. **Que el botón de trasladar DESAPARECE después de usarlo.** No se queda
   apagado: se quita. Un señuelo apagado está prohibido desde la 007.

## Lo que va a parecer un fallo y no lo es

- **Una hora que ya pasó dice «Esa hora ya pasó» aunque otra familia la tuviera
  reservada.** Es a propósito y es la celda de la tabla que mide algo: decirle a
  una familia que se la tomaron implica que si no la habría podido tener, **y eso
  es falso cuando la hora ya pasó.** Confundir los dos mensajes miente en las dos
  direcciones.

- **La familia no tiene ningún botón para pedir una devolución.** La D2 no le da
  ninguna vía, así que ofrecerle una muerta sería una promesa falsa. Esto no
  convierte al entrenador en árbitro: **la única culpa que se juzga es la suya
  propia.** Él nunca dictamina si la excusa de una familia basta.

- **Una sesión ya comprada sigue ahí aunque la suscripción venza.** Es una compra,
  no una prestación del nivel: no se acumula, no se agota y no depende de estar
  suscrita.

- **El entrenador no puede retirar una hora que ya está pagada.** El botón no
  está. Una cita comprada no es suya para borrarla.
