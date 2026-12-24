// Las reglas de la suscripcion, el mes gastado y el cupo (feature 020).
//
// **La escritura mas valiosa del sistema vive aqui.** Quien pudiera escribir
// `suscripciones/{nadadorId}` se otorgaria un nivel: pondria `premium` en su
// propio documento y la app le entregaria tres videos al mes sin que nadie
// cobrase nada. Asi que cada negativa de este archivo tiene prueba propia y no
// viaja dentro de una general.
//
// ## Las dos reglas que esta suite hereda
//
// 1. **Las pruebas que importan son las que PASAN.** Contra un fichero que
//    niega todo, cualquier negacion pasa. Cada negativa de aqui tiene su
//    contraparte positiva: si la entrenadora de Ana deja de poder leer su
//    suscripcion, esta suite se cae, y eso impide confundir «cerrado» con «no
//    funciona nada». Es la regla que la suite de Storage de la 019 uso y
//    funciono.
//
// 2. **Los dos ejes varian.** Quien pregunta y de quien es el documento son
//    dos ejes, y una prueba que solo mueva uno pasa en vacio: es la trampa que
//    dejo hueca la T038 de la 025, la compuerta de la 026 en su primer intento
//    y el control 10 de la 027.
//
// Se ejecutan contra el emulador:  npm --prefix firebase test

const assert = require('node:assert/strict');
const { test, before, after, beforeEach } = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const fs = require('node:fs');
const path = require('node:path');

let entorno;

before(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-natacion',
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8',
      ),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

after(async () => {
  if (entorno) await entorno.cleanup();
});

const DENTRO_DEL_PERIODO = new Date('2099-01-01T00:00:00.000Z');

beforeEach(async () => {
  await entorno.clearFirestore();

  // Las fichas y las suscripciones, escritas sin reglas: lo que se prueba aqui
  // es quien las lee y quien no las escribe, no como llegaron. Y asi es como
  // llegan de verdad —el servidor con credenciales de administrador, que no
  // pasan por estas reglas—.
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('nadadores/u-ana').set({ comunidadId: 'e-uno' });
    await db.doc('nadadores/u-camila').set({ comunidadId: 'e-dos' });

    // **Y el enlace de cuenta a perfil**, sin el cual `soyEseNadador` niega
    // todo. La primera version de esta suite no lo sembro y la prueba 1 dio
    // rojo: no porque la regla estuviera mal, sino porque la prueba no habia
    // montado a la nadadora entera. Es la misma leccion que la suite de
    // Storage de la 019 aprendio con los bytes que faltaban en el bucket, y la
    // razon por la que cada negativa de aqui tiene contraparte positiva: sin
    // ellas, este fallo habria pasado por «reglas estrictas».
    await db.doc('usuarios/u-ana').set({ nadadorId: 'u-ana' });
    await db.doc('usuarios/u-camila').set({ nadadorId: 'u-camila' });
    await db.doc('usuarios/u-nueva').set({ nadadorId: 'u-nueva' });

    await db.doc('suscripciones/u-ana').set({
      nivel: 'premium',
      termina: DENTRO_DEL_PERIODO,
      ciclo: 'mensual',
    });
    await db.doc('suscripciones/u-camila').set({
      nivel: 'basico',
      termina: DENTRO_DEL_PERIODO,
      ciclo: 'mensual',
    });

    await db.doc('mesesGastados/u-ana-2026-12-v1').set({
      nadadorId: 'u-ana',
      periodo: '2026-12',
      videoId: 'v-1',
    });

    await db.doc('cupos/premium').set({ ocupadas: 11 });

    // La solicitud de pago. El token en claro NO esta: solo su resumen, que es
    // lo que hace que leer esta coleccion no permita fabricar un enlace.
    await db.doc('solicitudesDePago/s-1').set({
      nadadorId: 'u-ana',
      canal: 'acudiente@ejemplo.com',
      resumenDelToken: 'un-resumen-cualquiera',
      usadaEn: null,
    });
  });
});

// Ella.
const ana = () =>
  entorno.authenticatedContext('u-ana', { rol: 'nadador' }).firestore();

// Otra nadadora, de otra comunidad.
const camila = () =>
  entorno.authenticatedContext('u-camila', { rol: 'nadador' }).firestore();

// Su entrenador.
const suEntrenador = () =>
  entorno.authenticatedContext('e-uno', { rol: 'entrenador' }).firestore();

// Un entrenador que no es el suyo.
const otroEntrenador = () =>
  entorno.authenticatedContext('e-dos', { rol: 'entrenador' }).firestore();

// Quien no entro.
const nadie = () => entorno.unauthenticatedContext().firestore();

// --- Lo que SI se puede: las contraparte positivas -------------------------

