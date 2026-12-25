/**
 * Siembra el emulador para poder verificar el HUB con datos de verdad.
 *
 * Solo contra los emuladores: exige FIRESTORE_EMULATOR_HOST.
 */

const assert = require('node:assert/strict');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

assert.ok(
  process.env.FIRESTORE_EMULATOR_HOST && process.env.FIREBASE_AUTH_EMULATOR_HOST,
  'Esto solo corre contra los emuladores.'
);

const app = initializeApp({ projectId: 'demo-natacion' });
const db = getFirestore(app);
const auth = getAuth(app);

/// Pone el rol y **comprueba que se quedó puesto, y que sigue puesto**.
///
/// El disparador `alCrearseUnaCuenta` escribe el rol por omisión cuando la
/// cuenta se crea, y corre cuando el emulador de Functions lo despacha: puede
/// aterrizar después de esta escritura y pisarla. Suponer que ya corrió es
/// justo lo que fallaba.
///
/// **Y leer una vez tampoco basta.** La primera versión de esto escribía,
/// esperaba 300 ms, releía, y se daba por satisfecha en cuanto veía el rol
/// correcto. Pasó la siembra entera en verde y, un minuto después, el
/// entrenador entraba a la app como nadador: el disparador había aterrizado
/// fuera de esa ventana de tres segundos. Una comprobación que solo mira el
/// instante siguiente a la escritura no comprueba que la escritura ganó; mira
/// que nadie había llegado todavía.
///
/// Así que se exige **estabilidad**: varias lecturas seguidas, repartidas en
/// una ventana bastante más ancha que lo que tarda el emulador de Functions en
/// despachar. Si en cualquiera de ellas aparece otro rol, se vuelve a escribir
/// y el contador de lecturas estables empieza de cero.
async function fijarElRol(uid, rol, { lecturasEstables = 5, cada = 1000 } = {}) {
  const limite = Date.now() + 60_000;
  let estables = 0;

  await auth.setCustomUserClaims(uid, { rol });

  while (Date.now() < limite) {
    await new Promise((listo) => setTimeout(listo, cada));
    const { customClaims } = await auth.getUser(uid);

    if (customClaims && customClaims.rol === rol) {
      if (++estables >= lecturasEstables) return;
      continue;
    }

    // Alguien lo pisó. Se reescribe y la cuenta vuelve a empezar: lo que
    // importa es que la última palabra sea la nuestra.
    estables = 0;
    await auth.setCustomUserClaims(uid, { rol });
  }

  throw new Error(
    `No se pudo dejar el rol "${rol}" en ${uid}: algo lo sobrescribe. ` +
      'Sin esto la semilla miente y el recorrido se para en la primera pantalla.'
  );
}

const CORREO = process.argv[2] ?? 'entrenador.verifica@ejemplo.test';
const CLAVE = process.argv[3] ?? 'clave-de-prueba-007';

