/// **La compuerta de la 020.**
///
/// Esta feature *añade*, así que no hay defecto que reproducir. La compuerta
/// afirma entonces algo sobre el sistema **tal y como está**, dentro de código
/// que ya existe, y falla sobre su propia afirmación. Una prueba que falla
/// porque le falta un fichero no mide nada: es un error de compilación
/// disfrazado de prueba, y la 027 ya lo pagó una vez.
///
/// Lo que afirma: **los límites del nivel gratuito salen de un solo sitio**,
/// como exige el principio VI de la constitución.
///
/// ## La predicción, escrita antes de correrla
///
/// Hoy no salen de un solo sitio. La 013 los declaró donde le hacían falta:
///
/// - `estructurasQueHacenFalta` en `lib/dominio/demostracion/catalogo_de_demostracion.dart`
/// - `diasDeUnMesDeDemostracion` en `lib/dominio/demostracion/mes_de_demostracion.dart`
/// - `diasDeAvisoAntesDeVencer` en el mismo archivo
///
/// Así que **se predice que falla encontrando DOS archivos donde afirma uno**,
/// con tres declaraciones repartidas entre ellos.
///
/// `tasks.md` T007 predijo *tres* archivos. Son dos, y la diferencia importa:
/// `armar_el_mes.dart` declara `microciclosDeUnMes`, pero lo **deriva** de la
/// longitud del mes en vez de escribir un número. Una derivación no es una
/// segunda casa de un hecho —solo tiene sentido si la primera existe— y esta
/// prueba no la cuenta como tal a propósito. Queda anotado en `research.md`
/// porque una predicción corregida por la medición es justo lo que la
/// medición es para.
///
/// Si esta prueba **pasara** antes del cambio, los límites no estarían donde
/// el Finding 2 del research dice: habría que parar, averiguar dónde están y
/// escribirlo antes de tocar producción.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Los nombres de los límites del nivel gratuito.
///
/// Una lista de *nombres*, no de valores: no es una segunda fuente de verdad
/// de cuánto da el nivel gratuito, sino de qué constantes son suyas.
const limitesDelGratuito = <String>[
  'estructurasQueHacenFalta',
  'diasDeUnMesDeDemostracion',
  'diasDeAvisoAntesDeVencer',
];

void main() {
  test('los límites del nivel gratuito se declaran en un solo archivo', () {
    final archivos = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    // **Guarda anti-vacío.** Una prueba que recorre cero archivos encuentra
    // cero declaraciones y pasa diciendo que todo está en su sitio. Es la
    // forma que la 019 usó en sus cerrojos y la razón por la que aquí va
    // primero: si esto falla, lo roto es la prueba y no el código.
    expect(
      archivos.length,
      greaterThan(100),
      reason: 'la prueba no está leyendo lib/: no mide nada',
    );

    // Dónde se declara cada límite con un número escrito. Una derivación
    // —`= otraConstante ~/ 7`— no cuenta: no es una segunda casa del hecho.
    final declaraciones = <String, List<String>>{};
    for (final archivo in archivos) {
      final fuente = archivo.readAsStringSync();
      for (final limite in limitesDelGratuito) {
        final declara = RegExp(
          'const\\s+int\\s+$limite\\s*=\\s*[0-9]+\\s*;',
        ).hasMatch(fuente);
        if (declara) {
          declaraciones
              .putIfAbsent(limite, () => <String>[])
              .add(archivo.path.replaceAll(r'\', '/'));
        }
      }
    }

    // Que cada límite se declare en alguna parte. Sin esto, borrar los tres
    // de golpe haría pasar la prueba.
    for (final limite in limitesDelGratuito) {
      expect(
        declaraciones[limite],
        isNotNull,
        reason: '$limite no se declara en ninguna parte de lib/',
      );
    }

    final casas = declaraciones.values.expand((d) => d).toSet();
    expect(
      casas,
      hasLength(1),
      reason:
          'los límites del nivel gratuito viven en ${casas.length} archivos '
          '(${(casas.toList()..sort()).join(', ')}); la constitución exige '
          'una sola fuente de verdad',
    );
  });
}
