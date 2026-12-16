# Los doce hallazgos del entrenador — recorrido del 2026-12-16

**Quién recorrió:** él, desde el celular, contra **producción**
(`swimming-app-ab45f.web.app`), con la 023 desplegada la noche anterior.
**Qué es este documento:** sus hallazgos **en sus palabras**, y después mi
clasificación con la razón de cada una. Lo primero es suyo y no se toca; lo
segundo es mío y se discute.

---

## Lo que encontró, con sus palabras

### 1. No se entiende qué dicen los ejercicios ni las siglas

> Los nombres de los ejercicios y las siglas de intensidades puede que una
> persona no las entienda, no sabe qué significan. Aunque se explique cómo se
> hace no sabe qué dice la palabra. Esto debe ser más preciso y educativo, la
> persona debe entender a la perfección de qué habla la sesión.

### 2. Las repeticiones se reparten mal dentro de cada parte

> Las repeticiones se reparten mal dentro de cada parte de la sesión. O sea, la
> parte inicial dice: 250m en total pero solo muestra 100 y 2x25 y 3 ejercicios
> sueltos. Debería mostrar algo más preciso para no perderse, o sea que se le
> pueden dar 2x25 a cada ejercicio y decir 6x25 y entre paréntesis decir 2:
> así, 2: así y 2: así. Por ejemplo: 6x25 (2: o.kick 2: Tec L 2: Band) esta
> sería una forma o propón una muy entendible.

### 3. Análisis debería empezar por lo de hoy

> En análisis debería mostrarse en orden invertido las sesiones, que la primera
> que uno encuentre sea la de hoy o la próxima.

### 4. Pedir entrar a una comunidad no dice nada

> Al solicitar unirse a comunidad debe llegar un aviso satisfactorio de que la
> solicitud se realizó porque hasta el momento no dice nada. Y mostrar ahí
> mismo que solicitud está pendiente que ya se envió.

### 5. Se aprueba un plan sin poder verlo

> En categoría iniciación avanzado: Se pidió un plan al entrenador, llegó la
> solicitud y al revisar no aparece en plan detallado para aprobar, solo
> aparecen algunos datos: Lo que pidió, La fase (sin fase claro), Microciclo,
> Auditoría, y el apartado para firmar o rechazar. Pero si no detalla el plan
> no sé qué estoy aprobando. Entonces aquí debe mostrar todas las sesiones,
> pero no de corrido en la misma pantalla sino en listado, por ejemplo Fase >
> Mesocilo > Microcilo > Sesión. La sesión puede superponerse en un widget.

### 6. Aprobar varias veces crea varios planes

> Dar en aprobar a un plan solicitado cambia el estado de Solicitudes a Ya
> respondidas. Pero al volver a entrar se deja volver a aprobar o rechazar. Si
> ya está aprobado debería aparecer alguna otra opción. Si le doy varias veces
> en aprobar se siguen aprobando y crea varios planes.

### 7. Hay que cerrar la app para ver lo que uno acaba de hacer

> Al dar aprobar no se actualiza en tiempo real la app. Toca cerrar y entrar de
> nuevo para verlos en Ver Plan. No se si ocurre con más opciones. Todo se
> debería actualizar sin cerrar la app.

### 8. El plan aprobado dice 0m y 0 sesiones

> Con respecto al punto 5, dije que no se detallan las sesiones y al ir al plan
> aprobado tampoco muestra distribución de plan, de hecho, dice 0m 0 sesiones.

### 9. El consentimiento sigue reteniendo a una adulta

> El consentimiento sigue impidiendo entregar el plan al nadador, cuando el
> nadador se supone es mayor de edad, esto no debería bloquearlo.

### 10. «Empezar un macrociclo» se niega en vez de preguntar

> Como Entrenador: Al seguir el flujo Ver Plan > Nadadores > Empezar un
> macrociclo (con un nadador agregado) > Aparece el aviso de completar ficha
> (Prueba y Estilo Objetivo). Se supone que empezar un macrociclo debe dirigir
> a generarle un macrociclo a este deportista y ahí se define la prueba y el
> estilo objetivo, pero el aviso no deja avanzar.

### 11. Firmó un macrociclo sin haber visto una sola sesión

> Siguiendo el flujo como entrenador: Generar > El Macrociclo > Pedir el
> Macrociclo > Aprobar. Este se dejó seguí muy bien y se dejó firmar y entregar
> a la nadadora de prueba. Faltó: No seguí observaron las sesiones que el
> generador creó, así que se firmó sin verlas. Y al ver su macrociclo en la
> pantalla de Ver Plan > Nadadores. No se deja ver tampoco las sesiones
> creadas. Para corregir las sesiones hay que arreglar esto. (Nadadora de
> prueba categoría Iniciación)

### 12. La demostración se mezcla con lo real

> Si el nadador entra a una comunidad, luego de haber estado sin comunidad y
> haber realizado un mesociclo de demostración, la app debe limpiarle la
> interfaz de los datos de demostración, para que el plan nuevo que solicite o
> los planes que le lleguen no se mezclen con lo que haya de demostración.

