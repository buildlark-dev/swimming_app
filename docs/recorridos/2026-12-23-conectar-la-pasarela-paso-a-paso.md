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
> **Y para que el sandbox funcione hay que decírselo al código.** En
> `firebase/functions/.env` hay una línea comentada:
>
> ```
> # WOMPI_BASE=https://sandbox.wompi.co/v1
> ```
>
> Quítale la almohadilla mientras pruebes, y vuelve a ponérsela —o borra la
> línea— cuando pases a producción. Sin eso, unas llaves `test_` van contra el
> Wompi de verdad y **lo que recibes no es un error claro, es un rechazo que
> parece otra cosa**.
>
> Por eso el servidor comprueba que las llaves y el entorno cuadren: si no, el
> pago se para en seco con «Las llaves de Wompi y el entorno no coinciden», y la
> tarea de renovación no cobra nada y lo deja escrito en sus registros.

---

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

### 7.6 Comprobar que la renovación cobraría

Sin esperar un mes: en Firestore, en `suscripciones/{su-id}`, pon `termina` en
una fecha de ayer. A las 7:00 de la mañana siguiente, hora de Bogotá, la tarea
tiene que cobrar.

**Cómo saber que salió bien:** en los registros de `renovacionDiaria` aparece
`renovación diaria` con `cobradas: 1`, y `termina` se movió al periodo
siguiente. Si sale `sinFuente: 1`, la tarjeta no quedó guardada: vuelve al 7.5.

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

Repite el paso 2 con las llaves `prod_`, vuelve a desplegar, y registra la URL
del webhook en el panel de producción de Wompi. **Las de prueba y las de
producción no se mezclan**: una llave `prod_` con un secreto `test_events_` falla
como firma mala.

---

## Lo que falta, y conviene que lo sepas antes de cobrarle a nadie

### 1. La renovación: construida y resuelta

El Web Checkout **no documenta ninguna forma de guardar la tarjeta**, así que la
renovación va por el otro camino, que sí está documentado: el Widget en modo
tokenización y después `POST /v1/payment_sources` desde el servidor con la llave
privada y los dos tokens de aceptación. Está construido (paso 7.5) y la cadena
entera —guardar, otorgar, renovar— tiene pruebas.

El único salto que su documentación no cubría —cómo devuelve el widget el
token— **se resolvió leyendo su propio `widget.js`**, que es público. No queda
nada por adivinar ahí.

**Guardar la tarjeta sigue siendo opcional**: quien no quiera paga a mano cada
periodo con un enlace nuevo. No es un error que haya que empujar a corregir.

**Lo que sigue sin poder comprobarse sin cobrar de verdad** es que Wompi acepte
la transacción contra una fuente guardada. Eso es el paso 7.6, y es la primera
vez que esta app mueve dinero: hazlo tú, con sandbox primero.

### 2. No hay pantalla para mandar el enlace

Por eso el paso 7.1 va por consola. Y se cruza con algo que ya lleva tres
features fuera de alcance: **ninguna pantalla tuya inscribe a una nadadora**, así
que tampoco hay sitio natural desde el que pedirle el pago a su familia.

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

Que una fuente de pago guardada se cobre otra vez, y que la tarea programada
corra a tiempo. Están en
[lo-que-el-cobro-no-puede-probar](../metodologia/2026-12-23-lo-que-el-cobro-no-puede-probar.md).
