# Clasificación de los setenta ejercicios

**Para**: el entrenador. **Generado el**: 2026-12-12 desde
`assets/biblioteca/ejercicios.json`, no escrito a mano, así que no puede
desviarse de la Biblioteca. **Feature**: 018, hallazgo 10.

## Qué se pide y por qué

El generador nunca escribe un implemento. Hoy toda sesión generada sale con
cero, y tú los usas mucho. Tus palabras del 2026-12-09:

> «Implementos se utilizan mucho: En ejercicios de solo patada el 90% de las
> veces es con aletas, lo mismo en ejercicios de solo brazada y lo demás se
> distribuye en el bloque central.»

Para aplicar eso hace falta saber **qué ejercicio es de solo patada y cuál de
solo brazada**, y la Biblioteca no lo dice. El nombre no sirve de pista, y eso
está medido: siete ejercicios llevan «PATADA» en el nombre, pero
`CLAVADO + SUB + 6 BRAZADAS` no es de brazos y `BRAZADA CORTA – CODOS JUNTOS`
es nado completo con brazada corta. Emparejar por nombre inventaría y se
dejaría ejercicios fuera, en los dos sentidos.

**Nada viene premarcado, a propósito.** Clasificar esto es criterio tuyo y el
principio IV de la constitución lo reserva para ti. Si yo pusiera una
propuesta, estarías revisando mi conjetura en vez de tomar tu decisión, y una
conjetura con casilla puesta se acepta sin mirar.

## Cómo llenarla

En la columna **Marca**, una letra por ejercicio:

| Letra | Significa | Qué hará el generador |
|---|---|---|
| `P` | **Lleva aletas** | Las escribe |
| `B` | **Lleva palas** | Las escribe |
| `N` | Ninguno | Nada; los implementos los pones tú al editar |

Y en **Sin impl.** una `x` si ese ejercicio no debe llevar implemento nunca,
aunque su familia diga otra cosa. Esa columna existe para que una excepción que
encuentres aquí no necesite tocar código.

### Esta leyenda cambió el 2026-12-12, y con ella el diseño

La primera versión ponía `P` = «solo patada», `B` = «solo brazada», y de ahí el
generador **deducía** el implemento con la regla del 90%. Al leer las marcas
salieron cinco ejercicios catalogados como General marcados `P` cuyas
descripciones no son de solo patada —tres `COORD` llevan brazada de otro estilo
dentro, y dos son salidas—. Preguntado, el entrenador respondió:

> «Las 5 que mencionas catalogadas como "General", que yo marqué sólo patada no
> es que el ejercicio se haga sólo en patada sino que es para expresar que el
> ejercicio lleva Aletas.»

Así que la columna **es el implemento**, no una clasificación de la que haya que
derivarlo. Eso es mejor por dos razones, y ninguna es que ahorre código:

- **El principio IV.** El implemento por ejercicio pasa a ser su decisión
  registrada, no el resultado de una regla nuestra aplicada a su clasificación.
  Una regla acierta en la mayoría y se equivoca en los casos raros, y los casos
  raros son suyos.
- **La excepción del pecho se cumple sola.** Ningún ejercicio de Pecho está
  marcado `P`. No porque una regla lo impida, sino porque él no lo marcó.

La regla del 90% no desaparece: sigue haciendo falta para una serie que se
vuelve de patada por un **modificador** sobre un ejercicio marcado `N`, donde
no hay marca que leer. Eso queda por preguntar.

## Qué hace el generador con tus marcas (feature 018)

Tus 70 marcas están transcritas en `assets/biblioteca/ejercicios.json`, una por
ejercicio, en el campo `implemento`. El reparto que quedó es el de esta hoja:
**31 con aletas, 3 con palas, 36 sin nada**.

La regla vive en un solo archivo, `lib/dominio/generacion/implementos.dart`, y
no deduce nada. Lo único que añade son las dos cosas que una marca por ejercicio
no puede saber:

1. **En pecho no escribe aletas**, aunque el ejercicio las lleve. Tu excepción.
   En el catálogo ya se cumple sola —marcaste `FLECHA` con aletas en libre,
   espalda y mariposa y sin nada en pecho—, así que esta guarda solo se dispara
   cuando un ejercicio que la Biblioteca archiva como **General** se nada en
   pecho. Y manda el estilo en el que se nada la serie, no el del catálogo: si
   mirara el del catálogo no se aplicaría nunca, porque ninguno de los que
   llevan aletas está catalogado en Pecho.
   La guarda solo puede **quitar** un implemento, nunca poner uno.
