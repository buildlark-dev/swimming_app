# Recorrido: la demostración no se mezcla con lo real (feature 027)

**Fecha**: 2026-12-21 · **Rama**: `027-the-demo-does-not-mix`
**Contra**: emuladores de Firebase (`auth`, `firestore`, `functions`, `hosting`)
sembrados a mano, y la app en Flutter web contra ellos.

**Estado del código al recorrer**: `flutter analyze` limpio, `flutter test`
**3734 pasando y 1 saltada**, reglas **284 de 284** sin moverse.

---

## Lo primero, porque condiciona todo lo demás: lo que este recorrido NO pudo dar

El SC-007 permite expresamente que el recorrido **nombre el paso que no puede
dar**. No permite fingir que se dio, así que aquí van los dos, por delante y no
escondidos al final.

### 1. Ninguna pantalla del entrenador inscribe a una nadadora

Lo encontró el recorrido de la feature 026 y está en
`docs/recorridos/2026-12-17-analisis-empieza-por-lo-de-hoy.md`, sección 1: el
guardado de la ficha **omite `comunidadId` a propósito** —la pertenencia la
escribe el servidor desde la feature 012— y la lista filtra por él, así que una
nadadora creada desde «Nuevo perfil» no entra nunca en la lista de quien la
creó. Arreglar esa puerta **está fuera del alcance** de esta feature.

**Así que la pertenencia se sembró como la escribe el servidor**, escribiendo
`comunidadId` y `miembroDesde` directamente en su ficha:

```
nadadores/<uid-de-ella>
  comunidadId: <uid-del-entrenador>
  miembroDesde: 2026-12-18T09:00:00.000
```

Eso es exactamente lo que el servidor pone al aceptarla, y es la única forma de
llegar al estado que esta feature existe para arreglar.

### 2. Su cuenta no es de entrenador, y promoverla no me toca

Al entrar con la cuenta del entrenador, la app la trata como una cuenta de
nadador sin perfil y la manda al alta de seis pasos. El rol se concede fuera de
la app, y **el entrenador pidió los comandos en vez de que se lo promueva**, así
que este recorrido **no vio su HUB ni su Análisis en pantalla**.

Lo que su lado afirma está cubierto por pruebas —la compuerta, los dos controles
de medición y las pruebas de su pantalla—, pero **cubierto por pruebas no es lo
mismo que visto**, y las tres últimas features encontraron en el recorrido cosas
que las pruebas no veían. Queda pendiente de su mano.

Para hacerlo él mismo, con los emuladores levantados:

```powershell
cd firebase; firebase emulators:start --project demo-natacion --only auth,firestore,functions,hosting
```

Y después, concederse el rol sobre su propia cuenta de prueba desde la UI del
emulador en `http://127.0.0.1:4000/auth`, o con el script de siembra que ya use
para eso.

---

## Lo que sí se recorrió

### Entrar como ella

Se crearon dos cuentas de prueba en el emulador de autenticación
—`ana@prueba.co` y `entrenador@prueba.co`— y se sembraron sus documentos de
`usuarios/`, que es lo que lee la puerta del perfil.

**Hallazgo menor y útil para la próxima siembra**: la puerta del perfil no lee
`nadadores/`, lee **`usuarios/`**. Sembrar solo la ficha de nadadora deja a
cualquiera dando vueltas por el alta de seis pasos con su ficha completa en el
servidor. No es un defecto de la app —son dos cosas distintas y así está
escrito—, pero cuesta media hora si nadie lo ha anotado antes. Queda anotado.

Con `usuarios/` sembrado, ella entra a su Home sin pasar por el alta.

### Su Home sin plan, y lo que dice


Lo que se ve, literal:

> **Todavía no tienes un plan asignado**
> Cuando tu entrenador te asigne uno, aparecerá aquí.

Y debajo, el aviso de que lo que anote se guarda en el teléfono.

Dos cosas que esta feature quería ver y que están bien:

