/// **Las cinco negativas son mutuamente excluyentes** (T016).
///
/// Se afirman JUNTAS: presencia de una con ausencia de las otras cuatro. Una
/// prueba que solo mirara la que espera dejaría pasar una pantalla que las
/// pintara todas.
///
/// `sin-plaza-libre` y `encuentro-ya-gastado` son el par que más fácil se
/// confunde, y confundirlas miente en las dos direcciones: una dice que a ELLA
/// no le queda nada, la otra que a ÉL no le queda nada.
///
/// Los controles se buscan por CLAVE, nunca por su texto, y el texto se compara
/// carácter a carácter porque Flutter recorta en silencio.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/encuentro/reservar_un_encuentro.dart';

import 'ayuda_ui_encuentro.dart';

const _lasCinco = [
  'encuentro-no-incluido',
  'encuentro-ya-gastado',
  'sin-plaza-libre',
  'encuentro-suscripcion-vencida',
  'encuentro-no-se-pudo-reservar',
];

Future<void> _pintar(WidgetTester tester, ResultadoDeReservar? negativa) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReservarUnEncuentro(
            plazas: const [],
            miReserva: null,
            negativa: negativa,
            alReservar: (_) {},
          ),
        ),
      ),
    );

/// Afirma que está la esperada y que **no está ninguna de las otras cuatro**.
void soloEsta(String cual) {
  expect(find.byKey(Key(cual)), findsOneWidget, reason: 'falta $cual');
  for (final otra in _lasCinco.where((k) => k != cual)) {
    expect(
      find.byKey(Key(otra)),
      findsNothing,
      reason: '$otra no debería estar junto a $cual',
    );
  }
}

void main() {
  group('las cinco negativas', () {
    testWidgets('el nivel no lo incluye', (tester) async {
      await _pintar(tester, const SuNivelNoIncluyeEncuentro());
      soloEsta('encuentro-no-incluido');
    });

    testWidgets('ya gastó el mes', (tester) async {
      await _pintar(tester, YaGastoElEncuentroDelMes(DateTime(2027)));
      soloEsta('encuentro-ya-gastado');
    });

    testWidgets('no queda plaza libre', (tester) async {
      await _pintar(tester, const NoQuedaPlazaLibre());
      soloEsta('sin-plaza-libre');
    });

    testWidgets('la suscripción venció', (tester) async {
      await _pintar(tester, const SuSuscripcionVencio());
      soloEsta('encuentro-suscripcion-vencida');
    });

    testWidgets('falló algo técnico', (tester) async {
      await _pintar(tester, const NoSePudoReservar());
      soloEsta('encuentro-no-se-pudo-reservar');
    });

    testWidgets('sin negativa y sin plazas, no se pinta ninguna de las cinco',
        (tester) async {
      await _pintar(tester, null);
      expect(find.byKey(const Key('sin-encuentros-todavia')), findsOneWidget);
      for (final k in _lasCinco) {
        expect(find.byKey(Key(k)), findsNothing);
      }
    });
  });

  group('el par que miente en las dos direcciones', () {
    testWidgets('«no queda plaza» le dice que su encuentro SIGUE disponible',
        (tester) async {
      await _pintar(tester, const NoQuedaPlazaLibre());
      final texto = tester
          .widget<Text>(find.byKey(const Key('sin-plaza-libre')))
          .data;
      // Carácter a carácter, porque Flutter recorta en silencio.
      expect(
        texto,
        'No quedan plazas este mes. Tu encuentro sigue disponible.',
      );
    });

    testWidgets('«ya gastado» le dice cuándo vuelve, no solo que se acabó',
        (tester) async {
      await _pintar(tester, YaGastoElEncuentroDelMes(DateTime(2027, 1, 5, 9)));
      final texto = tester
          .widget<Text>(find.byKey(const Key('encuentro-ya-gastado')))
          .data;
      expect(
        texto,
        'Ya usaste tu encuentro de este mes. '
        'El próximo empieza el 5/1 a las 09:00.',
      );
    });
  });

  group('los dos avisos, donde reserva y antes de reservar', () {
    testWidgets('están los dos cuando hay algo que reservar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReservarUnEncuentro(
              plazas: [
                PlazaDeEncuentroDePrueba.unaLibre(),
              ],
              miReserva: null,
              negativa: null,
              alReservar: (_) {},
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('aviso-de-no-grabacion')), findsOneWidget);
      expect(find.byKey(const Key('aviso-de-ausencia')), findsOneWidget);
      expect(find.byKey(const Key('plazas-de-encuentro')), findsOneWidget);
    });

    testWidgets('el aviso de ausencia lleva el plazo de la fuente única',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReservarUnEncuentro(
              plazas: [PlazaDeEncuentroDePrueba.unaLibre()],
              miReserva: null,
              negativa: null,
              alReservar: (_) {},
            ),
          ),
        ),
      );
      final texto = tester
          .widget<Text>(find.byKey(const Key('aviso-de-ausencia')))
          .data;
      // **El número se lee de la constante, no se escribe aquí.** Si esta
      // prueba llevara un «12», pasaría a mentir el día que cambie el plazo.
      expect(
        texto,
        'Si no puedes venir, suelta la plaza con al menos '
        '$horasParaSoltarSinGastar horas de antelación y no gastas tu '
        'encuentro del mes.',
      );
    });
  });
}
