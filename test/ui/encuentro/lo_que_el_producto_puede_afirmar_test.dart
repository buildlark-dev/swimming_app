/// **FR-025: lo que el producto puede afirmar está acotado** (T030).
///
/// La D1 puso la sala en la herramienta del entrenador, que tiene un botón de
/// grabar que la app no ve. Así que el aviso dice lo que el PRODUCTO hace —no
/// guarda ninguna grabación— y **no promete nada sobre lo que pase dentro de su
/// Meet o su Zoom**, que es entre él y la familia.
///
/// Prometer de más aquí sería peor que no decir nada: una familia que lea «el
/// encuentro no se graba» y luego vea el aviso de grabación de Meet habrá sido
/// engañada por nosotros, no por Google.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/encuentro/reservar_un_encuentro.dart';

import 'ayuda_ui_encuentro.dart';

void main() {
  group('lo que el aviso de no grabación afirma', () {
    testWidgets('habla del PRODUCTO y no del encuentro en general',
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

      // Primero: existe lo que vamos a mirar (017).
      final aviso = find.byKey(const Key('aviso-de-no-grabacion'));
      expect(aviso, findsOneWidget);

      final texto = tester.widget<Text>(aviso).data!;

      // Carácter a carácter: Flutter recorta en silencio.
      expect(
        texto,
        'El producto no guarda ninguna grabación del encuentro.',
      );

      // **Y el sujeto importa.** «El producto» acota; «el encuentro no se
      // graba» prometería por una herramienta que no es nuestra.
      expect(
        texto,
        contains('El producto'),
        reason: 'el sujeto de la promesa es el producto, no la llamada',
      );
      expect(
        texto.toLowerCase(),
        isNot(contains('nadie')),
        reason:
            'decir que nadie graba sería prometer por el Meet del entrenador, '
            'que tiene un botón de grabar que la app no ve',
      );
      expect(
        texto.toLowerCase(),
        isNot(contains('nunca se graba')),
        reason: 'misma razón: no es una promesa que el producto pueda hacer',
      );
    });

    testWidgets('el aviso está ANTES de que pueda reservar', (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaLibre();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReservarUnEncuentro(
              plazas: [plaza],
              miReserva: null,
              negativa: null,
              alReservar: (_) {},
            ),
          ),
        ),
      );

      final avisoY = tester
          .getTopLeft(find.byKey(const Key('aviso-de-no-grabacion')))
          .dy;
      final botonY = tester
          .getTopLeft(find.byKey(Key('reservar-la-plaza-${plaza.id}')))
          .dy;

      expect(
        avisoY,
        lessThan(botonY),
        reason:
            'una regla que una familia conoce solo cuando ya le costó algo es '
            'el patrón que el principio VI prohíbe',
      );
    });
  });
}
