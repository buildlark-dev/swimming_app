/// **La segunda tabla de cuatro celdas**: quién pregunta × de quién es el vídeo.
///
/// Las celdas cruzadas son las que demuestran que el filtro y el predicado hacen
/// trabajos distintos. El filtro de la consulta decide QUÉ se pide; el predicado
/// de la regla decide SI se puede. Una prueba que solo moviera un eje pasaría sin
/// medir nada, que es la trampa que dejó hueca la T038 de la 025, la compuerta de
/// la 026 en su primer intento y el control 10 de la 027.
///
/// El adaptador necesita canales de plataforma y no corre aquí, así que el eje
/// del filtro se comprueba **leyendo su fuente** —el precedente del proyecto— y
/// el eje del predicado lo prueban las reglas en `firebase/test/`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('el filtro de la consulta, leído en su fuente', () {
    String laFuente() => File(
      'lib/datos/video/los_videos_en_firestore.dart',
    ).readAsStringSync();

    test('la consulta lleva SIEMPRE el identificador de ella', () {
      final fuente = laFuente();
      expect(fuente.length, greaterThan(500), reason: 'no se leyó la fuente');

      // **La regla de la 019: una consulta se demuestra por sus filtros.**
      expect(
        fuente.contains("where('nadadorId', isEqualTo: nadadorId)"),
        isTrue,
        reason: 'sin el filtro, la petición pide la colección entera y la '
            'regla la niega del todo: una regla no filtra, decide',
      );
    });

    test('el identificador NO es opcional en el puerto', () {
      final puerto = File(
        'lib/dominio/video/los_videos_de.dart',
      ).readAsStringSync();

      expect(
        puerto.contains('Future<List<VideoQueSePuedeVer>> deElla(String nadadorId)'),
        isTrue,
        reason: 'un método que devolviera «los vídeos» y confiara en la regla '
            'sería una consulta que pide más de lo que puede leer',
      );
      // Y no hay una segunda puerta sin filtro por la que colarse.
      expect(
        puerto.contains('todos(') || puerto.contains('Todos('),
        isFalse,
        reason: 'una lectura sin filtro sería la segunda ruta que I15 prohíbe',
      );
    });

    test('un vídeo vencido NO se le pide al bucket', () {
      final fuente = laFuente();

      expect(
        fuente.contains('if (video.terminaEn.isBefore(DateTime.now())) '
            'return null;'),
        isTrue,
        reason: 'pedir la URL de un vídeo vencido sería pedir la imagen de una '
            'menor que el producto ya dijo que no guarda',
      );
      // Y el orden importa: la comprobación del plazo va ANTES de pedirla.
      final dondePlazo = fuente.indexOf('terminaEn.isBefore');
      final dondeUrl = fuente.indexOf('getDownloadURL()');
      expect(dondePlazo, greaterThan(0));
      expect(dondeUrl, greaterThan(dondePlazo));
    });

    test('la hora de «visto» la pone el SERVIDOR, no el dispositivo', () {
      final fuente = laFuente();

      expect(
        fuente.contains("'vistoEn': FieldValue.serverTimestamp()"),
        isTrue,
        reason: 'la hora de un reloj adelantado marcaría como visto algo del '
            'futuro',
      );
      // Y no se escribe nada más en esa misma llamada: la regla exige que
      // `vistoEn` sea el único campo que cambia.
      final desde = fuente.indexOf('Future<void> marcarComoVisto(');
      final cuerpo = fuente.substring(desde, fuente.indexOf('\n  static', desde));
      expect(
        cuerpo.contains('nadadorId') || cuerpo.contains('terminaEn'),
        isFalse,
        reason: 'la regla comprueba que vistoEn es el único campo que cambia, '
            'así que mandar otro hace fallar la escritura entera',
      );
    });

    test('la URL NO vive dentro de la entidad', () {
      final puerto = File(
        'lib/dominio/video/los_videos_de.dart',
      ).readAsStringSync();
      final entidad = File('lib/dominio/video/video.dart').readAsStringSync();

      // Va aparte porque no es del vídeo: es un permiso temporal que caduca.
      expect(puerto.contains('class VideoQueSePuedeVer'), isTrue);
      // **Se miran DECLARACIONES DE CAMPO, no la palabra.** La primera versión
      // de esta prueba buscaba «donde» en todo el archivo y cazaba un
      // comentario que dice «ruta donde vivir»: una afirmación que falla sobre
      // prosa no vigila el código.
      final campos = entidad
          .split('\n')
          .where((l) => l.trimLeft().startsWith('final '))
          .join('\n');
      expect(campos, isNotEmpty, reason: 'no se vieron campos de la entidad');
      expect(
        campos.contains('donde') || campos.toLowerCase().contains('url'),
        isFalse,
        reason: 'una URL guardada en la entidad invita a persistirla, y una '
            'URL persistida es una puerta abierta a la imagen de una menor '
            'mucho después de que la regla haya dicho que no',
      );
    });
  });
}
