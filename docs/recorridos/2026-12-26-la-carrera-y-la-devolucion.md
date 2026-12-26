# Recorrido: la carrera y la devolución — 2026-12-26 (feature 029)

**Qué se camina aquí**: la carrera que bloquear **no evita**, las **dos
salidas** que se le ofrecen, que escoger otro horario **no le cuesta nada más**,
y que la petición de devolución **le llega a él y se le queda delante**.

**Qué NO se camina aquí, y es a propósito**: **que el dinero volvió**. La D2
metió a una persona en ese camino deliberadamente: no hay devolución
automática. Él devuelve a mano, en la consola de la pasarela, **fuera de la
app**. Así que este recorrido llega hasta que la petición está delante de él y
**ni una línea más allá**.

---

## La secuencia, y por qué no es un borde exótico

A paga despacio. **Se le vence su propia retención de 30 minutos.** B toma la
hora y queda confirmada. Y entonces aterriza el dinero de A.

Los métodos de transferencia de Wompi **liquidan rutinariamente más tarde**, y
la retención es corta a propósito. En Colombia esto es lo normal. Y **no es
culpa de nadie**, que es justo el caso que la D2 de la 022 no cubría: allí la
única culpa que se juzga es la del entrenador.

---

## 1. Montar la carrera

1. Con A, aparta una hora y **abre el pago sin completarlo**.
2. Espera a que **le venza la retención**.
3. Con B, aparta la misma hora y **paga**. Queda confirmada.
4. Ahora **completa el pago de A** en el sandbox.

## 2. No se crea ninguna cita en conflicto

1. **Comprueba que A NO tiene cita.** Una cita de A sobre la hora de B afirmaría
   que **dos familias compraron la misma sesión**.
2. **Comprueba que la cita de B sigue intacta.** Su hora, su importe, su lugar.
3. **Comprueba que hay exactamente UNA cita sobre esa hora**, no dos.

## 3. A las dos se les avisa

1. Como A, **comprueba** que se le dice que **la hora se perdió**
   (`la-hora-se-perdio-…`), tanto en el calendario como donde ella entra
   (`aviso-hora-perdida`).
2. **Comprueba que ese aviso NO se confunde con «este espacio ya fue tomado»**.
   Son cosas distintas y mienten en las dos direcciones si se mezclan: uno dice
   **que pagó** y perdió la hora; el otro, que **no ha pagado nada** y escoja
   otra. Confundirlos le dice a una familia que perdió dinero cuando no, o que
   no cuando sí.
3. Como entrenador, **comprueba** que la petición aparece en su lista
   (`devoluciones-pendientes`).

## 4. Las dos salidas, juntas y sin preseleccionar

1. Como A, **comprueba que se le ofrecen las dos**: `escoger-otro-horario` y
   `pedir-la-devolucion`.
2. **Comprueba que ninguna viene marcada ni activada.** Elegir por ella qué
   hacer con su dinero no es una comodidad.

## 5. Salida 1 — otro horario, y NO se le cobra nada más

1. Toca **escoger otro horario** y elige una hora libre.
2. **Comprueba**:
   - la cita nueva existe, con su hora y su lugar;
   - **y no se le pidió pagar otra vez.**

   El pago **ya aprobado** es lo que cubre la hora nueva: la cita nueva **cita
   esa misma transacción**. Pedirle un segundo pago mientras su dinero está en
   el aire sería cobrarle **dos veces por una sesión**, y es el primer sitio
   donde una familia pierde la confianza.
3. **Comprueba que la petición queda resuelta**: si el dinero acabó comprando
   una sesión, no hay nada que devolver.

## 6. Salida 2 — la devolución

1. Monta la carrera otra vez (paso 1) y esta vez toca **pedir la devolución**.
2. **Comprueba que se le dice claramente que la hace ÉL y que NO es
   inmediata** (`devolucion-pedida`). Callarlo dejaría a una familia esperando
   algo que no va a llegar solo.
3. **Comprueba que la app NO le pidió ningún dato de cuenta, de banco ni de
   tarjeta.** No es que estén escondidos: **no existen**. La devolución va al
   mismo método que pagó, que la transacción ya nombra.
4. Como entrenador, **comprueba** que la petición está en su lista **con la
   referencia del pago**, que es lo único que necesita para encontrarlo en la
   consola de la pasarela.

## 7. Se le queda delante hasta que la cierre

1. Sal y vuelve a entrar como entrenador.
2. **Comprueba que la petición sigue ahí.** Una devolución que deja de verse es
   una devolución que deja de deberse.
3. Toca **marcar como resuelta** y **comprueba** que desaparece de pendientes.

---

## Lo que este recorrido no puede comprobar, dicho sin rodeos

- **Que el dinero volvió.** Ninguna suite lo alcanza y este recorrido tampoco.
  El paso 7 comprueba que él **dijo** que la cerró, no que la pasarela movió
  nada. Esa parte es trabajo suyo, y es así por decisión y no por descuido.
- **Que la devolución llegó al mismo método.** Se ve en la consola de la
  pasarela, no en la app.
