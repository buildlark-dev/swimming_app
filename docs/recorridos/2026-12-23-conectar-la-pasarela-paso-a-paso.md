# Conectar la pasarela de pago, paso a paso

**Para el entrenador. 2026-12-23, rama `020-suscripcion`.**

El código ya está. Lo que queda es lo que solo puedes hacer tú: abrir la cuenta
de Wompi, guardar sus llaves y desplegar. Esta guía va en orden y cada paso dice
**cómo saber que salió bien** antes de pasar al siguiente.

El proyecto de Firebase es `swimming-app-ab45f` y la app se sirve en
`https://swimming-app-ab45f.web.app`.

**Ningún comando de aquí nombra el proyecto**, porque `.firebaserc` ya lo
dice. Ese archivo está en el repositorio y no lleva ningún secreto: solo el
identificador, que es público de todas formas —aparece en la URL de la app—.
Si alguna vez un comando te contesta que no sabe a qué proyecto va, compruébalo
con `firebase use`, que tiene que decir `swimming-app-ab45f`.

> **Empieza todo en sandbox.** Las llaves de prueba de Wompi llevan los prefijos
> `pub_test_`, `prv_test_`, `test_events_` y `test_integrity_`. Con ellas puedes
> recorrer el camino entero con sus tarjetas publicadas y sin mover un peso.
>
> **Cómo se le dice al código que vaya al sandbox.** No se toca `firebase/functions/.env`,
> que dice producción a propósito. Se crea un archivo aparte:
>
> ```
> firebase/functions/.env.swimming-app-ab45f
> ```
>
> con una sola línea:
>
> ```
> WOMPI_BASE=https://sandbox.wompi.co/v1
> ```
>
> El CLI lo carga **encima** de `.env` y `.gitignore` lo cubre, así que nadie se
> lleva el sandbox a un despliegue de producción por un diff que se coló. (Pasó:
> un `git add -A` metió esa línea en el archivo versionado.)
>
> Y las llaves tienen que ir con el entorno. Si no coinciden, el pago se para en
> seco con «Las llaves de Wompi y el entorno no coinciden», y la tarea de
> renovación no cobra nada y lo deja escrito. Para volver a producción: borras
> ese archivo, pones las cuatro llaves `prod` y vuelves a desplegar.

## Paso 1 — Abrir la cuenta de Wompi y sacar las cuatro llaves

En el panel de Wompi, en **Desarrolladores → Secretos para integración
técnica**, hay cuatro cosas distintas, y **son cuatro y no una**:

| Llave | Para qué sirve | ¿Puede cobrar? |
|---|---|---|
| Llave **pública** (`pub_test_…`) | Que su formulario tokenice la tarjeta | **No** |
| Llave **privada** (`prv_test_…`) | Crear fuentes de pago y transacciones | **Sí** |
| Secreto de **eventos** (`test_events_…`) | Firmar los webhooks que te manda | No |
| Secreto de **integridad** (`test_integrity_…`) | Firmar los enlaces de pago | No |

Usar una donde va otra falla **exactamente igual que una firma mala**, sin
decirte cuál se movió. Por eso en el código están declaradas por separado.

**Cómo saber que salió bien:** tienes las cuatro cadenas copiadas, y las de
prueba empiezan por `pub_test_`, `prv_test_`, `test_events_` y `test_integrity_`.

---

## Paso 2 — Guardar las llaves como secretos de Firebase

**Ninguna de las cuatro entra en el repositorio.** Cada comando te pide el valor
y lo guarda cifrado en Google; el repositorio solo conoce sus nombres.

```powershell
firebase functions:secrets:set WOMPI_PUBLIC_KEY
```

```powershell
firebase functions:secrets:set WOMPI_PRIVATE_KEY
```

```powershell
firebase functions:secrets:set WOMPI_EVENTS_SECRET
```

```powershell
firebase functions:secrets:set WOMPI_INTEGRITY_SECRET
```

**Cómo saber que salió bien:** este comando lista los cuatro nombres (no sus
valores, que no se pueden volver a leer).

```powershell
firebase functions:secrets:access WOMPI_PUBLIC_KEY
```

---

## Paso 3 — Habilitar lo que la renovación necesita

La tarea programada `renovacionDiaria` corre a las 7:00 de la mañana, hora de
Bogotá. Para eso el proyecto tiene que estar en **plan Blaze** (pago por uso) y
tener habilitada la API de **Cloud Scheduler**.

1. En la consola de Firebase, **Configuración → Uso y facturación → Plan**, pasa
   a Blaze si no lo está.