2. **En el bloque central no escribe ninguno.** Tu decisión del 2026-12-09:
   «Ninguno automático: los pones tú».

Una cosa que conviene saber al leer un plan: una semana con prueba objetivo de
**pecho** sí lleva series con aletas, porque la sección 13 le asigna libre y
espalda como estilos complementarios y esas series se nadan en libre. Lo que no
llevan aletas son las series nadadas **en pecho**.

Y si cambias una marca aquí, hay que transcribirla: una prueba compara las
cifras de esta hoja con el asset y falla si se desvían, para que un cambio tuyo
se note en vez de perderse.

**Los setenta hay que marcarlos.** Un hueco no se da por `N`: una
clasificación a medias no debe poder parecer terminada, así que la prueba que
carga la Biblioteca falla mientras falte una sola marca, y te dice cuáles.

## Las reglas que ya decidiste

No hay que volver a contestarlas, quedan aquí para que la hoja se entienda sola:

- La patada **de pecho** no lleva aletas. La aleta pelea con esa patada.
- Solo brazada lleva **palas**, no aletas.
- El bloque central no lleva nada automático. Aletas, palas, palas pequeñas,
  pull buoy y snorkel son los que van ahí —aletas incluidas aunque se nade en
  estilo completo— y los pones tú.
- El estilo que decide la excepción del pecho es **el que se nada**, no el del
  catálogo, para los ejercicios que la Biblioteca archiva como «General».

---

## Libre — 23 ejercicios

| # | Ejercicio | Qué es | Marca | Sin impl. |
|---|---|---|---|---|
| 1 | `PUNTO MUERTO` | Nadar libre haciendo una pausa de dos segundos con los brazos estirados adelante, luego de cada brazada. | N | X |
| 2 | `TOCAR AXILA` | Tocar la axila con el dedo pulgar en la fase aérea de la brazada de libre, manteniendo el codo arriba apuntando al cielo. | N | X |
| 3 | `ROZAR SUPERFICIE` | Rozar la superficie del agua durante el recobro (fase aérea) de la brazada de libre, manteniendo el codo arriba apuntando al cielo. | N | X |
| 4 | `PUÑOS` | Nadar con las manos empuñadas, ejecutando todo el gesto de la brazada. | N | X |
| 5 | `TRACC` | Realizar solo empujes con una mano a la vez (fase subacuática), devolviendo el brazo por dentro del agua muy pegado al cuerpo. | B |  |
| 6 | `REMO` | Realizar solo empujes, con ambas manos al mismo tiempo, en la fase subacuática de la brazada de libre. | B |  |
| 7 | `VADEO` | Remada continua y propulsiva con las manos y antebrazos (sculling). | N | X |
| 8 | `CL (CÁMARA LENTA)` | Nadar libre realizando la fase aérea de la brazada lo más lento posible. | P |  |
| 9 | `O. KICK` | Nadar libre generando una patada muy rápida con una brazada muy despacio. | P |  |
| 10 | `DXS` | Nadar libre eficientemente, abarcando la mayor distancia posible por cada brazada. | P |  |
| 11 | `BAND` | Patada de libre en posición de bandera: posición lateral con una mano en flecha y la otra arriba. | P |  |
| 12 | `CAMBIO POSIC` | Cambios de posiciones en libre solo en patada: ventral, dorsal, lateral izq. y der. | P |  |
| 13 | `RUT L` | Patada; patada + brazada con una mano; con la otra; estilo completo (una distancia en cada uno). | N | X |
| 14 | `ROLIDO` | Patada de libre con brazos abajo, giros de 90° a derecha e izquierda en el eje longitudinal. | P |  |
| 15 | `ROLIDO CON 1 BRAZO` | Libre con un brazo abajo y uno en flecha, giro de 90° a un solo lado con la brazada. | P |  |
| 16 | `FLECHA` | Patada de libre en buena posición de flecha. | P |  |
| 17 | `PATADA MIRANDO EL FONDO` | Patada de libre con la mirada hacia el fondo y ligeramente al frente, cadera alta. |P  |  |
| 18 | `PATADA CORTA – PIES CON ESPUMA` | Patada de libre de amplitud corta y superficial, "oyendo" los pies hacer espuma. | P |  |
| 19 | `PATADA CABEZA EMERGIDA` | Patada de libre con la cabeza fuera del agua (ejercicio de contraste). | P |  |
| 20 | `3+3 PATADA LATERAL` | Patada de libre apuntando alternativamente los hombros al techo: 3 batidas de un lado y 3 del otro. | P |  |
| 21 | `DESLIZAMIENTO HIDRODINÁMICO` | Deslizar en posición hidrodinámica probando distintas posiciones de brazos y manos hasta la más eficiente. | N | X |
| 22 | `PULGAR ROZA EL MUSLO` | Nadar libre terminando la brazada con el pulgar rozando el muslo, brazo extendido. | N | X |
| 23 | `ROTAR PALMAS EN RECUPERACIÓN` | Al pasar los hombros en el recobro, rotar las palmas de dentro hacia fuera. | N | X |

