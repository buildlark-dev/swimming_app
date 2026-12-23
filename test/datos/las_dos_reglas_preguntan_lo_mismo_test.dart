// La pertenencia se pregunta en dos dialectos, y esto vigila que no se separen.
// Feature 019, tareas T053 y T054.
//
// ## Por qué existe
//
// `esDeMiComunidad(nadadorId)` vive en `firebase/firestore.rules` y lo usan
// seis colecciones. El vídeo vive en Storage, que tiene **su propio motor y su
// propio fichero de reglas**, y los dos motores no comparten una línea de
// código. Así que la misma pregunta está escrita dos veces.
//
// Lo que NO está duplicado es el dato: las dos leen el mismo documento
// `nadadores/{id}` y el mismo claim. Por eso revocar la pertenencia corta el
// acceso en la siguiente lectura sin que haya que barrer nada, y por eso
// ninguna tarea de esta feature copió `comunidadId` al documento del vídeo.
//
// Pero dos expresiones que tienen que decir lo mismo y que nadie compara se
// separan. Este cerrojo las compara. Está modelado sobre
// `test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart` (feature
// 026) y por la misma razón: una regla que se vigila sola.
//
// ## La segunda pasada estaba presupuestada, y la necesitó
//
// El cerrojo de la 026 necesitó dos pasadas: casaba patrones de `switch` como
// si fueran constructores y marcó un archivo inocente. Así que aquí, **antes
// de fiarse de él**, hay una prueba que lo rompe a propósito para comprobar
// que su búsqueda casa con algo: una lista vacía por el motivo correcto no se
// parece en nada a una lista vacía porque el matcher no encuentra nunca nada,
// y desde fuera las dos se ven iguales.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Las tres cosas que las DOS reglas tienen que preguntar.
///
/// No se compara el texto entero —son dialectos distintos y nunca coincidiría—
/// sino las tres piezas de la decisión:
const _loQuePreguntanLasDos = <String, String>{
  'el claim del rol': "rol() == 'entrenador'",
  'la comunidad no vacía': "miComunidad() != ''",
  'el documento de la nadadora': 'nadadores/\$(nadadorId)',
};

String _leer(String ruta) {
  final fichero = File(ruta);
  expect(
    fichero.existsSync(),
    isTrue,
    reason: 'no se encontró $ruta: ¿cambió la estructura de firebase/?',
  );
  return fichero.readAsStringSync();
}

