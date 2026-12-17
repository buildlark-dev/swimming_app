# La sesión dice lo que quiere decir

**Feature 025 · 2026-12-17 · contra los emuladores sembrados, entrando como
`entrenador.verifica@ejemplo.test` en la PWA de `localhost:5599`**

Este recorrido comprueba los dos hallazgos que él trajo del 2026-12-16: que una
parte dice unos metros y sus series listadas suman menos, y que las palabras de
la sesión no se pueden preguntar.

**Encontró tres cosas que las 3649 pruebas no veían.** Están contadas abajo, en
su sitio, porque las tres son la misma: algo construido y probado a lo que nadie
llegaba.

---

## 1. El número falso, arreglado y a la vista

Generando un microciclo Precompetitivo · Acumulación · Libre · 100 Libre, y
abriendo «Técnica de Libre» desde la revisión del macrociclo, la parte Inicial
dice **800 m** y ahora se lee:

```text
325 Nado Libre (A1)

12×25 TEC L (A1)
4: O. KICK  4: BAND  4: RUT L
6×25 TEC L (A1)
2: COORD PL-BP  2: O. KICK  2: BAND
25 Nado Espalda (A1)
```

**325 + 300 + 150 + 25 = 800.** Cuadra exactamente con el total declarado.

Antes de esta feature esas dos líneas decían `4×25` y `2×25`, y la suma daba
325 + 100 + 50 + 25 = **500**. Son los números exactos que la prueba de la
compuerta predijo antes de tocar nada —800 contra 500—, y son del mismo orden
que los que él vio a mano: «la parte inicial dice: 250 m en total pero solo
muestra 100 y 2x25».

Y los repartos están escritos en su notación, `4: O. KICK  4: BAND  4: RUT L`,
que es la forma que él mismo propuso.

---

## 2. Preguntar qué significa una palabra

Bajo cada parte aparecen sus palabras, cada una preguntable: `A1`, `O. KICK`,
`AL`, `BAND`, `RUT L`, `COORD PL-BP`.

**Una intensidad contesta de verdad.** Pulsando `A1`:

> **A1** — *intensidad*
> Aeróbico regenerativo / técnico. Técnica y drills a muy baja intensidad;
> recuperación

No hizo falta que él escribiera nada: las siete zonas ya traían significado, y
medirlo (T016) fue lo que lo demostró en vez de suponerlo.

**Una palabra sin significado lo dice por su nombre.** Pulsando `BAND`:

> **BAND** — *ejercicio*
> Todavía no está explicado qué quiere decir «BAND».
>
> *Lo que sí está escrito:*
> Patada de libre en posición de bandera: posición lateral con una mano en
> flecha y la otra arriba.

**Esa es exactamente la distinción que él señaló**, con sus palabras: «aunque se
explique cómo se hace no sabe qué dice la palabra». La app enseña cómo se hace,
etiquetado como lo que es, y dice sin rodeos que el significado no está escrito.
No lo inventa, que es el principio IV.

### El caso de la tabla vacía, que era la condición para poder entregar

**Todo esto se vio con el glosario sin un solo término aclarado por él.** Es
como la feature se entrega. La 018 se quedó parada esperando que clasificara
unos setenta ejercicios; si preguntar con la tabla vacía no sirviera de nada,
ésta se habría quedado igual.

Sirve: de las seis palabras de la parte, una contesta con su significado y cinco
dicen por su nombre que todavía no lo tienen. Hoy, antes de esta feature,
preguntar no se podía en absoluto.

---

## 3. La lista de palabras que esperan

En la revisión del macrociclo, debajo de los mesociclos, aparece la lista de las
palabras del macrociclo que no tienen significado escrito, en el orden en que
salen. Cuando no falta ninguna, lo dice en voz alta en vez de enseñar un hueco
—una lista vacía y una lectura fallida se ven igual, y el FR-008 de la 024
existe porque este proyecto ya pagó por confundirlas—.

Las intensidades **no** salen en la lista. Ya están contestadas, y listarlas le
daría trabajo que no tiene que hacer.

---

## Lo que el recorrido encontró y las pruebas no

Las tres son la misma forma, y es la forma que esta feature vino a corregir:
**algo construido, probado, en verde, a lo que nadie llegaba.** El glosario
llevaba desde la feature 002 con su casa montada y nadie escribiendo en ella;
estas tres son esa misma historia, recién hecha.

### a. La sesión no recibía el vocabulario

`abrir` y `abrirSuperpuesta` —por donde entra la app de verdad— no lo pasaban.
Las pruebas construían el widget directamente con el vocabulario puesto, y
pasaban todas. **En la app no se podía preguntar nada.**

### b. Y puesto, seguía sin llegar: el Navigator estaba en medio

Al corregirlo, seguía sin aparecer. El vocabulario se instalaba dentro del
`home` del MaterialApp, o sea **debajo** del Navigator, y cada pantalla se
empuja sobre el Navigator: miran hacia arriba y no lo encontraban. Las pruebas
seguían pasando porque ahí el vocabulario envuelve al MaterialApp entero, que es
un árbol que la app no tiene.

Arreglado subiéndolo a `MaterialApp.builder`, que sí envuelve al Navigator, y
con una prueba nueva que monta el árbol **incómodo** —el vocabulario debajo— en
vez del cómodo. Quitando el arreglo, esa prueba se cae.

### c. La lista de la US3 no estaba en ninguna pantalla

El widget estaba escrito y con cuatro pruebas en verde, y no se llegaba a él
desde ningún sitio. La tarea T030 pedía que se llegara «desde donde él ya lee a
sus nadadores» y eso no se había hecho. Puesto en la revisión del macrociclo,
con una prueba que afirma que se alcanza, no solo que el widget funciona.
Quitando la colocación, se cae.

---

## Lo que quedó anotado y no se arregló

**Algunas descripciones de las zonas usan su propio vocabulario.** «~ritmo
2000», «splits parejos», «cuenta de brazadas». Quien pregunte qué es AT lee
«máximo ritmo sostenible (~ritmo 2000); splits parejos» y puede quedarse igual.

No se tocó, y no por descuido: reescribir esas frases sería la app escribiendo
metodología, que es justo lo que el FR-006 existe para impedir. La lista de la
US3 se lo pondrá delante el día que mire, y la decisión es suya.

**El primer intento de generar, tras entrar recién, cae en un borrador vacío
distinto** («Microciclo de acumulación», tres sesiones de 0 m). Pasó las tres
veces. Volviendo atrás y repitiendo, genera bien. No se investigó: hace falta
medirlo antes de llamarlo defecto, igual que el perfil que no aparecía en el
recorrido de la 024.

---

## Verificación

| | |
|---|---|
| `flutter analyze` | limpio |
| `flutter test` | **3649 pasando, 1 saltada** (desde 3602) |
| Reglas de Firestore | **284 / 284**, sin moverse |

Esta feature no toca `firestore.rules`, y la cuenta no se movió.
