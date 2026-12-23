# Lo que la feature 019 necesita y no está en este repositorio

**Fecha**: 2026-12-22 · **Feature**: 019 — Video

Dos cosas tienen que configurarse en la consola de Firebase para que el vídeo
funcione. **Ninguna prueba lo dice**, porque ninguna prueba puede alcanzar el
bucket ni la consola. Por eso están escritas aquí y hay un guardián en
`test/datos/lo_de_fuera_del_repo_test.dart` que apunta a este documento.

## 1. La regla de ciclo de vida del bucket

Es **lo que destruye los bytes por edad**. Sin ella, un vídeo vencido queda
inalcanzable para todos —la regla de Storage lo cierra comparando `terminaEn`—
pero sus bytes siguen ocupando sitio y costando dinero.

Tiene que **casar con el plazo que vive en el código**:
`diasQueSeGuardaUnVideo` en `lib/dominio/video/video.dart`, hoy **90 días**.

En la consola: Storage → el bucket → Lifecycle → añadir una regla
`Delete object` con condición `Age: 90 days` sobre el prefijo `videos/`.

**Si cambias el plazo en el código, cambia esta regla el mismo día.** Si la
regla fuera más corta que el plazo, un vídeo desaparecería antes de que la app
dijera que vence; si fuera más larga, los bytes de una menor se guardarían
después de haber prometido que no.

## 2. El permiso de IAM para leer Firestore desde las reglas de Storage

Sin esto **toda petición de vídeo falla**, y no falla en ninguna prueba: el
emulador no necesita el permiso, así que la suite pasa en verde y producción
niega todo.

Las reglas de `firebase/storage.rules` hacen dos llamadas `firestore.get()`.
Esa capacidad existe desde septiembre de 2022, pero necesita que la cuenta de
servicio tenga el rol **Firebase Rules Firestore Service Agent**
(`roles/firebaserules.firestoreServiceAgent`).

En la consola: IAM y administración → buscar la cuenta
`service-<número>@firebase-rules.iam.gserviceaccount.com` → añadir ese rol.

Normalmente Firebase lo concede solo al desplegar reglas de Storage que leen
Firestore por primera vez. **Compruébalo después de desplegar**, subiendo un
vídeo de prueba: si la lectura devuelve «permission denied» con las reglas
correctas, es esto.

## El punto ciego, dicho a propósito

El guardián del código afirma que el plazo está declarado y que este documento
existe. **No puede comprobar ninguna de las dos configuraciones.** Un guardián
que admite su punto ciego vale más que uno que insinúa una cobertura que no
tiene, así que lo dice en su propio mensaje de fallo.

La comprobación de verdad de estas dos cosas se difiere al recorrido común de
las features 019 a 022.
