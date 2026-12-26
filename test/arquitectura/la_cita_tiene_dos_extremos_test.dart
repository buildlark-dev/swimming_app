/// **La cita tiene dos extremos** (feature 029, T003–T005).
///
/// ## Qué reproduce, y por qué aquí la compuerta tiene trabajo de verdad
///
/// Esta feature es **la 022 terminándose**: es la forma de la 019b otra vez, un
/// mecanismo con un extremo construido y las pruebas de ese extremo en verde.
/// Pero no es uno: son **CINCO**, y por eso la compuerta que la 019b inventó
/// para cazar exactamente esto tiene aquí más que hacer que en ninguna feature
/// anterior.
///
/// La diferencia con la 019b no está a favor de esta: allí la mitad que faltaba
/// significaba que nadie podía subir un vídeo. **Aquí significa que a una
/// familia se le puede cobrar y no recibir nada.**
///
/// ## PREDICCIÓN, escrita ANTES de correrla
///
/// **Las seis fallan, y cada una por su razón:**
///
/// 1. **«los cinco mecanismos tienen sus dos extremos»** falla con **CINCO**
///    entradas rotas, no con una: `pedirElPagoDeUnaCita` no existe en el puerto
///    (medido: cero llamadas a `iniciarElPago` en todo `lib/`, y las dos
///    apariciones son comentarios sobre un defecto que la 006 arregló);
///    `laCitaDe` no existe (el puerto tiene ocho miembros y **ninguno lee la
///    cita de una nadadora**); `PeticionDeDevolucion` no existe; `AvisoDeMiCita`
///    no existe; `DevolucionesPendientes` no existe.
/// 2. **«el servidor distingue qué se compró»** falla porque el webhook lee
///    `partes[1]` como el NIVEL y `partes[2]` como el CICLO sobre una referencia
///    que es `nadadorId|cita|horaId|timestamp`, llama al otorgamiento con nivel
///    `cita`, y **ese lanza**. Nadie lo captura, y como la transacción se anota
///    `APPROVED` ANTES de descodificar, cada reintento se descarta como
///    repetida: **el dinero se mueve y la cita no se crea nunca**.
/// 3. **«la regla no regala una cita»** falla porque el `create` de
///    `citasPresenciales` pide solo `nadadorId == request.auth.uid`,
///    `yaSeTraslado == false`, `centavosPagados is int` y
///    `pagadaEn == request.time`: **nada la ata a un pago**, así que un cliente
///    escribe el importe que quiera habiendo pagado cero.
/// 4. **«la regla no deja que un cliente reserve la hora»** falla por la rama 2
///    del `update` de `horasAbiertas`, que deja que quien la sostiene se ponga
///    `reservadaPor` **sin comprobar pago ninguno**.
/// 5. **«el botón de pagar de verdad paga»** falla porque `pagar-la-cita` está
///    etiquetado «Pagar y reservar esta hora» y su manejador solo sostiene la
///    hora: **la app le enseña a una familia una frase que no es verdad de lo
///    que el botón hace**.
/// 6. **«la cita confirmada se vuelve a leer»** falla porque `citaPuesta`
///    aparece DOS VECES en todo `lib/` —su declaración y su uso— y nadie se la
///    pasa, así que una cita confirmada **se desvanece al recargar**.
///
/// **Si alguna PASA antes del cambio: PARAR**, averiguar dónde está de verdad el
/// extremo y escribirlo en `research.md` antes de tocar producción.
///
/// ## Las lecciones que arrastra, cada una con su consecuencia
///
/// - **Guarda anti-vacío de más de 100 archivos.** Una prueba que falla porque
///   falta un fichero NO MIDE NADA: es un error de compilación disfrazado de
///   prueba, y la 027 ya lo pagó.
/// - **Toda comparación de ruta casa el NOMBRE ENTERO del archivo**, nunca
///   `endsWith`: la de la 021 decía `endsWith('niveles.dart')` y
///   `pantalla_niveles.dart` también termina así, así que falló por la razón
///   correcta y **acusó al archivo equivocado**.
/// - **Todo recorrido de fuente quita PRIMERO los comentarios** (`//`, `///` y
///   `*`): la prueba de «no usa runTransaction» de la 021 falló sobre su propia
///   prosa explicando por qué no la usa.
/// - **Cada entrada empareja una DECLARACIÓN con SU CONSTRUCCIÓN**, nunca una
///   anotación de tipo: la de la 019b no disparó dos veces por eso.
/// - **El extremo que USA es `hub.dart`, nunca una pantalla.** En este proyecto
///   **ninguna pantalla llama a un puerto** —reciben callbacks—, así que exigir
///   la llamada dentro de la pantalla acusa al archivo equivocado, que es lo que
///   le pasó a la compuerta de la 028 al correrse entera.
/// - **Y nunca se afirma contra `ayuda_pantallas.dart`**, el BANCO DE PRUEBAS:
///   apuntar ahí era el defecto de la 020 escrito dentro de la compuerta que
///   debía cazarlo. El banco es el instrumento que mide, no la app.
/// - Los archivos se leen **DENTRO** de cada prueba: `expect` fuera de un test
///   lanza `OutsideTestException`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Los cinco mecanismos que esta feature exige, con sus dos extremos.
///
/// `declara` es dónde se escribe; `usa` es dónde se construye o se llama.
/// Desenchufar **cualquiera** de los dos tiene que hacer fallar esto, que es lo
/// que la fase de medición comprueba quitando cada uno por separado.
const extremos = <Map<String, String>>[
  // Pedir el pago de una cita va por el SERVIDOR, no contra Firestore: la hora
  // se escribe en la solicitud de pago, que es `allow create: if false` para
  // cualquier cliente —y con razón, porque quien pudiera escribir ahí se
  // emitiría su propio enlace de pago—.
  {
    'que': 'pedir el pago de una cita',
    'declaraEn': 'operaciones.dart',
    'declara': 'pedirElPagoDeUnaCita',
    'usaEn': 'hub.dart',
    'usa': 'pedirElPagoDeUnaCita(',
  },
  // Leer su propia cita es el NOVENO miembro del puerto, y el primero que LEE
  // en vez de escribir. Los otros ocho escriben.
  {
    'que': 'leer su propia cita',
    'declaraEn': 'citas_presenciales.dart',
    'declara': 'laCitaDe',
    'usaEn': 'hub.dart',
    'usa': 'laCitaDe(',
  },
  // La petición de devolución es registro PROPIO y no un campo de una cita:
  // en la carrera que la crea **nunca se creó ninguna cita**, y una cita
  // fantasma afirmaría que se compró una sesión que nunca existió.
  {
    'que': 'la petición de devolución',
    'declaraEn': 'peticion_de_devolucion.dart',
    'declara': 'class PeticionDeDevolucion',
    'usaEn': 'devoluciones_en_firestore.dart',
    'usa': 'PeticionDeDevolucion(',
  },
  // El aviso donde ella entra. **Se construye en la APP, no en el banco.**
  // **CORREGIDO AL CORRERLA: un widget NO se compone en `hub.dart`.**
  //
  // Estas dos entradas pedian su construccion en `hub.dart`, y eso es el error
  // de la 028 —acusar al archivo equivocado por no saber donde vive el
  // extremo— repetido dentro de la compuerta escrita para cazarlo. La regla de
  // este proyecto son DOS y no una: **las llamadas a un puerto viven en
  // `hub.dart`** —ninguna pantalla llama a un puerto, reciben callbacks— pero
  // **un widget lo compone la pantalla que lo contiene**, que es el par que la
  // 028 misma uso para `PantallaInscribir` en `planes_del_entrenador.dart`.
  //
  // El aviso donde ella entra lo compone su home, que es literalmente «donde
  // ella entra»; la lista de devoluciones la compone el home de el, junto a sus
  // horas. Queda registrado en research.md como F15.
  {
    'que': 'el aviso donde ella entra',
    'declaraEn': 'aviso_de_mi_cita.dart',
    'declara': 'class AvisoDeMiCita',
    'usaEn': 'home_del_nadador.dart',
    'usa': 'AvisoDeMiCita(',
  },
  {
    'que': 'las devoluciones que él debe',
    'declaraEn': 'devoluciones_pendientes.dart',
    'declara': 'class DevolucionesPendientes',
    'usaEn': 'home_del_entrenador.dart',
    'usa': 'DevolucionesPendientes(',
  },
];

