# El recorrido de la 017, a mano

**Fecha:** 2026-12-15
**Qué:** la feature 017, el macrociclo desde el generador
**Dónde:** la PWA contra los emuladores sembrados, y el Pixel 7

Lo que sigue es lo que se vio, no lo que se esperaba ver. Donde algo salió
distinto de lo escrito, está dicho aquí y no arreglado en silencio.

---

## El recorrido de la PWA

Entrada como `entrenador.verifica@ejemplo.test` contra los emuladores, con la
franja roja de «Running in emulator mode» a la vista todo el rato.

### V1 — la puerta

1. **La tira de `Generar` sigue con cuatro segmentos**: Generador, Editor,
   Solicitudes, Demostración. El alcance **no** es un quinto segmento: vive
   dentro de la pestaña Generador, en un bloque nuevo titulado «¿Qué estás
   pidiendo?» con «Unos días» marcado por defecto.
2. Al tocar «El macrociclo» aparece «¿Para quién?» con la lista de nadadores
   **leída en ese momento**, y el botón flotante cambia de «Generar la semana»
   a «Pedir el macrociclo» solo cuando hay alguien marcado.
3. Con Ana María Restrepo marcada, «Pedir el macrociclo» lleva a **«Estructura
   del macrociclo»** — la misma pantalla de la feature 009, no una copia.
4. **Lo que él ya había escrito llegó puesto**: «Cómo entrena» mostraba Mar,
   Mié y Jue marcados —los tres días de la petición—, 90 minutos y 25 metros.
   Ninguno de los tres se volvió a preguntar.
5. **Y lo que es suyo no llegó del generador.** El generador pedía «100 Libre»;
   el modelo de la prueba decía «Prueba objetivo: 800 Libre. Última marca
   registrada: 800 Libre, 11:42.00», que es lo que hay **en la ficha de Ana**.
   La pantalla lo dice en su propia cabecera: «Pasos 2 y 3 de la sección 4. La
   app no los deriva de nada: si hay algo escrito, es lo que usted anotó en la
   ficha».
6. Una sola confirmación. De ella salieron **3 mesociclos, 13 microciclos y 39
   sesiones**, todo marcado **Borrador**, y no se pidió nada más entre niveles.

### V2 — los dos bordes de la fecha

7. **La frase del reparto está**, debajo del esqueleto: «Lo que ningún lapso
   redondo explica se lo queda Acumulación: afinación y transformación
   conservan las duraciones que cita la sección 12».
8. Con la competencia a tres semanas, el panel del déficit dice **«Hay 3
   semanas y las fases piden 5»** y debajo «Faltan 2. No elijo por usted: cada
   salida cuesta algo distinto y la decisión es suya», con las tres salidas y
   su precio cada una.
9. Las tres salidas aparecen como botones y **ninguna viene marcada**.
10. **Lo que la prueba T042 no pudo medir, aquí sí se midió.** Se eligió
    «Comprimirlo y seguir» —quedó con su ✓— y se cambió la competencia a otra
    fecha **también corta**, cuatro semanas. El panel pasó a decir «Hay 4
    semanas y las fases piden 5» y **ninguna de las tres salidas conservó el
    ✓**. Vuelve a preguntar, que es lo que él pidió.

### V3 — lo que cuesta, antes

11. Encima del botón de confirmar: **«Van a crearse hasta 42 sesiones. Los
    mesociclos que salgan de aquí no se pueden borrar uno a uno todavía: para
    deshacerlo habría que reemplazar el macrociclo entero.»**
12. Se crearon **39**. El techo aguantó, que es justo lo que la palabra «hasta»
    promete y lo que la prueba fija.

### V4 — uno ya en curso

13. Pedir otro para Ana —que acababa de quedarse con uno **en borrador**—
    levantó el diálogo: «Ana María Restrepo ya tiene un macrociclo — «Hacia 800
    Libre», hacia el 22/3/2027. Empezó esta semana. Pedir uno nuevo lo
    reemplaza. Lo andado no se recupera.»
14. **El caso del borrador es el que importa**, y funcionó. La fase 0 había
    concluido que haría falta un método de repositorio nuevo y una regla de
    Firestore para verlo; estaba equivocada, y el recorrido lo confirma desde
    el otro lado: se ve sin tocar nada.