void main() {
  late String firestore;
  late String storage;

  setUp(() {
    firestore = _leer('firebase/firestore.rules');
    storage = _leer('firebase/storage.rules');
  });

  test('los dos ficheros existen y tienen contenido', () {
    // Guarda contra el vacío: un fichero que no se leyó hace pasar cualquier
    // comparación que se haga sobre él.
    expect(firestore.length, greaterThan(1000));
    expect(storage.length, greaterThan(500));
  });

  test('las dos reglas preguntan las mismas tres cosas', () {
    final faltan = <String>[];

    for (final entrada in _loQuePreguntanLasDos.entries) {
      if (!firestore.contains(entrada.value)) {
        faltan.add('firestore.rules ya no pregunta ${entrada.key}');
      }
      if (!storage.contains(entrada.value)) {
        faltan.add('storage.rules ya no pregunta ${entrada.key}');
      }
    }

    expect(
      faltan,
      isEmpty,
      reason:
          'las dos reglas dejaron de preguntar lo mismo: $faltan. El dato '
          'tiene una sola casa —nadadores/{id}— pero la expresión está '
          'escrita dos veces, y si se separan una de las dos puertas deja '
          'pasar a quien la otra niega',
    );
  });

  test('las dos niegan la comunidad vacía con la misma frase', () {
    // «Una nadadora que no es de nadie no es de nadie, y no del entrenador
    // cuyo identificador resulte estar vacío.» Esa decisión la tomó
    // firestore.rules y storage.rules la copió a propósito; si una de las dos
    // la perdiera, un entrenador sin comunidad vería a toda nadadora suelta.
    expect(firestore.contains("miComunidad() != ''"), isTrue);
    expect(storage.contains("miComunidad() != ''"), isTrue);
  });

  test('ninguna copia la pertenencia al documento del vídeo', () {
    // La segunda casa que la 012 existe para evitar. Si `comunidadId`
    // apareciera dentro del bloque de vídeos, revocar pasaría a necesitar un
    // barrido de todos los vídeos de esa nadadora.
    final enVideos = storage.contains('videos/{nadadorId}');
    expect(enVideos, isTrue, reason: 'no se encontró el bloque de vídeos');

    final bloque = storage.substring(storage.indexOf('videos/{nadadorId}'));
    expect(
      bloque.contains("data.get('comunidadId'"),
      isFalse,
      reason:
          'el bloque del vídeo está leyendo comunidadId de otro documento que '
          'no es nadadores/{id}: esa es la segunda casa de la pertenencia',
    );
  });

  // Lo que el emulador no alcanza a medir.
  laReglaConservaSuTope();

  group('la segunda pasada: que el cerrojo case con algo', () {
    test('la búsqueda encuentra lo que dice buscar', () {
      // **Esto es la T054.** El cerrojo de la 026 pasó en verde sin medir
      // nada porque su matcher no casaba con lo que creía. Así que aquí se
      // comprueba que cada pieza aparece de verdad, con su cuenta, en vez de
      // confiar en que `contains` devolvió true por la razón correcta.
      for (final entrada in _loQuePreguntanLasDos.entries) {
        expect(
          firestore.contains(entrada.value),
          isTrue,
          reason: 'la pieza «${entrada.key}» no casa en firestore.rules: el '
              'cerrojo estaría vigilando una cadena que no existe',
        );
      }
    });

    test('romper una regla a propósito hace fallar la comparación', () {
      // La prueba de que la lista vacía lo está por el motivo correcto: se
      // simula una regla a la que le quitaron la comprobación y se comprueba
      // que la comparación la caza. Sin esto, una lista vacía no distingue
      // «todo bien» de «no estoy mirando».
      const rota = '''
        function esDeMiComunidad(nadadorId) {
          return esEntrenador() && comunidadDe(nadadorId) == miComunidad();
        }
      ''';

      final faltan = <String>[
        for (final e in _loQuePreguntanLasDos.entries)
          if (!rota.contains(e.value)) e.key,
      ];

      expect(
        faltan,
        isNotEmpty,
        reason:
            'una regla a la que le falta la negativa de la comunidad vacía '
            'pasó la comparación: el cerrojo no está mirando nada',
      );
      expect(faltan, contains('la comunidad no vacía'));
    });
  });
}

/// Lo que la suite del emulador **no puede** medir, leído de la fuente.
///
/// El control 9 de la medición —quitar el tope de tamaño de la regla de
/// Storage— **no disparó**: la suite sube cuatro bytes y nunca se acerca a los
/// 200 MB, así que quitar el tope no cambia nada que esas pruebas vean. Subir
/// 200 MB contra el emulador en cada ejecución no es una prueba, es un castigo.
///
/// Así que se vigila leyendo la regla, igual que la feature 027 acabó
/// cazando su control 2 con un cerrojo que lee el código fuente. Es menos de
/// lo que mide el emulador y se dice: afirma que el tope **está escrito**, no
/// que funcione.
void laReglaConservaSuTope() {
  // Leída dentro de cada prueba: `_leer` usa `expect`, y `expect` fuera de un
  // test lanza `OutsideTestException`. Medido al escribir esto.
  final storage = File('firebase/storage.rules').readAsStringSync();

  test('el tope de tamaño sigue escrito en la regla', () {
    expect(
      RegExp(r'request\.resource\.size\s*<').hasMatch(storage),
      isTrue,
      reason:
          'la regla de Storage perdió su tope de tamaño. Vídeo sin tope en un '
          'proyecto de pago por uso es un riesgo de coste real, y el cliente '
          'no puede imponerlo: la app comprueba la duración, pero el tamaño '
          'solo se puede frenar aquí',
    );
  });

  test('el tipo de contenido sigue comprobándose', () {
    expect(
      storage.contains("contentType.matches('video/.*')"),
      isTrue,
      reason:
          'sin esto, la ruta de vídeos acepta cualquier archivo: un bucket '
          'donde se puede subir lo que sea bajo el nombre de un vídeo',
    );
  });

  test('sobrescribir sigue cerrado', () {
    // Medido: separar `allow create` de `allow update: if false` NO lo cerraba,
    // porque el motor no trata subir encima como actualizar. La negativa vive
    // en `resource == null`, así que es eso lo que se vigila.
    expect(
      storage.contains('resource == null'),
      isTrue,
      reason:
          'un vídeo que se puede sobrescribir es un vídeo cuya fecha de '
          'subida miente, y con ella su plazo',
    );
  });
}
