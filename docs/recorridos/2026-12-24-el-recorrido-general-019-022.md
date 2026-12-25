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

Recorrido hecho el 2026-12-24 contra los emuladores de Firebase, con la app web
en modo emuladores y con el Pixel 7. Cada hallazgo dice **qué se vio**, **qué lo
causa** y **de quién es**, porque la 017 enseñó que un hallazgo archivado en la
feature equivocada se arregla tarde o no se arregla.

### H1 — ~~Las dos features nuevas nunca le llegan a la familia~~ · **ARREGLADO** · de la 021 y la 022

**Lo que se ve:** la nadadora tiene Premium activo y su pantalla dice «Todavía no
hay encuentros abiertos» y «Todavía no hay horas abiertas para una sesión
presencial», **habiendo dos plazas y tres horas abiertas en la base**.

**Lo que lo causa, medido y no razonado.** Se instrumentó la carga y la consola
dijo exactamente esto:

```
RECORRIDO: firestore nulo? false
RECORRIDO: pidiendo horas
RECORRIDO: horas recibidas = 2
```

**El hub las recibe. La pantalla no.** El estado de la nadadora se construye en
`lib/ui/hub/hub.dart:349` como **`late final EstadoNadador _nadador = …`**: su
inicializador corre **una sola vez**, la primera vez que alguien lo lee, que es
antes de que terminen las cargas asíncronas de `initState`. Y sus campos son
**finales**, sin setter y sin `copyWith`:

- `lib/ui/nadador/estado_nadador.dart:590` → `final List<PlazaDeEncuentro> plazasDeEncuentro;`
- `lib/ui/nadador/estado_nadador.dart:602` → `final List<HoraAbierta> horasAbiertas;`

Así que quedan congelados en `const []` para toda la vida del objeto. `setState`
repinta, pero el inicializador de un `late final` no vuelve a correr.

**Y la asimetría es lo que lo hace invisible:** el mismo campo está cableado dos
veces. El del entrenador (`ContextoDelHub`, sobre `hub.dart:1674`) se construye
**dentro de `build`**, así que él sí ve lo que abre. El de ella se construye una
vez. **El entrenador abre una hora, la ve en su lista, y la familia no la ve
nunca.**

**Por qué ninguna prueba lo coge:** las pruebas de UI construyen `EstadoNadador`
a mano con las horas ya dentro. El doble es más cómodo que la realidad — el
patrón que este proyecto ya tiene escrito y que ha causado todos los defectos que
ha encontrado un recorrido a mano.

**Alcance:** se lleva por delante el camino entero de la 021 y el de la 022 del
lado de la familia. Es decir, **las dos features que este recorrido venía a
comprobar no se pueden comprobar**, y no por los emuladores.

### H2 — ~~La app no arranca contra emuladores~~ · **ARREGLADO** · de la 019/019b

**Lo que se ve:** con `--dart-define=USAR_EMULADORES=true` la app muere en el
arranque, reproducible, con un callejón sin salida y sin reintento:

> No se pudo cargar la Biblioteca Oficial de ejercicios.
> Sin ella no se puede comprobar la regla de no invención.
> [core/no-app] No Firebase App '[DEFAULT]' has been created

**Sin la bandera arranca perfectamente.** Esa es la medición que separa las dos
causas, y se hizo antes de tocar nada.

**Lo que lo causa, en dos capas, las dos medidas quitándolas una a una:**

1. `lib/main.dart:226` pide **`FirebaseStorage.instance`**, que es la app de
   Firebase **por omisión**. Contra emuladores el proyecto crea a propósito una
   app **con nombre** (`nombreDeLaAppLocal`) y **no crea la de por omisión** —
   está escrito y razonado en `configuracion.dart`—, así que esa línea revienta.
2. Cambiada a `instanceFor(app: appDeFirebase(...))`, el error **cambia** a
   `[firebase_storage/no-bucket] No storage bucket could be found for the app
   'emuladores'`: las `FirebaseOptions` de emulador de
   `lib/datos/firestore/configuracion.dart:82` **no llevan `storageBucket`**.

O sea: **Storage nunca estuvo enchufado al camino de emuladores**, y la 019 lo
metió en el arranque. Desde entonces nadie ha podido abrir la app contra
emuladores, que es exactamente por qué los recorridos aplazados nunca se
caminaron.

**Y el mensaje miente, como su propio código predijo.** El comentario de
`lib/main.dart:195` dice, palabra por palabra: «Si algún día otro recurso empieza
a propagar, el mensaje de error de abajo pasa a mentir». Ya pasó: el fallo es de
Storage y la pantalla acusa a la Biblioteca.

### H3 — ~~Un fallo al leer se enseña como «no hay horas»~~ · **ARREGLADO** · de la 022

