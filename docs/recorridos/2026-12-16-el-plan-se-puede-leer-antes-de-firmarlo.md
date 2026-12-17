# El recorrido de la 024, a mano

**Fecha:** 2026-12-16
**Qué:** la feature 024, el plan se puede leer antes de firmarlo
**Dónde:** la PWA contra los emuladores sembrados, entrando como
`entrenador.verifica@ejemplo.test`, con la franja roja de «Running in emulator
mode» a la vista todo el rato

Lo que sigue es lo que se vio, no lo que se esperaba ver. Donde algo salió
distinto de lo escrito, está dicho aquí y no arreglado en silencio.

---

## US1 — las sesiones se pueden leer antes de la firma

### En la pantalla del plan

1. Ver Plan > Planes > «Microciclo de acumulación» (Borrador). Arriba del todo,
   antes de los microciclos, el aviso: **«No ha abierto ninguna sesión de este
   plan. Puede firmarlo igual, pero estaría firmando lo que no ha leído.»**
2. **El botón Aprobar sigue encendido con el aviso puesto.** Eso es el FR-009 y
   es a propósito: el aviso informa, no le quita la decisión. Quitarle la firma
   sería la app decidiendo por él.
3. «Semana 1 / Economía de nado» dice **3 sesiones** y lista **tres** filas. La
   cuenta y las filas salen de la misma llamada, `plan.sesionesDe(...)`, así que
   no pueden discrepar; se comprobó mirando, no suponiendo.
4. Al tocar una, se abre **superpuesta sobre el listado**, que es lo que él
   pidió, y el título dice **«La sesión del 17/12»** —no «Tu sesión»—.
5. Al cerrarla, **el aviso ya no está** y la lista se recoloca. El botón de
   firmar siguió encendido todo el rato.

### En el macrociclo bajo revisión

Se creó un macrociclo de verdad para esto: 12 semanas, **3 mesociclos, 11
microciclos, 33 sesiones**.

6. En «Revisar el macrociclo», cada mesociclo tiene ahora **dos** expansiones:
   la «Auditoría de la sección 16» que ya estaba, y **«Sus sesiones»** debajo.
   Los tres mesociclos la tienen.
7. «Sus sesiones» abre a microciclo («Base aeróbica y técnica, semana 1 — 5
   sesiones») y de ahí a cada sesión.
8. Una sesión abierta trae lo que el generador escribió: partes Inicial, Central
   y Final, sus series con la notación (`4×25 TEC L (A1)`, `O. KICK · BAND ·
   RUT L`), los metros de cada parte y la explicación de las zonas.
9. **Ninguna de las dos pantallas ofrece editar nada dentro de la sesión.** Es
   el FR-007, y lo sostiene la regla de Firestore, no esta pantalla.

**Esto es el hallazgo 11 cerrado.** Sus palabras eran «no se observaron las
sesiones que el generador creó, así que se firmó sin verlas». Ahora se observan.

## US2 — lo entregado se sigue leyendo, y un fallo se nota

10. Tras firmar, Ver Plan > Nadadores > **«Ver su macrociclo»** abre el mismo
    macrociclo con sus tres mesociclos, cada uno con «Sus sesiones», y las
    sesiones se abren igual que antes de firmar.

**Esto es la segunda mitad del hallazgo 11**: «al ver su macrociclo no se deja
ver tampoco las sesiones creadas».

11. Los dos defectos del FR-008 que la spec no conocía están cerrados en el
    código y medidos por prueba: un mesociclo que no se puede leer ya no
    desaparece en silencio, y el botón ya no se queda sin hacer nada cuando el
    macrociclo no se lee.

    **Pero en el recorrido no se pudieron provocar**, porque haría falta romper
    la lectura de un documento concreto contra el emulador. Lo que este recorrido
    confirma del camino del HUB es que **el camino feliz funciona**; los dos
    bordes están cubiertos por `leer_los_mesociclos_test.dart` y por la prueba de
    la pantalla, no por lo que se vio aquí.

## US3 — la petición detalla el plan que pide aprobar

12. Generar > Solicitudes > «Frontera 15 días». La pantalla ya traía «Lo que
    pidió», el aviso de molestia, la fase y la tarjeta del microciclo.
13. **Debajo, ahora, «Microciclos»**: «Umbral y ritmo competitivo — 3 sesiones»,
    con Técnica de Libre, de Espalda y de Pecho, 3000 m cada una.
14. Al tocar una, se abre superpuesta con todo su contenido, **antes de
    contestar la petición**. La auditoría metodológica se quedó donde estaba,
    debajo.
15. **Sin nivel de mesociclo**, y es correcto: un plan nacido de una petición no
    tiene ninguno. Está enmendado al final de la spec.

**Esto es el hallazgo 5 cerrado.**

## US4 — la negativa a empezar un macrociclo lleva a alguna parte

Ninguna ficha sembrada estaba incompleta, así que se vaciaron los dos campos de
una (Samuel Ríos) directamente en el emulador, para dejarla **como la deja el
alta**: con nombre y categoría, sin prueba ni estilo objetivo.

16. Ver Plan > Nadadores > «Empezar un macrociclo». Sale el aviso rojo de
    siempre: **«Falta completar la ficha de Samuel Ríos»**, con las dos faltas
    explicadas una por una.
17. **Y ahora, debajo, «Completar la ficha».** Eso es lo único que faltaba.
18. Abre un diálogo con los dos campos —los mismos de la ficha, con las mismas
    opciones—, y al confirmar con «Guardar y seguir» **la pantalla siguió hasta
    «La competencia»**, el paso siguiente de la estructura. No volvió a la lista.
19. Se leyó la ficha de vuelta del emulador: `estilo: libre`, `prueba: 100
    Libre`. **Quedó guardado, no solo recordado.**
20. **La compuerta no se tocó.** Sigue preguntando a `faltasParaElMacrociclo`, y
    pide esas dos cosas porque de verdad no están.

**Esto es el hallazgo 10 cerrado**, y de la forma que la medición de la 023 dijo
que había que cerrarlo: la puerta tenía razón, lo que faltaba era la salida.

---

## Lo que salió distinto de lo escrito

### El perfil nuevo no apareció en la lista

Al intentar crear un nadador desde «Nuevo perfil» con solo nombre y categoría, el
diálogo se cerró sin queja y **el perfil no apareció en la lista**, ni al
recargar. Por eso se vació una ficha sembrada en vez de crear una.

**No se investigó y no es de esta feature.** Queda apuntado aquí porque se vio,
y porque si se confirma es un alta que se traga sin decir nada —la misma forma
del defecto recurrente—. Merece medirse aparte antes de llamarlo defecto.

### Los metros de una parte no cuadran con sus series

En la sesión del macrociclo generado, la parte **Inicial dice 800 m** y las
series listadas suman 550: `325 + 4×25 + 2×25 + 2×25 + 25`.

**Esto es el hallazgo 2 y ya tiene feature: la 025.** Allí está medido que la
aritmética del dominio **sí cuadra** —una parte de Iniciación da `total=250` con
sus series sumando 250— y que por tanto lo que falla es la presentación, no el
cálculo. No se tocó aquí.

### Lo que este recorrido NO cubrió

- Los dos bordes del FR-008 (punto 11).
- La ruta del HUB `_verSuMacrociclo` **no se puede conducir desde una prueba**
  —el banco no monta Firestore—, así que este recorrido es la única verificación
  que esas tres líneas tienen. Está dicho igual en `research.md`, hallazgo 10.
- El Pixel 7. Esto fue solo PWA.