---

## Espalda — 10 ejercicios

| # | Ejercicio | Qué es | Marca | Sin impl. |
|---|---|---|---|---|
| 24 | `ROLIDO` | Patada de espalda con brazos abajo, giros de 90° a derecha e izquierda en el eje longitudinal. | P |  |
| 25 | `ROLIDO CON 1 BRAZO` | Espalda con un brazo abajo y uno en flecha, giro de 90° a un solo lado con la brazada. | P |  |
| 26 | `MANO AL CIELO` | Patada de espalda con brazos quietos: uno en flecha y el otro apuntando al cielo. | P |  |
| 27 | `MANO AL CIELO DINÁMICA` | Igual, cambiando la posición de los brazos con brazada simultánea cada 5 s. | P |  |
| 28 | `TOCANDO FRENTE` | En la fase aérea, flexionar el codo para tocar la frente y volver a estirar para terminar la brazada. | N | X |
| 29 | `FLECHA` | Patada de espalda en buena posición de flecha. | P |  |
| 30 | `PATADA MIRANDO EL TECHO` | Patada de espalda con la mirada al techo y cadera alta. | P |  |
| 31 | `CHUTAR EL AGUA – DOBLAR RODILLA` | Patada de espalda "pateando" el agua flexionando la rodilla, como chutar una pelota en la superficie. | N | X |
| 32 | `PATADA MI EXTENDIDOS – ANTI-BICICLETA` | Patada de espalda manteniendo los miembros inferiores más extendidos. | P |  |
| 33 | `3+3 PATADA LATERAL` | Patada de espalda apuntando alternativamente los hombros al techo: 3 batidas por lado. | P |  |

---

## Pecho — 10 ejercicios

| # | Ejercicio | Qué es | Marca | Sin impl. |
|---|---|---|---|---|
| 34 | `FLECHA` | Patada de pecho con buena flecha. | N | X |
| 35 | `TOCANDO TALÓN/TOBILLO` | Patada de pecho con brazos abajo, tocando talones/tobillos al flexionar cadera y rodillas. | N | X |
| 36 | `2 PN X 1 BR` | Pecho con brazos en flecha: dos patadas eficientes y luego una sola brazada. | N | X |
| 37 | `COORD DE EXTREMIDADES` | Coordinar nado solo con extremidades derechas o solo con izquierdas. | N | X |
| 38 | `PULL EN PIERNAS` | Pecho completo con pull buoy entre las piernas para no separar mucho las rodillas. | B |  |
| 39 | `BRAZA 1-2-3` | Coordinación en secuencia: 1) brazada, 2) pedaleo, 3) deslizamiento (~3 s). | N | X |
| 40 | `PEDALEO Y JUNTAR PIES, RECUPERAR LENTO` | Acelerar el pedaleo hasta juntar los pies (ALI) y recuperar lentamente. |N  | X |
| 41 | `TALÓN A LAS MANOS – DORSAL/VENTRAL` | Patada de pecho tocando con el talón las manos, que van en la prolongación del cuerpo (posición ventral o dorsal). | N | X |
| 42 | `BRAZADA CORTA – CODOS JUNTOS` | Brazada de pecho corta, juntando rápidamente los codos bajo el cuerpo. | N | X |
| 43 | `MI × RESPIRACIÓN` | Patada de pecho con o sin tabla, cabeza emergida, coordinando la respiración. | N | X |

---

## Mariposa — 9 ejercicios

