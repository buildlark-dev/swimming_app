/// FR-011 — el plan de demostración **no entra en `planes/`**.
///
/// ## Por qué esto se lee en la fuente y no se ejecuta
///
/// Es un requisito **estructural**, y ninguna prueba de comportamiento lo
/// distingue de su contrario: un mes guardado en `planes/` se compondría igual,
/// se leería igual y pasaría todas las demás pruebas de la feature 027. La
/// feature 026 aprendió esto hace cuatro días por las malas —sustituyó una regla
/// compartida por una copia local y **pasaron las 2328 pruebas**—, y la
/// respuesta honesta no fue aflojar el control sino escribir el cerrojo que
/// faltaba. Este es el equivalente, modelado sobre el suyo, sobre la frontera
/// del dominio de la feature 001 y sobre el de la 005.
///
/// ## Qué está en juego
///
/// El mes vive en colecciones propias —`mesesDeDemostracion` con su subcolección
/// de sesiones— y **su identificador de plan es el de la nadadora**, a propósito:
/// no hay documento en `planes/` que le corresponda, el del mes es el suyo, así
/// que el del plan también. Toda la feature 027 cuelga de ese hecho: es lo que
/// permite al resumen del entrenador distinguir un plan que él escribió de un
/// mes que no, y lo que le dice a su pantalla de dónde salió una molestia.
///
/// Meterlo en `planes/` haría dos cosas a la vez: le daría al mes el estado y
/// las reglas de un plan firmado, que nadie firmó, y rompería la señal en la
/// que se apoyan FR-001 y FR-004.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String leer(String ruta) {
    final archivo = File(ruta);
    expect(
      archivo.existsSync(),
      isTrue,
      reason: 'no se encontró $ruta; ¿cambió la estructura?',
    );
    return archivo.readAsStringSync().replaceAll('\r\n', '\n');
  }

  /// Un fuente sin sus comentarios.
  ///
  /// **Hace falta de verdad**: este archivo y los que vigila explican en prosa
  /// por qué el mes *no* va en `planes/`, así que buscar la palabra sobre el
  /// texto crudo cazaría precisamente las explicaciones de que no está. Es la
  /// misma precaución que el cerrojo de la feature 013 tomó, y por la misma
  /// razón.
  String soloCodigo(String fuente) => fuente
      .split('\n')
      .where((linea) {
        final limpia = linea.trimLeft();
        return !limpia.startsWith('//') && !limpia.startsWith('///');
      })
      .join('\n');

  group('el repositorio del mes no escribe en `planes`', () {
    const ruta = 'lib/datos/firestore/demostracion_firestore.dart';

    test('la prueba no pasa por vacía', () {
      final fuente = leer(ruta);
      expect(fuente.length, greaterThan(1000));
      expect(
        fuente,
        contains('coleccionMesesDemostracion'),
        reason: 'si el mes dejara de tener colección propia, esto no mediría',
      );
    });

    test('no nombra la colección de planes en ninguna forma', () {
      final codigo = soloCodigo(leer(ruta));

      for (final prohibido in ["collection('planes')", 'coleccionPlanes']) {
        expect(
          codigo.contains(prohibido),
          isFalse,
          reason:
              'el mes estaría escribiéndose donde viven los planes firmados: '
              'encontrado «$prohibido»',
        );
      }
    });

    test('y escribe donde le toca', () {
      final codigo = soloCodigo(leer(ruta));

      // La otra mitad: que no escriba en `planes` no vale de nada si no
      // escribe en ninguna parte.
      expect(codigo, contains('coleccionMesesDemostracion'));
      expect(codigo, contains('coleccionSesionesDemostracion'));
    });
  });

  group('el dominio del mes tampoco lo manda allí', () {
    test('ningún archivo de `lib/dominio/demostracion` nombra `planes`', () {
      final carpeta = Directory('lib/dominio/demostracion');
      expect(carpeta.existsSync(), isTrue, reason: '${carpeta.path} no está');

      final hallazgos = <String>[];
      var leidos = 0;

      for (final entrada in carpeta.listSync(recursive: true)) {
        if (entrada is! File || !entrada.path.endsWith('.dart')) continue;
        leidos++;

        final lineas = soloCodigo(
          entrada.readAsStringSync().replaceAll('\r\n', '\n'),
        ).split('\n');

        for (var i = 0; i < lineas.length; i++) {
          for (final prohibido in ["collection('planes')", 'coleccionPlanes']) {
            if (lineas[i].contains(prohibido)) {
              hallazgos.add('${entrada.path}:${i + 1} -> ${lineas[i].trim()}');
            }
          }
        }
      }

      // **Que se haya leído algo.** Un barrido sobre cero archivos encuentra
      // cero problemas, y eso no es una garantía: es una lista vacía.
      expect(leidos, greaterThan(4), reason: 'se leyeron $leidos: estaría vacía');

      expect(
        hallazgos,
        isEmpty,
        reason:
            'el mes de demostración se estaría guardando como un plan:\n'
            '${hallazgos.join('\n')}',
      );
    });
  });

  test('CONTROL: el cerrojo caza lo que busca', () {
    // Sin esto, la prueba de arriba pasaría con una lista mal escrita y nadie
    // se enteraría hasta que el mes ya estuviera en `planes/`.
    const comoSeVeria = "    _db.collection('planes').doc(nadadorId);";
    expect(
      ["collection('planes')", 'coleccionPlanes'].any(comoSeVeria.contains),
      isTrue,
    );

    // Y que `soloCodigo` no se lleve por delante el código de verdad.
    expect(soloCodigo('a();\n// collection(\'planes\')\nb();'), 'a();\nb();');
  });
}
