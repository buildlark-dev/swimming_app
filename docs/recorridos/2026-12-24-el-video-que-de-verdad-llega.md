# Recorrido: el vídeo que de verdad llega

**Para el Pixel 7, antes del recorrido compartido de las 019–022.**

Este recorrido existe por una razón concreta y acotada: **si un archivo se puede
elegir, si su duración se puede leer y si se reproduce son propiedades del
dispositivo, no del código.** Todo lo demás de esta feature está medido con
pruebas; esto no se puede.

Son cuatro cosas, y están aquí porque son exactamente las que no se pudieron
verificar sin un teléfono en la mano.

---

## Antes de empezar

Hace falta una nadadora **cuya familia haya autorizado el vídeo**. Si no, lo
primero que va a pasar es una negativa correcta que no prueba nada de lo de
abajo.

Desde su ficha, en «Perfiles»:

1. Escriba la dirección del acudiente en el campo del alcance de vídeo.
2. Pulse «Pedirle a su familia permiso para grabarla».
3. Tiene que salir: *«Pedido. Hasta que su familia lo autorice no se puede
   guardar ningún vídeo suyo.»*
4. Abra el correo que llega al acudiente y concédalo.

**Ojo con esto**: el enlace del consentimiento tiene un defecto conocido y
reportado —no lee el token del fragmento— que es de código ya fusionado y queda
fuera de esta feature. Si el enlace no funciona, no es cosa de la 019b.

---

## Lo que hay que mirar

### 1. Que el selector devuelva un vídeo, y no solo fotos

Entre como ella, a «Mi entrenamiento», y pulse **«Mandar un vídeo de una
sesión»**.

- ¿Se abre la galería?
- ¿Deja elegir un **vídeo**, no solo imágenes?
- Si cancela: **no tiene que salir ningún mensaje.** Cambiar de idea no es nada
  que contarle, y si aparece un aviso, eso es un fallo.

### 2. Que la duración se pueda leer en los MP4 y MOV de este teléfono

Esto es lo más importante del recorrido. La duración se mide **antes de subir un
solo byte**, y si no se puede medir, el vídeo se rechaza con su propio mensaje.

Pruebe con **dos archivos distintos**: uno grabado con la cámara del propio
Pixel 7, y otro que haya llegado por WhatsApp o Telegram (que los recodifica).

- Con un vídeo de **menos de dos minutos**: tiene que subir y decir *«Vídeo
  mandado. Su entrenador lo verá y le responderá en la piscina.»*
- Con uno de **más de dos minutos**: tiene que decir que dura más de 2 minutos y
  **que no se ha subido nada**.
- Si sale *«No se pudo leer cuánto dura ese archivo»*: **anótelo y dígame con qué
  archivo fue.** Ese es el caso que no se pudo verificar sin dispositivo, y si
  pasa con vídeos normales del teléfono es un problema de verdad.

### 3. Que se reproduzca desde la ficha

Vuelva a entrar como entrenador, a «Perfiles», a la ficha de esa nadadora.

- ¿Aparece el vídeo bajo el control del permiso?
- Pulse **«Ver el vídeo»**. ¿Se reproduce?
- Pulse **«Marcar como visto»**. El botón tiene que **desaparecer** y quedar
  *«Ya lo vio.»* Si se queda ahí apagado, eso es un fallo.

### 4. Que Android no se lleve el vídeo por delante

Este es el fallo más silencioso de la feature y el más fácil de no ver.

1. Abra el selector desde «Mandar un vídeo de una sesión».
2. **Con el selector abierto**, cambie a otra app y abra tres o cuatro más, para
   que Android necesite memoria.
3. Vuelva a la app y elija el vídeo.

Si el vídeo llega igual, bien. Si no llega **y no sale ningún mensaje**, eso es
exactamente lo que `retrieveLostData()` tendría que haber recogido: anótelo.

---

## Dos cosas que van a PARECER fallos y no lo son

Están documentadas por los propios paquetes, y conviene saberlas antes de
reportarlas:

1. **El navegador prohíbe la reproducción automática con sonido**, y lanza un
   error en JavaScript si se intenta. Si prueba esto en el navegador y ve un
   error de reproducción en la consola, es el navegador haciendo su trabajo, no
   la app.

2. **Buscar dentro del vídeo lo reinicia** si la fuente no soporta rangos HTTP.
   Arrastrar la barra y que el vídeo vuelva al principio es una limitación del
   servidor del archivo, no del reproductor.

---

## Lo que NO toca mirar aquí

- Que las reglas de Firestore nieguen lo que tienen que negar: medido, 345
  pruebas.
- Que las puertas corran en orden y que quien no tiene consentimiento ni cuota
  oiga hablar del consentimiento: medido.
- Que no pueda existir una segunda ruta de subida: medido recorriendo la fuente.
- Que un vídeo no se pueda marcar visto dos veces: medido, y era la prueba que
  llevaba nueve features sin escribirse.

El recorrido compartido de las 019–022 sigue en pie aparte. Este es solo el
teléfono.