2. En la consola de Google Cloud, habilita **Cloud Scheduler API** para
   `swimming-app-ab45f`.

**Cómo saber que salió bien:** el despliegue del paso 4 no se queja de
Scheduler. Si falla, el mensaje lo dice con ese nombre.

---

## Paso 4 — Desplegar las funciones y las reglas

```powershell
firebase deploy --only functions,firestore:rules
```

Un solo comando: el `predeploy` de `firebase.json` compila las funciones antes
de subirlas, así que no hay que construirlas aparte.

> **Si el despliegue falla, lee esto antes de reintentar.** Costó una tarde.
>
> El mensaje que sale es:
>
> ```
> Could not create or update Cloud Run service <loquesea>,
> Container Healthcheck failed.
> Quota exceeded for total allowable CPU per project per region.
> ```
>
> **Y manda a mirar donde no es.** La cuota de CPU de la región resultó ser
> 20.000 y nunca estuvo cerca. La que manda es otra: `run.googleapis.com/instances`,
> instancias por proyecto y región, con límite por omisión de **100**.
>
> Cada función reserva su techo de instancias, y **mientras se actualiza un
> servicio conviven la revisión vieja y la nueva**, así que la reserva se dobla
> en lo que se está desplegando. Por eso fallan funciones que nadie tocó: no hay
> nada malo en ellas, simplemente no queda sitio.
>
> El techo está puesto en `firebase/functions/src/index.ts`, en un solo sitio:
> `setGlobalOptions({ maxInstances: 1 })`. Con veintidós funciones eso reserva 22
> y deja 78 de margen. **No lo subas sin medir**: con 3 ya no cabía un despliegue.
>
> Y si aun así falla, mira cuántas revisiones hay acumuladas —cada despliegue
> deja una y nadie las limpia—:
>
> ```powershell
> gcloud run revisions list --region us-central1 --project swimming-app-ab45f --format="value(metadata.name)"
> ```
>
> Llegamos a tener **219**. No era la causa, pero conviene podarlas de vez en
> cuando: borrar las que no sirven tráfico no tira ningún servicio, solo quita la
> posibilidad de volver atrás a una versión anterior desde la consola. Y ojo, que
> `gcloud` escribe los nombres con retorno de carro: si los pasas a otro comando
> sin limpiarlos, Cloud Run contesta `could not be found` a todos.
>
> Desplegar de pocas en pocas también funciona:
> `firebase deploy --only functions:unaFuncion,functions:otra`.

**Cómo saber que salió bien:** al final lista las **siete** funciones nuevas —
`emitirSolicitudDePago`, `pagarSuscripcion`, `contratosDeTarjeta`,
`guardarLaTarjeta`, `cancelarSuscripcion`, `webhookDeWompi` y
`renovacionDiaria` — y termina en `Deploy complete!`.

Si faltan `contratosDeTarjeta` o `guardarLaTarjeta`, no se guardará ninguna
tarjeta y la renovación no tendrá qué cobrar: son las dos que la hacen posible.

Apunta la URL que te da para `webhookDeWompi`. Tiene esta forma:

```
https://us-central1-swimming-app-ab45f.cloudfunctions.net/webhookDeWompi
```

---

## Paso 5 — Registrar el webhook en Wompi

En el panel de Wompi, en la sección de eventos, pega esa URL como destino de
**`transaction.updated`**.

**Esto es lo que convierte un pago en una suscripción.** Si no lo registras, el
acudiente pagará, Wompi le cobrará, y la nadadora no recibirá nada: nadie le
avisa a la app de que el pago salió bien.

**Cómo saber que salió bien:** Wompi suele ofrecer un botón de prueba. Si lo
usas, en los registros de la función verás `evento con firma que no cuadra:
ignorado` o una transacción anotada. **Las dos respuestas son buenas señales**:
significan que la petición llegó.

---

## Paso 6 — Desplegar la app

```powershell
flutter build web --release
```

```powershell
firebase deploy --only hosting
```

**Cómo saber que salió bien:** `https://swimming-app-ab45f.web.app` abre y
entras con tu cuenta.

---

## Paso 7 — El recorrido de prueba, de principio a fin

Hazlo con las llaves de **sandbox** y las tarjetas publicadas de Wompi:

- `4242 4242 4242 4242` → **aprueba**
- `4111 1111 1111 1111` → **declina**
- Cualquier otra da error.

### 7.1 Pedirle el pago a una familia

Hoy **no hay pantalla** desde la que mandes el enlace: la función existe y
ninguna pantalla la llama todavía (ver «Lo que falta», abajo). Mientras tanto se
llama a mano desde la consola del navegador, con tu sesión de entrenador abierta
en la app:

