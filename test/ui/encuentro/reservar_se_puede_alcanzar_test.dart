/// **El cerrojo de alcanzabilidad** (T018, T022).
///
/// Seis pruebas de comportamiento pasan igual con un control construido y sin
/// enchufar: eso es lo que pasó en la 019 y lo que la 020 midió. Este cerrojo
/// recorre `lib/` y exige que las dos pantallas se CONSTRUYAN, no que estén
/// importadas: un import no pinta nada.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _leerLib() {
  final fuentes = <String, String>{};
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is File && f.path.endsWith('.dart')) {
      fuentes[f.path] = f.readAsStringSync();
    }
  }
  return fuentes;
}

void main() {
  group('las dos pantallas del encuentro se alcanzan', () {
    test('la de ella se construye fuera de su propio archivo', () {
      final fuentes = _leerLib();
      expect(fuentes.length, greaterThan(100));

      final quienLaConstruye = fuentes.entries
          .where(
            (e) =>
                e.value.contains('ReservarUnEncuentro(') &&
                !e.value.contains('class ReservarUnEncuentro'),
          )
          .map((e) => e.key)
          .toList();

      expect(
        quienLaConstruye,
        isNotEmpty,
        reason:
            'la pantalla donde ella reserva no la construye nadie: estaría '
            'escrita, probada y fuera del alcance de cualquier familia',
      );
    });

    test('la de él se construye fuera de su propio archivo', () {
      final fuentes = _leerLib();
      expect(fuentes.length, greaterThan(100));

      final quienLaConstruye = fuentes.entries
          .where(
            (e) =>
                e.value.contains('PlazasDelEntrenador(') &&
                !e.value.contains('class PlazasDelEntrenador'),
          )
          .map((e) => e.key)
          .toList();

      expect(
        quienLaConstruye,
        isNotEmpty,
        reason:
            'sin la pantalla de él no hay plazas que ofrecer, así que la de '
            'ella se queda vacía para siempre',
      );
    });

    test('los dos adaptadores se construyen', () {
      final fuentes = _leerLib();
      expect(fuentes.length, greaterThan(100));

      for (final cual in [
        'EncuentrosEnFirestore',
        'EncuentrosGastadosEnFirestore',
      ]) {
        final quienLoConstruye = fuentes.entries
            .where(
              (e) =>
                  e.value.contains('$cual(') && !e.value.contains('class $cual'),
            )
            .map((e) => e.key)
            .toList();
        expect(
          quienLoConstruye,
          isNotEmpty,
          reason: '$cual no se construye en ningún sitio',
        );
      }
    });
  });
}
