# Los nueve hallazgos del entrenador

**Fecha:** 2026-12-15
**Quién:** el entrenador, recorriendo la app él mismo
**Qué cierra:** T062 de la feature 017

Esto es la tarea T062 y por eso empieza como tiene que empezar: **con sus
palabras, antes de que nadie las interprete.** La tanda de correcciones de la
018 nació porque tres de sus diez hallazgos no eran lo que parecían, y lo que
hizo visible la diferencia fueron las palabras que él usó. Debajo van tal cual
las escribió. Después, aparte y marcado como mío, lo que encontré al mirar el
código.

---

## 1. Sus palabras, tal cual

> 1. Con cuenta de prueba que no pertenece a ninguna comunidad pude solicitar
>    un entrenamiento y la app dio el aviso de "Esperando a tu entrenador",
>    cuando se supone que esta cuenta no está vinculada a ningún entrenador. Y
>    con otra cuenta de prueba perteneciente a una comunidad no pude solicitar
>    entrenamiento porque aparece el diálogo que "A tu ficha le falta algo, tu
>    entrenador debe completar tu categoría" y eso se supone lo resuelve el
>    alta.
>
> 2. Como nadador: La pantalla de generar debe tener la opción de escribir
>    texto también, no solo seleccionar. Si la fecha de competencia no está en
>    ninguna de esas opciones que ofrece la app entonces deja al nadador sin
>    opciones.
>
> 3. Como entrenador: al generar un plan debe ser más flexible para aprobar
>    cuando se trata de duración por minutos y distancia de piscina. Esto hay
>    que corregirlo ya que para Precompetitivo no acepta sesiones de 60 min y
>    solo está contando solicitudes de 25m de piscina. Hace el cálculo que
>    mínimo deben ser 75min y esto no encaja con la realidad.
>
> 4. El consentimiento de acudiente está bloqueando entregar un plan a un
>    nadador que es mayor de edad.
>
> 5. Los planes generados se están dejando publicar y entregar sin señalar a
>    ningún nadador y aún no está el botón para borrar estos planes generados,
>    solo aparece para borrar los que están en estado "borrador"
>
> 6. Los planes aprobados actualmente no están cambiando el estado, siguen en
>    "borrador"
>
> 7. En el alta, cuando se organiza la fecha de nacimiento desde el botón de
>    editar, al cerrar el widget, se distorsiona el tamaño de la página y queda
>    oculto el botón de continuar.
>
> 8. Al tratar de generar macrociclo como entrenador, arroja error de que falta
>    prueba y estilo objetivo, cuando si están puestas en el generador.
>
> 9. Dice que falta categoría cuando la categoría se debe estar solucionando
>    desde el alta.

Y la instrucción con la que los entregó:

> Los hallazgos seguro se enlazan con otros códigos entonces revisa muy bien
> para que todo quede funcionando perfectamente.

---

## 2. Lo que encontré

**Seis de los nueve tienen la causa localizada y una de ellas está probada con
una prueba que falla.** Las otras tres necesitan reproducirse antes de tocar
nada, y está dicho cuál es cuál.

### H9 y H1-b — la categoría del alta se pierde al leerla · CAUSA PROBADA

El alta sí pregunta la categoría (`paso_categoria.dart`), no deja avanzar sin
ella (`estado_alta.dart:297`) y la manda al servidor. El servidor la valida y
la escribe (`firebase/functions/src/perfil.ts:157`). **Hasta ahí todo correcto,
y por poco lo doy por roto sin leerlo.**

Se rompe al leerla de vuelta. El alta la guarda con el **nombre del enum** —
`estado_alta.dart:365` manda `categoria.name` — y la app la busca por el
**nombre que se muestra** — `serializacion.dart:599` llama a
`Categoria.porNombre`, que compara contra `categoria.nombre`:

| Lo que el alta guarda | Lo que la app busca | |
|---|---|---|
| `iniciacion` | `iniciación` | **se pierde** |
| `tecnificacion` | `tecnificación` | **se pierde** |
| `precompetitivo` | `precompetitivo` | coincide |
| `competitivo` | `competitivo` | coincide |
| `altoRendimiento` | `alto rendimiento` | **se pierde** |