```javascript
await firebase.functions().httpsCallable('emitirSolicitudDePago')({ nadadorId: 'EL-ID-DE-ELLA', canal: 'correo-del-acudiente@ejemplo.com' })
```

**Cómo saber que salió bien:** llega el correo con un enlace que termina en
`/suscripcion?t=…`.

### 7.2 Abrir el enlace como el acudiente

Ábrelo en una ventana de incógnito, **sin iniciar sesión**. Esa es la prueba de
verdad: quien paga no tiene cuenta.

**Cómo saber que salió bien:** ves los tres niveles con su precio entero, y en
Premium cuántas plazas quedan. No te pide crear ninguna cuenta.

### 7.3 Pagar

Elige Básico y paga con la tarjeta que aprueba.

**Cómo saber que salió bien:** Wompi dice que la transacción fue aprobada, y en
los registros de `webhookDeWompi` aparece la transacción anotada.

### 7.4 Comprobar que llegó

Entra como ella y abre **Ajustes → Tu suscripción**.

**Cómo saber que salió bien:** dice «Tienes Básico», su cuota del mes, y hay un
botón de cancelar.

### 7.5 Guardar la tarjeta, que es lo que hace que se renueve sola

**Esto hazlo ANTES de pagar**, en la misma visita: la tarjeta se guarda contra la
solicitud, que todavía no está gastada.

En la pantalla de niveles hay un enlace: **«Guardar la tarjeta para que se
renueve sola (opcional)»**. Lleva a `/guardar-tarjeta.html?t=…`, que es una
página aparte cuyo único trabajo es alojar el formulario de Wompi — así el
número, el CVC y el vencimiento **no pasan por esta app**.

Allí hay dos casillas, ninguna premarcada, con los dos documentos enlazados para
que se puedan leer: la política de privacidad y la autorización de datos. El
botón de Wompi solo aparece con las dos marcadas.

**Cómo saber que salió bien:** dice «Tarjeta guardada». Y después del paso 7.3,
en Firestore, el documento `suscripciones/{su-id}` tiene `fuenteDePago` con un
número.

> **Esto ya está resuelto, y no hizo falta probarlo para saberlo.** Wompi no
> documenta cómo devuelve su widget el token, así que se leyó el guion que
> sirven en `https://checkout.wompi.co/widget.js`, que es público. Al terminar
> llama al callback con `{payment_source: {token, type}}`, y si no hay callback
> añade dos campos ocultos al formulario y lo envía por POST. La página usa el
> callback. De paso salieron dos cosas más que su documentación no decía: el
> modo tokenización **solo** exige la llave pública —ni moneda ni importe— y el
> widget tokeniza **Nequi además de tarjetas**, así que el tipo viaja validado.
>
> Si algún día cambian esa forma, la página te enseñará un recuadro gris con lo
> que llegó. Entonces sí, mándamelo.

### 7.6 Comprobar que la renovación cobra

**Esto ya se recorrió de verdad el 2026-12-24 y funciona**, pero conviene que
sepas hacerlo, porque es lo único que prueba que la suscripción se mantiene sola.

No hay que esperar un mes ni a las 7:00. En Firestore, en
`suscripciones/{su-id}`, pon `termina` en una fecha de ayer. Después fuerza la
tarea:

```powershell
gcloud scheduler jobs run firebase-schedule-renovacionDiaria-us-central1 --location us-central1 --project swimming-app-ab45f
```

Y mira qué dijo:

```powershell
gcloud logging read 'resource.labels.service_name="renovaciondiaria"' --project swimming-app-ab45f --limit 10 --freshness=5m --format="value(jsonPayload.message,jsonPayload.motivo,jsonPayload.cobradas,jsonPayload.sinFuente)"
```

**Cómo saber que salió bien:** sale `renovación diaria` con `cobradas: 1` y
`sinFuente: 0`, y en Firestore `termina` se movió un mes **desde donde
terminaba el periodo anterior**, no desde hoy. Si sale `sinFuente: 1`, la
tarjeta no quedó guardada: vuelve al 7.5.

> **Si falla, el registro dice por qué.** Antes no lo decía —solo «una
> renovación no se pudo cobrar»— y encontrar la causa costó una tarde. Ahora
> lleva el motivo que manda Wompi, sin nombres ni correos. Los tres que ya
> salieron y están arreglados fueron: el correo de cobro vacío, las cuotas sin
> especificar y la firma de integridad sin enviar.

### 7.7 Y las dos pruebas que más fácil se olvidan

