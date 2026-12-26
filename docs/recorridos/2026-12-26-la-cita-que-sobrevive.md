# Recorrido: la cita que sobrevive — 2026-12-26 (feature 029)

**Qué se camina aquí**: que una cita confirmada **siga estando después de
recargar**, que **las dos superficies digan lo mismo**, y qué ve ella mientras
un pago está en el aire.

Nada de esto cobra nada. Se puede caminar entero con una cita ya creada.

---

## Por qué este recorrido existe

`EstadoNadador.miCita` lo **leía** una pantalla y **no lo escribía nadie**: el
mutador existía y `citaPuesta` aparecía **dos veces en todo `lib/`**, su
declaración y su uso. Una cita confirmada **se desvanecía al recargar**, y el
puerto de citas no tenía ningún miembro capaz de volver a leerla.

---

## 1. La cita está ahí después de recargar

1. Con la cita confirmada del recorrido de pago, **recarga la app** (o ciérrala
   y vuelve a entrar).
2. **Comprueba** que la cita sigue ahí, con su lugar y su hora.
3. **Recarga otra vez.** Que aparezca una vez puede ser el fotograma en que se
   puso; que aparezca después de recargar es lo que de verdad se está mirando.

## 2. Las dos superficies dicen lo mismo

1. Mira la cita **en el calendario de citas**.
2. Mira el aviso **donde ella entra** (`aviso-de-mi-cita`).
3. **Comprueba que las dos cuentan la misma historia.** No «parecido»: lo
   mismo.

   Las dos leen **el mismo campo**, y hay un recorrido de fuente que **cuenta
   lectores** y falla si aparece un segundo. Dos capas que se ponen de acuerdo a
   mano es exactamente de donde salió el defecto real de la 021 — por eso esto
   se comprueba con una prueba y no con cuidado.

## 3. Mientras el pago va en camino

1. Aparta una hora y **abre el pago sin completarlo**.
2. **Comprueba**:
   - en el calendario, `pago-en-camino-…`;
   - donde ella entra, `aviso-pago-en-camino`;
   - **y ninguna cita confirmada en ninguno de los dos sitios.**

   Una cita sin confirmar **no debe existir**. Enseñarla «provisionalmente»
   sería la app afirmando que se compró algo que todavía no se ha comprado.

## 4. Los avisos no se pisan

1. Recorre los estados: pago en camino → hora perdida → cita confirmada → sin
   nada.
2. **Comprueba que en cada momento se ve UNO y solo uno.** Dos avisos a la vez
   le dicen dos cosas distintas sobre el mismo dinero.

---

## Lo que este recorrido no puede comprobar

- **Lo que queda bajo el pliegue.** El banco de pantallas mide en una ventana de
  800×600 y **no construye lo que queda debajo**. Lo que no alcance se mira a
  mano aquí.
