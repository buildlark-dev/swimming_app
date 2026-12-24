/// Una plaza sin enlace no se ofrece (T023, FR-019), y él ve el que pegó
/// (T024, FR-020).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/ui/encuentro/plazas_del_entrenador.dart';

import 'ayuda_ui_encuentro.dart';

Future<void> _pintar(
  WidgetTester tester, {
  List<PlazaDeEncuentro> plazas = const [],
  void Function(DateTime, String)? alOfrecer,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: PlazasDelEntrenador(
        plazas: plazas,
        alOfrecer: alOfrecer ?? (_, __) {},
      ),
    ),
  ),
);

void main() {
  group('una plaza sin enlace no se ofrece', () {
    testWidgets('el campo del enlace existe antes de mirarlo', (tester) async {
      await _pintar(tester);
      expect(find.byKey(const Key('enlace-de-la-plaza')), findsOneWidget);
      expect(find.byKey(const Key('ofrecer-una-plaza')), findsOneWidget);
      expect(find.byKey(const Key('plaza-sin-enlace')), findsNothing);
    });

    testWidgets('con el campo vacío se niega y no ofrece nada', (tester) async {
      var ofrecidas = 0;
      await _pintar(tester, alOfrecer: (_, __) => ofrecidas++);
      await tester.tap(find.byKey(const Key('ofrecer-una-plaza')));
      await tester.pump();
      expect(find.byKey(const Key('plaza-sin-enlace')), findsOneWidget);
      expect(ofrecidas, 0, reason: 'no se ofreció ninguna plaza');
    });

    testWidgets('con algo que no es un enlace, también se niega',
        (tester) async {
      var ofrecidas = 0;
      await _pintar(tester, alOfrecer: (_, __) => ofrecidas++);
      await tester.enterText(
        find.byKey(const Key('enlace-de-la-plaza')),
        'mi sala de siempre',
      );
      await tester.tap(find.byKey(const Key('ofrecer-una-plaza')));
      await tester.pump();
      expect(find.byKey(const Key('plaza-sin-enlace')), findsOneWidget);
      expect(ofrecidas, 0);
    });

    testWidgets('con un enlace de verdad, se ofrece', (tester) async {
      String? elEnlace;
      await _pintar(tester, alOfrecer: (_, e) => elEnlace = e);
      await tester.enterText(
        find.byKey(const Key('enlace-de-la-plaza')),
        'https://meet.google.com/abc-defg-hij',
      );
      await tester.tap(find.byKey(const Key('ofrecer-una-plaza')));
      await tester.pump();
      expect(find.byKey(const Key('plaza-sin-enlace')), findsNothing);
      expect(elEnlace, 'https://meet.google.com/abc-defg-hij');
    });
  });

  group('él ve el enlace que pegó, antes de que nadie reserve (FR-020)', () {
    testWidgets('el enlace se enseña entero, carácter a carácter',
        (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaLibre();
      await _pintar(tester, plazas: [plaza]);
      final control = find.byKey(Key('ver-el-enlace-${plaza.id}'));
      expect(control, findsOneWidget);
      // **Entero**: enseñarle medio enlace no le sirve para comprobar nada, y
      // comprobarlo con la vista es lo único que la app puede ofrecerle.
      expect(tester.widget<Text>(control).data, plaza.enlace);
    });

    testWidgets('una plaza libre no dice que esté reservada', (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaLibre();
      await _pintar(tester, plazas: [plaza]);
      expect(
        find.byKey(Key('plaza-reservada-por-${plaza.id}')),
        findsNothing,
      );
    });

    testWidgets('una plaza sostenida sí lo dice', (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaSostenida();
      await _pintar(tester, plazas: [plaza]);
      expect(
        find.byKey(Key('plaza-reservada-por-${plaza.id}')),
        findsOneWidget,
      );
      // Y el enlace se sigue viendo: retirarla a ciegas no es una opción.
      expect(find.byKey(Key('ver-el-enlace-${plaza.id}')), findsOneWidget);
    });
  });
}
