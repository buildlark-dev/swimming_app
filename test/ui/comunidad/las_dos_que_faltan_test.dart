/// **Falta la aceptación y falta el consentimiento: nunca un solo mensaje**
/// (feature 028, FR-015, T036).
///
/// ## Por qué esto es una prueba y no una nota
///
/// Son **cosas distintas que faltan**, y confundirlas manda al entrenador a la
/// persona equivocada: a ella cuando quien tiene que actuar es su acudiente, o
/// al revés. Es la misma clase de error que el par `hora-ya-reservada` /
/// `hora-pasada` de la 022, que mentía en las dos direcciones.
///
/// Las cuatro combinaciones se prueban, **y las dos a la vez es la que importa**:
/// un producto que enseñara solo la primera dejaría al acudiente fuera de una
/// conversación que es suya por ley (Ley 1581).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';
import 'package:natacion_app/ui/comunidad/canjear_una_invitacion.dart';

import 'ayuda_negativas.dart';

void main() {
  Future<void> montar(WidgetTester tester, LoQueFalta? falta) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CanjearUnaInvitacion(
              alCanjear: (_) async {},
              loQueFalta: falta,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('no falta ninguna: no se dice ninguna', (tester) async {
    await montar(
      tester,
      const LoQueFalta(laAceptacion: false, elConsentimiento: false),
    );

    expect(find.byKey(const Key('canjear-invitacion')), findsOneWidget);
    faltaLoQueFalta(laAceptacion: false, elConsentimiento: false);
  });

  testWidgets('falta solo que ella acepte', (tester) async {
    await montar(
      tester,
      const LoQueFalta(laAceptacion: true, elConsentimiento: false),
    );

    faltaLoQueFalta(laAceptacion: true, elConsentimiento: false);
  });

  testWidgets('falta solo el consentimiento', (tester) async {
    await montar(
      tester,
      const LoQueFalta(laAceptacion: false, elConsentimiento: true),
    );

    faltaLoQueFalta(laAceptacion: false, elConsentimiento: true);
  });

  testWidgets('faltan las DOS: se dicen las dos, nunca una por la otra', (
    tester,
  ) async {
    // **La celda que mide algo.** Colapsarlas aquí es lo que la FR-015
    // prohíbe.
    await montar(
      tester,
      const LoQueFalta(laAceptacion: true, elConsentimiento: true),
    );

    faltaLoQueFalta(laAceptacion: true, elConsentimiento: true);

    // Y son dos mensajes distintos, comparados carácter a carácter.
    final aceptar = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('falta-que-acepte')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data ?? '')
        .join();
    final consentir = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('falta-el-consentimiento')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data ?? '')
        .join();

    expect(aceptar, isNot(consentir));
    expect(aceptar.contains('acepte'), isTrue);
    expect(consentir.contains('acudiente'), isTrue);
  });
}
