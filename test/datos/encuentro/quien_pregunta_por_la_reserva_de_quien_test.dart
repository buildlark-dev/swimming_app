/// **La segunda tabla de cuatro celdas** (T025): quién pregunta × de quién es la
/// reserva.
///
/// Las celdas cruzadas son las que demuestran que **el filtro de la consulta y
/// el predicado de la regla hacen trabajos distintos**: el filtro decide QUÉ se
/// pide, la regla decide SI se puede. Una regla no filtra, niega.
///
/// Esta parte mira el lado del cliente —que la consulta lleve su filtro—; la
/// negativa de la regla la mide `firebase/test/reglas_encuentro_firestore.test.js`,
/// porque `cloud_firestore` necesita canales de plataforma y no corre bajo
/// `flutter test`. **Leer la fuente es el precedente del proyecto** para lo que
/// no se puede ejecutar aquí.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('quién pregunta por la reserva de quién', () {
    test('el conteo filtra SIEMPRE por nadadorId', () {
      final fuente = File(
        'lib/datos/encuentro/encuentros_gastados_en_firestore.dart',
      ).readAsStringSync();

      expect(
        fuente,
        contains("where('nadadorId', isEqualTo: nadadorId)"),
        reason:
            'sin el filtro, el conteo de una nadadora sumaría los encuentros '
            'de toda la comunidad y le diría que su mes está gastado',
      );
    });

    test('el conteo filtra por el mes de la PLAZA y no por el sello', () {
      final fuente = File(
        'lib/datos/encuentro/encuentros_gastados_en_firestore.dart',
      ).readAsStringSync();

      // Las dos mitades de la ventana, sobre el campo correcto.
      expect(fuente, contains("'mesDelEncuentro',"));
      expect(fuente, contains("where('mesDelEncuentro', isLessThan:"));

      // **Y el sello del servidor NO es lo que se cuenta.** Esto es lo que se
      // corrigió al construirlo: filtrar por `gastadoEn` hacía que una reserva
      // hecha en noviembre para una plaza de diciembre cayera en noviembre.
      final lineasDeConsulta = fuente
          .split('\n')
          .where((l) => l.trimLeft().startsWith('.where('))
          .join('\n');
      expect(
        lineasDeConsulta,
        isNot(contains('gastadoEn')),
        reason:
            'el sello del servidor dice CUÁNDO se apuntó, no QUÉ MES gasta',
      );
    });

    test('la consulta de plazas no filtra por nadadora, y eso es correcto', () {
      final fuente = File(
        'lib/datos/encuentro/encuentros_en_firestore.dart',
      ).readAsStringSync();

      // Una plaza libre tiene que verla cualquiera: es lo que se elige.
      final lineasDeConsulta = fuente
          .split('\n')
          .where((l) => l.trimLeft().startsWith('.where('))
          .join('\n');
      expect(
        lineasDeConsulta,
        isNot(contains('nadadorId')),
        reason:
            'filtrar las plazas por nadadora le escondería las libres, que '
            'son justo las que tiene que poder elegir',
      );
    });

    test('quién puede leer qué lo decide la REGLA, y está escrito', () {
      final reglas = File('firebase/firestore.rules').readAsStringSync();

      // La regla del apunte niega a quien no es ni ella ni su entrenador.
      final seccion = reglas.substring(
        reglas.indexOf('match /encuentrosGastados/'),
      );
      expect(
        seccion,
        contains('resource.data.nadadorId == request.auth.uid'),
        reason: 'ella lee los suyos',
      );
      expect(
        seccion,
        contains('esDeMiComunidad(resource.data.nadadorId)'),
        reason:
            'y su entrenador los de su comunidad, con la misma pregunta que '
            'usan las otras seis colecciones',
      );
    });

    test('el adaptador NO usa runTransaction ni habla con una función', () {
      // **Se miran solo las líneas de CÓDIGO, no la prosa.**
      //
      // La primera versión de esta prueba fallaba sobre su propio comentario:
      // el adaptador explica por qué NO usa `runTransaction`, asi que la
      // palabra está en el archivo. Es el mismo mordisco que la 019b se llevó
      // con una prueba que cazaba «ruta donde vivir» buscando «donde». Una
      // afirmación sobre la fuente que no excluye los comentarios mide los
      // comentarios.
      final fuente = File(
        'lib/datos/encuentro/encuentros_en_firestore.dart',
      ).readAsStringSync()
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('//'))
          .where((l) => !l.trimLeft().startsWith('///'))
          .join('\n');

      expect(
        fuente,
        isNot(contains('runTransaction')),
        reason:
            'la regla hace cumplir la invariante lea o no lea el cliente '
            'primero; este proyecto no ha usado una transacción de cliente '
            'nunca y esta feature no la estrena',
      );
      expect(
        fuente,
        isNot(contains('httpsCallable')),
        reason:
            'una función llegaría con credenciales de administrador, que no '
            'pasan por las reglas: quitaría la protección en vez de sumarla',
      );
    });
  });
}