---

## Cómo los clasifico, y por qué

La regla es la que ya está escrita en la T088 de la 023: **lo que es de esta
tanda se queda en esta rama, lo demás se va con su razón.** Un hallazgo sobre
lo que la 023 acaba de cambiar no es trabajo nuevo: es que la 023 no estaba
terminada.

### Van en la 023, en esta misma rama (seis)

El PR #32 sigue abierto hasta que cierren, que es la regla de siempre.

| # | Por qué es de la 023 |
|---|---|
| **4** | **La puerta que puso la US2 manda a un sitio mudo.** El texto nuevo dice «busca tu grupo desde Ajustes»; el camino al que ella misma lo manda no contesta. La puerta no está terminada mientras lo que hay detrás no diga nada. |
| **6** | **Es la US1.** La 023 hizo que aprobar escribiera de verdad. Ahora aprobar dos veces escribe dos veces. El defecto no existía antes porque la aprobación no hacía nada; lo creó el arreglo. |
| **7** | **También la US1.** La firma aterriza y la pantalla no se entera. Media US1: escribe, pero no vuelve a leer. |
| **8** | **Es mío, y es un arreglo a medias.** Mi propio recorrido encontró que la lista trae los planes sin sus sesiones, y arreglé **la frase del borrado** en vez de la causa. El «0m 0 sesiones» es la misma mentira saliendo por otra pantalla. |
| **9** | **Es la US3.** La historia dice que una adulta deja de ser menor. Si sigue retenida, la historia no está hecha. |
| **10** | **Pendiente de medir** — ver abajo. Cae en la 023 o fuera según lo que mida. |

### Feature 024 — el plan se puede leer antes de firmarlo (dos)

**Hallazgos 5 y 11.** Son el mismo problema por dos puertas: las sesiones no se
ven **en ninguna parte**, ni antes de firmar ni después.

Esta es la más importante de las doce, y conviene decir por qué: la 023 hizo
que su firma aterrizara y estampara la metodología. Ahora firma de verdad algo
que no puede leer. Una firma sobre contenido invisible es peor que una firma
que no se guardaba.

Es feature propia y no corrección, porque lo que pide es una pantalla nueva con
la navegación que él mismo describió: **Fase > Mesociclo > Microciclo >
Sesión**, con la sesión superpuesta en un widget.

**El arreglo del hallazgo 8 va en la 023 y es lo que la hace posible**: mientras
los planes se lean sin sus sesiones, no hay nada que mostrar.

### Feature 025 — la sesión dice lo que significa (dos)

**Hallazgos 1 y 2.** El vocabulario y la notación. No es corrección de nada que
la 023 tocara: es trabajo de contenido, y de los dos el 2 puede además esconder
un defecto de aritmética (250 m declarados contra lo que se ve), que hay que
medir antes de decidir si es presentación o es la derivación repartiendo mal.

Su propuesta de notación —`6x25 (2: o.kick 2: Tec L 2: Band)`— queda escrita
aquí como punto de partida, no como decisión cerrada.

### Al roadmap, para una tanda posterior (dos)

**Hallazgos 3 y 12.** No se parecen entre sí ni a nada de arriba, y ninguno es
de la 023. El 3 es orden de listado; el 12 es higiene de datos entre la
demostración (013) y la comunidad (012), y no es menor: mezclar un plan de
demostración con uno real es de las cosas que hacen desconfiar de todo lo
demás.

Van al roadmap con su razón, y lo más probable es que su próximo recorrido les
sume compañía antes de que valga la pena abrir la tanda.

---

## Lo que hay que medir antes de dar la clasificación por buena

Tres hallazgos tienen dos causas posibles, y la causa decide dónde van. No se
razonan: se miden.

**Hallazgo 9 — el consentimiento.** Lo que ya comprobé: la fecha se escribe y
se lee igual (`AAAA-MM-DD` → `DateTime.tryParse`), y la regla de edad vive en
un solo sitio. Entonces, o **su ficha no tiene fecha** —porque la creó antes de
que la US3 existiera, y entonces es dato y no código— o **la tiene y la puerta
no la mira**, y entonces la US3 está a medias. La medición es abrir su ficha y
ver si la fecha está puesta.

**Hallazgo 10 — «Empezar un macrociclo».** Si su ficha **sí** tiene prueba y
estilo objetivo y la puerta igual se niega, es el mismo defecto de lectura que
la US2 cerró para la categoría, saliendo por otro campo: **va en la 023**. Si
**no** los tiene, la puerta dice la verdad y lo que está mal es el flujo —
«empezar» debería llevarle a definirlos, no negarse—, y entonces es de la
pantalla que construyó la 017: **va fuera, con el 5 y el 11**.

**Hallazgo 2 — los 250 m.** Si el total y la suma de las partes no cuadran, hay
un defecto de aritmética debajo de lo que parece un problema de presentación, y
es otra vez el defecto de siempre: un número calculado de una forma y mostrado
de otra.

