/// FR-010 e invariante I4: sin nada por delante, la línea NO está.
///
/// No vacía, no diciendo cero: ausente. Una línea que dice «otras 0 sesiones
/// programadas» es peor que no tenerla, porque invita a abrirla.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('con el plan terminado no aparece la línea', (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();

    final todoPasado = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'p1', fecha: lunes),
          sesionDe(id: 'p2', fecha: miercoles),
          sesionDe(id: 'p3', fecha: viernes),
        ],
      ),
    ];

    final macrocicloId = await repos.sembrarMacrociclo(mesociclos: todoPasado);

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    // Regla de la 017: la pantalla tiene que haber pintado algo.
    expect(
      find.byKey(const Key('sesion-y-respuesta-p3')),
      findsOneWidget,
      reason: 'la más reciente encabeza; sin esto no se está midiendo nada',
    );

    expect(find.byKey(const Key('otras-sesiones-programadas')), findsNothing);
    expect(find.byKey(const Key('cuantas-otras-sesiones')), findsNothing);
  });

  testWidgets('con una sola por delante, la línea existe y habla en singular',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();

    final unaSolaPorDelante = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'q1', fecha: lunes),
          sesionDe(id: 'q2', fecha: elDiaDeHoy),
          sesionDe(id: 'q3', fecha: elLunesQueViene),
        ],
      ),
    ];

    final macrocicloId = await repos.sembrarMacrociclo(
      mesociclos: unaSolaPorDelante,
    );

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('otras-sesiones-programadas')), findsOneWidget);

    final titulo = tester.widget<Text>(
      find.byKey(const Key('cuantas-otras-sesiones')),
    );
    expect(
      RegExp(r'\d').hasMatch(titulo.data ?? ''),
      isFalse,
      reason:
          'una sola no se anuncia como «otras 1 sesiones»; se dice en '
          'singular y sin cifra',
    );
  });
}
