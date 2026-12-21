# Análisis empieza por lo de hoy

**Feature 026 · 2026-12-17 · contra los emuladores, entrando como
`entrenador.026@ejemplo.test` en la PWA de `localhost:5599`, con la franja roja
de «Running in emulator mode» a la vista todo el rato**

Este recorrido comprueba el hallazgo 3 del 2026-12-16 —que Análisis debería
empezar por lo de hoy— sobre un macrociclo generado en la app, no sembrado a
mano.

**Encontró dos cosas que las 3694 pruebas no veían.** Una es un defecto de esta
misma feature, y está arreglada abajo. La otra es anterior y más grande, y se
deja anotada sin tocar.

---

## 0. Lo que costó llegar a la pantalla

Los emuladores salen vacíos, así que todo se construyó desde cero: cuenta,
rol, ficha, nadadora, macrociclo. Dos cosas del camino merecen quedar escritas.

**El rol no me lo di yo.** `DEVELOPMENT.md` lo dice y la regla del entrenador
también: nadie se promueve a entrenador desde la app, ni siquiera un entrenador.
El comando lo corrió él:

```
npm --prefix firebase/functions run asignar-rol -- <uid> entrenador
```

**Y la puerta del perfil es ciega al rol a propósito.** Con el rol ya puesto, la
app manda al alta de seis pasos igual, porque `puerta_del_perfil.dart` pregunta
por la ficha y no por quién eres: «dejar pasar equivale a suponer que el perfil
está completo, y esa es justo la suposición que hace que a un menor no se le
pida nunca el consentimiento». No es un defecto; es la decisión, y aguanta.

---

## 1. El hallazgo anterior: una ficha que se guarda y desaparece

**No es de esta feature y no se tocó aquí.** Pero apareció de frente y es la
forma de defecto que este proyecto lleva pagando desde la 009, así que va
anotado.

Desde «Ver Plan → Nadadores → Nuevo perfil» creé a «Nadadora Veintiseis»:
nombre, categoría Precompetitivo, estilo Libre, prueba 100 Libre. Guardé. El
diálogo se cerró y la lista dijo:

```text
Todavía no hay perfiles
Crea el primero con el botón «Nuevo perfil».
```

**La ficha sí se había guardado.** Está en Firestore, `nadadores/TJ7qy…`, con
todos sus campos. Lo que no lleva es `comunidadId`, y la lista filtra por él:

- `nadadorAJson` **no lo escribe, y lo dice**: «La pertenencia no se escribe
  desde el cliente (feature 012, F6): la regla lo prohíbe y el servidor es quien
  la pone».
- `listar()` en `repositorios_firestore.dart` consulta
  `where('comunidadId', isEqualTo: mia)`.

Las dos decisiones son correctas por separado. Juntas significan que **la
pantalla que crea la ficha y la pantalla que la lista no están de acuerdo en qué
hace suya a una nadadora**, y en medio falta el paso que lo reconcilia: la
inscripción, que la pone el servidor. Buscando `canjear` e `invitacion` en
`lib/ui/` no aparece **ninguna pantalla del entrenador** que la haga.

Desde su silla: pulsa «Nuevo perfil», rellena, guarda, y no pasa nada. Sin
mensaje, sin error, sin camino.

Para seguir el recorrido escribí yo `comunidadId` en el emulador, que es
exactamente lo que el servidor escribe al inscribir. Entonces apareció, con
«Empezar un macrociclo» y «Sacar de mi comunidad».

---

## 2. El macrociclo, generado en la app

Competencia en 14 semanas (24/3/2027), Lun·Mié·Vie, 90 minutos, piscina de 25 —
los mismos parámetros que la fase 0 midió. La app avisó antes de confirmar:
«Van a crearse hasta 41 sesiones». Salieron **39, en 3 mesociclos y 13
microciclos**. Firmado y entregado:

```text
Entregado. El nadador ya ve el camino completo en Ver Plan.
```

---

## 3. Lo que la feature vino a arreglar, funcionando

Análisis, el 17 de diciembre, con las 39 sesiones por delante:

```text
Adherencia: sesiones cumplidas
0 de 39

Sus sesiones

18/12/2026  [La próxima]
Lo programado
1800 m · 50% técnico · RPE previsto 3
Técnica de Libre

Otras 38 sesiones programadas
Todavía no las ha entrenado
```

