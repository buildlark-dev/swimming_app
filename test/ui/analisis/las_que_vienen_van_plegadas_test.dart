/// US3 de la feature 026: las que vienen van plegadas tras una línea.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('la línea está, y lo que sostiene no se ve hasta abrirla',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    // Regla de la 017: primero, que la línea exista.
    expect(find.byKey(const Key('otras-sesiones-programadas')), findsOneWidget);
    expect(find.byKey(const Key('cuantas-otras-sesiones')), findsOneWidget);

    expect(
      find.byKey(const Key('sesion-y-respuesta-s5')),
      findsNothing,
      reason: 's5 está por delante, así que empieza plegada',
    );

    await tester.tap(find.byKey(const Key('otras-sesiones-programadas')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sesion-y-respuesta-s5')), findsOneWidget);
  });

  testWidgets('la que encabeza y las pasadas se ven sin abrir nada',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    for (final visible in ['s4', 's3', 's2', 's1']) {
      expect(
        find.byKey(Key('sesion-y-respuesta-$visible')),
        findsOneWidget,
        reason: '$visible es la de hoy o ya pasó: no se pliega',
      );
    }
  });
}
