/// La explicación es un diálogo sobre la pantalla, no un cajón.
///
/// **Él lo pidió así y dio el motivo**: «para que la atención se centre sólo en
/// leer la explicación». Un `ExpansionTile` hacía lo contrario dos veces: la
/// explicación salía entre las demás partes, compitiendo con ellas, y la página
/// crecía debajo de quien la abría.
///
/// Esa segunda mitad es la que se puede medir, y es lo que prueba este archivo:
/// quien abre tres explicaciones no acaba en una página tres pantallas más alta
/// que la que empezó a leer (FR-025).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import '../tema/ayuda_pantallas.dart';

void main() {
  Future<void> montar(WidgetTester tester) async {
    const tamano = Size(412, 915);
    tester.view.physicalSize = tamano;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final pantalla = pantallasDeLaApp().firstWhere(
      (p) => p.nombre == 'sesión del día',
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: tamano),
        child: MaterialApp(theme: Tema.claro(), home: pantalla.construir()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lo alto que es el contenido desplazable de la pantalla.
  ///
  /// **Es la medida que distingue un diálogo de un cajón.** Un cajón crece la
  /// página; un diálogo no la toca.
  double altoDelContenido(WidgetTester tester) {
    final scroll = find.byType(Scrollable);
    expect(
      scroll,
      findsWidgets,
      reason: 'sin algo desplazable no hay nada que medir',
    );
    return tester
        .widget<Scrollable>(scroll.first)
        .controller!
        .position
        .maxScrollExtent;
  }

  group('C10 — abre como diálogo y no mueve la página', () {
    testWidgets('el disparador existe y NO es un expansor', (tester) async {
      await montar(tester);

      expect(
        find.text('¿Qué es esta parte?'),
        findsWidgets,
        reason: 'el disparador desapareció',
      );
      expect(
        find.byType(ExpansionTile),
        findsNothing,
        reason:
            'Sigue habiendo un `ExpansionTile` en la pantalla de lectura. La '
            'explicación tenía que salir de un cajón para que la atención se '
            'centre sólo en leerla',
      );
    });

    testWidgets('al pulsarlo aparece un diálogo', (tester) async {
      await montar(tester);

      await tester.tap(find.text('¿Qué es esta parte?').first);
      await tester.pumpAndSettle();

      expect(
        find.byType(AlertDialog),
        findsOneWidget,
        reason:
            'No se abrió ningún diálogo. Un cajón pone la explicación entre '
            'las demás partes, que es lo que él no quería',
      );
    });

    testWidgets('la página NO crece al abrir la explicación', (tester) async {
      await montar(tester);
      final antes = altoDelContenido(tester);

      await tester.tap(find.text('¿Qué es esta parte?').first);
      await tester.pumpAndSettle();

      expect(
        altoDelContenido(tester),
        antes,
        reason:
            'La página creció al abrir la explicación. Quien abre tres acaba '
            'en una página tres pantallas más alta que la que empezó a leer',
      );
    });

    testWidgets('y al cerrarlo la lectora sigue donde estaba', (tester) async {
      await montar(tester);

      final scroll = tester.widget<Scrollable>(find.byType(Scrollable).first);
      final donde = scroll.controller!.position.pixels;

      await tester.tap(find.text('¿Qué es esta parte?').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Scrollable>(find.byType(Scrollable).first)
            .controller!
            .position
            .pixels,
        donde,
        reason: 'Cerrar la explicación movió a la lectora de sitio',
      );
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('el diálogo lleva la explicación, no solo el título', (
      tester,
    ) async {
      await montar(tester);

      await tester.tap(find.text('¿Qué es esta parte?').first);
      await tester.pumpAndSettle();

      final dentro = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Text),
      );
      final textos = tester
          .widgetList<Text>(dentro)
          .map((t) => t.data ?? '')
          .where((t) => t.trim().isNotEmpty)
          .toList();

      // Título, explicación y el botón de cerrar: con menos de tres, el
      // diálogo se abrió vacío y la prueba de arriba pasaría igual.
      expect(
        textos.length,
        greaterThanOrEqualTo(3),
        reason:
            'El diálogo se abrió casi vacío: $textos. La explicación se '
            'escribió con más detalle a propósito, porque hay quien lee esto '
            'sin saber qué significa un término y es aquí donde debería '
            'aprenderlo',
      );

      // **Y que explique en palabras, no que solo nombre.** Un término suelto
      // no enseña nada a quien no lo conoce.
      final todo = textos.join(' ');
      expect(
        todo.length,
        greaterThan(80),
        reason:
            'La explicación entera mide ${todo.length} caracteres. Nombrar un '
            'término no es explicarlo',
      );
    });
  });
}
