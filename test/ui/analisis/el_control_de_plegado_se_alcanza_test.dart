/// El cerrojo de la feature 005 sobre el control de plegado de la 026.
///
/// `mi_macrociclo.dart` lo dejó escrito para los controles de plegado: «se miden
/// al 200% de letra y en área pulsable como todo lo demás desde la feature 005:
/// un control que un niño de nueve años no puede tocar hace el contenido
/// alcanzable en teoría y no en la práctica».
///
/// Aquí el lector es el entrenador y no una niña de nueve años, pero el cerrojo
/// es de la pantalla y no del lector. **Se mide, no se supone.**
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';

import 'ayuda_analisis.dart';

void main() {
  /// La lectura con la letra del sistema a [escala], como la pone el sistema.
  Future<void> aEscala(WidgetTester tester, double escala) async {
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repos = ReposDeAnalisis();
    final conVariasPorDelante = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'e1', fecha: lunes),
          sesionDe(id: 'e2', fecha: elDiaDeHoy),
          sesionDe(id: 'e3', fecha: elLunesQueViene),
          sesionDe(id: 'e4', fecha: DateTime(2026, 11, 25)),
        ],
      ),
    ];
    final macrocicloId = await repos.sembrarMacrociclo(
      mesociclos: conVariasPorDelante,
    );

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(1200, 5000),
          textScaler: TextScaler.linear(escala),
        ),
        child: montarLectura(repos: repos, macrocicloId: macrocicloId),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el control se puede tocar: 48 px de alto a letra normal',
      (tester) async {
    await aEscala(tester, 1);

    final control = find.byKey(const Key('otras-sesiones-programadas'));
    expect(control, findsOneWidget);

    expect(
      tester.getSize(control).height,
      greaterThanOrEqualTo(48),
      reason:
          'el mínimo pulsable del proyecto desde la feature 005; un control que '
          'no se puede tocar hace el contenido alcanzable solo en teoría',
    );
  });

  testWidgets('y al 200% de letra sigue ahí, y sigue abriendo', (tester) async {
    await aEscala(tester, 2);

    final control = find.byKey(const Key('otras-sesiones-programadas'));
    expect(control, findsOneWidget);
    expect(tester.getSize(control).height, greaterThanOrEqualTo(48));

    // Y no basta con que quepa: tiene que seguir haciendo lo suyo.
    expect(find.byKey(const Key('sesion-y-respuesta-e4')), findsNothing);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sesion-y-respuesta-e4')), findsOneWidget);
  });

  testWidgets('al 200% la línea no se recorta: su texto cabe entero',
      (tester) async {
    await aEscala(tester, 2);

    final titulo = find.byKey(const Key('cuantas-otras-sesiones'));
    expect(titulo, findsOneWidget);

    final pintado = tester.renderObject<RenderParagraph>(titulo);
    expect(
      pintado.didExceedMaxLines,
      isFalse,
      reason:
          'una línea que dice cuántas sesiones sostiene y se corta a la mitad '
          'no dice cuántas sostiene',
    );
  });
}
