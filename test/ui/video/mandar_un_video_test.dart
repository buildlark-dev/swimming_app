/// Lo que ella ve al mandar un vídeo, y sobre todo lo que ve cuando NO se puede.
///
/// Las negativas son el grueso de esta pantalla a propósito: cinco de los siete
/// estados son un no, y cada uno dice una cosa distinta porque pasó una cosa
/// distinta.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/video/video.dart';
import 'package:natacion_app/ui/video/mandar_un_video.dart';

/// Las siete claves, para afirmarlas **juntas**: presencia de una con ausencia
/// de las otras seis.
const _todasLasClaves = <String>[
  'video-mandado',
  'video-sin-consentimiento',
  'video-sin-cuota-del-nivel',
  'video-sin-cuota-este-mes',
  'video-demasiado-largo',
  'video-sin-duracion-legible',
  'video-no-se-pudo-guardar',
];

/// Un guardado que salió bien. La entidad la construye su fábrica, que calcula
/// el final del plazo: no se arma a mano para no fijar aquí una fecha que el
/// dominio deriva.
ResultadoDeGuardar _seGuardo() => SeGuardoElVideo(
  Video(
    id: 'v1',
    nadadorId: 'u-ana',
    peticionId: 'p1',
    subidoEn: DateTime(2026, 12, 24),
  ),
  'videos/u-ana/v1',
);

Future<void> _montar(
  WidgetTester tester,
  Mandar alMandar, {
  Mandar? alRecuperar,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MandarUnVideo(
            alMandar: alMandar,
            alRecuperarLoPerdido: alRecuperar,
          ),
        ),
      ),
    ),
  );
}

/// Toca el botón y devuelve el texto de la única clave que apareció.
Future<String> _mandarYLeer(WidgetTester tester, String claveEsperada) async {
  await tester.tap(find.byKey(const Key('elegir-un-video')));
  await tester.pumpAndSettle();

  // **Las siete son mutuamente excluyentes y se afirman juntas.** Mirar solo la
  // que se espera dejaría pasar una pantalla que las enseña todas.
  for (final clave in _todasLasClaves) {
    expect(
      find.byKey(Key(clave)),
      clave == claveEsperada ? findsOneWidget : findsNothing,
      reason: clave == claveEsperada
          ? 'falta «$clave»'
          : 'sobra «$clave» junto a «$claveEsperada»',
    );
  }
  return tester.widget<Text>(find.byKey(Key(claveEsperada))).data!;
}