async function main() {
  // 1. La cuenta del entrenador, con su clave conocida y su rol.
  let usuario;
  try {
    usuario = await auth.getUserByEmail(CORREO);
    await auth.updateUser(usuario.uid, { password: CLAVE });
  } catch (_) {
    usuario = await auth.createUser({ email: CORREO, password: CLAVE });
  }
  await auth.setCustomUserClaims(usuario.uid, { rol: 'entrenador' });

  // 2. Su perfil, para que la puerta del alta no se lo pida.
  await db.collection('usuarios').doc(usuario.uid).set({
    nombre: 'Entrenador de prueba',
    fechaNacimiento: '1988-06-15',
    pais: 'CO',
    terminos: { version: 'v1', aceptadaEn: FieldValue.serverTimestamp() },
    perfilCompletadoEn: FieldValue.serverTimestamp(),
  });

  // 3. Dos nadadores suyos, con consentimiento vigente.
  const nadadores = [
    { id: 'n-ana', nombre: 'Ana María Restrepo' },
    { id: 'n-juan', nombre: 'Juan Esteban Restrepo' },
  ];
  for (const nadador of nadadores) {
    await db.collection('nadadores').doc(nadador.id).set({
      nombre: nadador.nombre,
      fechaNacimiento: '2012-05-20',
      categoria: 'precompetitivo',
      estiloObjetivo: 'libre',
      pruebaObjetivo: '800 Libre',
      // Observaciones del entrenador, que es lo unico de lo que la app puede
      // pre-rellenar los dos modelos del macrociclo (feature 009, M4). Sin
      // esto, C3 del quickstart mide un campo vacio: no se ve la diferencia
      // entre «no habia nada que ofrecer» y «la app no ofrece nada».
      diagnosticoTecnico: [
        'pierde el agarre al fatigarse',
        'respiracion tardia en el segundo 50',
      ],
      marcas: [
        {
          distancia: 800,
          estilo: 'libre',
          tiempoMilisegundos: 11 * 60 * 1000 + 42 * 1000,
          fecha: '2026-09-12',
        },
      ],
    });
    // La fecha como **marca de tiempo**, que es lo que escribe el servidor.
    // Con texto, la app se comía un `TypeError` al leerla y `Ajustes` de un
    // nadador se quedaba girando. Ya no se rompe —eso se arregló donde tocaba,
    // en la lectura—, pero sembrar con otra forma que la de producción es
    // sembrar otra cosa, y entonces probar aquí no prueba lo de allá.
    const consentimiento = {
      nadadorId: nadador.id,
      vigente: true,
      alcances: ['datosDeEntrenamiento'],
      versionDelTexto: 'v1',
      otorgadoEn: FieldValue.serverTimestamp(),
    };
    await db.collection('consentimientos').doc(nadador.id).set(consentimiento);

    // **Y su constancia.** El historial es lo único que sobrevive a una
    // supresión (garantía C8), así que sin sembrarlo no se puede comprobar
    // que sobrevive: se vería una subcolección vacía antes y después, que no
    // prueba nada.
    await db
      .collection('consentimientos')
      .doc(nadador.id)
      .collection('historial')
      .doc('sembrado')
      .set(consentimiento);
  }

  // 3.b La cuenta de Ana, para poder recorrer la supresión de un nadador:
  //     tiene ficha, asignación y una respuesta suya. La del entrenador no
  //     toca ninguna de esas ramas.
  const CORREO_NADADORA = 'nadadora.verifica@ejemplo.test';
  let laNadadora;
  try {
    laNadadora = await auth.getUserByEmail(CORREO_NADADORA);
    await auth.updateUser(laNadadora.uid, { password: CLAVE });
  } catch (_) {
    laNadadora = await auth.createUser({
      email: CORREO_NADADORA,
      password: CLAVE,
    });
  }
  await auth.setCustomUserClaims(laNadadora.uid, { rol: 'nadador' });
  await db.collection('usuarios').doc(laNadadora.uid).set({
    nadadorId: 'n-ana',
    nombre: 'Ana María Restrepo',
    fechaNacimiento: '2012-05-20',
    pais: 'CO',
    terminos: { version: 'v1', aceptadaEn: FieldValue.serverTimestamp() },
    perfilCompletadoEn: FieldValue.serverTimestamp(),
  });

  // 4. Planes en los tres estados, para que los cuatro números digan algo.
  const sesion = (id, dias) => ({
    id,
    microcicloId: 'm1',
    fecha: new Date(Date.now() + dias * 86400000).toISOString(),
    objetivoTecnico: 'Técnica de eficiencia en Libre',
    objetivoFisiologico: 'Base aeróbica con énfasis en economía de nado',
    partes: [
      { tipo: 'inicial', textoOriginal: "4x100 AL / 2'", series: [] },
      { tipo: 'central', textoOriginal: '8x50 Libre', series: [] },
      { tipo: 'cierre', textoOriginal: '', series: [] },
    ],
  });

  const plan = (id, nombre, estado) => ({
    nombre,
    categoria: 'precompetitivo',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '800 Libre',
    longitudPiscina: 25,
    faseAtr: 'acumulacion',
    estado,
    origen: 'generado',
    versionMetodologia: '3.6.0',
    microciclos: [
      { id: 'm1', nombre: 'Semana 1', orden: 1, objetivo: 'Economía de nado' },
    ],
    justificaciones: [],
  });

  const planes = [
    ['p-publicado', 'Microciclo de base aeróbica', 'publicado'],
    ['p-publicado-2', 'Microciclo de transferencia', 'publicado'],
    ['p-aprobado', 'Microciclo precompetitivo', 'aprobado'],
    ['p-borrador', 'Microciclo de acumulación', 'borrador'],
  ];

  for (const [id, nombre, estado] of planes) {
    await db.collection('planes').doc(id).set(plan(id, nombre, estado));
    for (let i = 0; i < 3; i++) {
      await db
        .collection('planes')
        .doc(id)
        .collection('sesiones')
        .doc(`s${i}`)
        .set(sesion(`s${i}`, i));
    }
  }

  // 5. Entregas: uno a cada nadador, y uno sin entregar.
  await db.collection('asignaciones').doc('p-publicado|n-ana').set({
    planId: 'p-publicado',
    nadadorId: 'n-ana',
    asignadaEn: new Date().toISOString(),
  });
  await db.collection('asignaciones').doc('p-publicado-2|n-juan').set({
    planId: 'p-publicado-2',
    nadadorId: 'n-juan',
    asignadaEn: new Date().toISOString(),
  });

  // 6. **Solo Ana ha respondido.** Así «en uso» tiene que dar 1 y no 2: es la
  //    definición que la feature 007 fijó y lo que conviene ver en pantalla.
  await db.collection('registros').doc('r-ana-1').set({
    id: 'r-ana-1',
    nadadorId: 'n-ana',
    planId: 'p-publicado',
    sesionId: 's0',
    versionDePlan: '3.6.0',
    realizada: true,
    rpePercibido: 6,
    observaciones: 'Sentí bien el ritmo en los 50.',
    registradoEn: new Date().toISOString(),
  });

  // 5.b Lo que la **frontera** de la feature 012 necesita para poder fallar.
  //
  // Sin esto, cada comprobación de «este entrenador no la puede ver» pasa por
  // la razón equivocada: si solo hay un entrenador, que nadie más la lea es
  // cierto por accidente. Hacen falta tres cosas:
  //
  //   - su comunidad, con sus nadadores dentro;
  //   - **un segundo entrenador**, con su propia comunidad y su propia
  //     nadadora, que es contra quien se prueba la frontera;
  //   - **una nadadora que no es de nadie**, para los estados de espera y de
  //     «todavía no has pedido entrar».
  await sembrarLaComunidad(usuario.uid, nadadores);

  // 6. Lo que la feature 008 necesita para poder recorrer su quickstart.
  //
  // Nada de esto se puede montar a mano con la app delante: hacen falta un
  // nadador **sin consentimiento vigente** —que la app, bien hecha, impide
  // crear—, uno en una categoría **sin ATR**, y fechas de competencia justo
  // en los días frontera de la derivación.
  await sembrarParaPeticiones(usuario.uid);

  // 7. Lo que la feature 013 necesita, y los dos estados que no se pueden
  //    montar a mano.
  await sembrarLaDemostracion(usuario.uid);

  // 8. Lo que las features 019 a 022 necesitan, y que **no estaba**.
  //
  // El recorrido del 2026-12-24 no pudo empezar: este archivo tenía 785 líneas
  // y cero menciones de `suscripciones`, `videos`, `plazasDeEncuentro`,
  // `horasAbiertas`, `citasPresenciales` y `cupos`. Hubo que sembrar a mano
  // para poder caminar nada. La herramienta que existe para hacer posible un
  // recorrido se había quedado cuatro features atrás.
  await sembrarLoDeLasCuatro(laNadadora.uid);

  // **El rol se vuelve a poner al final, y no es redundante.** El disparador
  // `alCrearseUnaCuenta` corre cuando la cuenta se crea y escribe el rol por
  // omisión, así que pisa el que se asignó arriba: el entrenador entraba como
  // nadador y no había manera de ver su recorrido.
  //
  // Antes esto se ponía una vez y el comentario decía «al final ya ha
  // corrido». **No siempre.** El disparador vive en el emulador de Functions
  // y es asíncrono: el 2026-11-06 aterrizó después de que la semilla
  // terminara, el entrenador entró como nadador, y el recorrido se paró en la
  // primera pantalla. La semilla decía que lo había dejado listo y no era
  // verdad.
  //
  // Así que ahora **se comprueba en lugar de suponerse**: se escribe, se
  // relee, y si el disparador lo pisó se vuelve a escribir. Es la diferencia
  // entre esperar a que haya corrido y saber que ya corrió.
  await fijarElRol(usuario.uid, 'entrenador');
  await fijarElRol(laNadadora.uid, 'nadador');

  console.log(`Entrenador: ${CORREO} / ${CLAVE}  (uid ${usuario.uid})`);
  console.log(
    `Nadadora:   ${CORREO_NADADORA} / ${CLAVE}  (uid ${laNadadora.uid}, ficha n-ana)`
  );
  console.log('Planes: 4 (2 publicados, 1 aprobado, 1 borrador)');
  console.log('En uso esperado: 1 — solo Ana ha respondido algo');
  console.log(
    'Demostración: precompetitivo con TRES estructuras, tecnificación con DOS',
  );
}

