# La tanda de correcciones, feature 018

**2026-12-12.** Nueve de los diez hallazgos cerrados. El séptimo queda abierto a
propósito y al final se dice por qué.

Este documento cuenta lo que la tanda encontró al construirse, no lo que la spec
decía que iba a encontrar. Las dos cosas no coinciden, y la diferencia es el
valor de haber medido.

## Tres descripciones del roadmap estaban mal

Las diez entradas se escribieron desde su recorrido en el Pixel 7, mirando la
pantalla. Eso basta para saber que algo está roto y no para saber qué.

**El hallazgo 3 no era un filtro.** Decía que la pestaña `Nadadores` filtraba
distinto que `Análisis`. Las dos pantallas hacen la misma consulta; lo que
cambia es **cuándo**. El HUB mantiene vivos sus destinos en un `IndexedStack`,
cada uno lee su lista una vez en `initState`, y un destino visitado antes de
aceptar a alguien se queda con la lista de antes.

Y había **una tercera lista rancia que nadie había nombrado**: los chips con los
que filtra sus planes, en `planes_del_entrenador.dart`. Así que después de
aceptar a una nadadora tampoco podía filtrar sus planes por ella. Apareció por
sondear `lib/`, no por leer el recorrido.

Lo que más dice de este hallazgo es que **el mecanismo para arreglarlo ya
existía**. La feature 012 construyó un contador que se incrementa al aceptar a
alguien, lo gastó como llave en `Análisis` y en ninguna otra pantalla, y **no
escribió ni una prueba que lo mencionara**. Siete features después seguía a
medio conectar. Su propio comentario describía el defecto.

**El hallazgo 5 eran dos definiciones, no una compuerta circular.** La pantalla
de la nadadora tenía su `_fichaCompleta`, que pedía categoría y prueba objetivo;
el dominio tenía `Nadador.faltas`, que pedía nombre, categoría y estilo. La
misma ficha estaba completa para él e incompleta para ella según quién
preguntara.

Y la razón que `faltas` llevaba escrita para exigir el estilo —«sin él no se
puede validar la distribución de estilos»— **era falsa**. El criterio que valida
esa distribución lee el estilo del plan, y el plan lo recibe de la petición. La
ficha no participaba. Está medido de forma diferencial: dos peticiones con
estilos distintos, y lo que la auditoría nombra sigue a la petición, en un
archivo donde no se construye ningún `Nadador`.

**El hallazgo 8 no es un defecto: es una trampa.** La lista de zonas escrita a
mano y el orden del enum coinciden hoy, exactamente. Lo que pasaría el día que
alguien añada una zona es que no fallaría nada: el generador compondría planes
algo equivocados en silencio, y el único síntoma sería un descanso puesto donde
no tocaba. Contados bien eran 37 usos en doce archivos, no los diez que el
roadmap decía.

## La forma de defecto que esta tanda recoge, por octava vez

**Una feature añade una segunda fuente de un hecho y todos los lectores que solo
conocían la primera se quedan atrás, sin que nada falle.** Ocho apariciones:

1. Un plan generado que no se persiste, y tres síntomas de esa única causa.
2. El contador de la comunidad, gastado en una pantalla de tres.
3. Dos definiciones de «ficha completa», una por cada lado de la app.
4. El índice de términos y la Biblioteca, que respondían distinto al mismo
   nombre.
5. `conoceNombreBase` y `buscar`, que habrían respondido distinto a un sinónimo.
6. El filtro de mayúsculas del analizador, que era un vocabulario disfrazado.
7. La lista de zonas y el enum.
8. Un implemento ausente que se confunde con un implemento decidido.

La octava se encontró **dentro de la reparación de la primera**: al encoger la
regla del perfil, `faltasParaElMacrociclo` iba a perder el estilo objetivo sin
que nadie lo pidiera. Se vio antes de romper nada porque esta vez se buscaron
los lectores de la regla que se cambiaba. Fue la única de las ocho que no hubo
que descubrir rota.

Y la cometió el propio candado del hallazgo 8 mientras lo arreglaba: el primer
`grep` de los usos se quedó corto por un `head` y dejó fuera ocho de ellos.
Apareció porque el compilador no deja pasar un nombre que ya no existe.

## Los candados se equivocaron, y eso es lo que los hace servir

El candado de las listas de nadadores falló **tres veces antes de acertar**, y
las tres quedan escritas donde pasaron:

- buscaba el texto `List<Nadador>` en el cuerpo del estado y sacaba una cuarta
  pantalla que lo tiene dentro de un `FutureBuilder`, donde no cachea nada;
- buscaba la llave en los 220 caracteres siguientes a la llamada, y el
  comentario que explica la llave ocupa más, así que medía que ninguna de las
  tres estaba cubierta estando las tres cubiertas;
