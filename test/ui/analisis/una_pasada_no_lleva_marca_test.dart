/// FR-005 de la feature 026: las marcas son excluyentes y escasas.
///
/// Como mucho una sesión de toda la lista lleva alguna de las dos, y una sesión
/// cuya fecha ya pasó no lleva ninguna.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('una pasada no lleva ninguna de las dos marcas', (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    await tester.pumpWidget(montarLectura(repos: repos, macrocicloId: macrocicloId));
    await tester.pumpAndSettle();

    for (final pasada in ['s1', 's2', 's3']) {
      expect(
        find.byKey(Key('sesion-y-respuesta-$pasada')),
        findsOneWidget,
        reason: '$pasada está sembrada en el pasado',
      );
      expect(find.byKey(Key('es-la-de-hoy-$pasada')), findsNothing);
      expect(find.byKey(Key('es-la-proxima-$pasada')), findsNothing);
    }
  });

  testWidgets('y en toda la lista hay como mucho una marca', (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    await tester.pumpWidget(montarLectura(repos: repos, macrocicloId: macrocicloId));
    await tester.pumpAndSettle();

    final deHoy = ['s1', 's2', 's3', 's4', 's5']
        .where((id) => find.byKey(Key('es-la-de-hoy-$id')).evaluate().isNotEmpty)
        .toList();
    final proximas = ['s1', 's2', 's3', 's4', 's5']
        .where((id) => find.byKey(Key('es-la-proxima-$id')).evaluate().isNotEmpty)
        .toList();

    expect(
      deHoy.length + proximas.length,
      1,
      reason:
          'una marca y solo una: la de la sesión que encabeza. Con esta siembra '
          'hay sesión hoy, así que es la de hoy y ninguna próxima',
    );
    expect(deHoy, ['s4']);
    expect(proximas, isEmpty);
  });
}
