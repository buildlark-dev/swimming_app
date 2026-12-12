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

---

# El recorrido de la PWA, 12 de diciembre

Hecho sobre el emulador sembrado, en el orden que pide el `quickstart`, porque
para el hallazgo 2 el orden **es** el defecto. Lo que sigue es lo que se vio,
no lo que las pruebas dicen.

## Lo que pasó

**V1 — un plan generado sobrevive.** Generé un microciclo desde el formulario,
salí del editor sin firmar y fui a `Ver Plan`: ahí estaba, **«Microciclo:
Técnica de eficiencia», Borrador**, con su botón de borrar. Lo abrí: las mismas
sesiones, los mismos 6000 m, el mismo sello —Issurin 2010, Filipas 2023,
Arroyo-Toledo 2021— y la misma tabla de zonas. Lo borré y se fue. Después armé
un macrociclo de 8 semanas para Ana María (3 mesociclos, 7 microciclos, 21
sesiones): sus mesociclos son borradores y **no llevan botón de borrar**.

Una corrección al `quickstart`: su paso 6 dice «rechazado, con el motivo que da
el repositorio». No es eso lo que se ve. El control no se ofrece —`sePuedeBorrar`
lo decide y la pantalla no pinta señuelos apagados (H12)— así que no hay motivo
que leer. El repositorio lo vuelve a comprobar, y eso lo mide la prueba de
integración, no el recorrido. Hay que reescribir el paso.

**V2 — la nadadora aceptada aparece en todas partes.** Con cero solicitudes
esperando, la portada **no anuncia nada**, que es la mitad vacía del aviso.
Entré como `nadadora.demo` y pedí entrar en el Club Acuático del Valle. Volví
como entrenador y la portada decía **«Alguien quiere entrar en tu comunidad /
Verlas»**; el enlace llevó a `Generar` → `Solicitudes`, con Mariana Trujillo
arriba. La acepté, fui a `Ver Plan` → `Nadadores` **sin recargar**: ahí estaba.
`Análisis`: ahí estaba. La saqué de la comunidad y desapareció de las dos. El
defecto que él vio ya no está.

**V3 — la compuerta la deja pasar.** El formulario de nuevo perfil, vacío,
reclama exactamente dos cosas: el nombre y la categoría. Ni una palabra del
estilo ni de la prueba objetivo, con los dos campos en blanco. Guardé una ficha
con nombre y categoría nada más y la aceptó; en Firestore quedó sin
`estiloObjetivo` y con `pruebaObjetivo` vacía. Entré como Mariana —categoría
Precompetitivo, **sin prueba objetivo**— y `Generar` le dio **las seis
preguntas**, no la negativa. Las dos primeras son «¿Qué quieres trabajar?» y
«¿Qué prueba te viene?», que es justo lo que la negativa le exigía traer hecho.

El paso 5 —borrarle la categoría y ver que la rechaza nombrando solo la
categoría— no se caminó: desde la cuenta de la nadadora no hay dónde borrarla.
Se ve igual por el otro lado, en la ficha de Lucía Mesa, que dice **«Falta la
categoría: sin ella no se puede validar el volumen»** y nada más.

**V4 — sus inflexiones, y nada tragado.** En el editor:

| Escrito | Resultado |
|---|---|
| `8x50 Rozando superficie` | resolvió: la serie lee **`8x50 m · ROZAR SUPERFICIE`** |
| `25 Rozandu superficie` | **Sin interpretar (1)** — «Rozandu superficie» — Ejercicio fuera de la Biblioteca Oficial |
| `25 ROZANDU SUPERFICIE` | el mismo aviso, en el mismo sitio |

Antes, la línea en minúsculas no producía nada: ni corrección ni aviso, y el
ejercicio no estaba en la sesión.

**V6 — el diagnóstico sale de una lista.** «Elegir del catálogo» abre el
diálogo; buscando `cabeza` salen primero los términos declarados —cabeza alta
(Libre), cabeza arriba (Pecho), cabeza levantada (Espalda), cabeza levantada
siempre (Mariposa)— y después la prosa de la Biblioteca, «Cabeza muy baja /
mala percepción de la posición corporal — Biblioteca · PATADA CABEZA EMERGIDA».
Elegí «cabeza alta», que cayó tal cual en el campo, y añadí a mano «se le hunde
la cadera al respirar»: el texto libre sigue entero. El plan guardado llegó con
`objetivoTecnico: "Corregir cabeza alta en Libre"`, y el ejercicio que más se
repite en la semana es `PATADA MIRANDO EL FONDO`. La frase del catálogo llegó
al motor y movió lo que se nada.