Tres de cinco categorías se pierden calladas; dos sobreviven por casualidad de
cómo se escriben. Escribí la prueba que lo demuestra y falla en la primera:
«el alta guardó "iniciacion" y al leerla volvió null».

**Es la undécima vez que aparece el mismo defecto**: un hecho tiene dos
escrituras, y quien escribe y quien lee conocen cada uno la suya.

### H1-a — la puerta pregunta «¿tienes ficha?» donde debía preguntar «¿tienes entrenador?» · CAUSA LOCALIZADA

En `peticion_del_nadador.dart:194` la condición que decide si alguien puede
pedir entrenamiento es `ficha == null`. Pero el alta **crea una ficha a
cualquiera que se registre**, con comunidad o sin ella: `estado_alta.dart:362`
guarda el perfil y recibe un `nadadorId`. Así que quien no pertenece a ninguna
comunidad tiene ficha, pasa la puerta, manda la solicitud y la app le dice
«Esperando a tu entrenador» sobre algo que **nadie va a ver nunca**.

La pregunta correcta ya existe y vive en `dominio/comunidad/membresia.dart`.

Mismo defecto otra vez: `ficha != null` estaba haciendo de «pertenece a una
comunidad», y el mes de demostración de la 013 —que crea fichas a
desconocidos— hizo que las dos cosas dejaran de ser la misma.

### H4 — todo adulto que inscribe el entrenador es menor para la puerta · CAUSA LOCALIZADA

`edad.dart:63` decide así, y las tres reglas son correctas: manda la fecha si
la hay; sin fecha vale la declaración; **sin nada, menor**. La tercera lleva su
motivo escrito y es bueno: «el error de pedir un consentimiento que no hacía
falta se arregla; el de no pedirlo, no».

El problema es que la ficha que **llena el entrenador** no tiene dónde poner ni
la fecha de nacimiento ni la declaración: `pantalla_perfiles.dart` pide nombre,
categoría, estilo, prueba y marcas, y ninguna de las dos. Así que toda persona
que él inscribe llega a la puerta sin fecha y sin declaración, y la puerta hace
lo único que puede hacer: tratarla como menor y retener.

**La regla no está mal. Falta el campo que la alimenta.**

### H8 — el macrociclo exige en la ficha lo que el generador ya trae · CAUSA LOCALIZADA · ES DE LA 017

`faltasParaElMacrociclo` (`esqueleto_propuesto.dart:458`) exige `estiloObjetivo`
y `pruebaObjetivo` **en la ficha del nadador**. El generador los pide en su
propio formulario y los mete en la `PeticionGeneracion`, que es otro objeto.
Pedir el macrociclo lleva los dos al mismo sitio y la compuerta solo mira uno.

Y hay una incoherencia detrás que ya estaba medida: para los planes, el estilo
**sale de la petición**, no de la ficha —`el_estilo_sale_de_la_peticion_test.dart`
lo demuestra, y `nadador.dart` dice por qué exigir la prueba en la ficha era
circular—. Para los macrociclos sigue saliendo de la ficha. **Las dos puertas
no están de acuerdo sobre dónde vive el mismo hecho.**

Este es de la 017: la colisión solo existe porque esta feature abrió la puerta
del generador. En mi propio recorrido lo vi de refilón y lo anoté como «la
ficha incompleta se descubre tarde»; lo suyo es más preciso y es el mismo.

### H5 — publicar no exige nadador, y borrar solo existe para borradores · CAUSA LOCALIZADA

Dos cosas distintas dentro de un hallazgo:

- **Publicar sin nadador.** `ciclo_vida_plan.dart:63` solo comprueba que el
  plan esté aprobado. A quién va dirigido es otra entidad, `Asignacion`, que se
  escribe **después** (`guardar_macrociclo.dart:209-211`). Nada obliga a que
  exista. El sistema ya sabe que ese estado existe: `permisos.dart:51` dice
  «uno publicado sin asignar no es de este nadador» y se limita a hacerlo
  invisible en vez de impedirlo.
- **Borrar.** `plan.dart:199` lo permite solo si `estado == borrador && macrocicloId == null`.

### H6 — aprobar no cambia el estado · NO REPRODUCIDO