| # | Ejercicio | Qué es | Marca | Sin impl. |
|---|---|---|---|---|
| 44 | `FLECHA` | Patada de mariposa en buena posición de flecha. | P |  |
| 45 | `DELFINEO` | Mariposa solo con la fase subacuática de la brazada; brazos regresan por dentro del agua. | P |  |
| 46 | `2-2-2` | 2 brazadas mano izq., 2 mano der. y 2 completas. | P |  |
| 47 | `PN EN SOLDADO` | Patada de mariposa con manos en posición de soldado, respirando sin mover las manos. | P |  |
| 48 | `DELFINEO COMPLETO` | Fase subacuática, pausa en soldado (2-3 s) y regreso de brazos por fuera del agua. | P |  |
| 49 | `SACAR LA CADERA – ONDULACIÓN` | Ondular mariposa sacando la cadera fuera del agua, "como los delfines". | P |  |
| 50 | `DELFÍN 2 BATIDAS – ENTRADA/SALIDA` | Mariposa con dos pedaleos por ciclo: uno en la entrada de las manos y otro en la salida. | N | X |
| 51 | `PULGAR ROZA EL MUSLO` | Terminar la fase acuática de la brazada con el pulgar rozando el muslo, brazos extendidos. | N | X |
| 52 | `MANOS ARRIBA-AFUERA-ATRÁS` | Dirigir la trayectoria subacuática hacia arriba, afuera y atrás (trayecto curvilíneo). | N | X |

---

## General — 18 ejercicios

| # | Ejercicio | Qué es | Marca | Sin impl. |
|---|---|---|---|---|
| 53 | `COORD PM-BL` | Patada de mariposa y brazada de libre. | P |  |
| 54 | `COORD PL-BP` | Patada de libre y brazada de pecho. | P |  |
| 55 | `COORD PP-BL` | Patada de pecho y brazada de libre. | N | X |
| 56 | `COORD PM-BP` | Patada de mariposa y brazada de pecho. | P |  |
| 57 | `COORD PL-BM` | Patada de libre y brazada de mariposa. | N | X |
| 58 | `CLAVADO + FLECHA ESTÁTICA` | Clavado y posición de flecha estática. | N | X |
| 59 | `CLAVADO + SUBACUÁTICO` | Clavado y trabajo subacuático. | N | X|
| 60 | `CLAVADO + SUB + 6 BRAZADAS` | Clavado, subacuático y 6 brazadas (3 ciclos). | N | X |
| 61 | `SALIDAS SUBACUÁTICAS POR ESTILO` | Salidas subacuáticas de cada estilo. | N | X |
| 62 | `SALIDAS DE 15M` | Salidas de 15 metros. | P |  |
| 63 | `SALIDAS DE ABAJO EXPLOSIVAS` | Salidas explosivas desde abajo. | P |  |
| 64 | `VIRAJES + SALIDA SUBACUÁTICA` | Virajes de estilos más salida subacuática. | N | X |
| 65 | `VIRAJES RÁPIDOS` | Virajes a máxima velocidad. | N | X |
| 66 | `PRIMERO TIRA, DESPUÉS EMPUJA` | Salida agrupada (grab): primero traccionar y luego empujar el bloque con las manos. | N | X |
| 67 | `PROGRESIÓN DE SALTOS` | Progresión de saltos de la adaptación al medio para vencer el temor a la entrada. | N | X |
| 68 | `APROXIMACIÓN A LA PARED` | Ejercitar la aproximación automatizando la distancia de inicio del viraje. | N | X |
| 69 | `SIN RESPIRAR ANTES DEL VIRAJE` | No respirar en la última brazada antes del viraje de rotación. | N | X |
| 70 | `POSICIÓN AGRUPADA – TUCK` | Ejercitar la posición agrupada para la rotación rápida. | N | X |

---

## Comprobación

Son **70** ejercicios: 23 Libre, 10 Espalda, 10 Pecho, 9 Mariposa, 18 General.

Cuando acabes, esto dice cuántos huecos quedan:

```powershell
flutter test test/datos/la_biblioteca_esta_clasificada_test.dart
```

## Qué pasa con tus marcas

Se transcriben a `assets/biblioteca/ejercicios.json`, una por ejercicio, y
`lib/dominio/generacion/implementos.dart` las lee. Tus marcas son el dato: no
se deduce ninguna, y la prueba que lo comprueba falla si alguna saliera del
nombre del ejercicio en vez de de esta hoja.
