# Las repeticiones compuestas al lado de su hoja — 2026-12-09

**Esto es T068, y es la tarea que ninguna prueba puede cerrar.** 3 034 pruebas
dicen que los números cuadran y que nada de lo que había se rompió. Lo que no
pueden decir es si **esto es lo que usted escribiría**, y eso solo lo sabe
usted.

Mismas condiciones que la comparación de la 014: Precompetitivo, 800 Libre,
semana 2 de 4, tres sesiones. Se generan también en piscina de 50 y en
Realización, porque la 015 es justo donde esas dos cosas cambian el resultado.

---

## Sus tres líneas, que son el contrato

```
6x50 L (25 Rozando superficie + 25N)
4x50 (25A3 + 25A1)
4x50 (35N + 15A3)
```

Las tres se leen, se guardan, se vuelven a escribir igual y se cuentan por
tramos. La primera son 150 m técnicos y 150 m de nado, no 300 de una cosa.

---

## Lo que el motor escribe solo

### Acumulación · piscina de 25

| | Sesión | Compuesta que escribió |
|---|---|---|
| S1 | 2 075 m · técnico 48% | `2×50 Nado Libre (25 DELFINEO A1 + 25N)` |
| S2 | 2 075 m · técnico 48% | `2×50 Nado Libre (25 RUT L A1 + 25N)` |
| S3 | 2 075 m · técnico 48% | `2×50 Nado Libre (25 MANO AL CIELO A1 + 25N)` |

Una por sesión, en la parte inicial, y es la forma de su primera línea: un largo
corrigiendo y el siguiente nadando. **En piscina de 25 esto sale emparejando
dos drills de 25**, porque ahí el drill mide un largo; en piscina de 50 sale
partiendo el drill de 50 por la mitad. Los metros no cambian en ninguno de los
dos casos.

### Acumulación · piscina de 50

| | Sesión | Compuesta que escribió |
|---|---|---|
| S1 | 2 050 m · técnico 51% | `2×50 Nado Libre (25 DELFINEO A1 + 25N)` |
| S2 | 2 050 m · técnico 51% | `2×50 Nado Libre (25 RUT L A1 + 25N)` |
| S3 | 2 050 m · técnico 51% | `2×50 Nado Libre (25 MANO AL CIELO A1 + 25N)` |

Y aquí está la razón física de la otra mitad de la feature: **en una piscina de
50 no hay pared a los 25**, así que un drill de 25 ahí no se puede terminar.
Solo existe como `25 drill + 25 N`. Por eso las dos cosas venían en una sola
frase suya.

### Realización · piscina de 25

| | Sesión | Compuesta que escribió |
|---|---|---|
| S1 | 1 900 m · técnico 21% | ninguna |
| S2 | 1 900 m · técnico 21% | ninguna |
| S3 | 1 900 m · técnico 21% | `75 Nado Espalda (50N + 25Velocidad)` ← final fuerte |

---

## Las dos preguntas que son suyas

**1. ¿`25Velocidad` para cerrar un calentamiento es mucho?**

Su línea es `4x50 (35N + 15A3)`: A3. El motor pone la zona **más dura que lleva
el bloque central de esa sesión**, y en Realización eso llega a Velocidad. Es
coherente con la regla que usted dio —«que la parte inicial acabe con un
estímulo más fuerte A2/A3»— pero *A2/A3* puede haber sido el rango, no un
ejemplo. Si lo que quiere es un techo en A3, es una línea de código y una
prueba; dígamelo y lo pongo.

**2. ¿Una compuesta por sesión es poco?**

Ahora mismo el tope de transferencias es **un quinto de los metros técnicos**, y
la cifra no la elegí yo: la puso su hoja. Cada metro transferido convierte medio
metro de técnica en nado, así que con el tope en la mitad la técnica caía al
38,75% frente al ~50% que usted declara en el `Macrociclo - Precompetitivo
Agosto`, y la prueba que compara lo generado con su hoja lo cazó.

Para tener más transferencias **sin** perder técnica habría que darle más metros
al bloque técnico y compensar. Eso cambia el presupuesto de la sesión y es una
decisión suya, no del motor, así que lo dejé como está y se lo cuento.

---

## Lo que su propio material corrigió de mi diseño

No son detalles de implementación: son tres veces que lo que yo había supuesto
estaba mal y su notación lo dijo.

**El patrón embaldosa la repetición, no la parte.** Su `400 AL (75 Estilo −
25 UW)` suma 100 en tramos y mide 400: el patrón se repite **cuatro veces**.
Yo había escrito la regla como «los tramos suman la distancia», que habría
rechazado esta línea suya. **Si esos 400 significan otra cosa, dígamelo**: es
una lectura de su notación, no un refactor.

**Un tramo sí lleva estilo y modificador propios.** Mi suposición decía que no;
`75 Estilo − 25 UW` pone un modificador en una sola mitad.

**«Estilo» y «Estilos» no estaban en el glosario**, así que esa línea suya no se
podía leer. El corpus pasaba solo porque una palabra desconocida en mayúsculas y
minúsculas se descartaba en silencio — ese silencio es el hallazgo 6 del lote de
correcciones.

Y una cuarta, de la casa: **los `N` que usted teclea nunca se resolvían**. Solo
el generador les ponía zona, a las transferencias que escribe él mismo. La
prueba que debía documentar un problema de temporización encontró que la
resolución no existía en el único camino que de verdad importa, el suyo en el
teclado.