Lo leí entero y **el camino que leí funciona**: el ciclo de vida
(`ciclo_vida_plan.dart:47`), la cola del entrenador
(`cola_del_entrenador.dart:731`), la escritura en Firestore
(`repositorios_firestore.dart:123`) y las reglas (`firestore.rules:209-219`)
hacen lo correcto. Las tarjetas del Home que usted vio en el recorrido
—«Esperando tu firma 1», «Aprobados sin entregar 1»— dicen que por ahí sí se
firma.

**Así que o se rompe por otro camino o depende de algo que no sé.** No lo voy a
suponer: la primera tarea es reproducirlo con usted diciéndome desde qué
pantalla aprobó.

### H2 — la nadadora solo puede elegir entre cuatro plazos · CAUSA LOCALIZADA

`peticion_del_nadador.dart:472` ofrece 2, 4, 8 o 12 semanas, más «No lo sé». Una
competencia en seis semanas, o el 14 de marzo, no tiene por dónde entrar.
Usted mismo sí tiene selector de día en la pantalla de estructura; ella no.

### H7 — el selector de fecha deja oculto el botón · NO REPRODUCIDO

`pantalla_alta.dart:90` tiene la forma correcta: `Expanded` con scroll dentro y
el botón fuera, que es justo lo que debería impedirlo. Así que lo que usted vio
pasa por algo que no se ve leyendo —el teclado del modo de escribir la fecha,
o cómo la web rehace el viewport al cerrar el diálogo—. **Hay que reproducirlo
antes de tocarlo**, y usted vio que era al entrar por el botón de editar, que
es el dato que más acota dónde mirar.

### H3 — el volumen mínimo bloquea, y el cálculo ignora la piscina · CAUSA LOCALIZADA

La cuenta está en `ritmos.dart`: Precompetitivo a 25 m/min, mínimo 1800 m,
1800 ÷ 25 = **72 minutos**. Por eso rechaza 60. (Usted recordaba 75; es 72,
y da igual: el problema es el mismo.)

Y el archivo lleva escrito desde que se creó exactamente este momento:

> «Esto es un supuesto nuestro, no una regla del entrenador. Su metodología no
> declara ritmos medios por categoría... Vive en un solo lugar a propósito,
> para que él pueda corregirlo de una vez cuando lo contraste con la realidad
> de su grupo.»

Lo de la piscina es verdad y es preciso: `EstimacionDuracion` recibe **solo la
categoría** y nunca `longitudPiscina`, así que estima lo mismo para 25 que para
50 m.

---

## 3. Lo que decidió hoy

| | Pregunta | Su respuesta |
|---|---|---|
| H3 | Cuando el volumen no cabe en los minutos | **Avisar, y que usted decida** — deja de bloquear |
| H3 | Si la piscina cambia la estimación | **Sí, con un valor conservador que yo decida**, marcado como supuesto |
| H5 | Hasta dónde llega el borrado | **Cualquier plan, con confirmación** |

**Y una cosa que le debo decir sobre la piscina, porque va en contra de lo que
busca.** En piscina de 25 hay el doble de impulsos de pared, y por eso los
tiempos de piscina corta son **más rápidos** que los de larga. Así que meter la
longitud en la cuenta hace que 50 m salga algo **más lento**, no más rápido: la
app pediría más minutos, no menos. La diferencia real ronda el 2%, que sobre 72
minutos es **uno solo**. Lo construyo porque usted lo pidió y queda marcado como
supuesto nuestro, pero **lo que de verdad le desbloquea los 60 minutos es su
primera respuesta**, no esta. Con el aviso en lugar del bloqueo, esta cifra
pasa a decidir solo cómo está redactado el aviso.

**Y sobre el borrado**: eligió poder borrar cualquier plan, incluido lo ya
entregado. Es su decisión y así queda. Lo que haré es que la confirmación diga
lo que se pierde —cuántas sesiones, si está entregado, si ella ya nadó
algo— para que nunca se borre a ciegas.

---

## 3-bis. Dos correcciones suyas, del 2026-12-15 por la tarde

### El ritmo no es 25, es 50 — y eso rompe la rampa entera

Sus palabras:

> El supuesto de 25/min está mal, más bien debería poner 50/min, está más
> cercano a la realidad.

