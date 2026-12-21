/// US3 escenario 5: plegar esconde, no tira.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('abierta la línea, están todas las sesiones del plan',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('otras-sesiones-programadas')), findsOneWidget);

    await tester.tap(find.byKey(const Key('otras-sesiones-programadas')));
    await tester.pumpAndSettle();

    for (final id in ['s1', 's2', 's3', 's4', 's5']) {
      expect(
        find.byKey(Key('sesion-y-respuesta-$id')),
        findsOneWidget,
        reason: 'con el grupo abierto no falta ninguna: $id',
      );
    }
  });
}