void main() {
  group('mandar un vídeo', () {
    testWidgets('el control existe antes de mirar nada más', (tester) async {
      await _montar(tester, () async => _seGuardo());

      // Lección de la 017: primero se afirma que existe lo que se va a mirar.
      expect(find.byKey(const Key('elegir-un-video')), findsOneWidget);

      // Y nada más: sin intentarlo todavía no hay nada que contar.
      for (final clave in _todasLasClaves) {
        expect(find.byKey(Key(clave)), findsNothing);
      }
    });

    testWidgets('cancelar el selector NO enseña nada', (tester) async {
      // Donde no hay nada que decir no hay marca. Cancelar no es un error.
      await _montar(tester, () async => null);
      await tester.tap(find.byKey(const Key('elegir-un-video')));
      await tester.pumpAndSettle();

      for (final clave in _todasLasClaves) {
        expect(
          find.byKey(Key(clave)),
          findsNothing,
          reason: 'cancelar sacó «$clave», y cambiar de idea no es nada que '
              'contarle',
        );
      }
    });

    testWidgets('en vuelo no se manda un segundo vídeo', (tester) async {
      final puerta = Completer<ResultadoDeGuardar?>();
      var veces = 0;
      await _montar(tester, () {
        veces += 1;
        return puerta.future;
      });

      final boton = find.byKey(const Key('elegir-un-video'));
      await tester.tap(boton);
      await tester.pump();

      expect(tester.widget<TextButton>(boton).onPressed, isNull);
      expect(veces, 1);

      puerta.complete(_seGuardo());
      await tester.pumpAndSettle();
    });

    testWidgets('sin consentimiento lo dice, y dice que no se subió nada', (
      tester,
    ) async {
      await _montar(tester, () async => const SinElAlcanceDeVideo());
      // Carácter a carácter: Flutter recorta en silencio, y lo que un recorte
      // se lleva primero es justo la mitad que dice que no se subió nada.
      expect(
        await _mandarYLeer(tester, 'video-sin-consentimiento'),
        'Su familia todavía no ha autorizado que se la grabe. No se ha subido '
        'nada. Hable con su entrenador para que se lo pida.',
      );
    });

    testWidgets('sin cuota del nivel no se le habla de un mes gastado', (
      tester,
    ) async {
      await _montar(tester, () async => const ElNivelNoIncluyeVideo());
      expect(
        await _mandarYLeer(tester, 'video-sin-cuota-del-nivel'),
        'Su nivel no incluye vídeo. No se ha subido nada.',
      );
    });

    testWidgets('con el mes gastado se le dice cuándo podrá', (tester) async {
      await _montar(
        tester,
        () async => SinCuotaEsteMes(DateTime(2027, 1, 23)),
      );
      expect(
        await _mandarYLeer(tester, 'video-sin-cuota-este-mes'),
        'Este mes ya gastó los vídeos de su nivel. No se ha subido nada. '
        'Podrá mandar otro a partir del 23/1/2027.',
      );
    });

    testWidgets('demasiado largo dice el tope en minutos', (tester) async {
      await _montar(tester, () async => const DemasiadoLargo(120));
      expect(
        await _mandarYLeer(tester, 'video-demasiado-largo'),
        'El vídeo dura más de 2 minutos. No se ha subido nada: recorte un '
        'trozo más corto y vuelva a intentarlo.',
      );
    });

    testWidgets('y una duración ilegible NO se disfraza de demasiado largo', (
      tester,
    ) async {
      // **El caso que esta feature existe para no confundir.** Un negativo
      // pasa la comparación de la puerta, así que sin este estado propio un
      // vídeo de longitud desconocida se habría subido entero; y decirle que
      // es largo cuando no se pudo medir es mentirle sobre su archivo.
      await _montar(tester, () async => const SinDuracionLegible());
      expect(
        await _mandarYLeer(tester, 'video-sin-duracion-legible'),
        'No se pudo leer cuánto dura ese archivo. No se ha subido nada: puede '
        'que no sea un vídeo, o que este teléfono no sepa leerlo.',
      );
    });

    testWidgets('un fallo técnico también dice que no se subió nada', (
      tester,
    ) async {
      await _montar(tester, () async => const NoSePudoGuardar());
      expect(
        await _mandarYLeer(tester, 'video-no-se-pudo-guardar'),
        'No se pudo subir el vídeo. No se ha subido nada. Inténtelo otra vez '
        'en un momento.',
      );
    });

    testWidgets('y al salir bien dice que él responderá en la piscina', (
      tester,
    ) async {
      // La D1 de la 019 sigue en pie: no hay canal de respuesta escrita.
      await _montar(tester, () async => _seGuardo());
      expect(
        await _mandarYLeer(tester, 'video-mandado'),
        'Vídeo mandado. Su entrenador lo verá y le responderá en la piscina.',
      );
    });

    testWidgets('un vídeo que Android se llevó por delante se recoge solo', (
      tester,
    ) async {
      // **El modo de fallo más silencioso de la feature.** Si nadie pregunta,
      // el resultado queda guardado y el vídeo se pierde sin un solo error,
      // sin una negativa y sin nada en los registros.
      var preguntado = 0;
      await _montar(
        tester,
        () async => null,
        alRecuperar: () async {
          preguntado += 1;
          return _seGuardo();
        },
      );
      await tester.pumpAndSettle();

      expect(
        preguntado,
        1,
        reason: 'nadie preguntó por lo perdido, así que un vídeo que Android '
            'se llevó por delante se pierde sin un solo error',
      );
      expect(find.byKey(const Key('video-mandado')), findsOneWidget);
    });

    testWidgets('y si no había nada perdido no se pinta nada', (tester) async {
      // Nulo es el caso normal, y el caso normal no dice nada.
      await _montar(tester, () async => null, alRecuperar: () async => null);
      await tester.pumpAndSettle();

      for (final clave in _todasLasClaves) {
        expect(find.byKey(Key(clave)), findsNothing);
      }
    });

    testWidgets('un intento nuevo borra el mensaje del anterior', (
      tester,
    ) async {
      // Un mensaje viejo junto a un intento nuevo se lee como si fuera de este.
      final cola = <ResultadoDeGuardar?>[
        const SinDuracionLegible(),
        _seGuardo(),
      ];
      await _montar(tester, () async => cola.removeAt(0));

      await _mandarYLeer(tester, 'video-sin-duracion-legible');
      await _mandarYLeer(tester, 'video-mandado');
    });
  });
}