main().then(() => process.exit(0));

/**
 * Lo que hace falta para recorrer el quickstart de la feature 008.
 *
 * Son tres cosas que **no se pueden preparar desde la app**, y por eso viven
 * aquí:
 *
 * - Un nadador **sin consentimiento vigente**. La app, bien hecha, no deja
 *   crear uno: el alta pide el consentimiento. Sin él no se puede comprobar
 *   que su petición se queda en el teléfono (C12).
 * - Un nadador en una categoría **sin ATR**, para ver que su borrador no lleva
 *   fase y que la app lo dice en lugar de dejar el hueco (C9).
 * - Tres peticiones con la competencia a **15, 16 y 44 días**, que son los
 *   días frontera de la derivación (C8). A mano, esas fechas se calculan mal.
 */
async function sembrarParaPeticiones(entrenadorUid) {
  const CLAVE_COMUN = CLAVE;

  async function cuentaDe(correo, nadadorId, nombreVisible, rol = 'nadador') {
    let cuenta;
    try {
      cuenta = await auth.getUserByEmail(correo);
      await auth.updateUser(cuenta.uid, { password: CLAVE_COMUN });
    } catch (_) {
      cuenta = await auth.createUser({ email: correo, password: CLAVE_COMUN });
    }
    await fijarElRol(cuenta.uid, rol);
    await db.collection('usuarios').doc(cuenta.uid).set({
      nadadorId,
      // **El perfil completo**, o la puerta del alta los manda a rellenarlo y
      // nunca llegan a `Generar`. Lo vio el recorrido del quickstart: la
      // siembra escribía el identificador como nombre y sin fecha.
      nombre: nombreVisible,
      fechaNacimiento: '2015-03-11',
      pais: 'CO',
      terminos: { version: 'v1', aceptadaEn: FieldValue.serverTimestamp() },
      perfilCompletadoEn: FieldValue.serverTimestamp(),
    });
    return cuenta;
  }

  // --- Sin consentimiento vigente (C12) ---------------------------------
  // **En su comunidad, como todos los de esta siembra** (feature 012). Sin
  // esto la pantalla del entrenador no los ve, y los recorridos C8, C9 y C12
  // se quedan sin sujeto: la frontera no distingue a una nadadora de prueba de
  // una de otro entrenador.
  await db.collection('nadadores').doc('n-sin-permiso').set({
    comunidadId: entrenadorUid,
    nombre: 'Samuel Ríos',
    fechaNacimiento: '2015-03-11',
    categoria: 'precompetitivo',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '100 Libre',
  });
  // **A propósito no se le siembra consentimiento.** La ausencia es el dato.
  await db.collection('consentimientos').doc('n-sin-permiso').delete();
  const sinPermiso = await cuentaDe(
    'nadador.sinpermiso@ejemplo.test',
    'n-sin-permiso',
    'Samuel Ríos',
  );

  // --- Categoría sin ATR (C9) -------------------------------------------
  await db.collection('nadadores').doc('n-inicia').set({
    comunidadId: entrenadorUid,
    nombre: 'Lucía Mesa',
    fechaNacimiento: '2018-09-02',
    categoria: 'iniciacion',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '50 Libre',
  });
  await db.collection('consentimientos').doc('n-inicia').set({
    nadadorId: 'n-inicia',
    vigente: true,
    alcances: ['datosDeEntrenamiento'],
    versionDelTexto: 'v1',
    otorgadoEn: FieldValue.serverTimestamp(),
  });
  const inicia = await cuentaDe(
    'nadadora.inicia@ejemplo.test',
    'n-inicia',
    'Lucía Mesa',
  );

// --- Sin comunidad, y con el alta terminada (C14, feature 023) ---------
  //
  // **Su hallazgo 1-a**: «Con cuenta de prueba que no pertenece a ninguna
  // comunidad pude solicitar un entrenamiento y la app dio el aviso de
  // "Esperando a tu entrenador"». Hasta aquí ningún nadador sembrado estaba
  // sin entrenador, así que ese caso no se podía recorrer sin crear la cuenta
  // a mano cada vez.
  //
  // Ficha SIN `comunidadId`: terminó el alta, existe, y no la ve nadie. Es
  // exactamente lo que el alta produce cuando alguien elige «Todavía no».
  await db.collection('nadadores').doc('n-sin-grupo').set({
    nombre: 'Daniela Ocampo',
    fechaNacimiento: '2009-06-18',
    categoria: 'tecnificacion',
    estiloObjetivo: 'espalda',
    pruebaObjetivo: '100 Espalda',
  });

  const sinGrupo = await cuentaDe(
    'nadadora.singrupo@ejemplo.test',
    'n-sin-grupo',
    'Daniela Ocampo',
  );

  // --- Una adulta que inscribió el entrenador (C15, feature 023) ---------
  //
  // **Su hallazgo 4**: «El consentimiento de acudiente está bloqueando
  // entregar un plan a un nadador que es mayor de edad». Es el estado en el
  // que llegaba TODA persona que él inscribe, porque la ficha que él llena no
  // tenía dónde poner la fecha de nacimiento.
  //
  // Va **sin `fechaNacimiento` y sin declaración**, a propósito: así el
  // recorrido puede ver la puerta cerrada, abrirla poniéndole la fecha desde
  // la ficha, y comprobar que se abre. Con la fecha ya puesta no habría nada
  // que recorrer.
  await db.collection('nadadores').doc('n-adulta').set({
    comunidadId: entrenadorUid,
    nombre: 'Carolina Agudelo',
    categoria: 'competitivo',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '400 Libre',
  });

  // --- Los días frontera (C8) -------------------------------------------
  //
  // 15 → Realización, 16 → Transformación, 44 → Acumulación. Son las tres
  // fronteras que la derivación tiene que acertar; lo de en medio se deduce.
  const enDias = (dias) => {
    const cuando = new Date();
    cuando.setDate(cuando.getDate() + dias);
    return cuando.toISOString();
  };

  const fronteras = [
    { id: 'n-frontera-15', nombre: 'Frontera 15 días', dias: 15 },
    { id: 'n-frontera-16', nombre: 'Frontera 16 días', dias: 16 },
    { id: 'n-frontera-44', nombre: 'Frontera 44 días', dias: 44 },
  ];

  for (const quien of fronteras) {
    await db.collection('nadadores').doc(quien.id).set({
      comunidadId: entrenadorUid,
      nombre: quien.nombre,
      fechaNacimiento: '2011-01-15',
      categoria: 'precompetitivo',
      estiloObjetivo: 'libre',
      pruebaObjetivo: '200 Libre',
    });
    await db.collection('consentimientos').doc(quien.id).set({
      nadadorId: quien.id,
      vigente: true,
      alcances: ['datosDeEntrenamiento'],
      versionDelTexto: 'v1',
      otorgadoEn: FieldValue.serverTimestamp(),
    });

    // La petición ya mandada, para que la cola tenga las tres esperando.
    await db.collection('peticionesDePlan').doc(quien.id).set({
      nadadorId: quien.id,
      estado: 'esperando',
      enviadaEn: FieldValue.serverTimestamp(),
      respuestas: {
        estiloObjetivo: 'Libre',
        pruebaObjetivo: '200 Libre',
        fechaDeCompetencia: enDias(quien.dias),
        diasDisponibles: [enDias(1), enDias(3), enDias(5)],
        duracionSesionMinutos: 90,
        longitudPiscina: 25,
      },
    });
  }

  // --- Una molestia reciente de Ana, para C12 de la 008 ------------------
  //
  // La cola la enseña con su fecha, leída de donde ya vive. Si esta siembra
  // escribiera algo en `peticionesDePlan`, estaría violando FR-038 justo en
  // la herramienta que sirve para comprobarlo.
  //
  // **`sesionId` tiene que ser una sesión que exista.** Esto decía `s-2` y las
  // sesiones de `p-publicado` son `s0`, `s1` y `s2`: un registro huérfano. No
  // se notó durante dos features porque la cola del entrenador lee las
  // molestias **por nadador**, sin emparejarlas con ninguna sesión; lo destapó
  // el `Análisis` de la 010, que sí las empareja, y de paso destapó que la app
  // las tiraba en silencio. Las dos cosas están arregladas.
  await db.collection('registros').doc('r-ana-molestia').set({
    nadadorId: 'n-ana',
    planId: 'p-publicado',
    sesionId: 's2',
    versionDePlan: '3.6.0',
    realizada: true,
    rpePercibido: 7,
    molestia: {
      descripcion: 'Me molesta al sacar el brazo',
      zonaDelCuerpo: 'Hombro derecho',
    },
    registradoEn: new Date().toISOString(),
  });

  console.log(
    `Sin permiso: nadador.sinpermiso@ejemplo.test  (uid ${sinPermiso.uid}, ficha n-sin-permiso, SIN consentimiento)`,
  );
  console.log(
    `Sin ATR:     nadadora.inicia@ejemplo.test  (uid ${inicia.uid}, ficha n-inicia, Iniciación)`,
  );
  console.log('Fronteras:  3 peticiones esperando, a 15, 16 y 44 días');
  console.log('Molestia:   Ana contó una hace un momento, para ver la cola');
}

