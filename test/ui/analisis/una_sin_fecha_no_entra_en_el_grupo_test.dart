/// FR-006: una sesión sin fecha está, fuera del grupo y sin marca.
///
/// **Es un guardia y no un caso frecuente**: la fase 0 midió un macrociclo
/// derivado de verdad y sus 42 sesiones llevaban fecha, ninguna sin ella. Queda
/// para los planes de la feature 003, cuyos bloques podían no llevar fechas.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('está, fuera del grupo plegado y sin ninguna marca',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();

    final conUnaSinFecha = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'r1', fecha: lunes),
          sesionDe(id: 'r2', fecha: elDiaDeHoy),
          sesionDe(id: 'r3', fecha: elLunesQueViene),
          sesionDe(id: 'r-sin-fecha', fecha: null),
        ],
      ),
    ];

    final macrocicloId = await repos.sembrarMacrociclo(
      mesociclos: conUnaSinFecha,
    );

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    // Está, con el grupo todavía cerrado: o sea, fuera de él.
    expect(find.byKey(const Key('otras-sesiones-programadas')), findsOneWidget);
    expect(
      find.byKey(const Key('sesion-y-respuesta-r3')),
      findsNothing,
      reason: 'r3 está por delante: plegada',
    );
    expect(
      find.byKey(const Key('sesion-y-respuesta-r-sin-fecha')),
      findsOneWidget,
      reason: '«no se sabe cuándo» no es «está por venir»',
    );

    expect(find.byKey(const Key('es-la-de-hoy-r-sin-fecha')), findsNothing);
    expect(find.byKey(const Key('es-la-proxima-r-sin-fecha')), findsNothing);
  });
}