test('1. ella lee su propia suscripcion', async () => {
  await assertSucceeds(ana().doc('suscripciones/u-ana').get());
});

test('2. y su entrenador tambien, por ser suya', async () => {
  // Por el mismo `esDeMiComunidad` que ya usan otras seis colecciones. Si esta
  // prueba se cae, lo que hay no es una regla estricta: es una rota.
  await assertSucceeds(suEntrenador().doc('suscripciones/u-ana').get());
});

test('3. ella lee cuantos meses ha gastado', async () => {
  await assertSucceeds(ana().doc('mesesGastados/u-ana-2026-12-v1').get());
});

test('4. y cuantas plazas quedan, porque la pantalla tiene que decirlo', async () => {
  // FR-007: el cupo que se enseña es el que hay. Sin esta lectura, la pantalla
  // tendria que inventarselo, que es justo lo que la constitucion prohibe.
  await assertSucceeds(ana().doc('cupos/premium').get());
});

test('5. y el entrenador lee el cupo, que mide su propia semana', async () => {
  await assertSucceeds(suEntrenador().doc('cupos/premium').get());
});

// --- Lo que NO: la escritura, una a una -----------------------------------

test('6. ella NO escribe su propia suscripcion', async () => {
  // **La prueba mas importante del archivo.** Si esto pasara, cualquiera se
  // pondria `premium` y la app se lo entregaria. Va sola y no dentro de una
  // negativa general, para que quitarla se lea en el diff.
  await assertFails(
    ana().doc('suscripciones/u-ana').set({ nivel: 'premium' }),
  );
});

test('7. ni la actualiza para estirarse el periodo', async () => {
  await assertFails(
    ana()
      .doc('suscripciones/u-ana')
      .update({ termina: new Date('2199-01-01T00:00:00.000Z') }),
  );
});

test('8. ni la borra para empezar otra gratis', async () => {
  await assertFails(ana().doc('suscripciones/u-ana').delete());
});

test('9. ni crea una donde no habia', async () => {
  // Quien no tiene suscripcion es quien mas ganaria creandose una.
  await assertFails(
    entorno
      .authenticatedContext('u-nueva', { rol: 'nadador' })
      .firestore()
      .doc('suscripciones/u-nueva')
      .set({ nivel: 'premium', termina: DENTRO_DEL_PERIODO }),
  );
});

test('10. el entrenador TAMPOCO la escribe, ni la de los suyos', async () => {
  // El eje de quien pregunta, movido. Que el entrenador pueda leerla no le da
  // ningun camino para escribirla: regalar un nivel y venderlo cuestan lo
  // mismo desde el cliente, y ninguno de los dos se hace desde aqui.
  await assertFails(
    suEntrenador().doc('suscripciones/u-ana').update({ nivel: 'premium' }),
  );
});

test('11. ni nadie sin entrar', async () => {
  await assertFails(
    nadie().doc('suscripciones/u-ana').set({ nivel: 'premium' }),
  );
});

test('12. ella apunta que un video gasto su mes, con el id que lo ata', async () => {
  // **La asimetria con la suscripcion, y es deliberada.** Escribir una
  // suscripcion *otorga* un nivel; apuntar un mes gastado *gasta* una cuota, y
  // nadie se beneficia de gastarse la suya. Tiene que poder escribirlo porque
  // la 019 escribe el documento del video desde el cliente y la I7 los quiere
  // en la misma transaccion.
  await assertSucceeds(
    ana().doc('mesesGastados/u-ana|v-2').set({
      nadadorId: 'u-ana',
      videoId: 'v-2',
      periodo: '2026-12',
    }),
  );
});

test('13. pero NO uno de otra, ni con un id que no ate nada', async () => {
  // Apuntar por otra le gastaria a ella una cuota que no uso.
  await assertFails(
    ana().doc('mesesGastados/u-camila|v-9').set({
      nadadorId: 'u-camila',
      videoId: 'v-9',
      periodo: '2026-12',
    }),
  );
  // Y un id suelto dejaria que el mismo video gastase dos meses.
  await assertFails(
    ana().doc('mesesGastados/cualquier-cosa').set({
      nadadorId: 'u-ana',
      videoId: 'v-2',
      periodo: '2026-12',
    }),
  );
});

test('14. y una cuota gastada NUNCA se desgasta', async () => {
  // **Toda la razon por la que esta coleccion existe** en vez de derivarse de
  // los documentos de video (D3). Si se pudiera borrar, destruir un video
  // visto devolveria la cuota: un borrado, un video gratis, repetible.
  await assertFails(ana().doc('mesesGastados/u-ana|v-1').delete());
  await assertFails(
    ana().doc('mesesGastados/u-ana|v-1').update({ periodo: '2027-01' }),
  );
  // Ni el entrenador, que es quien mas ganaria regalandosela.
  await assertFails(suEntrenador().doc('mesesGastados/u-ana|v-1').delete());
});

