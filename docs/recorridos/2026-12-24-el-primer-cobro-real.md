# El primer cobro real del proyecto

**Fecha:** 2026-12-24 · **Feature:** 022, la sesión presencial

## Por qué esta comprobación no es condicional

Hasta hoy el proyecto ha cobrado en *sandbox*. Esta feature se trae el primer
cobro de dinero de verdad, y el entrenador ya dijo que el primer cobro real se
revisa aparte, junto con el Resend. **Así que esto no es un «si da tiempo».**

Las 610 pruebas que corren —410 de reglas, 200 de funciones— y las 4160 de Flutter
prueban que el importe no llega del pagador, que la hora no se vende dos veces y
que una cotización bajo el suelo no alcanza un formulario de pago. **Ninguna de
ellas puede probar lo único que importa aquí: que el dinero se mueve, UNA vez, por
el importe correcto.** Eso no es un hueco del método; es dónde acaba su alcance.

## Lo que hay que comprobar, con dinero de verdad

1. **Que se mueve.** Abrir una hora, pedirla desde una cuenta de prueba, pagarla
   con una tarjeta real por un importe pequeño y ver que el dinero sale de la
   cuenta y llega a la de recaudo. Hasta hoy eso solo se ha visto en sandbox, y
   sandbox aprueba todo lo que se le pida.

2. **Que se mueve UNA vez.** El webhook puede llegar dos veces: las pasarelas
   reintentan. Lo que impide el doble cobro es que `reservadaPor` va de ausente a
   un valor una sola vez, así que el segundo aviso no encuentra nada que
   confirmar. **Hay que ver llegar un reintento de verdad**, o provocarlo, y
   comprobar que el extracto tiene un cargo y no dos.

3. **Que el importe es el cotizado.** Comparar, a mano, tres cifras: la que la app
   le enseñó a la familia antes de pedirle datos de pago, la que la pasarela
   cobró, y la que quedó en `centavosPagados`. **Las tres tienen que coincidir
   carácter a carácter.** El servidor deriva el importe del documento de la hora,
   por token, así que si alguna de las tres se separa, el defecto está entre el
   documento y la pasarela y no en lo que mandó el cliente.

4. **Que el suelo no se desincronizó.** Vive en dos sitios a propósito —en
   `niveles.dart` para la app y en `suscripcion.ts` para el servidor, porque las
   funciones no importan Dart—. Hay un cerrojo que compara las dos cifras leyendo
   el archivo Dart, y aun así: con el primer cobro real conviene mirarlo una vez a
   ojo, porque un suelo que el servidor no conoce es un suelo que no puede hacer
   cumplir.

5. **Que la devolución funciona.** Esta es la que más fácil se queda sin probar,
   porque hace falta que algo salga mal para usarla. La D2 da una sola vía: él no
   puede asistir y ninguna fecha nueva sirve. **Hay que recorrerla entera una vez
   con dinero real**, porque devolver es lo que el proyecto no ha hecho nunca.

## Lo que va a parecer un fallo y no lo es

- **Una hora que una familia organizó y no pagó sigue pareciendo tomada durante
  media hora.** No está rota: está sostenida. La retención caduca al leerse, así
  que pasada la ventana la hora vuelve a ofrecerse sola, sin que nada la barra.
  El campo `sostenidaHasta` **sigue puesto** en el documento, y eso es normal: lo
  que decide no es que el campo esté, sino compararlo con la hora de ahora.

- **La cuenta de funciones subió de 191 a 200.** Las nueve son de
  `iniciarElPago` aprendiendo el importe cotizado. **Ninguna función nueva**, así
  que el techo de instancias no se tocó. Si alguna vez un despliegue falla con
  «Quota exceeded for total allowable CPU per project per region», el síntoma no
  se va a parecer a su causa: en la 020 se llevó ocho funciones, el webhook de
  pagos entre ellas.
