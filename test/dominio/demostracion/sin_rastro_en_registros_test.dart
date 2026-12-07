/// Nada de ella aparece en un registro de diagnóstico (FR-028).
///
/// **Es la regla del principio V que más fácil se rompe sin querer.** Nadie
/// decide filtrar el nombre de una nadadora: alguien pone un `print` para ver
/// por qué una lectura falla, lo deja puesto, y ese `print` lleva el objeto
/// entero. La frase de la constitución es «ni nombres, ni marcas, ni vídeos, ni
/// identificadores», y el sitio donde se incumple es siempre el mismo.
///
/// Esta feature añade dos caminos nuevos por los que su nombre y su categoría
/// pasan —el catálogo y el mes— más una operación del servidor. Así que se leen
/// los tres y se exige que no haya ni una línea de diagnóstico.
///
/// ## Y los mensajes de error cuentan
///
/// Un `FalloDeDatos` no es un registro de diagnóstico, pero acaba en pantalla y
/// puede acabar en un informe. Los de esta feature llevan **el identificador y
/// nada más**: `n-ana` no dice quién es nadie, y `Ana María Restrepo` sí.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Los archivos que esta feature añadió o tocó, y por los que pasan sus
  /// datos. Escritos a mano **a propósito**: una lista derivada de un `glob`
  /// crecería sola y nadie se daría cuenta el día que dejara de cubrir algo.
  const susArchivos = <String>[
    'lib/dominio/demostracion/armar_el_mes.dart',
    'lib/dominio/demostracion/catalogo_de_demostracion.dart',
    'lib/dominio/demostracion/estructura_de_demostracion.dart',
    'lib/dominio/demostracion/mes_de_demostracion.dart',
    'lib/dominio/demostracion/que_toca_hoy.dart',
    'lib/datos/demostracion/con_plazo.dart',
    'lib/datos/demostracion/con_puerta.dart',
    'lib/datos/firestore/demostracion_firestore.dart',
    'lib/datos/local/demostracion_local.dart',
    'lib/ui/nadador/elegir_el_mes.dart',
    'lib/ui/nadador/aviso_del_mes.dart',
    'lib/ui/nadador/resultado_de_elegir.dart',
    'lib/ui/generacion/catalogo_de_demostracion.dart',
  ];

  String leer(String ruta) {
    final archivo = File(ruta);
    expect(
      archivo.existsSync(),
      isTrue,
      reason: 'no se encontró $ruta; si se renombró, hay que renombrarlo aquí',
    );
    return archivo.readAsStringSync().replaceAll('\r\n', '\n');
  }

  /// Sin comentarios: explicar por qué algo no está es parte de que no esté, y
  /// este proyecto ya perdió un cerrojo justo por eso.
  List<String> codigoDe(String ruta) => leer(
    ruta,
  ).split('\n').where((linea) => !linea.trimLeft().startsWith('//')).toList();

  test('CONTROL: se leen los trece archivos de la feature', () {
    // Sin esto, el archivo entero pasaría contra una lista vacía o contra
    // rutas que ya no existen.
    expect(susArchivos, hasLength(13));
    for (final ruta in susArchivos) {
      expect(codigoDe(ruta), isNotEmpty, reason: '$ruta salió vacío');
    }
  });

  test('ni una línea de diagnóstico en ningún archivo de la demostración', () {
    final hallazgos = <String>[];

    for (final ruta in susArchivos) {
      final lineas = codigoDe(ruta);

      for (var i = 0; i < lineas.length; i++) {
        for (final prohibido in [
          'print(',
          'debugPrint(',
          'developer.log(',
          'stdout.write',
          'FirebaseAnalytics',
          'logEvent(',
          'setUserId(',
          'recordError(',
        ]) {
          if (lineas[i].contains(prohibido)) {
            hallazgos.add('$ruta:${i + 1} -> ${lineas[i].trim()}');
          }
        }
      }
    }

    expect(
      hallazgos,
      isEmpty,
      reason:
          'algo de esta feature escribe en un registro de diagnóstico:\n'
          '${hallazgos.join('\n')}\n\n'
          'El principio V es explícito: ni nombres, ni marcas, ni vídeos, ni '
          'identificadores en registros ni en analítica.',
    );
  });

  test('CONTROL: el cerrojo caza lo que busca', () {
    // Así se vería el defecto, y así se ve que la lista lo encuentra.
    const comoSeVeria = "    print('no se pudo leer el mes de \$nadador');";
    expect(
      ['print(', 'debugPrint(', 'logEvent('].any(comoSeVeria.contains),
      isTrue,
    );
  });

  test('y el servidor tampoco registra nada de ella', () {
    // La octava operación es la única parte de esta feature con permisos de
    // administrador, y la única que corre en un sitio con registros que alguien
    // conserva.
    final fuente = File(
      'firebase/functions/src/demostracion.ts',
    ).readAsStringSync();

    expect(fuente, contains('confirmarEstructura'));
    for (final prohibido in [
      'console.log',
      'console.error',
      'console.warn',
      'logger.',
    ]) {
      expect(
        fuente,
        isNot(contains(prohibido)),
        reason: 'el servidor registra algo: «$prohibido»',
      );
    }
  });

  group('y los mensajes de error llevan identificadores, no personas', () {
    test('ni el nombre de la nadadora ni el del entrenador', () {
      // Lo que sí llevan: `n-ana`, que no dice quién es nadie. El nombre del
      // entrenador se **muestra** a propósito (FR-009a) y eso no es un
      // registro de diagnóstico: por eso se busca en los mensajes de fallo y
      // no en la pantalla.
      for (final ruta in [
        'lib/datos/firestore/demostracion_firestore.dart',
        'lib/datos/local/demostracion_local.dart',
        'lib/datos/demostracion/con_plazo.dart',
        'lib/datos/demostracion/con_puerta.dart',
      ]) {
        final codigo = codigoDe(ruta).join('\n');

        for (final prohibido in [
          '.nombre',
          'nadador.nombre',
          'confirmadaPor',
        ]) {
          expect(
            codigo,
            isNot(contains('FalloDeDatos(\'$prohibido')),
            reason: '$ruta mete «$prohibido» en un mensaje de fallo',
          );
        }
      }
    });

    test('el mensaje del catálogo roto nombra el documento y nada más', () {
      // El caso concreto: una estructura ilegible se dice con su
      // identificador. Decir «la de Sebastián Gallón» no ayudaría a nadie y
      // metería un nombre en un mensaje que puede acabar en un informe.
      final codigo = codigoDe(
        'lib/datos/firestore/demostracion_firestore.dart',
      ).join('\n');

      expect(codigo, contains(r'(${documento.id})'));
      expect(codigo, isNot(contains(r'${estructura.confirmadaPor}')));
    });
  });
}