`lib/ui/hub/hub.dart` captura la lectura de horas con un **`on Exception { }`
vacío** y deja la lista como estaba. La pantalla entonces afirma en positivo:
«Todavía no hay horas abiertas… El entrenador las abre cuando sabe de qué semana
dispone.»

**Una lectura que falló y un calendario de verdad vacío se ven igual**, y la
frase afirma la segunda. Es la misma forma que el enlace de consentimiento que se
arregló esta semana: un fallo indistinguible de un estado legítimo. La de las
plazas (021) tiene el mismo `catch` vacío, con el comentario «no se inventa una
lista si no se pudo leer» — que es cierto y aun así deja a la familia con una
frase que afirma otra cosa.

### H4 — ~~`getLostData()` revienta en web~~ · **ARREGLADO** · de la 019b

Error sin recoger en la consola, en cada montaje:

```
UnimplementedError: getLostData() has not been implemented.
  at ElegirConImagePicker.loQueSePerdio
  at _recuperarElVideoPerdido (hub.dart)
  at MandarUnVideo.initState
```

`image_picker_for_web` no implementa `getLostData`: es recuperación propia de
Android, para cuando el sistema mata la actividad mientras se graba. La llamada
no está protegida por plataforma. No tumba la pantalla, pero es un error sin
recoger en cada montaje y tapa cualquier otro que salga por ahí.

### H6 — La cita que una familia pagó no se le enseña nunca · **de la 022** · NO arreglado

Apareció al cablear el H1 y es distinto: no es que llegue tarde, es que **no
existe por dónde llegue**. `EstadoNadador.miCita` lo lee la pantalla
(`pantalla_sesion_del_dia.dart:96`) y **nadie se lo pasa**: medido con grep,
`miCita` no aparece ni una vez en `lib/ui/hub/hub.dart`. Se queda en nulo
siempre, así que la rama `_laCitaQueTengo(cita)` del calendario —la cita
confirmada, «mi cita», y el botón de trasladar— **no se alcanza en la app real**.

**Y no se puede arreglar cableando**, que es por lo que no va en este commit: el
puerto `CitasPresenciales` tiene ocho miembros y **ninguno lee la cita de una
nadadora**. `confirmarLaCita` la devuelve al confirmarla y nadie la vuelve a
pedir, así que al recargar la app desaparece. Hace falta un miembro nuevo en el
puerto, su consulta en el adaptador y su prueba de reglas: es superficie nueva, y
en este proyecto eso va por su spec.

### H7 — ~~La app manda el id de la ficha donde la regla espera el de la cuenta~~ · **ARREGLADO** · de la 021 **y** de la 022

**Un solo defecto, dos features muertas.** Lo encontró el segundo recorrido, el
de comprobación: con el H1 ya arreglado la hora por fin salía en pantalla, se
pulsó «Pagar y reservar esta hora» y **no pasó nada**. Ni mensaje, ni cambio, ni
escritura: `horasAbiertas/h-libre` seguía sin `sostenidaPor` y
`citasPresenciales` y `solicitudesDePago` seguían en cero.

La cadena, de abajo arriba:

1. La regla exige `request.resource.data.sostenidaPor == request.auth.uid`.
2. El adaptador escribía `'sostenidaPor': nadadorId`, que es el id de la
   **ficha** —`n-ana`—, no el uid de la cuenta.
3. La regla negaba, que es su trabajo.
4. El adaptador traducía ese `permission-denied` a `false`, que también es
   correcto: falso significa «alguien llegó primero».
5. El caso de uso devolvía `NoSePudoSostener`.
6. **Y el hub descartaba el resultado**: `await pedirUnaCita(...)` sin asignar.

Cada eslabón hace lo suyo bien y el conjunto se come el fallo en silencio.
**La 021 tenía exactamente lo mismo** en `reservadaPor`, así que «Reservar» en
el encuentro virtual estaba igual de muerto.

**Por qué ninguna prueba lo vio, que es la parte que importa:** todas las
pruebas de las dos features escribían `nadadorId: 'u-ana'` —el **uid** metido
en el hueco de la ficha— y las de reglas se autenticaban como `u-ana`. Los dos
lados usaban el mismo valor para dos cosas distintas, así que confundirlos no
costaba nada. `Cuenta` lo tenía escrito desde la 004, en el mensaje de error de
su propio constructor: *«es contra esto que las reglas comparan
request.auth.uid»*.

El arreglo separa los dos: la cuota se sigue contando por ficha —es de la
nadadora, no de la cuenta con la que entra— y lo que se escribe para que la
regla lo compare es la cuenta. El cerrojo está en
`test/dominio/la_cuenta_no_es_la_ficha_test.dart` y usa **dos valores
distintos a propósito**; devolver la ficha al hueco de la cuenta tira sus dos
pruebas. Verificado en vivo después: `sostenidaPor` quedó con el uid real.