- **El enlace no sirve dos veces.** Vuelve a abrir el mismo enlace **después de
  haber pagado**: tiene que decir que ya no sirve, **sin decir por qué**. (Antes
  de pagar sí sigue sirviendo, a propósito: quien lo abre y se lo piensa no ha
  gastado nada.)
- **La tarjeta que declina.** Pide otro enlace y paga con
  `4111 1111 1111 1111`: no debe quedar ninguna suscripción, y el cupo de
  Premium no debe haber bajado.

---

## Paso 8 — Pasar a producción

Tres cosas, y en este orden:

1. **Borra `firebase/functions/.env.swimming-app-ab45f`.** Es el archivo que
   apunta al sandbox. Mientras exista, cualquier despliegue sigue yendo a pruebas.
2. Repite el paso 2 con las cuatro llaves `prod_`.
3. Vuelve a desplegar y registra la URL del webhook en el panel de **producción**
   de Wompi, que es distinto del de pruebas.

**Las de prueba y las de producción no se mezclan**: una llave `prod_` con un
secreto `test_events_` falla como firma mala. Y si te dejas el entorno cruzado
—llaves `test_` apuntando a producción o al revés— el pago se para en seco con
«Las llaves de Wompi y el entorno no coinciden» en vez de dar un rechazo que
parece otra cosa. Eso es a propósito.

> **El primer cobro de producción es dinero de verdad de una familia.** Hazlo con
> tu propia tarjeta y el precio más bajo antes de mandarle el enlace a nadie.

---

## Lo que falta, y conviene que lo sepas antes de cobrarle a nadie

### 1. La renovación: recorrida de verdad y funcionando

El Web Checkout **no documenta ninguna forma de guardar la tarjeta**, así que la
renovación va por el otro camino, que sí está documentado: el Widget en modo
tokenización y después `POST /v1/payment_sources` desde el servidor con la llave
privada y los dos tokens de aceptación.

**El 2026-12-24 se recorrió entero en sandbox con sus tarjetas de prueba**, y la
cadena completa funciona: pagar, guardar la tarjeta, y que la tarea programada
cobre sola contra la fuente guardada. Comprobado en Firestore, no en una
pantalla: `termina` se movió un mes desde donde terminaba el periodo anterior, y
la transacción de la renovación quedó en `APPROVED`.

El salto que su documentación no cubría —cómo devuelve el widget el token— se
resolvió leyendo su propio `widget.js`, que es público, y acertó a la primera.

**Guardar la tarjeta sigue siendo opcional**: quien no quiera paga a mano cada
periodo con un enlace nuevo.

### 2. Tres cosas de Wompi que no están en su documentación

Las tres salieron del primer cobro de verdad, no de leer. Están arregladas, y se
cuentan aquí porque si algún día hay que tocar el cobro, son las que se vuelven a
pisar.

- **Un cobro a tarjeta exige `installments`.** Su página de fuentes de pago no lo
  menciona. Contestó `422 — No se especificó el número de cuotas`. Va a 1: una
  mensualidad diferida a cuotas sería financiarla.
- **El cobro del servidor también exige la firma de integridad**, que ellos
  presentan como cosa del Web Checkout. `422 — Firma de integridad requerida no
  enviada`.
- **El widget tokeniza Nequi además de tarjetas**, así que el tipo de fuente
  viaja desde que se guarda hasta que se cobra. A Nequi no se le mandan cuotas.

Y un defecto nuestro que los escondía a los tres: el error del cobro llevaba solo
el código de estado y tiraba el cuerpo, que es donde Wompi dice la razón. En lo
único que mueve dinero, un fallo mudo cuesta una tarde.

### 3. Dos defectos encontrados de paso

- **El enlace del consentimiento no lee el token si viene en el fragmento**
  (`…/#/consentimiento?t=…`). Es el mismo defecto que arreglé en el de pago; no
  lo toqué porque es código de una feature ya fusionada. Si tus enlaces de
  consentimiento siempre han sido `…/consentimiento?t=…`, nunca te ha afectado.
- **`VideoEnStorage` no se construye en ninguna parte de `lib/`.** La feature 019
  dejó su repositorio de vídeo sin enchufar, igual que la 020 dejó el pago. No lo
  toqué por lo mismo, pero quiere decir que **el vídeo tampoco está conectado
  todavía**.

### 4. Lo que sigue sin poder probarse aquí

Que la tarea programada corra **a su hora** en producción. Que cobre, ya está
probado forzándola (paso 7.6); que las 7:00 de Bogotá lleguen solas, no. Está en
[lo-que-el-cobro-no-puede-probar](../metodologia/2026-12-23-lo-que-el-cobro-no-puede-probar.md).
