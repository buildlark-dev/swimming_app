# El recorrido general de las features 019 a 022

**Fecha de apertura:** 2026-12-24 · **Features:** 019, 019b, 020, 021, 022

## Por qué este recorrido existe y por qué es uno solo

El 2026-12-22 el entrenador decidió ir derecho con la 019, la 020, la 021 y la
022, y hacer **un** recorrido detallado al final en vez de cuatro. Lo confirmó
tres veces desde entonces. Las cuatro filas del roadmap dicen «No walkthrough:
deferred to the shared one for 019–022», así que esto es esa deuda, y está
abierta hasta que se camine.

**Las cuatro features están fusionadas** (PR 38, 40, 39, 41, 42) y la suite está
en verde: `flutter analyze` limpio, 4175 pruebas pasando y 1 saltada, 410 reglas
de Firestore, 17 de Storage y 200 pruebas de funciones. **Nada de eso prueba lo
que este recorrido comprueba**, y esa es exactamente la razón de caminarlo.

## Lo que ya está escrito y no se repite aquí

Cuatro notas cubren cada pieza con su detalle. Este documento no las duplica: las
ordena y dice en qué orden conviene caminarlas.

| Nota | Qué cubre |
|---|---|
| `2026-12-24-el-video-que-de-verdad-llega.md` | Que el selector devuelva vídeo, que la duración se lea en los MP4 y MOV de **este** teléfono, y que se reproduzca desde la ficha |
| `2026-12-24-el-enlace-que-abre-una-sala.md` | Que un enlace pegado abra una sala a la que las dos partes llegan |
| `2026-12-24-el-primer-cobro-real.md` | Que el dinero real se mueva, **una vez**, por el importe correcto |
| `2026-12-24-el-encuentro-en-persona.md` | Que la familia y el entrenador se encuentren de verdad en el lugar y la hora acordados |
| `2026-12-23-conectar-la-pasarela-paso-a-paso.md` | Los pasos de conexión de Wompi, ya recorridos |

## El orden, y por qué este y no otro

**1. Primero lo que vive fuera del repositorio**, porque si falla, todo lo demás
falla con un síntoma que no se le parece. Dos cosas, las dos escritas en
`docs/metodologia/2026-12-22-lo-que-vive-fuera-del-repo.md`:

- La regla de ciclo de vida del bucket, que tiene que coincidir con el plazo que
  está en el código.
- **El permiso IAM que deja a las reglas de Storage leer Firestore.** Sin él
  **todas** las peticiones de vídeo fallan en producción mientras la suite sigue
  verde. El guardián del lado del código dice en su propio mensaje de fallo que no
  puede comprobarlo.

**2. Después el vídeo** (019 y 019b), porque es la cadena más larga y la que más
depende del teléfono concreto: selector, duración, subida, reproducción,
retención.

**3. Luego la suscripción y el primer cobro real** (020). Va antes que el
encuentro y la cita porque **los dos cuelgan de que haya nivel**: sin suscripción
activa no hay encuentro virtual que reservar.

**4. El encuentro virtual** (021), que es la mitad en vivo del Premium.

**5. Y la sesión presencial** (022), al final porque es la única que termina con
dos personas en un sitio físico y no se puede repetir a voluntad.

## Lo que este recorrido tiene que dejar escrito

Cada hallazgo, con las palabras del entrenador primero y la interpretación
después —el molde de `2026-12-16-los-doce-hallazgos-del-entrenador.md`—, y de cada
uno hay que decir **de quién es**: de una de estas cinco features, de una anterior,
o del método. La 017 enseñó que esa distinción importa, porque un hallazgo
archivado en la feature equivocada se arregla tarde o no se arregla.

Y hay que decir **qué no se caminó**, con su razón. La 021 reportó su cobertura de
pantallas NO MEDIDA y la 017 dejó espalda sin recorrer porque ninguna ficha
sembrada nada espalda: **un hueco nombrado vale más que un verde falso**.

## Lo que ya se sabe que va a parecer un fallo y no lo es

Esto se adelanta para que no cueste media tarde de diagnóstico:

- **Una hora presencial que una familia organizó y no pagó parece tomada durante
  media hora.** Está sostenida, no rota. La retención **caduca al leerse**, así que
  pasada la ventana la hora vuelve sola, sin que nada la barra, y el campo
  `sostenidaHasta` **sigue puesto** en el documento: lo que decide es compararlo con
  la hora de ahora, no que esté.
- **Una hora pasada dice «ya pasó» aunque otra familia la tuviera reservada.** Es a
  propósito: decirle a una familia que se la tomaron implicaría que si no la habría
  podido tener, y eso es falso.
- **La familia no tiene ningún control de devolución.** No falta: la D2 de la 022
  no le da ninguna vía, y ofrecerle una muerta sería una promesa falsa.
- **Una sesión ya comprada sobrevive a una suscripción vencida.** Es una compra, no
  una prestación del nivel.
- **El entrenador no puede retirar una hora ya pagada.** El botón no está: una cita
  comprada no es suya para borrarla.
- **Vencer una suscripción no saca a nadie de su comunidad.** Pasa el contenido a
  solo lectura y nada más.
- **Un vídeo no usado no pasa al mes siguiente.** Las cuotas no se acumulan, y eso
  se dice antes de cobrar.

## Lo que este recorrido NO cubre, y está medido

Tres cosas abiertas que el roadmap ya recoge en «What is measured and still open»,
para que ninguna se confunda con un hallazgo nuevo del recorrido:

1. **Un bloque de diez semanas no se puede derivar.** De 111 días en adelante el
   motor se niega por el escalón de volumen de la primera semana, no por días. **Es
   más grande que nada de lo que se arregló esta semana** y no es de estas cinco
   features: es de la 009.
2. **Ninguna pantalla del entrenador inscribe a una nadadora.** El camino inverso
   existe y está enchufado; falta que él invite. Declarado como **028**.
3. **Las dos pantallas de la 021 siguen sin comprobarse** para desbordamiento, modo
   oscuro y letra al 200%. La 022 arregló el banco que no las alcanzaba, así que
   ya es un hueco con arreglo conocido, no una pregunta.

---

## Hallazgos

*(Pendiente: se llena al caminarlo.)*

## Lo que no se caminó

*(Pendiente: cada cosa con su razón.)*