Con 50 m/min, Precompetitivo necesita **36 minutos** para sus 1800 m en vez de
72, y una sesión de 60 pasa de sobra. Eso resuelve el hallazgo 3 de raíz.

**Pero no puedo cambiar solo ese número, y conviene que lo vea escrito.** La
tabla entera es ésta, y las categorías de arriba están **por debajo** del valor
que usted acaba de dar:

| Categoría | Ritmo hoy | Volumen mínimo | Minutos que pide hoy |
|---|---|---|---|
| Iniciación | 15 m/min | 500 m | 34 |
| Tecnificación | 18 m/min | 800 m | 45 |
| **Precompetitivo** | **25 m/min** → usted dice **50** | 1800 m | 72 → **36** |
| Competitivo | 33 m/min | 4000 m | 121 |
| Alto Rendimiento | 40 m/min | 5000 m | 125 |

Si Precompetitivo pasa a 50 y Competitivo se queda en 33, **una nadadora
competitiva nadaría más lento que una precompetitiva**, que no puede ser. O la
rampa entera estaba escalada a la mitad, o los números de arriba también son
suyos de revisar.

**No los invento.** Lo que haré en la tarea C1-bis es pedirle los cinco, con
esta tabla delante, y dejarlos todos en el mismo sitio donde ya viven. Y como
el bloqueo pasa a ser aviso (su otra decisión), ningún número de éstos vuelve a
impedirle generar nada: deciden qué dice el aviso.

### El hallazgo 6 tiene fecha de nacimiento: la feature 015

Sus palabras:

> Los planes fueron aprobados desde "Ver Planes" y desde el "Generador" y no
> cambiaron de estado Borrador. Pero esto pasó desde las pruebas que hice desde
> la Feat 015, antes de eso sí funcionaba.

**Esto deja de ser «hay que reproducirlo» y pasa a ser una regresión con
sospechoso.** `CicloVidaPlan.aprobar` (`ciclo_vida_plan.dart:47`) hace una cosa
antes que nada: le pide los impedimentos a la auditoría, y **si hay alguno
devuelve `TransicionRechazada` y el plan se queda en borrador**. La 015
introdujo la repetición compuesta —`25 Rozando superficie + 25N`—, que es una
forma de serie que no existía cuando se escribieron los criterios.

La hipótesis, que **hay que medir y no dar por buena**: algún criterio de la
auditoría no sabe leer una repetición compuesta, devuelve impedimento, la
aprobación se rechaza, y las dos pantallas por las que usted pasó no se lo
dicen con claridad. Encajan las tres cosas que usted contó: que falla desde la
015, que falla desde dos pantallas distintas, y que el plan se queda donde
estaba.

La tarea B1 deja de ser «reproducir a ciegas» y pasa a ser: aprobar un plan con
repetición compuesta y otro sin ella, y ver si solo falla el primero. Si fallan
los dos, la hipótesis era falsa y se dice.

---

## 3-ter. La tabla cuadrada, 2026-12-15

> Cuadra la tabla de metros por minuto para todas las categorías teniendo en
> cuenta el promedio de 50/min.

Su frase admite dos lecturas —que Precompetitivo sea 50, o que el promedio de
las cinco sea 50— y **la tabla de abajo cumple las dos a la vez**: Precompetitivo
queda en 50 exacto y la media de las cinco da 50 exacto. No fue buscado; salió
así al cuadrarla y por eso la propongo.

| Categoría | Hoy | **Propuesta** | Ritmo por 100 m | Volumen mínimo | Minutos que pediría | Volumen máximo | Minutos |
|---|---|---|---|---|---|---|---|
| Iniciación | 15 | **25** | 4:00 | 500 m | 20 | 800 m | 32 |
| Tecnificación | 18 | **35** | 2:51 | 800 m | 23 | 1000 m | 29 |
| Precompetitivo | 25 | **50** | 2:00 | 1800 m | **36** | 2200 m | 44 |
| Competitivo | 33 | **65** | 1:32 | 4000 m | 62 | 5000 m | 77 |
| Alto Rendimiento | 40 | **75** | 1:20 | 5000 m | 67 | 6000 m | 80 |

**Su sesión de 60 minutos en Precompetitivo deja de ser imposible por mucho**:
pasa de pedir 72 minutos a pedir 36.