**V8 — los implementos.** En el plan guardado, **14 de 64 series llevan
aletas**, todas en el bloque inicial, **ninguna en el central** y ninguna en el
cierre. Los ejercicios que las llevan son `PATADA MIRANDO EL FONDO` y `FLECHA`,
que es exactamente lo que él marcó con `P` para Libre y Espalda. Una serie de
espalda sobre un ejercicio declarado en libre lleva aletas, que es lo correcto:
el implemento sale del ejercicio y la excepción es el pecho.

Dos pasos de V8 **no los ejercitó este plan**: no hubo series de pecho —el
objetivo era libre— ni ninguna de palas, porque solo 3 de los 70 ejercicios
están marcados con `B`. Los dos los miden las pruebas, con su control.

**V7** no tiene paso manual. De paso se vio desde fuera: la tabla de zonas del
plan sale en el orden del enum —A1, A2, A3, AT, Máx, Velocidad…— que ahora es
la única lista que existe.

## Lo que el recorrido encontró y no es de los diez

**1. Pedir entrar en una comunidad no se nota hasta recargar.** `Ajustes` →
`Con quién entrenas` → `Pedir entrar en una comunidad` → elegir una. La
solicitud **se escribe** —la comprobé en Firestore, estado `esperando`— pero la
pantalla se queda diciendo «Todavía no estás con ningún entrenador» y ofreciendo
el mismo botón. Recargando aparece «Lo que pediste: pediste entrar en Club
Acuático del Valle y todavía no te han contestado».

La causa no es de esa pantalla sino de `UnAjuste.abrir`: construye el `child`
**una sola vez**, en el momento de pulsar la fila, y la ruta empujada ya no se
reconstruye cuando `PantallaAjustes` cambia. Vale para todas sus subpantallas;
solo se nota en las que pueden cambiar mientras están abiertas. El `hub` hace su
parte bien —`_pedirEntrar` vuelve a leer y el comentario dice en voz alta que
«lo que las pantallas le digan a partir de ahora tiene que ser verdad sin que
ella haga nada más»— y aun así no llega.

Es la **novena vez** que aparece la misma forma: un hecho con un segundo lector
que no se entera.

**2. Las categorías sembradas sin tilde no decodifican.** `Categoria.porNombre`
compara contra `categoria.nombre.toLowerCase()`, o sea `iniciación` y
`tecnificación` **con tilde**. El sembrador escribe `iniciacion` y
`tecnificacion` sin ella, así que devuelven `null` y la app lee «sin categoría».
`precompetitivo` funciona por casualidad: no lleva tilde.

Se ve en Lucía Mesa, que en Firestore tiene `categoria: iniciacion` y en la
pantalla dice «Falta la categoría». Y como después de US3 la categoría es **lo
único** que cierra la compuerta, toda nadadora de Iniciación o Tecnificación del
emulador está, para la app, sin categoría. Dos caras:

- el sembrador escribe una forma que la app no escribe nunca —la app guardó
  `Tecnificación` cuando creé una ficha—, y
- `porNombre` no tolera ni la falta de tilde ni el `name` del enum.
  `Estilo.porNombre` sí tiene tabla de equivalencias; `Categoria` no tiene
  ninguna.

Es la misma forma otra vez, escrita en los datos en vez de en las pantallas.

**3. Sin servidor, al entrenador se le pide darse de alta otra vez.** Paré los
emuladores y recargué: la app arrancó con la sesión puesta y, al no poder leer
el perfil, mostró **«Paso 1 de 6 — ¿Cómo te llamas?»** en blanco.

**La decisión es deliberada y está razonada en el código** (`puerta_del_perfil.dart`):
no se deja pasar, porque dejar pasar equivale a suponer el perfil completo, y
esa es la suposición que haría que a un menor no se le pida nunca el
consentimiento. Eso no se toca. Lo que falta es más pequeño: la pantalla **no
dice por qué**. Es idéntica a una instalación nueva, y por eso parece un fallo.
Un renglón —«no se pudo leer tu perfil»— separaría «no hay perfil» de «no se
pudo leer», que es la distinción que la portada sí aprendió a hacer en US2.

Y de paso: **el paso 7 de V2 no se puede caminar como está escrito**. Pide parar
los emuladores y recargar la portada, pero con los emuladores parados no se
llega a la portada. Hay que romper solo la lectura de solicitudes.

## Lo que quedó sin caminar