### H8 — ~~Dos horas en el mismo estado tumban la pantalla entera~~ · **ARREGLADO** · de la 022

Con el H7 arreglado la retención se escribió, y la pantalla **se quedó en
blanco**. En la consola:

> `Duplicate keys found. … Column-[<'calendario-de-citas'>] has multiple
> children with key [<'hora-ya-reservada'>]`

Las claves `hora-ya-reservada` y `hora-pasada` eran **literales fijas**,
mientras que la positiva ya llevaba la hora (`hora-libre-$horaId`). Con dos
horas en el mismo estado negativo, el `Column` acaba con dos hijos de la misma
clave y Flutter lanza. No es una tarjeta mal pintada: **es la pantalla entera**,
y basta con que ella aparte una hora habiendo otra ya tomada.

Ahora las dos llevan la hora. Las de pantalla —`sin-horas-abiertas` y las
demás— siguen literales, porque de esas solo puede haber una. El ayudante que
afirma la exclusión mutua busca por prefijo, así que ninguna prueba tiene que
saber cuál es cuál.

### H9 — ~~A ella le dicen que otra familia tomó la hora que apartó ella~~ · **ARREGLADO** · de la 022

Visible en la misma pantalla del H8: la hora que la familia acababa de apartar,
un segundo antes, decía **«Esa hora ya la tomó otra familia»**. La rama solo
preguntaba `!hora.estaLibre(ahora)` y no de quién era la retención.

Es mentirle sobre algo que acaba de hacer, y la deja sin saber qué pasó con su
reserva. El calendario recibe ahora el id de su cuenta y lo mira **antes** de
culpar a nadie, igual que la hora pasada se mira antes que la tomada: el orden
de las puertas es la corrección, no una tarjeta más.

### H10 — La mitad de pago de la 022 no tiene extremo de cliente · **de la 022** · NO arreglado

Medido al seguir el camino después del H7. La D0 tiene cuatro pasos —entrar,
organizar, **pagar**, confirmar— y los dos últimos **no tienen quién los llame**:

- `pedirUnaCita` sostiene la hora y ahí termina. No crea solicitud de pago.
- Cero llamadas a `iniciarElPago` desde `lib/`; `pedirElPago` manda
  `nadadorId` y `canal` y **nunca una hora**.
- `confirmarLaCita` está en el puerto y en el adaptador, y **nadie la llama**.

Lo notable es que **el lado del servidor está construido y es correcto**: lee
`horaId` de la solicitud de pago, nunca de la entrada, con su suelo y su token,
tal como la FR-008 pide. Lo que falta es quien escriba esa hora en la solicitud
cuando se coloca la retención. Es **exactamente la forma de la 019b**: un
mecanismo con un solo extremo, con las pruebas de ese extremo en verde.

No se arregla aquí por lo mismo que el H6: es superficie nueva, y va por su spec.

### H5 — ~~El sembrador no cubre las cuatro features~~ · **ARREGLADO** · del método

`firebase/functions/tools/sembrar-emulador.js` tiene **785 líneas y cero
menciones** de `suscripciones`, `videos`, `plazasDeEncuentro`, `horasAbiertas`,
`citasPresenciales`, `cupos`, `encuentrosGastados` y `solicitudesDePago`.

Para caminar la 019, la 020, la 021 y la 022 **hubo que sembrar a mano**: una
suscripción Premium, el cupo, dos plazas y tres horas. Sin eso el recorrido no
empieza. La herramienta que existe para hacer posible un recorrido se quedó en la
018.

**Ojo con cómo se mide esto:** el primer intento lo midió leyendo las colecciones
por REST y daba cero en todas, **incluidas las que sí tenían datos**, porque el
REST del emulador pasa por las reglas y las niega. Esa medición era falsa y se
rehízo con el SDK de administrador. Queda escrito para que nadie la repita.

## Lo que no se caminó, y por qué

- **El cobro real** (020 y 022). Sigue pendiente y sigue siendo lo único que
  ninguna suite puede probar. No se tocó aquí: el entrenador ya decidió que se
  revisa aparte junto con el Resend.
- **El vídeo de principio a fin** (019). No se llegó: la nadadora sembrada no
  tiene plan asignado con sesión de hoy, así que no hay dónde colgar un vídeo, y
  en web el selector no existe de todas formas. **Pide el Pixel.**
- **El encuentro virtual y la cita presencial del lado de la familia.**
  Imposible de caminar por el **H1**: la pantalla no recibe los datos. Lo que se
  pudo comprobar es el lado del entrenador, que sí se reconstruye.