1. **No hay marca de mes de prueba**, porque no hay mes que entrenar. Ausente, no
   una marca que diga «no». Es la regla que el contrato pide y la que el control
   5 de la medición vigila.
2. **No se le ofrece un mes de prueba.** La oferta no aparece porque ella ya está
   en una comunidad, y eso es correcto: el mes es para quien no tiene entrenador.

### Y de ahí sale el hallazgo de este recorrido

**El disparador de esta feature no se puede producir caminando hacia adelante por
la app, y ahora por dos razones y no una.**

La spec ya sabía la primera —ninguna pantalla inscribe—. La segunda apareció
aquí: **una vez que está en una comunidad, la app no le ofrece el mes de prueba
nunca más**, con toda la razón. Así que la secuencia que esta feature arregla —
tener un mes y *después* entrar a una comunidad— solo se alcanza si el mes
**existía antes**, y eso significa que cualquier siembra tiene que escribir el
mes a mano, como se hizo aquí.

No es un defecto: es la consecuencia correcta de dos decisiones correctas. Pero
conviene que esté escrito, porque es la razón por la que este estado es difícil
de reproducir y, por tanto, la razón por la que el defecto vivió tanto tiempo sin
que nadie lo viera.

### El mes sembrado, y hasta dónde llegó

Se sembró su mes de prueba completo: el documento de
`mesesDeDemostracion/<uid>` con su plan dentro, su estructura, su fecha de
comienzo —7 de diciembre— y **doce sesiones** en la subcolección. Más una
respuesta suya con molestia, cuyo identificador de plan es el suyo:

```
registros/<uid>|<uid>|s-del-mes-3
  planId: <uid-de-ella>        <- el del mes es el suyo
  molestia: { descripcion: "Me molesta el hombro derecho al salir",
              zonaDelCuerpo: "Hombro derecho" }
```

**La app no llegó a presentar ese mes en pantalla.** Los documentos están donde
el repositorio los busca y las reglas le permiten leerlos —`allow read: if
soyEseNadador(nadadorId)`, comprobado en `firestore.rules`—, así que lo más
probable es que falte una pieza de la siembra y no que la app esté mal. **Pero no
se midió, así que se escribe como lo que es: no visto.** No se da por bueno lo
que no se vio.

---

## Lo que queda por ver, para el próximo recorrido

Por orden de lo que más valor tendría:

1. **Su HUB antes y después**: que el plan entregado **no** se cuente bajo «En
   uso» mientras lo único que ella haya contestado sea su mes, y que **sí** se
   cuente en cuanto conteste una sesión suya. Es el corazón de la feature y está
   medido por la compuerta, pero no visto.
2. **La molestia del mes en sus dos pantallas**: que la lista de Análisis la
   marque y que, al abrirla, la molestia **esté ahí** y diga «de su mes de
   prueba». Esta es la que la compuerta descubrió que faltaba del todo: antes la
   lista marcaba y la lectura no enseñaba nada.
3. **La marca en la pantalla de ella**, a mitad de mes, que es cuando el aviso se
   calla a propósito.
4. **El relevo**: que al entregarle él un plan que cubre hoy, el plan de él tome
   el mando **sin marca encima**, y que su mes siga entero y alcanzable.

---

## Lo que este recorrido deja claro, aunque no lo viera entero

El defecto que esta feature arregla vivía en un estado que **la propia app hace
difícil de alcanzar**: hace falta que alguien tenga un mes de prueba y después
entre en una comunidad, y hoy ninguno de los dos pasos se puede dar desde una
pantalla. Eso explica por qué un plan entregado llevaba contándose «en uso» por
respuestas a un mes que el entrenador no escribió sin que nadie lo notara, y es
un argumento para que la puerta de inscripción que falta deje de ser una nota al
pie en el recorrido de la 026.

Mientras tanto, lo que esta feature construyó está sostenido por la compuerta,
por doce controles que dispararon todos y por dos cerrojos que leen el código.
Lo que falta es verlo con los ojos, y eso necesita el rol que no me toca dar.