- **El Pixel 7.** Es un teléfono y este recorrido se hizo desde el escritorio.
  Queda para él, con el aviso que ya está arriba: un APK sin
  `--dart-define=USAR_EMULADORES=true` apunta al proyecto real y la entrada
  falla con «El correo o la contraseña no coinciden».
- **V5**, que está bloqueada en su decisión de metodología. Lo que sí se vio:
  Precompetitivo ofrece tres meses distintos —técnica, fondo y ritmo, uno por
  fase ATR— y es en Iniciación y Tecnificación donde las tres salen de la misma
  fase con `fase: null`.

---

# El recorrido del Pixel 7

Hecho sobre el AVD `Pixel_7` (1080×2400, densidad 420), con la app corriendo
por `flutter run --dart-define=USAR_EMULADORES=true` contra los mismos
emuladores, y manejada por `adb` —toques, texto y capturas—. Arrancó en **tema
claro**, así que esta es la primera vez que se ve el tema de la 016 en un
teléfono: fondo gris muy claro, tarjetas blancas con sombra apenas perceptible,
el icono teñido dentro de su cuadrado redondeado, el número grande como sujeto,
y el marino solo en el botón primario, la pastilla activa y los enlaces. Las
cinco etiquetas del HUB caben.

## Lo que confirmó

**V1.** Generé desde el teléfono, salí del editor sin firmar, y en `Ver Plan`
estaba «Microciclo: Técnica de eficiencia», Borrador, con su botón de borrar.
La lista se reacomoda bien a lo estrecho: el nombre se parte en dos líneas y la
píldora de estado no se come el texto.

**V2.** Hice que la nadadora pidiera entrar **desde la web**, contra el mismo
servidor, y la portada del teléfono anunció «Alguien quiere entrar en tu
comunidad / Verlas». El enlace llevó a `Generar` → `Solicitudes`; la acepté y
apareció en `Nadadores` y en `Análisis` **sin reiniciar**.

**V4.** `8x50 Rozando superficie` resolvió —400 m, 25%, 59% técnico, las mismas
cifras que la web— y `25 Rozandu superficie` dio el mismo aviso con las mismas
palabras: «Sin interpretar (1) — "Rozandu superficie" — Ejercicio fuera de la
Biblioteca Oficial (sección 19)».

**V6.** El catálogo se abre y se lee bien en pantalla estrecha; buscando
`cabeza` salen los cuatro términos declarados y después la prosa de la
Biblioteca. Elegí «cabeza alta» y el plan guardado llegó con
`objetivoTecnico: "Corregir cabeza alta en Libre"`.

**V8.** El plan que generó el teléfono trae **14 de 64 series con aletas, cero
en el bloque central**, sobre `PATADA MIRANDO EL FONDO` y `FLECHA` — idéntico a
lo que generó la web.

## Lo que solo se ve en el teléfono

**1. Las tiras de subpestañas se desplazan de lado y nada lo anuncia.** Al
abrir `Generar`, la tira muestra `Generador | Editor | Solicitudes` y
**«Demostración» no está**. Sí se llega: la tira se arrastra. Pero no hay
flecha, ni degradado, ni corte visible que lo sugiera, y al arrastrarla la
pestaña seleccionada se va fuera de la pantalla, así que tampoco se ve en cuál
estás. Pasa tres veces: en las cuatro de `Generar`, en `Sesión 1 | 2 | 3` —la 3
sale cortada—, y al llegar desde «Verlas», donde la propia «Solicitudes»
seleccionada queda cortada contra el borde.

Lo que cuesta: **confirmar las estructuras del mes de demostración es lo que
vive en esa cuarta pestaña**, y es un acto suyo que el principio IV le reserva.
Desde el teléfono no aparece.

**2. Los botones flotantes tapan contenido.** «Generar la semana» cubre la
mitad derecha del campo «Lesiones o limitaciones» y su texto de ayuda;
«Nuevo perfil» cubre una fila de nadadora en `Ver Plan`; y «Generar la semana»
se pinta **por encima del velo del diálogo** del catálogo, que es un botón
flotando sobre una modal. En la web, con 800 px de ancho, sobraba sitio y no se
veía.

**3. La cuenta de solicitudes se lee al cargar, no en vivo.** Medido en los dos
sentidos: con la app abierta, la solicitud llegó y la portada **no la anunció**;
reiniciando la app, el aviso salió. `_contarLosIngresos()` corre en `_cargar` y
después de resolver una, y nada más. No contradice a US2 —lo que US2 arregló es
que el aviso exista y que aceptar despierte a todas las listas— pero el
`quickstart` da a entender que se anuncia sin más, y no es así.

