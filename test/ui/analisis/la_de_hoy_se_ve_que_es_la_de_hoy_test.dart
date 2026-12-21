/// US2 de la feature 026: la sesión que encabeza dice por qué encabeza.
///
/// **Se busca por clave, nunca por su texto.** La fase 10 de la feature 023 cazó
/// dos pruebas que medían la etiqueta: una buscaba el FAB por «Aprobar» y pasaba
/// con el cerrojo quitado, porque mientras firma dice «Firmando…».
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('la sesión de hoy lleva su marca', (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    await tester.pumpWidget(montarLectura(repos: repos, macrocicloId: macrocicloId));
    await tester.pumpAndSettle();

    // Regla de la 017: primero, que la fila esté.
    expect(
      find.byKey(const Key('sesion-y-respuesta-s4')),
      findsOneWidget,
      reason: 's4 es la sembrada en hoyDePrueba; sin ella no hay nada que mirar',
    );

    expect(find.byKey(const Key('es-la-de-hoy-s4')), findsOneWidget);
  });
}
