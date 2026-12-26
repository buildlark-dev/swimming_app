# Recorrido: pagar la hora — 2026-12-26 (feature 029)

**Qué se camina aquí**: que una cita **se pueda pagar**, que la hora quede
bloqueada al aprobarse el pago, y que a quien llegue segundo **se le niegue
antes de cobrarle nada**.

**Qué NO se camina aquí**: que el dinero de verdad se mueva, una vez, por el
importe correcto. Eso va en
[el primer cobro real](2026-12-24-el-primer-cobro-real.md), que se revisa
aparte. Todo lo de abajo usa el **sandbox de Wompi**: ninguna familia paga nada.

---

## Por qué este recorrido existe

Hasta esta feature **una cita no se podía pagar y no se podía releer**. Peor
aún: la referencia de un pago de cita (`nadadorId|cita|horaId|timestamp`) la
descodificaba el webhook leyendo `partes[1]` como el **nivel**, así que llamaba
al otorgamiento de suscripción con nivel `cita`, que **lanzaba**. Nadie lo
capturaba, y como la transacción se anotaba `APPROVED` **antes** de
descodificar, cada reintento se descartaba como repetido.

**El dinero se movía y la cita no se creaba nunca, por ningún camino.** Eso es
lo que estos pasos comprueban que ya no pasa.

---

## Antes de empezar

- Emuladores de Firebase corriendo (`npm --prefix firebase test` los arranca
  solo; si ya hay unos, falla con «port taken» — hay que pararlos antes).
- La pasarela en **sandbox**. Si hay cualquier duda de si las claves son las de
  producción, **parar aquí** y comprobarlo: este recorrido no es sitio para
  descubrirlo.
- Una ficha de nadadora de prueba y una cuenta suya.

---

## 1. Él publica una hora

1. Entra como entrenador.
2. En su home, abre una hora: día, hora de inicio, lugar y lo que cotiza por el
   desplazamiento.
3. **Comprueba**: la hora aparece en su lista. Esto **ya existía** antes de la
   029 y aquí solo se usa como punto de partida.

## 2. Ella la aparta y el pago se abre

1. Entra como la familia.
2. En el calendario de citas, toca **«Pagar y reservar esta hora»**
   (`pagar-la-cita`).
3. **Comprueba las dos cosas, no una**:
   - la hora queda **apartada a su nombre** (`hora-apartada-por-ti-…`);
   - **y se abre el pago**.

   Antes de la 029 ese botón decía las dos cosas y **solo hacía la primera**.
   Esta es la razón de que el paso diga «las dos cosas».
4. **Comprueba** que se le dice que **el pago va en camino**
   (`pago-en-camino-…`) y que **la cita todavía no existe**. No debe verse
   ninguna cita confirmada aquí.

## 3. La retención caduca sola

1. Repite el paso 2 con otra hora y **no pagues**.
2. Espera a que pase la ventana de retención (**30 minutos**; la 022 la eligió
   corta a propósito, porque una familia que organiza y no paga bloquearía esa
   hora y él no sabría por qué nadie puede reservarla).
3. **Comprueba** que la hora vuelve a estar libre para cualquiera.

## 4. La negativa ANTES de pagar

1. Con la hora del paso 2 todavía apartada por ella, entra como **otra**
   familia e intenta pagarla.
2. **Comprueba** que se le niega con la redacción del entrenador, **tal cual**:

   > Este espacio ya fue tomado por otra persona, escoge otro horario

3. **Comprueba que no se le abrió ningún formulario de pago.** Esto es lo que
   permite prometer que **al segundo no se le cobra**: la negativa llega
   **antes**, no después.

## 5. El pago se aprueba y la cita nace

1. Completa el pago del paso 2 en el sandbox.
2. **Comprueba**:
   - la cita aparece confirmada (`cita-confirmada-…`);
   - la hora queda **reservada** y ya no la puede tomar nadie;
   - el importe de la cita es **el que él cotizó**, no uno que viniera del
     cliente.

## 6. Un informe duplicado, UNA sola cita

1. Pide a la pasarela que reenvíe el mismo informe (o repítelo desde el panel
   del sandbox).
2. **Comprueba que sigue habiendo UNA cita y UN cobro.** La guarda de
   idempotencia es lo que lo sostiene y **esta feature no la tocó**.

## 7. Una compra que el servidor no reconoce

1. Manda por el sandbox una referencia con una forma que el servidor no espere.
2. **Comprueba que el webhook NO se cae**: la compra queda **registrada y a la
   vista**, para que alguien pueda recuperarla.

   La razón es dura y conviene recordarla al caminar esto: la transacción se
   anota `APPROVED` **antes** de decidir qué se compró, así que **un
   lanzamiento aquí la vuelve irrecuperable para siempre** y el dinero ya se
   movió.

---

## Lo que este recorrido no puede comprobar

- **Que el dinero salió de verdad de una cuenta y llegó a la suya.** El sandbox
  no lo demuestra. Va en [el primer cobro real](2026-12-24-el-primer-cobro-real.md).
- **Que el importe cobrado es el correcto en pesos de verdad.** Mismo sitio.