**4. Un `INVALID_REFRESH_TOKEN` sin capturar al arrancar.** La sesión guardada
apuntaba a un usuario que el emulador de identidad ya no tenía —resembrar cambia
los uid— y salió una `Unhandled Exception` en el log. La app se recupera sola y
muestra la entrada, así que no se ve nada roto; pero es una excepción sin
capturar, no un fallo tratado. La misma forma se daría con una cuenta borrada en
el servidor.

**5. La repetición compuesta se lleva el implemento a la mitad llana.** Esta es
la que vale la pena mirar. Una serie generada así:

    2x50, tramos: [25 m FLECHA (Libre), 25 m nado normal], implementos: [aletas]

La feature 015 parte la serie en tramos y copia `serie.implementos` tal cual
(`generador.dart:657`). El ejercicio se va al tramo; el implemento se queda en
toda la serie. Resultado: lleva aletas también en los 25 m que no son el
ejercicio.

Se puede defender —nadie se quita las aletas a mitad de repetición— pero
**nadie lo decidió**: la 015 construyó la transformación, la 018 añadió el
hecho, y la transformación lo arrastra sin preguntar si sigue valiendo. Con
palas y un tramo de velocidad la pregunta pesa más que con aletas.

## Lo que este recorrido NO probó

- **El teclado del teléfono.** Metí el texto con `adb input text`, que lo
  inyecta sin abrir el teclado. Que el editor aguante el teclado encima sin
  tapar el campo **está sin medir**.
- **V3 y V5** no se repitieron aquí: la 3 es el mismo código ya caminado en la
  web, y la 5 sigue bloqueada en su decisión.

---

# Lo que él decidió el 12 de diciembre

Cuatro preguntas que los dos recorridos dejaron abiertas, contestadas con
opciones. Dos confirman lo que ya había; dos pidieron trabajo.

## 1. El mes de demostración (US5, hallazgo 7)

**Pregunta**: una fase ATR declara tres cosas —modelo TID, reparto de zonas y
porcentaje técnico—. ¿Cuáles debe mover el componente acentuado?

**Su respuesta: solo el porcentaje técnico**, y con las cifras más estrechas de
las tres que se le ofrecieron: **Técnica 60 / Economía de nado 50 / Base
aeróbica 40**. Los tres meses conservan el reparto de Acumulación, que es el
que la literatura ancla para quien empieza; Economía se queda en el 50 que la
fase ya declara.

Construido en `lib/dominio/metodologia/componentes.dart` y enchufado en
`presupuesto.dart`, donde estaba el 50 fijo. Las tareas decían
`armar_el_mes.dart` y `tres_propuestas.dart`; ninguno de los dos hizo falta,
porque el componente ya llegaba al presupuesto por la petición. Queda anotado
como desviación.

El candado que la 013 dejó escrito —«el día que las tres se diferencien esta
prueba avisa»— **avisó con esas mismas palabras** en cuanto se enchufó. La rama
de `lessThan(3)` se borró y las cinco categorías exigen tres.

## 2. Los cinco ejercicios «General» con aletas

**Su respuesta: los cinco se quedan como están.** No se toca el JSON. Siguen
siendo 31 con aletas, 3 con palas y 36 sin nada.

## 3. Una serie que se vuelve de patada por el modificador `PN`

**Su respuesta: aletas, salvo en pecho.**

Antes de construirlo se le dijo lo que medir había encontrado: **el generador
nunca escribe `PN`**. Escribe `Modificador.recuperacion` en el cierre y nada
más. Las series con patada son las que él teclea en el editor, y ahí el
implemento lo pone él en la notación. Con eso delante pidió escribir la regla
igual, para que esté y sea suya el día que el generador produzca patada.

Así que la regla existe, tiene sus dos controles medidos, y **no cambia ningún
plan generado hoy**. Una prueba vigila ese «hoy»: falla el día que el generador
escriba `PN`, que es el día en que la regla despierta.

Un borde que su respuesta no cubría, dejado conservador: un `4x50 PN` **sin
ejercicio ninguno** sigue sin llevar nada. Él habló de «un ejercicio que marqué
sin implemento», no de un nado llano.

## 4. La repetición compuesta

**Su respuesta: el implemento se queda en toda la serie.** Es lo que ya hacía,
y la razón no es metodología sino agua: nadie se quita las aletas a mitad de
repetición. Sin cambios.