### Lo que descarté, y por qué conviene que lo vea

Lo primero que probé fue **doblarlo todo** (25 → 50 es ×2), que es la
corrección más simple y la que parece seguirse de su frase: daría 30, 36, 50,
66 y 80. **La descarté por los dos extremos.**

- **Arriba**, 80 m/min es 1:15 por cada 100 m **contando las pausas**, durante
  una sesión entera de 5 o 6 km. Eso no es un ritmo de entrenamiento: es casi
  ritmo de prueba sostenido una hora y cuarto.
- **Abajo**, 30 m/min pondría a una niña que está aprendiendo nadando 500 m en
  17 minutos. Lo que se le va a una sesión de iniciación no es nado lento: son
  las explicaciones y el tiempo de pie en la pared, y eso no se dobla porque se
  haya doblado otra cosa.

La rampa real **está más apretada** de lo que decía la tabla original: las
categorías de abajo pierden tiempo en instrucción y las de arriba lo pierden en
pausas largas del trabajo de calidad. Ninguna de las dos nada el doble de
rápido que su vecina.

### Dónde estoy menos seguro, y qué miraría usted

Las tres del medio salen de su número y de la aritmética. **Las dos de los
extremos eran mías**, y eran las que le pedí comprobar contra lo que ve en la
piscina — **las confirmó las dos** (ver abajo):

- **Iniciación a 25 m/min**: ¿sus sesiones de iniciación son de 20-30 minutos
  de nado efectivo, o de bastante menos?
- **Alto Rendimiento a 75 m/min**: ¿una sesión suya de 5000 m cabe en 67-80
  minutos, o le lleva más?

Y lo que baja el riesgo de todo esto: **con el bloqueo convertido en aviso
—decisión suya de hoy— ninguno de estos cinco números puede volver a impedirle
generar nada.** Solo deciden qué dice el aviso. Equivocarse en uno cuesta una
frase mal calibrada, no un plan que no se puede hacer.

### Confirmada por él, 2026-12-15

> La propuesta de los m/min encaja muy bien. Las sesiones llevan ese tiempo de
> nado efectivo, lo demás es el tiempo de explicación, así está bien.

**Y con eso la tabla deja de ser una estimación nuestra y pasa a ser suya.** Los
dos extremos, que eran los únicos que no salían de su número, quedan
confirmados contra lo que ve en la piscina.

Lo que añade esa frase es más importante que la confirmación, y hay que
escribirlo donde viven los números: **estos minutos son de nado efectivo, no de
sesión completa.** Una sesión de Precompetitivo de 60 minutos declarados son 36
de nado y 24 de explicación, y la cuenta cuadra con holgura. La comprobación
compara nado efectivo contra duración declarada, así que se equivoca siempre
del lado seguro: si sobra tiempo para explicar, mejor.

Esa frase va **en `ritmos.dart`, con sus palabras**, porque es lo único que
explica por qué 36 minutos de nado caben en una sesión de 60 sin que falte
nada.

### Dónde se codifica

En `lib/dominio/generacion/ritmos.dart`, que es donde ya viven y donde el
propio archivo dice que viven «en un solo lugar a propósito, para que él pueda
corregirlo de una vez cuando lo contraste con la realidad de su grupo». Va en
la tanda de correcciones nueva, en C1-bis, **no en la 017**: su PR ya está
abierto y es «el macrociclo desde el generador», no un cambio de metodología.

---

## 4. El flujo de tareas

Ordenado por dependencia, no por número de hallazgo. **Cada tarea lleva su
control**: la forma de comprobarla es quitar lo construido y ver qué prueba se
cae, no razonar que funciona.

### Bloque A · Los hechos de la ficha (bloquea todo lo demás)

Los cuatro son el mismo defecto con cuatro caras: un dato del nadador se
escribe en un sitio y se lee en otro.

- **A1 · La categoría sobrevive al viaje** (H9, H1-b). Una escritura y una
  lectura de la misma palabra. La prueba ya está escrita y falla hoy; recorre
  **las cinco categorías**, no una, porque dos pasan por casualidad y una
  prueba que use precompetitivo no mediría nada. Incluye decidir qué pasa con
  las fichas ya guardadas con la palabra vieja.
