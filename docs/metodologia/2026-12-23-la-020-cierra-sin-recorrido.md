# La 020 cierra sin recorrido, y esto es lo que eso cuesta

**2026-12-23.**

La feature 020 se cierra sin recorrido propio. No es un descuido ni un atajo:
el entrenador decidió el 2026-12-22 ir derecho con las cuatro —019, 020, 021 y
022— y hacer **un** recorrido detallado al final, con todas listas, para
encontrar de una vez qué corregir. La 019 ya cerró así.

**Es excepción acotada a esas cuatro.** Si después aparecen más features en el
roadmap, se vuelve al recorrido por feature, que es como se trabajó hasta la
027.

## Lo que el recorrido venía cazando, y que aquí tuvo que cazar la medición

Hasta la 027, cada feature cerraba con el suyo, y **tres seguidas encontraron
ahí algo que las pruebas no veían**. No cosas pequeñas: el recorrido del Pixel
7 de la 010 encontró ilegible todo registro que había viajado, y de ahí salió
el cerrojo de fechas de servidor que esta feature reutilizó para el FR-022.

Así que en estas cuatro, lo que normalmente cazaba el recorrido lo tiene que
cazar la medición. En esta feature la medición cumplió, y de una forma que
conviene registrar:

- **El control 1 encontró un punto ciego en vez de un fallo.** Un precio
  escrito a mano, con el valor correcto de hoy, pasó las nueve afirmaciones de
  comportamiento. Solo lo cazaron los cerrojos que leen el código. Sin esa
  medición, nadie habría sabido que la mitad conductual del SC-002 es ciega a
  un valor congelado hasta el primer cambio de precio.
- **El control 5 se comportó como el plan predijo.** Quitar la transacción dejó
  las 157 pruebas en verde. La carrera no era real: dos `await` desde el mismo
  proceso se serializan. Se sembró con ocho pagos a la vez y entonces sí.
- **El banco de pantallas de la 016 encontró un defecto de verdad**, que es
  exactamente lo que un recorrido habría encontrado: `PantallaNiveles`
  desbordaba 68 píxeles en un teléfono y el tercer nivel —el del cupo, el que
  hay que leer entero antes de pagar— quedaba debajo del pliegue.

## Lo que la medición NO puede cazar, y queda pendiente del recorrido común

Tres cosas, y ninguna es teórica:

1. **Que una fuente de pago guardada se pueda cobrar otra vez.** Wompi no
   publica flujo de tarjeta en archivo, así que la renovación no se puede
   recorrer de extremo a extremo. Está en
   [lo-que-el-cobro-no-puede-probar](2026-12-23-lo-que-el-cobro-no-puede-probar.md).
2. **Que la tarea programada corra a tiempo en producción.**
3. **Cómo se lee todo esto en un teléfono de verdad**, con una tarjeta de
   verdad y un importe de verdad. El banco de pantallas mide desbordes y áreas
   pulsables; no mide si alguien entiende lo que está a punto de pagar.

## Y una cosa que esta feature encontró sin recorrido, mirando el permiso

La 019 no tenía regla de Firestore para su colección `videos`. Se encontró al
preguntarse con qué permiso se escribe el documento junto al que va el apunte
del mes gastado. **Esa pregunta no la hace un recorrido**: un recorrido con el
emulador abierto y reglas permisivas no la habría visto, y en producción
habría visto un fallo sin saber de dónde venía.

O sea que la cuenta no es «el recorrido caza más». Son instrumentos distintos.
Lo que no vale es cerrar cuatro features seguidas creyendo que uno sustituye al
otro.
