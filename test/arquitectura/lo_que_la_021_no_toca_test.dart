/// Lo que esta feature hereda y **no toca** (T032).
///
/// No es ceremonia: la 020 descubrió que una feature puede darle una segunda
/// casa a un conteo sin que nada lo notara, y la 019b que una ruta añadida se
/// salta una puerta sin que nada lo notara. Esto vigila los cuatro sitios donde
/// la 021 habría podido hacer lo mismo.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _sinComentarios(String fuente) => fuente
    .split('\n')
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

void main() {
  group('las invariantes heredadas siguen donde estaban', () {
    test('I4: `vistoEn` lo sigue decidiendo la regla, con `in`', () {
      final reglas = File('firebase/firestore.rules').readAsStringSync();
      expect(
        reglas,
        contains("!('vistoEn' in resource.data)"),
        reason:
            'la 021 no toca la regla del vídeo; si desapareciera, el mismo '
            'vídeo podría contarse dos veces contra la cuota del mes',
      );
    });

    test('I8: el periodo del vídeo sigue saliendo de la SUBIDA', () {
      final fuente = File(
        'lib/dominio/suscripcion/cuota_del_mes.dart',
      ).readAsStringSync();
      expect(fuente, contains('periodoDeLaCuota'));
      expect(
        fuente,
        contains('ventanaDelPeriodo'),
        reason: 'la 021 reutiliza su FORMA y no la reescribe',
      );
    });

    test('I9: el conteo de vídeo sigue sin leer el bucket', () {
      final fuente = _sinComentarios(
        File(
          'lib/datos/suscripcion/meses_gastados.dart',
        ).readAsStringSync(),
      );
      expect(
        fuente,
        isNot(contains('FirebaseStorage')),
        reason: 'Firestore es la única autoridad sobre si un vídeo existe',
      );
    });

    test('el conteo de vídeo sigue teniendo UNA sola casa', () {
      // La 021 cuenta encuentros en su propia colección. Si alguien hubiera
      // metido los encuentros en `mesesGastados`, `contarMesesGastados`
      // contestaría dos preguntas distintas.
      final fuente = _sinComentarios(
        File(
          'lib/datos/encuentro/encuentros_gastados_en_firestore.dart',
        ).readAsStringSync(),
      );
      expect(
        fuente,
        isNot(contains("'mesesGastados'")),
        reason:
            'compartir la colección es la segunda casa que la 020 gastó una '
            'feature entera en quitar',
      );
    });

    test('FR-015 de la 020: el cupo no se comprueba al renovar', () {
      final funcion = File(
        'firebase/functions/src/suscripcion.ts',
      ).readAsStringSync();
      expect(
        funcion,
        contains('!renueva'),
        reason:
            'alcanzar un cupo no afecta a nadie ya suscrito, ni siquiera al '
            'renovar; la 021 no toca esa transacción',
      );
    });

    test('la 021 no añade ninguna dependencia', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final loQueNoVa in [
        'jitsi',
        'agora',
        'twilio',
        'zoom',
        'webrtc',
        'daily_flutter',
      ]) {
        expect(
          pubspec,
          isNot(contains(loQueNoVa)),
          reason:
              'la D1 hizo innecesaria la integración: el entrenador pega su '
              'propio enlace, uno por plaza, con cero dependencias y cero '
              'credenciales',
        );
      }
    });

    test('la 021 no añade ninguna función de servidor', () {
      final indice = File(
        'firebase/functions/src/index.ts',
      ).readAsStringSync();
      expect(
        indice,
        isNot(contains('ncuentro')),
        reason:
            'una función llegaría con credenciales de administrador, que NO '
            'pasan por las reglas: quitaría la protección en vez de sumarla',
      );
    });
  });
}