**Encabeza el 18/12** —el viernes, porque el 17 es jueves y sus días son lunes,
miércoles y viernes— **y dice por qué encabeza**: «La próxima». Debajo, las
otras **38**, plegadas en una línea.

**1 + 38 = 39.** El número de la línea y lo que la línea sostiene salen del
mismo sitio.

Abriéndola, empieza en **21/12/2026** —el lunes siguiente— y, bajando hasta el
final, termina en **22/03/2027**.

**Y esa última fila es la frase entera de esta feature**: antes del cambio,
22/03/2027 era lo **primero** que esta pantalla enseñaba. La sesión más lejana
en el futuro ocupaba la cabecera, y la de hoy quedaba enterrada a mitad de
lista.

---

## 4. El caso del grupo vacío, y el defecto que escondía

Para ver un plan sin nada por delante moví las 39 sesiones **120 días atrás** en
el emulador, que es lo que haría el paso del tiempo. Con todo el macrociclo
entrenado y nada por venir:

```text
Sus sesiones

22/11/2026  [La próxima]        ← ESTO ESTABA MAL
Lo programado
1900 m · 21% técnico · RPE previsto 10
Técnica de Espalda
```

**Lo que estaba bien**: no aparece ninguna línea de grupo. Bajando hasta la más
antigua, el 20/08/2026, no hay **ni rastro** de «Otras 0 sesiones programadas».
Ausente, no vacía — que es exactamente lo que el FR-010 pide y la razón por la
que este caso tenía que estar en el recorrido.

**Lo que estaba mal**: la que encabeza llevaba la marca **«La próxima»**, y es
del 22 de noviembre. Un 17 de diciembre.

### Por qué ninguna de las 3694 pruebas lo vio

El contrato lo prohíbe con todas las letras —«una pasada no lleva ninguna
marca»— y hasta había una prueba suya,
`una_pasada_no_lleva_marca_test.dart`. Pasaba. **Porque mide las pasadas que no
encabezan.** Cuando el plan entero está detrás, la que encabeza ES una pasada, y
ese caso no lo sembraba nadie.

**Es la tercera trampa de `tasks.md` otra vez**: una afirmación condicionada a
algo que el caso sembrado no producía. La misma que dejó hueca la T038 de la
025, y la misma que dejó hueca la compuerta de esta feature en su primer intento.

Y la causa, en una línea: **la marca tenía dos estados y la regla tiene tres.**
`laQueEncabezaEsLaDeHoy` siendo falso se leía como «es la próxima», cuando
también puede significar «no queda ninguna por delante».

### El arreglo

Un getter más en la lectura, derivado de **la misma regla compartida** y no de
una comparación nueva:

```dart
bool get laQueEncabezaEstaPorDelante =>
    queTocaDeEstas(_lasSesiones, _hoy) is! SinSesionesPorDelante;
```

Y la UI preguntando por los tres casos en vez de por dos. Dos pruebas nuevas,
escritas **antes** del arreglo y fallando con el defecto exacto, y un control
doce que las tumba si se quita.

Vuelto a mirar en la app, con el bundle recompilado:

```text
Sus sesiones

22/11/2026
Lo programado
1900 m · 21% técnico · RPE previsto 10
Técnica de Espalda
```

Sin marca. Y sin línea de grupo.

---

## Lo que este recorrido deja

| | |
|---|---|
| El orden nuevo, en la app real | **funciona**: encabeza el 18/12, no el 22/03/2027 |
| El conteo contra lo que abre | **39 = 1 + 38**, derivado |
| El grupo vacío | **ausente, no cero** |
| Defecto encontrado y arreglado | la que encabeza se llamaba «la próxima» con todo el plan detrás |
| Hallazgo anterior, anotado sin tocar | la ficha que el entrenador crea no entra en su propia lista, y su app no tiene cómo inscribirla |

**3696 pruebas pasando, 1 saltada. `flutter analyze` limpio. Reglas 284 de 284,
sin moverse.**

Y la frase que esta feature cierra, la suya del 2026-12-16: que la primera
sesión que uno encuentre sea la de hoy, o la próxima. Ahora lo es, y dice cuál
de las dos.