/// Quita comentarios y devuelve solo código.
List<String> soloCodigo(List<String> lineas) {
  final limpias = <String>[];
  for (final linea in lineas) {
    final sinSangria = linea.trimLeft();
    if (sinSangria.startsWith('//') ||
        sinSangria.startsWith('///') ||
        sinSangria.startsWith('*')) {
      continue;
    }
    limpias.add(linea);
  }
  return limpias;
}

/// El nombre del archivo, entero. Nunca `endsWith` sobre la ruta.
String nombreEntero(String ruta) => ruta.replaceAll(r'\', '/').split('/').last;

/// Todos los .dart de `lib/`, leídos con sus comentarios ya quitados.
Map<String, String> fuentesDeLib() {
  final fuentes = <String, String>{};
  for (final entidad in Directory('lib').listSync(recursive: true)) {
    if (entidad is! File || !entidad.path.endsWith('.dart')) continue;
    fuentes[nombreEntero(entidad.path)] =
        soloCodigo(entidad.readAsLinesSync()).join('\n');
  }
  return fuentes;
}

void main() {
  test('los cinco mecanismos tienen sus dos extremos', () {
    final fuentes = fuentesDeLib();

    // **Guarda anti-vacío.** Si el recorrido no encuentra la app entera, esta
    // prueba no está midiendo nada y lo dice en vez de fallar como si midiera.
    expect(
      fuentes.length,
      greaterThan(100),
      reason: 'solo se encontraron ${fuentes.length} archivos en lib/: el '
          'recorrido no está viendo la app, así que esta prueba NO MIDE NADA. '
          'Es un error de compilación disfrazado de prueba, que es lo que la '
          '027 pagó.',
    );

    // **El banco de pruebas NO es la app.** Si alguna vez entrara aquí, la
    // compuerta estaría afirmando contra el instrumento que mide y no contra lo
    // que mide: el defecto de la 020 escrito dentro de la compuerta que debía
    // cazarlo.
    expect(
      fuentes.containsKey('ayuda_pantallas.dart'),
      isFalse,
      reason: 'ayuda_pantallas.dart es el BANCO DE PRUEBAS y vive en test/, no '
          'en lib/. Si aparece aquí, esta compuerta está mirando al '
          'instrumento en vez de a la app.',
    );

    final rotos = <String>[];
    for (final extremo in extremos) {
      final declaraEn = extremo['declaraEn']!;
      final usaEn = extremo['usaEn']!;
      final fuenteDeclara = fuentes[declaraEn];
      final fuenteUsa = fuentes[usaEn];

      if (fuenteDeclara == null) {
        rotos.add('${extremo['que']}: no existe $declaraEn');
        continue;
      }
      if (!fuenteDeclara.contains(extremo['declara']!)) {
        rotos.add(
          '${extremo['que']}: $declaraEn no declara ${extremo['declara']}',
        );
      }
      if (fuenteUsa == null) {
        rotos.add('${extremo['que']}: no existe $usaEn');
        continue;
      }
      if (!fuenteUsa.contains(extremo['usa']!)) {
        rotos.add('${extremo['que']}: $usaEn no usa ${extremo['usa']}');
      }
    }

    expect(
      rotos,
      isEmpty,
      reason: 'mecanismos con un solo extremo:\n  ${rotos.join('\n  ')}',
    );
  });

  test('el servidor distingue qué se compró antes de actuar', () {
    final servidor = File('firebase/functions/src/suscripcion.ts');
    expect(
      servidor.existsSync(),
      isTrue,
      reason: 'no se encontró firebase/functions/src/suscripcion.ts',
    );

    final lineas = soloCodigo(servidor.readAsLinesSync());
    expect(
      lineas.length,
      greaterThan(100),
      reason: 'el servidor salió casi vacío; esta prueba no estaría midiendo '
          'nada',
    );
    final codigo = lineas.join('\n');

    // **La referencia de una cita lleva `cita` en partes[1]**, donde el webhook
    // lee el nivel. Mientras nadie mire ese hueco para decidir QUÉ SE COMPRÓ, un
    // pago de cita se procesa como una suscripción de nivel `cita`, el
    // otorgamiento lanza, la excepción se escapa, y como la transacción ya se
    // anotó APPROVED cada reintento se descarta como repetida.
    //
    // **El dinero se mueve y la cita no se crea NUNCA, por ningún camino.**
    expect(
      codigo.contains('COMPRA_DE_CITA'),
      isTrue,
      reason: 'el webhook no distingue qué se compró: lee partes[1] como el '
          'nivel sobre una referencia que es nadadorId|cita|horaId|timestamp, '
          'llama al otorgamiento con nivel «cita», y ese LANZA. Nadie lo '
          'captura, y la transacción ya está APPROVED, así que el reintento se '
          'descarta como repetida. El dinero se movió y la cita no existe.',
    );
  });

  test('la regla no regala una cita', () {
    final reglas = File('firebase/firestore.rules');
    expect(reglas.existsSync(), isTrue, reason: 'no se encontraron las reglas');

    final lineas = soloCodigo(reglas.readAsLinesSync());
    expect(
      lineas.length,
      greaterThan(100),
      reason: 'las reglas salieron casi vacías; esta prueba no mediría nada',
    );

    final abre = lineas.indexWhere(
      (l) => l.contains('match /citasPresenciales/{citaId}'),
    );
    expect(
      abre,
      isNot(-1),
      reason: 'no se encontró el bloque match /citasPresenciales/{citaId}',
    );
    final siguiente = lineas.indexWhere(
      (l) => l.contains('match /') && !l.contains('citasPresenciales/{citaId}'),
      abre + 1,
    );
    final bloque = lineas
        .sublist(abre, siguiente == -1 ? lineas.length : siguiente)
        .join('\n');

    final desdeCreate = bloque.indexOf('allow create');
    expect(desdeCreate, isNot(-1), reason: 'citasPresenciales no tiene create');
    final hastaElPunto = bloque.indexOf(';', desdeCreate);
    expect(hastaElPunto, isNot(-1), reason: 'el create no termina en ;');
    final create = bloque.substring(desdeCreate, hastaElPunto);

    // **Se afirma sobre el PERMISO, no sobre una subcadena.** Mientras el
    // `create` admita a un cliente cualquiera, una cita es gratis: basta
    // escribir el documento con el importe que uno quiera habiendo pagado cero.
    // El servidor la crea por el SDK de administrador, que no pasa por reglas,
    // así que cerrar esto no le quita nada al camino que sí paga.
    // **Se afirma sobre el PERMISO ENTERO, no sobre una subcadena.**
    //
    // La primera version de esta prueba decia `create.contains('false')` y
    // **PASO antes del cambio**, porque el predicado contiene `false` en
    // `yaSeTraslado == false`: una subcadena que no tiene nada que ver con
    // quien puede escribir. Es el error de la 021 —medir una subcadena en vez
    // del permiso— escrito dentro de la compuerta que venia a cazarlo, y quedo
    // registrado como MEDICION FALLIDA en research.md (F12).
    //
    // Lo que de verdad se exige: que el `create` no admita a NADIE. El
    // servidor la crea por el SDK de administrador, que no pasa por reglas.
    final sinEspacios = create.replaceAll(RegExp(r'\s+'), ' ').trim();
    expect(
      sinEspacios == 'allow create: if false',
      isTrue,
      reason: 'el create de citasPresenciales sigue admitiendo a un cliente: '
          'pide solo nadadorId == request.auth.uid, yaSeTraslado == false, '
          'centavosPagados is int y pagadaEn == request.time, y NADA la ata a '
          'un pago. Una cita es GRATIS, y reglas_presencial_firestore.test.js '
          'lo afirma como correcto.',
    );
  });

  test('la regla no deja que un cliente reserve la hora', () {
    final reglas = File('firebase/firestore.rules');
    expect(reglas.existsSync(), isTrue, reason: 'no se encontraron las reglas');

    final lineas = soloCodigo(reglas.readAsLinesSync());
    expect(
      lineas.length,
      greaterThan(100),
      reason: 'las reglas salieron casi vacías; esta prueba no mediría nada',
    );

    final abre = lineas.indexWhere(
      (l) => l.contains('match /horasAbiertas/{horaId}'),
    );
    expect(abre, isNot(-1), reason: 'no se encontró el bloque de horasAbiertas');
    final siguiente = lineas.indexWhere(
      (l) => l.contains('match /') && !l.contains('horasAbiertas/{horaId}'),
      abre + 1,
    );
    final bloque = lineas
        .sublist(abre, siguiente == -1 ? lineas.length : siguiente)
        .join('\n');

    // La rama de confirmar es la que pone `reservadaPor` al propio llamante.
    // **Sostener (rama 1) y soltar (rama 3) se quedan**: lo que no puede
    // sostenerse es que un cliente declare pagada una hora.
    expect(
      bloque.contains('request.resource.data.reservadaPor == request.auth.uid'),
      isFalse,
      reason: 'la rama 2 del update de horasAbiertas deja que quien sostiene '
          'una hora se ponga reservadaPor SIN comprobar pago ninguno. Confirmar '
          'es del servidor desde esta feature, porque es el único que sabe que '
          'el pago se aprobó.',
    );
  });

  test('el botón de pagar de verdad paga', () {
    final calendario = File('lib/ui/presencial/calendario_de_citas.dart');
    expect(
      calendario.existsSync(),
      isTrue,
      reason: 'no se encontró lib/ui/presencial/calendario_de_citas.dart',
    );

    final hub = File('lib/ui/hub/hub.dart');
    expect(hub.existsSync(), isTrue, reason: 'no se encontró lib/ui/hub/hub.dart');

    final lineasHub = soloCodigo(hub.readAsLinesSync());
    expect(
      lineasHub.length,
      greaterThan(100),
      reason: 'hub.dart salió casi vacío; esta prueba no mediría nada',
    );

    // **El botón dice «Pagar y reservar esta hora» y su manejador solo sostiene
    // la hora.** La clave se queda y no se renombra: el defecto está en el
    // manejador, no en el nombre. Y el extremo que lo arregla vive en
    // `hub.dart`, porque en este proyecto ninguna pantalla llama a un puerto.
    expect(
      lineasHub.join('\n').contains('pedirElPagoDeUnaCita('),
      isTrue,
      reason: 'el botón pagar-la-cita está etiquetado «Pagar y reservar esta '
          'hora» y su manejador solo llama a sostenerLaHora: la app le enseña '
          'a una familia una frase que NO ES VERDAD de lo que el botón hace. '
          'Y una prueba que solo afirme que el botón existe pasa por encima de '
          'todo el defecto, que es la lección de la 020.',
    );
  });

  test('la cita confirmada se vuelve a leer', () {
    // **CORREGIDO AL CORRERLA: quien PASA `citaPuesta` es el hub.**
    //
    // Esta prueba contaba `citaPuesta:` dentro de `estado_nadador.dart`, donde
    // solo estan su declaracion y su uso: el llamante nunca iba a aparecer ahi.
    // Es el mismo error de archivo que las dos entradas de arriba, y por eso se
    // cuenta sobre TODO `lib/` —asi el recuento no depende de en que archivo
    // acabe viviendo el llamante—.
    final estado = File('lib/ui/nadador/estado_nadador.dart');
    expect(
      estado.existsSync(),
      isTrue,
      reason: 'no se encontró lib/ui/nadador/estado_nadador.dart',
    );

    final lineas = soloCodigo(estado.readAsLinesSync());
    expect(
      lineas.length,
      greaterThan(100),
      reason: 'estado_nadador.dart salió casi vacío; no mediría nada',
    );
    final codigo = lineas.join('\n');

    // El campo tiene que seguir existiendo donde se afirma que existe: sin
    // esto, borrarlo haria pasar el recuento de abajo por vacio.
    expect(
      codigo.contains('citaPuesta'),
      isTrue,
      reason: 'estado_nadador.dart ya no declara citaPuesta',
    );

    // `citaPuesta` existe y **nadie se la pasa**: dos apariciones en todo
    // `lib/`, su declaración y su uso. Así que `_miCita` nunca se escribe y una
    // cita confirmada se desvanece al recargar.
    //
    // **Se cuenta sobre el ARCHIVO entero y no sobre una línea**, porque una
    // afirmación que vigila una sola grafía es ciega —el recuento de
    // otorgamientos de la 028 buscaba un literal y un duplicado escrito de otra
    // forma pasó de largo—.
    final vecesQueSePasa = fuentesDeLib()
        .values
        .fold<int>(0, (suma, f) => suma + 'citaPuesta:'.allMatches(f).length);
    expect(
      vecesQueSePasa,
      greaterThan(0),
      reason: 'nadie pasa citaPuesta: aparece solo en su declaración y en su '
          'uso, así que EstadoNadador.miCita no se escribe nunca y una cita '
          'confirmada se desvanece al recargar.',
    );
  });
}