test('15. ni el contador del cupo', async () => {
  // Bajarlo a cero abriria plazas que no existen y le costaria al entrenador
  // horas que no tiene.
  await assertFails(ana().doc('cupos/premium').update({ ocupadas: 0 }));
  await assertFails(
    suEntrenador().doc('cupos/premium').update({ ocupadas: 0 }),
  );
});

// --- Y quien no puede leer qué ---------------------------------------------

test('16. una nadadora NO lee la suscripcion de otra', async () => {
  // Cuanto paga alguien es suyo. El otro eje de la tabla: mismo tipo de quien
  // pregunta, distinto dueño del documento.
  await assertFails(camila().doc('suscripciones/u-ana').get());
});

test('17. ni un entrenador que no es el suyo', async () => {
  // La frontera que construyo la 012 no se reabre aqui.
  await assertFails(otroEntrenador().doc('suscripciones/u-ana').get());
});

test('18. ni nadie sin entrar', async () => {
  await assertFails(nadie().doc('suscripciones/u-ana').get());
});

// --- El cerrojo del documento ----------------------------------------------

test('19. la suscripcion nunca lleva comunidadId', async () => {
  // I2, leido del fichero de reglas y no razonado. La pertenencia tiene una
  // sola casa, en `nadadores/{id}`, y es de la 012. Copiarla aqui seria la
  // segunda casa que la 019 pago por evitar, y obligaria a barrer esta
  // coleccion cada vez que alguien entra o sale de una comunidad.
  const reglas = fs.readFileSync(
    path.join(__dirname, '..', 'firestore.rules'),
    'utf8',
  );
  const bloque = reglas.slice(
    reglas.indexOf('match /suscripciones/{nadadorId}'),
  );
  const hasta = bloque.indexOf('match /mesesGastados');
  assert.ok(hasta > 0, 'no se encontro el final del bloque de suscripciones');
  const soloElBloque = bloque.slice(0, hasta);

  // Sin los comentarios, porque este mismo bloque los llena de la palabra al
  // explicar por que no va.
  const codigo = soloElBloque
    .split('\n')
    .filter((l) => !l.trimStart().startsWith('//'))
    .join('\n');

  assert.ok(
    !codigo.includes('comunidadId'),
    'el bloque de suscripciones nombra comunidadId',
  );
  // Y el control de que el filtro de comentarios no se lo comio todo: la regla
  // de lectura tiene que seguir ahi.
  assert.ok(
    codigo.includes('esDeMiComunidad'),
    'el filtro de comentarios se llevo el bloque entero: no mide nada',
  );
});


// --- Solicitudes de pago: la pieza que nada creaba -------------------------

test('20. el entrenador ve a quien le pidio pagar', async () => {
  // La contraparte POSITIVA primero. Sin ella, las cuatro negativas de abajo
  // pasarian contra un fichero que niega todo.
  await assertSucceeds(suEntrenador().doc('solicitudesDePago/s-1').get());
});

test('21. ella NO la ve, aunque la solicitud sea sobre ella', async () => {
  // No es suyo que se lo pidan: es de quien paga, y quien paga llega por el
  // enlace sin tener cuenta ninguna. Mismo documento, otro lector: el segundo
  // eje se mueve.
  await assertFails(ana().doc('solicitudesDePago/s-1').get());
});

test('22. ni quien no entro, que es justo quien tiene el enlace', async () => {
  // El acudiente no lee Firestore: llama a la funcion con su token. Si este
  // documento fuera legible sin cuenta, el resumen del token de cualquiera
  // estaria publico.
  await assertFails(nadie().doc('solicitudesDePago/s-1').get());
});

test('23. nadie se emite su propia solicitud de pago', async () => {
  // Quien pudiera escribir aqui se pondria su propio resumen de token y se
  // fabricaria un enlace de pago valido.
  await assertFails(
    ana()
      .doc('solicitudesDePago/s-2')
      .set({ nadadorId: 'u-ana', resumenDelToken: 'mio' }),
  );
});

test('24. ni el entrenador, que la pide por una funcion y no escribiendo', async () => {
  // Leer si, escribir no: los dos ejes de esta coleccion no son el mismo.
  await assertFails(
    suEntrenador()
      .doc('solicitudesDePago/s-3')
      .set({ nadadorId: 'u-ana', resumenDelToken: 'suyo' }),
  );
});

test('25. ni se desmarca una ya usada para volver a gastarla', async () => {
  await assertFails(
    ana().doc('solicitudesDePago/s-1').update({ usadaEn: null }),
  );
});
