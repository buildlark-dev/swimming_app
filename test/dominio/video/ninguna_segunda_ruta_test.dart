/// **Que no pueda EXISTIR una segunda ruta de subida** (invariante I15).
///
/// La ley 1581 pesa aquí más que en ninguna otra parte del producto: un vídeo es
/// la imagen de una menor. Así que lo que hay que proteger no es que la puerta
/// del consentimiento se compruebe —eso ya lo prueban las unidades—, sino que no
/// aparezca dentro de seis meses una segunda ruta que no pase por ella, escrita
/// por alguien que no sepa por qué está la puerta.
///
/// **Y eso se demuestra RECORRIENDO LA FUENTE.** Ejercitar el único camino que
/// alguien se acordó de probar no dice nada sobre los caminos que nadie probó.
/// Quitar la comprobación de `guardarElVideo` haría caer sus unidades
/// ruidosamente, pero una segunda ruta añadida al lado no la notaría nadie.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ninguna ruta de subida se salta el consentimiento', () {
    test('subir bytes solo se llama desde un sitio, y pasa la puerta', () {
      final todo = <String, String>{};
      for (final a in Directory('lib').listSync(recursive: true)) {
        if (a is File && a.path.endsWith('.dart')) {
          todo[a.path] = a.readAsStringSync();
        }
      }
      expect(todo.length, greaterThan(100), reason: 'no se leyó casi nada');

      // Quién manda bytes al bucket. Su declaración vive en el puerto y su
      // implementación en el adaptador; cualquier LLAMADA fuera de
      // `guardarElVideo` es una segunda ruta.
      final llamantes = todo.entries
          .where((e) => e.value.contains('subirLosBytes('))
          .map((e) => e.key.replaceAll(r'\', '/'))
          .toList();

      expect(
        llamantes,
        isNotEmpty,
        reason: 'nadie sube bytes: o se renombró el método, y entonces este '
            'cerrojo ya no vigila nada',
      );

      const losQuePueden = {
        // El puerto lo declara.
        'lib/dominio/video/guardar_un_video.dart',
        // El adaptador lo implementa.
        'lib/datos/video/video_en_storage.dart',
      };

      for (final donde in llamantes) {
        expect(
          losQuePueden.contains(donde),
          isTrue,
          reason: 'ALGUIEN MÁS MANDA BYTES AL BUCKET: «$donde». Si es una ruta '
              'de subida nueva, tiene que pasar por guardarElVideo, que es '
              'donde vive la puerta del consentimiento. Una familia no puede '
              'enterarse de que grabaron a su hija por una ruta que nadie '
              'recordó comprobar (I15, Ley 1581)',
        );
      }
    });

    test('la puerta del consentimiento es lo PRIMERO que mira el caso de uso',
        () {
      final fuente = File(
        'lib/dominio/video/guardar_un_video.dart',
      ).readAsStringSync();

      final desde = fuente.indexOf('Future<ResultadoDeGuardar> guardarElVideo(');
      expect(desde, greaterThan(0), reason: 'no se encontró el caso de uso');

      final dondeConsentimiento = fuente.indexOf('suFamiliaLoAutorizo', desde);
      final dondeBytes = fuente.indexOf('subirLosBytes(', desde);
      final dondeCuota = fuente.indexOf('SinCuotaEsteMes', desde);

      expect(dondeConsentimiento, greaterThan(0));
      expect(dondeBytes, greaterThan(0));

      // **Antes de mandar un byte**, que es la razón escrita en la 019: una
      // negativa después de subir es una espera larga en una conexión de
      // teléfono que acaba en un no.
      expect(
        dondeConsentimiento,
        lessThan(dondeBytes),
        reason: 'el consentimiento se comprueba después de subir, así que la '
            'imagen de una menor ya estaría en el bucket cuando se decide que '
            'no se podía',
      );

      // Y antes que la cuota, que es lo que hace que quien no tiene ninguno de
      // los dos oiga hablar del consentimiento y no del mes gastado.
      expect(
        dondeConsentimiento,
        lessThan(dondeCuota),
        reason: 'si la cuota va primero, a una familia que nunca autorizó se '
            'le diría que el mes está gastado, lo que implica que autorizó',
      );
    });

    test('solo una pantalla construye el caso de uso del dominio', () {
      // Un segundo orquestador sería otra forma de la misma segunda ruta:
      // mismas puertas copiadas, y la copia que se olvida de una.
      final enDominio = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .map((f) => f.readAsStringSync())
          .where((f) => f.contains('guardarElVideo('))
          .length;

      expect(
        enDominio,
        2,
        reason: 'se esperaban dos: donde se declara y el único sitio que lo '
            'compone. Un tercero es un segundo orquestador, y la copia de un '
            'orden de puertas es la copia que se olvida de una',
      );
    });
  });
}
