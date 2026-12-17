/// FR-009, SC-005 e invariante I3: el conteo ES el grupo.
///
/// **Los dos lados salen del mismo plan sembrado.** Comparar la cifra con una
/// cadena escrita a mano es exactamente cómo el defecto de la feature 025
/// sobrevivió a dos features: el fixture llevaba el número malo y pasaba.
///
/// Siembra su propio plan en vez de usar el de la ayuda compartida, y con un
/// motivo medido: aquella deja **una** sola sesión por delante, y una se anuncia
/// en singular y sin cifra. Una prueba sobre el conteo que no siembra un plural
/// no está midiendo el conteo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/ui/analisis/sesion_y_respuesta.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('la línea dice tantas como abre', (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();

    final conVariasPorDelante = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'c1', fecha: lunes),
          sesionDe(id: 'c2', fecha: elDiaDeHoy),
          sesionDe(id: 'c3', fecha: elLunesQueViene),
          sesionDe(id: 'c4', fecha: DateTime(2026, 11, 25)),
          sesionDe(id: 'c5', fecha: DateTime(2026, 11, 27)),
        ],
      ),
    ];

    final macrocicloId = await repos.sembrarMacrociclo(
      mesociclos: conVariasPorDelante,
    );

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    // Regla de la 017: la línea tiene que estar antes de leerle nada.
    expect(find.byKey(const Key('otras-sesiones-programadas')), findsOneWidget);
    expect(find.byKey(const Key('cuantas-otras-sesiones')), findsOneWidget);

    // Lado uno: cuántas filas abre el grupo, contadas antes y después.
    final sueltasAntes = find.byType(SesionYRespuesta).evaluate().length;
    expect(
      sueltasAntes,
      greaterThan(0),
      reason: 'algo tiene que haber en pantalla antes de abrir nada',
    );

    await tester.tap(find.byKey(const Key('otras-sesiones-programadas')));
    await tester.pumpAndSettle();

    final cuantasAbre =
        find.byType(SesionYRespuesta).evaluate().length - sueltasAntes;

    expect(
      cuantasAbre,
      greaterThan(1),
      reason:
          'esta siembra tiene tres por delante: si abriera una sola, la línea '
          'hablaría en singular y esta prueba no mediría ninguna cifra',
    );

    // Lado dos: el número que la línea dice, leído del widget y no de una
    // cadena escrita aquí.
    final titulo = tester.widget<Text>(
      find.byKey(const Key('cuantas-otras-sesiones')),
    );
    final cifra = RegExp(r'\d+').firstMatch(titulo.data ?? '');

    expect(
      cifra,
      isNotNull,
      reason: 'con tres por delante la línea tiene que llevar su número',
    );
    expect(
      int.parse(cifra!.group(0)!),
      cuantasAbre,
      reason:
          'el número de la línea y lo que la línea abre tienen que ser el '
          'mismo, los dos derivados del plan sembrado',
    );
  });
}