- **Las dos cosas que viven fuera del repositorio** —la regla de ciclo de vida
  del bucket y el permiso IAM—. No se tocan desde aquí: son de la consola de
  Firebase y están en la lista de abajo.

---

## Lo que depende de ti, y solo de ti

Nada de esto se puede hacer desde el repositorio ni desde una spec. Va en orden
de lo que bloquea más.

### 1. El permiso IAM que deja a las reglas de Storage leer Firestore

**Es lo que más urge y es invisible desde aquí.** Sin él, **todas** las
peticiones de vídeo fallan en producción mientras la suite sigue en verde. Está
escrito en `docs/metodologia/2026-12-22-lo-que-vive-fuera-del-repo.md` y el
guardián del código dice en su propio mensaje de fallo que no puede
comprobarlo. Se concede en la consola de Google Cloud, en el proyecto real.

### 2. La regla de ciclo de vida del bucket

Tiene que coincidir con el plazo de retención que está en el código. Es la otra
mitad de lo que vive fuera del repositorio. Consola de Firebase → Storage.

### 3. El primer cobro real

Lo único que ninguna suite puede probar: **que el dinero se mueve, una vez, por
el importe correcto.** Hay que hacerlo con una tarjeta de verdad y un importe
pequeño, y revisarlo junto con el Resend, como ya decidiste. Lo que hay que
mirar está en `docs/recorridos/2026-12-24-el-primer-cobro-real.md`.

### 4. Un vídeo de verdad, desde tu teléfono

Aquí no se pudo cerrar: el Pixel 7 emulado **no indexa los archivos que se le
empujan** y no tiene grabaciones propias, así que el selector sale vacío. Hace
falta **tu teléfono con vídeos tuyos** para comprobar las tres cosas que solo
se ven ahí: que el selector devuelva un vídeo y no solo fotos, que la duración
se lea en los MP4 y MOV **de ese** teléfono, y que se reproduzca desde la ficha.
El detalle está en `docs/recorridos/2026-12-24-el-video-que-de-verdad-llega.md`.

### 5. Que un enlace de encuentro abra una sala de verdad

Tú creas la sala y pegas el enlace; la app no lo verifica y no puede. Que las
dos partes lleguen a la misma sala solo lo comprueba una persona entrando.
Está en `docs/recorridos/2026-12-24-el-enlace-que-abre-una-sala.md`.

### 6. Decidir las cuatro cosas de la 028

La puerta de inscripción no se puede especificar sin tus respuestas: ¿invitas
por correo o por un código que entregas en mano?, ¿necesita ella tener cuenta
antes?, ¿caduca la invitación?, y ¿qué pasa si nunca la acepta?

### 7. Lo que queda abierto después de los arreglos

**Ocho de los diez hallazgos están arreglados en esta rama**, cada uno con su
control medido. Los diez salieron de dos pasadas: la primera encontró seis, y la
**segunda —la de comprobar los arreglos— encontró cuatro más**, tres de ellos
escondidos detrás del primero. Eso es el argumento entero a favor de volver a
caminar lo arreglado: con la pantalla muerta, los tres siguientes eran
inalcanzables.

Quedan dos cosas, y las dos piden spec y no parche. **Las dos son de la 022 y
las dos son la misma mitad**: lo que pasa después de apartar la hora.

- **El H6**: la cita pagada no se le enseña nunca, y el puerto no tiene con qué
  leerla.
- **El H10**: la mitad de pago no tiene extremo de cliente. El servidor está
  construido y correcto; nadie le escribe la hora en la solicitud.

Van juntas en el roadmap como **029**, porque separarlas dejaría media reserva
en cada una: pagar sin poder ver lo pagado, o enseñar una cita que nada crea.

Y sigue abierto, de antes y ajeno a estas cuatro features, **el bloque de diez
semanas** que no se puede derivar.

### 8. Y una advertencia que ya no aplica, pero conviene saber que pasó

**Ya está arreglado en esta rama**, así que la app abre contra emuladores. Se
deja escrito porque el síntoma no se parece en nada a la causa: durante el
recorrido se caminó con un apaño temporal de estas dos líneas, que ahora están
puestas de verdad y con su razón al lado:

- `lib/main.dart:226` → `FirebaseStorage.instanceFor(app: appDeFirebase(usarEmuladores: usarEmuladores))`
- `lib/datos/firestore/configuracion.dart`, en las opciones de emulador → añadir `storageBucket`

Si alguna vez vuelves a ver «No se pudo cargar la Biblioteca Oficial» al abrir
contra emuladores, **no es la Biblioteca**: mira qué pide la app de por omisión.