- **A2 · La puerta pregunta por el entrenador, no por la ficha** (H1-a). Y la
  prueba lleva las dos mitades: sin comunidad no se puede pedir, **con**
  comunidad sí. Sin la segunda, cerrar la puerta a todo el mundo pasaría.
- **A3 · La ficha del entrenador recoge la edad** (H4). Fecha de nacimiento y,
  para quien no la quiera dar, la declaración de mayoría. La regla de `edad.dart`
  **no se toca**: se le da lo que le falta. El control: quitar el campo y ver
  que una adulta vuelve a quedar retenida.
- **A4 · El macrociclo acepta lo que el generador trae** (H8). Que las dos
  puertas estén de acuerdo sobre dónde vive el estilo y la prueba objetivo. El
  control es constitucional y es el que importa: `modeloDeLaPrueba` y
  `modeloDelNadador` **siguen siendo suyos** y llenarlos desde la petición
  tiene que seguir rompiendo las dos aserciones que ya existen.

### Bloque B · Los estados del plan

- **B1 · La regresión de la 015** (H6). Ya no es a ciegas: aprobar un plan
  **con** repetición compuesta y otro **sin** ella, y ver si solo falla el
  primero. Las dos mitades son la prueba; sin la segunda, cualquier fallo de
  aprobación pasaría por éste. Si fallan los dos, la hipótesis era falsa y se
  dice así.
- **B2 · Publicar exige nadador** (H5-a). Y una revisión de los que ya están
  publicados sin nadie.
- **B3 · Borrar cualquier plan, con su coste dicho** (H5-b, su decisión de
  hoy). La confirmación nombra qué se pierde. Y esto **caduca la frase** que la
  017 puso en la pantalla de estructura: en cuanto un mesociclo se pueda
  borrar, la prueba `T049` falla a propósito y la frase tiene que irse. Ya está
  construida para fallar; es la única tarea de esta tanda que avisa sola.

### Bloque C · Lo que la app acepta

- **C1 · El volumen avisa en vez de bloquear** (H3, su decisión). El aviso dice
  cuánto cabe de verdad en los minutos declarados, no solo que no cabe.
- **C1-bis · Los cinco ritmos** (su corrección de hoy). **Ya está cuadrada**,
  en la sección 3-ter: 25 / 35 / 50 / 65 / 75, con Precompetitivo en 50 y la
  media de las cinco en 50. Falta codificarla y que usted confirme los dos
  extremos, que son los únicos que no salen de su número.
- **C2 · La piscina entra en la cuenta** (H3, su decisión), con el valor
  conservador y marcado como supuesto, y con la advertencia de arriba escrita
  al lado para que nadie lo lea como una mejora que no es.
- **C3 · La nadadora escribe su fecha** (H2). Los cuatro plazos se quedan como
  atajo y se añade el día concreto, como el que usted ya tiene.

### Bloque D · El recorrido

- **D1 · Reproducir H7 y arreglarlo** (H7). Entrando por el botón de editar,
  que es por donde usted lo vio.

### Bloque E · Lo que sigue abierto de mi propio recorrido

- **E1 · La ficha incompleta se descubre tarde.** Queda resuelto de otra manera
  por A4; hay que comprobar que ya no pasa en vez de darlo por hecho.
- **E2 · El botón flotante tapa un nombre** de la lista de nadadores.
- **E3 · Una semana del macrociclo no produce sesión** y nadie lo dice: 13
  microciclos donde las semanas son 14. **De la derivación (009)**, no de esta
  tanda, y necesita decisión propia.

---

## 5. Qué va en qué rama

**Uno solo es de la 017: A4.** Es lo que T062 manda hacer —lo que es de esta
feature se arregla en esta rama— y es verdad que la colisión solo existe porque
la 017 abrió la puerta del generador.

**Los demás son una tanda de correcciones nueva**, como lo fue la 018. Tocan el
alta, la puerta del consentimiento, el ciclo de vida del plan y la pantalla de
la nadadora: cuatro features anteriores. Meterlos en la 017 haría que su PR
dejara de ser «el macrociclo desde el generador» y pasara a ser otra cosa.

Eso deja la 017 lista para su PR en cuanto A4 esté, y la tanda nueva empieza
limpia con los ocho restantes más los tres de mi recorrido.
