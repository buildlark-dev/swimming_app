/// **La ficha que él crea es suya** (feature 028, T002).
///
/// ## Esta compuerta REPRODUCE UN DEFECTO, y eso la separa de las cinco
/// anteriores
///
/// Las compuertas de la 019, la 020, la 019b, la 021 y la 022 eran *aditivas*:
/// no había defecto que reproducir, así que afirmaban algo sobre el sistema tal
/// como estaba y fallaban porque lo que exigían no se había construido todavía.
///
/// Esta no. **La FR-013 de la feature 012 está FUSIONADA** y dice que una ficha
/// que el entrenador crea tiene que ser suya desde que nace, sin solicitud. Las
/// reglas la hacen imposible, y el recorrido del 2026-12-20 vio el síntoma sin
/// dar con la causa: «una nadadora que el entrenador crea nunca entra en su
/// propia lista».
///
/// ## PREDICCIÓN, escrita ANTES de correrla
///
/// Las tres fallan, y cada una por su razón:
///
/// 1. **«la regla le deja crear una ficha que ya es suya»** falla porque el
///    `create` de `nadadores` exige literalmente
///    `!('comunidadId' in request.resource.data)` — permite crearla **solo si
///    NO lleva comunidad**.
/// 2. **«los dos extremos de crear una ficha suya existen»** falla porque no
///    existe ninguno: cero `crearFicha` en el puerto y ninguna pantalla que lo
///    llame. Medido: cero `inscribir` en todo `lib/`.
/// 3. **«su lista y la regla hablan del mismo campo»** PASA ya hoy, y está aquí
///    para que se vea el choque: la lista filtra por `comunidadId`
///    (`mis_nadadores.dart`) y la regla prohíbe escribirlo al crear. Los dos
///    extremos están construidos y **se contradicen**, que es por lo que la
///    suite entera podía estar verde encima.
///
/// Si alguna PASA antes del cambio: PARAR, averiguar dónde está de verdad el
/// extremo y escribirlo en `research.md` antes de tocar producción.
///
/// ## Las lecciones que arrastra, cada una con su consecuencia
///
/// - **Guarda anti-vacío de más de 100 archivos.** Una prueba que falla porque
///   falta un fichero NO MIDE NADA: es un error de compilación disfrazado de
///   prueba, y la 027 ya lo pagó.
/// - **Toda comparación de ruta casa el NOMBRE ENTERO del archivo**, nunca
///   `endsWith`: la compuerta de la 021 decía `endsWith('niveles.dart')` y
///   `pantalla_niveles.dart` también termina así, así que falló por la razón
///   correcta y **acusó al archivo equivocado**.
/// - **Todo recorrido de fuente quita PRIMERO los comentarios** (`//`, `///` y
///   `*`): la prueba de «no usa runTransaction» de la 021 falló sobre su propia
///   prosa explicando por qué no la usa.
/// - **Cada entrada empareja una DECLARACIÓN con SU USO**, nunca una anotación
///   de tipo: la de la 019b no disparó dos veces por eso.
/// - Los archivos se leen **DENTRO** de cada prueba: `expect` fuera de un test
///   lanza `OutsideTestException`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Los dos extremos de cada mecanismo que esta feature exige.
///
/// `declara` es dónde se escribe; `usa` es dónde se llama. Desenchufar
/// **cualquiera** de los dos tiene que hacer fallar esto, que es lo que la
/// medición comprueba quitando cada uno por separado.
const extremos = <Map<String, String>>[
  // **Crear la ficha va contra Firestore, no por una llamada al servidor**, y
  // eso está medido (research, hallazgo 10): nada en `lib/` escribía
  // `nadadores`, y una llamada al servidor usaría el SDK de administrador, que
  // no pasa por reglas — con lo que la reparación no protegería nada.
  //
  // **El extremo que USA es `hub.dart` y no la pantalla**, y eso lo corrigió la
  // compuerta al correrse entera (hallazgo 12): en este proyecto ninguna
  // pantalla llama a un puerto —reciben callbacks— así que exigir la llamada
  // dentro de la pantalla acusaba al archivo equivocado, que es exactamente lo
  // que le pasó a la de la 021 con `endsWith`. Y el sitio donde se cablea es el
  // que de verdad importa: la 020 midió que seis pruebas de comportamiento
  // pasan igual con un control construido y sin enchufar.
  {
    'que': 'crear una ficha que nace con su comunidad',
    'declaraEn': 'invitaciones.dart',
    'declara': 'crearFicha',
    'usaEn': 'hub.dart',
    'usa': 'crearFicha(',
  },
  // Emitir y canjear SÍ van por el servidor: el código lo genera él, nunca el
  // cliente.
  {
    'que': 'emitir una invitación',
    'declaraEn': 'operaciones.dart',
    'declara': 'emitirInvitacion',
    'usaEn': 'hub.dart',
    'usa': 'emitirInvitacion(',
  },
  {
    'que': 'canjear una invitación',
    'declaraEn': 'operaciones.dart',
    'declara': 'canjearInvitacion',
    'usaEn': 'hub.dart',
    'usa': 'canjearInvitacion(',
  },
  // **Las pantallas se construyen en la APP, no en el banco.** Apuntar aquí a
  // `ayuda_pantallas.dart` era el defecto de la 020 escrito dentro de su propia
  // compuerta: el banco es el instrumento que las MIDE, y una pantalla que solo
  // existe ahí es una pantalla que nadie puede abrir. El banco las lleva
  // igualmente —la T056 se las dio y encontró tres defectos— pero eso lo afirma
  // el banco, no esto.
  {
    'que': 'la pantalla de inscribir',
    'declaraEn': 'pantalla_inscribir.dart',
    'declara': 'class PantallaInscribir',
    'usaEn': 'planes_del_entrenador.dart',
    'usa': 'PantallaInscribir(',
  },
  {
    'que': 'la lista de invitaciones pendientes',
    'declaraEn': 'invitaciones_pendientes.dart',
    'declara': 'class InvitacionesPendientes',
    'usaEn': 'planes_del_entrenador.dart',
    'usa': 'InvitacionesPendientes(',
  },
  {
    'que': 'la pantalla de canjear',
    'declaraEn': 'canjear_una_invitacion.dart',
    'declara': 'class CanjearUnaInvitacion',
    'usaEn': 'pantalla_ajustes.dart',
    'usa': 'CanjearUnaInvitacion(',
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

void main() {
  test('la regla le deja crear una ficha que ya es suya', () {
    final reglas = File('firebase/firestore.rules');
    expect(
      reglas.existsSync(),
      isTrue,
      reason: 'no se encontró firebase/firestore.rules; ¿cambió la estructura?',
    );

    final lineas = soloCodigo(reglas.readAsLinesSync());
    expect(
      lineas.length,
      greaterThan(100),
      reason: 'las reglas salieron casi vacías; esta prueba no estaría midiendo '
          'nada',
    );

    // El bloque de `nadadores`, acotado por su propio `match`.
    final abre = lineas.indexWhere(
      (l) => l.contains('match /nadadores/{nadadorId}'),
    );
    expect(
      abre,
      isNot(-1),
      reason: 'no se encontró el bloque match /nadadores/{nadadorId}',
    );
    final siguiente = lineas.indexWhere(
      (l) => l.contains('match /') && !l.contains('nadadores/{nadadorId}'),
      abre + 1,
    );
    final bloque = lineas
        .sublist(abre, siguiente == -1 ? lineas.length : siguiente)
        .join('\n');

    // El `create` entero, hasta su punto y coma: el predicado se lee completo o
    // no se lee.
    final desdeCreate = bloque.indexOf('allow create');
    expect(
      desdeCreate,
      isNot(-1),
      reason: 'el bloque de nadadores no tiene create; ¿se movió?',
    );
    final hastaElPunto = bloque.indexOf(';', desdeCreate);
    expect(hastaElPunto, isNot(-1), reason: 'el create no termina en ;');
    final create = bloque.substring(desdeCreate, hastaElPunto);

    // **Esto es el defecto, y se afirma sobre el PERMISO y no sobre una
    // subcadena.**
    //
    // La primera versión de esta prueba exigía que
    // `!('comunidadId' in request.resource.data)` **no apareciera**, y eso
    // estaba mal medido: el predicado reparado lo conserva como una de las dos
    // ramas de un `or` —una ficha puede seguir naciendo sin comunidad, que es
    // el camino de la solicitud—. Lo que estaba roto nunca fue que esa rama
    // existiera, sino que fuera **la única**.
    //
    // Mientras el `create` no nombre `miComunidad()`, una ficha que él crea
    // está garantizada por regla a ser invisible para él, porque su lista
    // filtra justo por ese campo.
    expect(
      create.contains('miComunidad()'),
      isTrue,
      reason: 'el create de nadadores no deja que la ficha nazca con SU '
          'comunidad, así que una ficha que el entrenador crea NO entra en su '
          'lista: mis_nadadores.dart consulta .where(\'comunidadId\'). '
          'Es la FR-013 de la 012, fusionada e imposible.',
    );
  });

  test('los dos extremos de crear una ficha suya existen', () {
    final carpetas = [Directory('lib'), Directory('test/ui/tema')];
    for (final carpeta in carpetas) {
      expect(
        carpeta.existsSync(),
        isTrue,
        reason: 'no se encontró ${carpeta.path}; ¿cambió la estructura?',
      );
    }

    final porNombre = <String, String>{};
    var archivosLeidos = 0;

    for (final carpeta in carpetas) {
      for (final entrada in carpeta.listSync(recursive: true)) {
        if (entrada is! File || !entrada.path.endsWith('.dart')) continue;
        archivosLeidos++;
        final nombre = nombreEntero(entrada.path);
        porNombre[nombre] =
            (porNombre[nombre] ?? '') +
            soloCodigo(entrada.readAsLinesSync()).join('\n');
      }
    }

    expect(
      archivosLeidos,
      greaterThan(100),
      reason: 'se leyeron $archivosLeidos archivos: demasiado pocos para que '
          'esta prueba esté midiendo algo',
    );

    final faltan = <String>[];
    for (final extremo in extremos) {
      final fuenteDeclara = porNombre[extremo['declaraEn']!];
      if (fuenteDeclara == null ||
          !fuenteDeclara.contains(extremo['declara']!)) {
        faltan.add(
          '${extremo['que']}: falta DECLARAR ${extremo['declara']} '
          'en ${extremo['declaraEn']}',
        );
      }
      final fuenteUsa = porNombre[extremo['usaEn']!];
      if (fuenteUsa == null || !fuenteUsa.contains(extremo['usa']!)) {
        faltan.add(
          '${extremo['que']}: falta USAR ${extremo['usa']} '
          'en ${extremo['usaEn']}',
        );
      }
    }

    expect(
      faltan,
      isEmpty,
      reason: 'faltan extremos del mecanismo:\n${faltan.join('\n')}',
    );
  });

  test('su lista y la regla hablan del mismo campo', () {
    final lista = File('lib/datos/firestore/mis_nadadores.dart');
    final reglas = File('firebase/firestore.rules');
    expect(lista.existsSync(), isTrue, reason: 'no se encontró mis_nadadores');
    expect(reglas.existsSync(), isTrue, reason: 'no se encontró firestore.rules');

    final fuenteLista = soloCodigo(lista.readAsLinesSync()).join('\n');
    final fuenteReglas = soloCodigo(reglas.readAsLinesSync()).join('\n');

    expect(
      fuenteLista.contains("where('comunidadId'"),
      isTrue,
      reason: 'su lista dejó de filtrar por comunidadId; entonces la '
          'pertenencia ya no es ese campo y esta feature mira al sitio '
          'equivocado',
    );
    expect(
      fuenteReglas.contains('comunidadId'),
      isTrue,
      reason: 'las reglas dejaron de nombrar comunidadId',
    );
  });
}