15. «Dejarlo como está» no pidió nada y no cambió nada.

---

## Lo que el recorrido encontró y no estaba escrito

**Una ficha incompleta se descubre tarde.** Al pedir el macrociclo para Lucía
Mesa, la app llevó hasta la pantalla de estructura y **allí** dijo «Falta
completar la ficha de Lucía Mesa — Falta la categoría: sin ella no se puede
validar el volumen». La negativa es correcta y es `faltasParaElMacrociclo`
haciendo su trabajo: un macrociclo no se deriva para alguien a quien él no ha
modelado. Lo que no es bueno es **dónde** se dice. La lista de «¿Para quién?»
la ofrece igual que a las demás, y el entrenador descubre el problema después
de haber pedido. Esa comprobación se puede hacer al pintar la lista.

Es de esta feature, porque la puerta es nueva. Va al roadmap y no se arregla
aquí para que él decida si quiere la ficha incompleta fuera de la lista o
dentro con su aviso.

**Una semana del macrociclo no produce sesión, y nadie lo dice.** La estructura
de 14 semanas tiene un primer bloque de 8, con tres días marcados: 24 sesiones.
Salieron **21**, y el macrociclo entero dio **13 microciclos** donde las semanas
son 14. Es también lo que hizo que la promesa exacta de FR-014 no se pudiera
mantener y acabara diciendo «hasta». La razón queda dentro de los avisos de la
derivación; la pantalla de revisión no la sube a la vista. **No es de esta
feature** —la derivación es de la 009— y va al roadmap.

---

## Lo que no se probó

- **V5, espalda**, no se recorrió a mano: ninguna de las fichas sembradas tiene
  espalda como estilo objetivo. La regla está medida en
  `lo_que_cuesta_se_dice_antes_test.dart` con sus dos mitades —avisa con
  espalda, no avisa con libre—, pero **sin recorrido**.
- **El teclado del teléfono**, por lo de siempre: `adb input text` no lo abre.

---

## El recorrido del Pixel 7

Misma cuenta, APK de depuración con `USAR_EMULADORES=true` y los puertos 8080 y
9099 reenviados con `adb reverse`. Tema claro.

1. **Esto es lo que justifica la decisión de la fase 0.** La tira de pestañas
   del `Generar` en el teléfono muestra **tres**: Generador, Editor,
   Solicitudes. **«Demostración» ya está fuera de la pantalla**, exactamente
   como lo midió la 018. Un quinto segmento habría empujado un cuarto fuera.
   El alcance, dentro de la pestaña Generador, **se ve entero sin desplazar**.
2. «¿Qué estás pidiendo?» y sus dos opciones caben con holgura, y «¿Para
   quién?» sale debajo con la lista completa.
3. El diálogo del reemplazo cabe en el teléfono con el texto en cuatro líneas
   y los dos botones a la vista.
4. **El teclado se abrió.** Los recorridos anteriores anotaban que `adb input
   text` no lo abre; tocando el campo primero, sí. El formulario de entrada
   subió con él y no quedó nada tapado. La limitación de antes era de cómo se
   escribía, no de la app.

### Y un hallazgo del teléfono

**El botón flotante tapa un nombre de la lista.** Con un nadador marcado, el
botón «Pedir el macrociclo» se dibuja encima de la fila de Juan Esteban
Restrepo y deja ilegible el apellido. Es la misma familia de fallo que la 018
encontró en tres sitios; aquí hay una lista nueva debajo de un botón flotante y
vuelve a pasar. **Es de esta feature**, porque la lista es suya.

---

## Resumen de lo que hay que decidir

| | Qué | De quién |
|---|---|---|
| 1 | La ficha incompleta se descubre después de pedir, no al elegir | **de la 017** |
| 2 | El botón flotante tapa un nombre de la lista de nadadores | **de la 017** |
| 3 | Una semana del macrociclo no produce sesión y nadie lo dice | de la derivación (009) |

Los dos primeros son pequeños y se arreglan aquí si él quiere. El tercero es de
otra feature y de otra conversación.

**Y lo que no se midió**: V5, el estilo sin fila en la tabla, probado pero no
recorrido; ninguna ficha sembrada nada espalda.