- contaba la declaración del constructor como sitio de construcción, porque su
  ventana de 30 caracteres hacia atrás cortaba justo en `const`.

Las tres las encontró su propio control negativo. Un candado en el que no se
confía no sirve, y la confianza se gana con las veces que falló.

## Dos pruebas viejas eran cables trampa, y uno pasaba por la razón contraria

La feature 002 dejó dos pruebas afirmando que en minúsculas una palabra
desconocida se perdía, con el motivo escrito: «así el día que la 018 lo arregle,
esto falla y avisa de que ya está hecho».

Funcionó. Pero con el sinónimo declarado **habría seguido pasando**, y por la
razón opuesta: `Rozando superficie` ya no se traga, se entiende. Una prueba que
pasa por el motivo contrario al que dice es peor que una que falla, porque nadie
viene a mirarla. Se invirtieron en vez de borrarse, y ahora miden las dos cosas
aparte.

## Arreglarlo del todo reportó de más, que es el otro modo de fallar

Quitar el filtro de mayúsculas a secas hizo que su propio corpus empezara a
avisar de que `continuo` y `c/brazo` no están en la Biblioteca. Las dos son
suyas y las dos son válidas. Convertir un silencio en un muro de avisos sobre
notación correcta no es arreglarlo: un aviso que sale siempre no se lee.

El filtro era un vocabulario disfrazado —«lo que él escribe en mayúsculas es un
nombre de ejercicio»— que acertaba casi siempre y fallaba justo donde no escribe
así. Lo que quedó no mira cómo teclea: si la serie no declaró estilo, esas
palabras eran todo lo que traía y solo pueden haber querido ser un ejercicio.

## Su respuesta cambió el diseño del décimo, y a mejor

El plan era guardar una *familia* por ejercicio —solo patada, solo brazada,
ninguna— y derivar el implemento con la regla del 90% que él había descrito. Al
leer la hoja que llenó salieron cinco ejercicios marcados «solo patada» cuyas
descripciones no son de solo patada. Preguntado en vez de reinterpretado,
contestó:

> «que yo marqué sólo patada no es que el ejercicio se haga sólo en patada sino
> que es para expresar que el ejercicio lleva Aletas»

Sus marcas **son** el implemento. Eso sirve mejor al principio IV: una regla
acierta en la mayoría y se equivoca en los casos raros, y los casos raros son
suyos. Y se ve en los datos: marcó `FLECHA` con aletas en libre, espalda y
mariposa y sin nada en pecho. Aplicó su propia excepción a mano, ejercicio por
ejercicio, sin que ningún código la deduzca.

La transcripción se hizo por (estilo, ejercicio) y no por nombre. Por nombre,
`FLECHA` existe en cuatro estilos con dos marcas distintas y una se perdía: las
cifras salían 32/3/35 contra sus 31/3/36. El descuadre fue lo que lo delató.

## El séptimo queda abierto, y es una decisión suya

Los tres meses de demostración de Iniciación y Tecnificación siguen siendo dos
meses distintos y no tres. La causa está confirmada: los tres se construyen sin
fase ATR, así que el reparto por zonas es idéntico, y el componente acentuado
llega al generador **solo como el nombre del microciclo**.

Para que mueva lo que se nada hay que decidir qué cambia cada uno de Técnica,
Economía de nado y Base aeróbica. Eso es metodología, y los principios I y IV la
reservan para él. Adivinarlo sería el software decidiendo metodología y llevaría
su firma encima.

La prueba que lo mide la escribió la feature 013 honestamente, comparando la
notación de las sesiones y no los rótulos, y lleva dentro el aviso de qué subir
el día que las tres se diferencien.

## Dos cosas que aparecieron y no son de los diez

Ninguna se arregló aquí, y las dos son suyas:

1. **La priorización de estilos no tiene fila para espalda.** Declara libre,
   pecho y mariposa; espalda solo aparece como estilo complementario. Una
   nadadora cuyo objetivo sea espalda recibe un plan que la auditoría no deja
   aprobar. La sección 13 es suya.
2. **`continuo` y `c/brazo` son suyas y el glosario no las conoce.** Antes se
   perdían en silencio; ahora pasan en silencio a propósito, porque las series
   que las llevan declaran estilo. Si deben entrar en el glosario es vocabulario
   suyo.

## Dos preguntas para él

1. Los cinco ejercicios catalogados como General y marcados con aletas: tres
   `COORD` llevan brazada de otro estilo dentro y dos son salidas. ¿Se quedan
   con aletas, o alguno pasa a ninguno?
2. Una serie que se vuelve de patada por un **modificador**, sobre un ejercicio
   marcado sin implemento: ¿lleva aletas? Ahí no hay marca que leer, y es el
   único sitio donde la regla del 90% seguiría haciendo falta.
