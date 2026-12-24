# Lo que el cobro no puede probar, y por qué se dice en vez de insinuarse

**2026-12-23, feature 020 — Suscripción y cobro.**

Esta feature construye el cobro entero: los tres niveles, la pasarela, el
webhook, el cupo y la renovación. Casi todo queda medido. Dos cosas **no**, y
quedan escritas aquí porque un guardián que admite su punto ciego vale más que
uno que insinúa una cobertura que no tiene.

Es la misma forma que tomó la T055 de la feature 019, con los dos pasos que
vivían fuera del repositorio, y funcionó: nadie se encontró después con una
promesa que el código no sostenía.

## 1. Que una fuente de pago guardada se pueda cobrar otra vez

**Wompi no publica ningún flujo de prueba de tarjeta en archivo.** Sus tarjetas
de prueba —`4242 4242 4242 4242` aprueba, `4111 1111 1111 1111` declina— sirven
para transacciones sueltas, y la documentación no describe cómo tokenizar una
tarjeta en sandbox, crear una fuente de pago desde el servidor y cobrarle de
nuevo. Así que el camino completo de la renovación no se puede recorrer de
extremo a extremo contra su entorno de pruebas.

Y el camino de la renovación es precisamente el que esta feature tuvo que
construir a mano, porque **Wompi no tiene cobro recurrente nativo**: cada
transacción la crea este proyecto.

**Lo que sí está probado**, y no es poco:

- que la tarea encuentra a quién le toca cobrar y a quién avisar;
- con cuánto, sacado de la fuente única de verdad y no de una copia;
- que **no** cobra a quien canceló;
- que una suscripción sin fuente de pago vence en vez de intentar un cobro a
  ciegas;
- y que un cobro que falla deja la suscripción vencida en vez de reintentar
  contra una tarjeta que alguien pudo haber cancelado a propósito.

**Lo que falta** es la última llamada: que la transacción creada contra un
`payment_source_id` guardado sea aceptada por Wompi. Se comprueba en el
recorrido común de las features 019–022, con una tarjeta real y un importe
real, y hasta entonces **no se puede decir que la renovación automática
funcione**.

## 2. Que la tarea programada corra a tiempo

Nada de este repositorio puede afirmar que algo corrió en producción. Se
comprueba que la tarea hace lo correcto cuando se la llama; que Cloud Scheduler
la llame cada día a las siete de la mañana es un hecho del despliegue.

**La dirección del fallo es deliberada y conviene recordarla**: si la tarea no
corre, nadie cobra y nadie recibe el aviso previo. Es un fallo de recaudación,
no uno que se lleva dinero de nadie. Un diseño que cobrara desde el cliente, o
que cobrara por adelantado para «asegurarse», podría llevarse dinero que nadie
autorizó.

## Por qué las dos se difieren y no se fingen

El entrenador decidió el 2026-12-22 ir derecho con las cuatro features
—019, 020, 021 y 022— y hacer **un** recorrido detallado al final con todas
listas. La 019 ya cerró así y dejó sus propios dos pasos pendientes escritos de
esta misma manera.

Es **excepción acotada a esas cuatro**, no el método nuevo. Hasta la 027, cada
feature cerraba con su recorrido, y tres seguidas encontraron ahí algo que las
pruebas no veían. Lo que normalmente cazaba un recorrido, aquí lo tienen que
cazar la medición y estos dos apuntes.

## Y una tercera cosa, que no es de esta feature pero se encontró aquí

Al preguntarse con qué permiso se escribe el documento del vídeo junto al que
va el apunte del mes gastado, se descubrió que **la feature 019 no tenía regla
de Firestore para su colección `videos`**. El cliente la escribía y las reglas
caían en el `deny all` del final; y como la regla de Storage lee ese documento
para decidir si se pueden leer los bytes, la feature entera estaba muerta en
producción con sus 304 pruebas en verde.

Está arreglada en esta misma rama, con su suite propia. Queda escrito aquí
porque la lección es de método: **la suite de Storage sembraba los documentos
con las reglas desactivadas** —que es lo correcto para probar quién los lee— y
la suite de Firestore nunca intentó escribir uno como cliente. Es la misma
forma que la 019 encontró tres veces en sus doce controles, un mecanismo que
nada ejercita, con el agravante de que este no estaba: faltaba, y nada lo echó
en falta.