/// La comunidad del entrenador, un segundo entrenador y una nadadora de nadie.
///
/// **El segundo entrenador es el punto.** La frontera de la feature 012 dice
/// que un entrenador lee a los suyos y a nadie más, y eso no se puede
/// comprobar con un solo entrenador en la base: que nadie más la lea sería
/// cierto por accidente. Aquí hay alguien que podría leerla y no puede.
///
/// Y la nadadora que no es de nadie existe para los dos estados que la app
/// tiene que distinguir y que antes no existían: «esperando que te acepten» y
/// «todavía no has pedido entrar».
async function sembrarLaComunidad(entrenadorUid, nadadores) {
  // El identificador de la comunidad **es** el del entrenador: así «una
  // comunidad por entrenador» es un hecho de la clave y no una regla que
  // alguien tenga que recordar.
  await db.collection('comunidades').doc(entrenadorUid).set({
    entrenadorId: entrenadorUid,
    nombre: 'Club Acuático del Valle',
    creadaEn: FieldValue.serverTimestamp(),
  });

  for (const nadador of nadadores) {
    await db.collection('nadadores').doc(nadador.id).set(
      {
        comunidadId: entrenadorUid,
        miembroDesde: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
  }

  // --- El segundo entrenador, con lo suyo ---------------------------------
  const CORREO_OTRO = 'entrenador.otro@ejemplo.test';
  let otro;
  try {
    otro = await auth.getUserByEmail(CORREO_OTRO);
    await auth.updateUser(otro.uid, { password: CLAVE });
  } catch (_) {
    otro = await auth.createUser({ email: CORREO_OTRO, password: CLAVE });
  }
  await auth.setCustomUserClaims(otro.uid, { rol: 'entrenador' });
  await db.collection('usuarios').doc(otro.uid).set({
    nombre: 'Entrenadora del otro club',
    fechaNacimiento: '1985-02-02',
    pais: 'CO',
    terminos: { version: 'v1', aceptadaEn: FieldValue.serverTimestamp() },
    perfilCompletadoEn: FieldValue.serverTimestamp(),
  });

  await db.collection('comunidades').doc(otro.uid).set({
    entrenadorId: otro.uid,
    nombre: 'Escuela de Natación Ribera',
    creadaEn: FieldValue.serverTimestamp(),
  });

  await db.collection('nadadores').doc('n-ajena').set({
    nombre: 'Camila Ríos',
    fechaNacimiento: '2011-09-03',
    categoria: 'precompetitivo',
    estiloObjetivo: 'libre',
    comunidadId: otro.uid,
    miembroDesde: FieldValue.serverTimestamp(),
  });

  // --- Y una que no es de nadie -------------------------------------------
  //
  // Sin comunidad y sin solicitud: es la pantalla de «todavía no has pedido
  // entrar». La que está esperando se crea desde la app durante el recorrido,
  // que es donde esa historia se puede ver de verdad.
  await db.collection('nadadores').doc('n-sin-comunidad').set({
    nombre: 'Valentina Ocampo',
    fechaNacimiento: '2010-11-30',
    categoria: 'precompetitivo',
    estiloObjetivo: 'libre',
  });

  await fijarElRol(otro.uid, 'entrenador');

  console.log(
    `Otro club:  ${CORREO_OTRO} / ${CLAVE}  (uid ${otro.uid}, nadadora n-ajena)`,
  );
  console.log('Sin dueña:  n-sin-comunidad, para el estado de «no eres de nadie»');
}

/// Lo que la feature 013 necesita, y los dos estados que no se pueden montar a
/// mano con la app delante.
///
/// Hacen falta **cuatro** cosas, y si falta cualquiera de ellas una
/// comprobación del quickstart pasa por la razón equivocada:
///
///   - una categoría con **tres** estructuras confirmadas, que es el único
///     estado en que el mes se ofrece;
///   - una categoría con **dos**, porque sin ella «el mes no está disponible
///     para tu categoría» se cumple por accidente en cualquier categoría
///     vacía, y lo que hay que ver es que con dos tampoco se ofrece (FR-003);
///   - una nadadora de la categoría de tres que **no es de nadie** —ya existe,
///     `n-sin-comunidad`, precompetitivo—;
///   - una **menor sin autorización del acudiente** de esa misma categoría,
///     porque SC-007 no se puede recorrer sin ella: es quien demuestra que el
///     mes funciona entero sin que salga un solo campo al servidor.
///
/// Las estructuras se escriben aquí con el SDK de administración, que es lo
/// único que puede: la colección es **de solo escritura del servidor** y la
/// regla se la niega a todo cliente, también al del entrenador (garantía R2).
async function sembrarLaDemostracion(entrenadorUid) {
  const CONFIRMADA_POR = 'Sebastián Gallón';

  /// Una estructura confirmada.
  ///
  /// La fase ATR va **obligatoriamente** donde la categoría usa ATR y está
  /// prohibida donde no: `ValidacionPeticion` añade un impedimento en los dos
  /// sentidos, así que una estructura con la fase al revés no podría generar
  /// nada.
  async function confirmar(id, datos) {
    await db.collection('estructurasDeDemostracion').doc(id).set({
      ...datos,
      confirmadaPor: CONFIRMADA_POR,
      confirmadaEn: FieldValue.serverTimestamp(),
      version: 1,
      vigente: true,
      versionAnterior: null,
      versionMetodologia: '3.6.0',
    });
  }

  // --- Precompetitivo: las tres, y se diferencian por el acento ------------
  //
  // Tres meses del mismo volumen que acentúan técnica, base aerobia y ritmo
  // son tres meses distintos, y el texto es lo que lo hace legible para ella
  // (FR-007, FR-008a: ninguna comparte acento).
  await confirmar('demo-pre-tecnica', {
    categoria: 'precompetitivo',
    componenteAcentuado: 'Técnica',
    faseAtr: 'acumulacion',
    titulo: 'Un mes de técnica',
    paraQueSirve:
      'Para nadar mejor antes de nadar más: casi la mitad del mes es trabajo ' +
'técnico, con series cortas y descanso suficiente para hacerlas bien.',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '200 Libre',
    diasPorSemana: 3,
    duracionSesionMinutos: 90,
  });

  await confirmar('demo-pre-base', {
    categoria: 'precompetitivo',
    componenteAcentuado: 'Base aerobia',
    faseAtr: 'acumulacion',
    titulo: 'Un mes de fondo',
    paraQueSirve:
      'Para aguantar más: volumen continuo y suave, que es lo que sostiene ' +
'todo lo demás. El que conviene si llevas tiempo sin entrenar.',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '200 Libre',
    diasPorSemana: 3,
    duracionSesionMinutos: 90,
  });

  await confirmar('demo-pre-ritmo', {
    categoria: 'precompetitivo',
    componenteAcentuado: 'Ritmo',
    faseAtr: 'transformacion',
    titulo: 'Un mes de ritmo',
    paraQueSirve:
      'Para sostener el paso de tu prueba: series al ritmo al que quieres ' +
'competir. El más exigente de los tres.',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '200 Libre',
    diasPorSemana: 3,
    duracionSesionMinutos: 90,
  });

  // --- Tecnificación: solo DOS, y eso es el dato --------------------------
  //
  // **Sin fase ATR**, porque la categoría no la usa y el motor la prohíbe.
  // Con dos, el mes NO se ofrece y ella tiene que leer que todavía no está
  // disponible para su categoría — no un selector con dos opciones, ni uno
  // vacío (FR-003, FR-004).
  await confirmar('demo-tec-tecnica', {
    categoria: 'tecnificacion',
    componenteAcentuado: 'Técnica',
    faseAtr: null,
    titulo: 'Un mes de técnica',
    paraQueSirve: 'Para pulir el estilo con series cortas y bien hechas.',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '100 Libre',
    diasPorSemana: 2,
    duracionSesionMinutos: 50,
  });

  await confirmar('demo-tec-base', {
    categoria: 'tecnificacion',
    componenteAcentuado: 'Base aerobia',
    faseAtr: null,
    titulo: 'Un mes de fondo',
    paraQueSirve: 'Para aguantar más, sin apretar.',
    estiloObjetivo: 'libre',
    pruebaObjetivo: '100 Libre',
    diasPorSemana: 2,
    duracionSesionMinutos: 50,
  });

  // --- La menor sin autorización, de la categoría de tres -----------------
  //
  // **No está en ninguna comunidad**, y eso importa: es a la vez el sujeto de
  // SC-007 y una desconocida a la que el mes se le tiene que ofrecer. La que
  // ya existe sin consentimiento —`n-sin-permiso`— es del entrenador, así que
  // no sirve: a ella el mes no se le ofrece (FR-025).
  await db.collection('nadadores').doc('n-demo-menor').set({
    nombre: 'Mariana Trujillo',
    fechaNacimiento: '2014-05-19',
    categoria: 'precompetitivo',
    estiloObjetivo: 'libre',
  });

  // **A propósito no se le siembra consentimiento.** La ausencia es el dato.
  await db.collection('consentimientos').doc('n-demo-menor').delete();

  const menor = await auth
    .createUser({
      email: 'nadadora.demo@ejemplo.test',
      password: CLAVE,
      displayName: 'Mariana Trujillo',
    })
    .catch(async (error) => {
      if (error.code !== 'auth/email-already-exists') throw error;
      return auth.getUserByEmail('nadadora.demo@ejemplo.test');
    });

  await db.collection('usuarios').doc(menor.uid).set({
    nadadorId: 'n-demo-menor',
    nombre: 'Mariana Trujillo',
    fechaNacimiento: '2014-05-19',
    pais: 'CO',
    terminos: { version: 'v1', aceptadaEn: FieldValue.serverTimestamp() },
    perfilCompletadoEn: FieldValue.serverTimestamp(),
  });

  await fijarElRol(menor.uid, 'nadador');

  // --- Y se comprueba, en lugar de suponerse -----------------------------
  //
  // La semilla de la 012 aprendió que decir «lo dejé listo» no es dejarlo
  // listo. Si los conteos no son 3 y 2, el quickstart entero mediría otra
  // cosa, así que se para aquí y se dice.
  const cuenta = async (categoria) =>
    (
      await db
        .collection('estructurasDeDemostracion')
        .where('categoria', '==', categoria)
        .where('vigente', '==', true)
        .get()
    ).size;

  assert.equal(
    await cuenta('precompetitivo'),
    3,
    'precompetitivo tiene que quedar con TRES estructuras vigentes',
  );
  assert.equal(
    await cuenta('tecnificacion'),
    2,
    'tecnificación tiene que quedar con DOS: con tres, el estado «no hay '
      + 'suficientes» deja de ser recorrible',
  );

  console.log(
    `Menor s/permiso: nadadora.demo@ejemplo.test / ${CLAVE} (n-demo-menor, de nadie)`,
  );
  console.log(
    `Sin grupo:      nadadora.singrupo@ejemplo.test / ${CLAVE} (n-sin-grupo, de nadie)`,
  );
  console.log(
    'Adulta del entrenador: Carolina Agudelo (n-adulta), sin fecha de nacimiento',
  );
}

/// Lo que hace falta para recorrer la 019, la 020, la 021 y la 022.
///
/// **Se siembra el ESTADO, no el camino.** Las horas y las plazas se abren como
/// las abre él; la suscripción se pone directamente porque sembrar un cobro de
/// verdad no se puede y fingirlo sería peor: el primer cobro real se comprueba
/// aparte, con dinero, y así está escrito en los recorridos.
///
/// Cada cosa viene en los dos estados que importan, porque sembrar solo el caso
/// bonito deja la mitad de la pantalla sin recorrer: una hora libre y una que
/// otra familia ya tiene, una plaza futura y una pasada.
async function sembrarLoDeLasCuatro(nadadoraUid) {
  const ahora = new Date();
  const enDias = (d) => new Date(ahora.getTime() + d * 86400000);

  // --- 020: Ana con Premium vigente ----------------------------------------
  //
  // Sin esto no hay nada que recorrer de la 021: `reservarUnEncuentro` se
  // niega en seco cuando `encuentrosAlMes` vale cero, así que un recorrido
  // sin suscripción no llega ni a la primera pantalla.
  await db.collection('suscripciones').doc('n-ana').set({
    nivel: 'premium',
    comienza: enDias(-10),
    termina: enDias(20),
    ciclo: 'mensual',
    fuenteDePago: 'sembrada-para-el-recorrido',
  });

  // El cupo de Premium. **Tiene que ser real** (principio VI): un cupo
  // inventado es escasez inventada. Se siembra ocupado por una sola persona,
  // que es lo que la suscripción de arriba significa.
  await db.collection('cupos').doc('premium').set({ ocupadas: 1 });

  // --- 021: dos plazas, una elegible y una pasada --------------------------
  //
  // La pasada **no sobra**: sin ella no se recorre que una plaza que ya fue no
  // se ofrece, que es la mitad de la tabla.
  await db.collection('plazasDeEncuentro').doc('p-libre').set({
    empiezaEn: enDias(3),
    enlace: 'https://meet.example.test/sala-de-prueba',
  });
  await db.collection('plazasDeEncuentro').doc('p-pasada').set({
    empiezaEn: enDias(-2),
    enlace: 'https://meet.example.test/sala-vieja',
  });

  // --- 022: tres horas, y las tres celdas que importan ---------------------
  //
  // Libre y futura, pasada, y tomada por otra familia. **La tomada y la pasada
  // son el par que más fácil se confunde**, y confundirlas miente en las dos
  // direcciones, así que las dos se siembran.
  //
  // Nacen SIN `reservadaPor` ni `sostenidaPor`: que la clave esté ausente es
  // lo que permite preguntar `in` en la regla en vez de `== null`.
  await db.collection('horasAbiertas').doc('h-libre').set({
    empiezaEn: enDias(4),
    lugar: 'Piscina pública donde entrena el equipo',
    centavosCotizados: 95000,
  });
  await db.collection('horasAbiertas').doc('h-pasada').set({
    empiezaEn: enDias(-3),
    lugar: 'Piscina pública donde entrena el equipo',
    centavosCotizados: 95000,
  });
  await db.collection('horasAbiertas').doc('h-de-otra').set({
    empiezaEn: enDias(5),
    lugar: 'Piscina pública donde entrena el equipo',
    centavosCotizados: 110000,
    reservadaPor: 'otra-familia',
    reservadaEn: ahora,
  });

  // **Y se comprueba, no se supone.** Una semilla que dice haber dejado algo
  // listo y no lo dejó cuesta un recorrido entero: ya pasó con el rol del
  // entrenador el 2026-11-06.
  const horas = await db.collection('horasAbiertas').get();
  assert.equal(horas.size, 3, 'tienen que quedar TRES horas abiertas');
  const plazas = await db.collection('plazasDeEncuentro').get();
  assert.equal(plazas.size, 2, 'tienen que quedar DOS plazas de encuentro');
  const suya = await db.collection('suscripciones').doc('n-ana').get();
  assert.ok(suya.exists, 'Ana tiene que quedar con suscripción');

  console.log(
    `019-022: Premium para n-ana (uid ${nadadoraUid}), 2 plazas, 3 horas`,
  );
  console.log(
    '         Sin vídeos: subir uno es parte del recorrido, no de la semilla',
  );
}
