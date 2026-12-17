/// FR-005 de la feature 026: una sesión futura NUNCA se llama «hoy».
///
/// Llamar «hoy» a una sesión de dentro de tres días sería la app afirmando algo
/// falso, y el criterio de qué día es cuál no se delega (principio IV).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('sin sesión hoy, la que encabeza se marca como la próxima',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();

    final soloPorDelante = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'f1', fecha: elLunesQueViene),
          sesionDe(id: 'f2', fecha: DateTime(2026, 12, 7)),
        ],
      ),
    ];

    final macrocicloId = await repos.sembrarMacrociclo(
      mesociclos: soloPorDelante,
    );

    await tester.pumpWidget(montarLectura(repos: repos, macrocicloId: macrocicloId));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('sesion-y-respuesta-f1')),
      findsOneWidget,
      reason: 'la más cercana por delante tiene que estar para poder mirarla',
    );

    expect(find.byKey(const Key('es-la-proxima-f1')), findsOneWidget);
    expect(
      find.byKey(const Key('es-la-de-hoy-f1')),
      findsNothing,
      reason: 'ninguna sesión futura puede llevar la marca de hoy',
    );
  });
}