---

## Lo que salió al medirlo, el 2026-12-16 por la tarde

Las ocho tareas que esta tanda abrió están cerradas. Lo que sigue es solo lo que
la medición cambió respecto de lo que escribí arriba, que es lo que vale la pena
conservar: lo demás está en los mensajes de los commits.

### El hallazgo 6 no estaba donde yo dije, y estaba en dos sitios

Escribí que había que medir dónde nace el duplicado: si en el estado de la
petición o en la escritura del plan. **Era ninguna de las dos**, y era la misma
forma dos veces: **el identificador del plan tenía dos casas.**

En el editor, lo que viaja a firmarse se construye desde el plan generado, que
se quedaba sin el identificador que el guardado le había dado. Medido:
`planId=plan-1  planRevisado.id=null`. Y un plan sin identificador nace como
borrador antes de firmarse, así que cada firma dejaba un plan de más.

En la cola, una petición ya respondida se abre otra vez desde «Ya respondidas»
con el botón encendido, y el borrador se vuelve a generar en memoria sin
identificador: creaba un plan **nuevo** y dejaba huérfano aquel al que la
petición ya señalaba.

### El hallazgo 9 no era la fecha de nadie

Las dos hipótesis de arriba estaban las dos equivocadas. La pantalla del plan
pide un conjunto —quiénes pueden recibir— cuyo valor por omisión es el conjunto
vacío, elegido así a propósito para fallar cerrado. **Nadie se lo pasaba**, ni
por el HUB ni por la lista. Así que el diálogo de entrega marcaba a todo el
mundo como sin consentimiento, adulta o menor, antes de que el servidor llegara
a opinar. Su fecha de nacimiento no tenía nada que ver.

Es el defecto de siempre en su forma más callada: un hecho con una casa a la que
nadie escribe. No se nota como un valor equivocado; se nota como una puerta
cerrada que parece una decisión.

**Y una cosa que no cerré, porque es suya para decidir.** El cliente y el
servidor no contestan igual a «¿esta persona es mayor de edad?». El cliente
prefiere la fecha de nacimiento y, si no la hay, acepta la declaración de las
cuentas viejas; la regla del servidor mira **solo** la fecha. Así que alguien que
se registró declarándose mayor y sin fecha recibiría una casilla que el servidor
va a rechazar. Es estrecho —a quien usted inscribe, la US3 le pone la fecha— y
las dos salidas tienen coste: apretar el cliente retiene a adultos que la regla
del dominio acepta, y aflojar el servidor convierte una autodeclaración en prueba
suficiente de mayoría de edad. Queda escrito, sin decidir.

### El hallazgo 10: la puerta dice la verdad

Medido con el criterio que yo mismo fijé arriba, y sale el segundo caso:

- La lectura está sana. Una ficha guardada con una escritura y otra con la otra
  vuelven las dos enteras, «CI» incluido, que es donde el defecto de la US2 se
  habría escondido.
- Una ficha nacida del alta **no tiene** prueba ni estilo objetivo. El alta
  escribe tres cosas —nombre, fecha de nacimiento y, si viene, categoría— y
  nunca esas dos. Ninguna otra función del servidor las escribe tampoco.

Así que **el hallazgo 10 va fuera de esta tanda, con el 5 y el 11.** Usted puede
poner las dos en la ficha; lo que falta es que la negativa le lleve allí en vez
de terminar ahí. Es la misma forma que el hallazgo 4: una puerta que nombra un
camino le debe una respuesta al camino.

### El hallazgo 4 tenía dos causas, no una

«No me da ningún aviso» y «ni me muestra que quedó pendiente» no eran lo mismo.
Lo primero era silencio a secas. Lo segundo es que «Con quién entrenas» se abre
como una página propia, empujada encima de las demás, y una página empujada se
construye una vez: el HUB se enteraba de que usted pasaba a esperar y esa página
seguía diciendo lo de antes, con el botón de pedir encendido, invitándola a pedir
otra vez lo que acababa de pedir.

### Y dos pruebas mías que medían lo que no era

Las dos se cazaron igual: quitando el comportamiento y viendo que no pasaba nada.

- La del doble toque buscaba el botón por su texto, y pasaba con el cerrojo
  quitado porque mientras firma el botón dice «Firmando…» y no lo encontraba.
  Estaba midiendo la etiqueta.
- La del aviso al pedir entrar buscaba el nombre de la comunidad por toda la
  pantalla, y pasaba con el aviso quitado porque la tarjeta de «Lo que pediste»
  también lo nombra. Estaba midiendo la otra mitad del arreglo.

### Lo que queda pendiente de esta lista

- **Hallazgo 2** (los 250 m) sigue sin medir: va con el 1 en la feature de la
  sesión legible, y la aritmética hay que comprobarla antes de tocar nada.
- **Hallazgos 1, 2, 3, 5, 11 y 12** siguen fuera de esta tanda, y ahora el 10
  con ellos.
- Las features que los recogen **no están creadas todavía**: espero su aviso,
  como quedamos.
