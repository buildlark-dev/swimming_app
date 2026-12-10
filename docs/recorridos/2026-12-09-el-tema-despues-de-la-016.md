# El tema, después de la 016

**Fecha:** 2026-12-09
**Feature:** 016 — segunda pasada del tema visual
**Para:** el entrenador, que tiene la última palabra sobre si esto quedó bien

---

## Lo que dijiste, y lo que resultó ser

Dijiste tres cosas el 2026-12-09: que el estilo no es agradable, que casi todo es
blanco y negro con demasiado texto, y que se lee saturado.

Medí las veintiuna pantallas de la app antes de tocar nada, y las tres resultaron
ser **una sola cosa con causas concretas**:

| Lo que medí | El número |
|---|---|
| Superficies distintas en el tema | **1** — no había suelo y figura, así que toda pantalla era texto sobre un campo plano |
| Pantallas sin una sola tarjeta | **4** |
| Pantallas que no hacían nada al sobrar ancho | **19 de 21** |
| Tamaños de letra en una pantalla | hasta **6** |
| Tamaños de cuerpo en la escala | **4** (16, 15, 14, 13) |

Lo último es la causa mecánica de «se lee saturado»: con cuatro tamaños de cuerpo
en la escala, una pantalla que usa tres ranuras enseña tres tamaños **sin que
nadie lo decida**. Y con seis tamaños nada es más grande, porque todo es de un
tamaño distinto.

---

## Lo que cambió

**Dos superficies.** Un gris muy claro para el suelo y blanco para las tarjetas,
los dos derivados del azul marino que la app ya tenía, así que la identidad no
cambia. En modo oscuro la relación se invierte —la tarjeta va un paso más clara
que la página— y las reglas no.

**La tarjeta pierde el borde y gana la sombra.** Estaba al revés de lo que
describiste: tenía borde y cero elevación. El radio no hubo que inventarlo: ya
era 16, dentro de tu 16–20.

**Un solo ancho de lectura, 640.** Diecinueve pantallas no hacían nada cuando
sobraba ancho, que en el computador es una columna de texto de lado a lado del
monitor. El editor es la excepción, a propósito: por encima de 900 px ya se parte
en dos columnas —lo que escribes a la izquierda, lo que la app leyó a la
derecha— y eso es mejor que centrarlo.

**Dos tamaños de cuerpo:** 15 para lo que se lee y 13 gris para lo que acompaña.
Ninguna pantalla pasa ya de cuatro tamaños en total, contando los títulos.

**El patrón de fila que ya tenías.** Resultó que `Ajustes` era la pantalla que
mejor medía de las veintiuna —dos tamaños de letra cuando otras llegaban a seis—
y estaba construida con exactamente la fila que describiste: el icono en un
cuadrado redondeado teñido al 12% del acento, con título y subtítulo al lado. No
hubo que inventarla, hubo que repartirla.

**El color significa o no está.** Cada color que se pinta en las veintiuna
pantallas tiene que poder nombrarse como uno de seis significados. Las siete
zonas están fijadas byte a byte: si alguien mueve A1 un solo dígito, dos pruebas
se ponen rojas.

**La técnica en una línea.** Donde antes había cuatro líneas casi idénticas
—`8×50 PUNTO MUERTO (A1)`, `8×50 TOCAR AXILA (A1)`...— ahora hay una:

```
8×50 TEC L (A1)
PUNTO MUERTO · TOCAR AXILA · ROZAR SUPERFICIE · PUÑOS
```

Se hace **al leer y no en el generador**: la sesión guardada conserva las cuatro
series con los nombres exactos de la Biblioteca, porque son lo que la nadadora
tiene que hacer en el agua.

**La explicación es un diálogo**, no un cajón, como pediste: «para que la
atención se centre sólo en leer la explicación». Y de paso la página ya no crece
debajo de quien la abre, así que al cerrarla sigue donde estaba.

---

## Dos cosas que hice mal y corregí

**Escribí `8×50 TEC A1`.** Puse la zona donde tu notación pone el estilo. El
glosario lo dice: `TEC L` es Libre, `TEC E` es Espalda. El roadmap citaba
`8×50 TEC E` y yo leí esa E como una zona. Una pantalla que inventa notación se
lee perfectamente y dice otra cosa, que es peor que una con demasiado texto.
Ahora es `TEC L` y la zona va entre paréntesis como en las demás líneas.

**Dije que cinco pantallas topaban su ancho con tres números distintos.** Eran
**dos**. Había leído mal la salida de mi propia sonda: contaba cualquier
restricción de ancho del árbol de widgets, incluidas las que Flutter crea por
dentro. La conclusión salió más fuerte, no más débil —eran diecinueve pantallas
sin comportamiento, no dieciséis—, pero el número que publiqué primero era un
artefacto de mi instrumento.

---

## Una pregunta que era tuya

La pantalla del macrociclo del nadador enseña **39 expansores y 120 textos**: más
expansores que las otras veinte pantallas juntas. No los toqué, porque no son la
explicación de la que hablaste y convertirlos en 39 diálogos sería peor.

**Contestada el 2026-12-09: se lee bien así.** Los 39 expansores se quedan como
están, y no por falta de alternativa sino porque el entrenador, que es quien lee
macrociclos, dice que esa pantalla se lee bien.

---

## Y la que cerraba la feature

Las capturas están al lado de este documento. **¿Quedaron resueltas las tres
cosas que dijiste?** Ninguna prueba de las 3 301 que corren puede contestar eso.

**Contestada el 2026-12-09: las tres quedaron resueltas.** Con eso se cierra la
SC-010 de la especificación, que estaba reservada para su juicio porque el
principio IV de la constitución no delega esa clase de decisión a una prueba.

---

## Las capturas

Están en [`2026-12-09-capturas/`](2026-12-09-capturas/): las veintiuna pantallas,
en claro y en oscuro, a ancho de teléfono (412) y de escritorio (1280). Ochenta y
cuatro imágenes.

Se generan con una herramienta, no a mano:

```
flutter test test/capturas/capturas_test.dart --update-goldens --run-skipped
```

**No corre en la suite normal, a propósito.** Compara contra imágenes guardadas,
y una imagen guardada depende de cómo dibuja la máquina que la generó. En CI
fallaría por diferencias que no son defectos, y una prueba que falla sin que haya
nada roto enseña a ignorar las pruebas. Lo que esta feature *afirma* sobre esas
pantallas sí corre siempre, en cuatro archivos de pruebas de verdad.

### Dos cosas que las capturas encontraron

**En Ajustes la tarjeta iba de borde a borde** y el gris solo asomaba por abajo,
así que la pantalla seguía leyéndose como un campo plano aunque el tema ya
tuviera dos superficies. Una tarjeta que toca los bordes no es una tarjeta: es el
fondo con otro color. Arreglado.

**El borde de la tarjeta.** El tema no dibuja ninguno —hay una prueba que falla
si alguien lo devuelve— y lo que se ve en el canto es la **sombra**, a elevación
1. Si te parece demasiado marcada para lo que pediste («sombra apenas
perceptible»), dímelo y la bajo: es un número en un sitio.

Al cerrar la feature el 2026-12-09 dijo que el resultado se lee bien, así que la
sombra se queda en elevación 1. Queda escrito aquí para que, si algún día chirría,
se sepa que fue una decisión y no un olvido.
