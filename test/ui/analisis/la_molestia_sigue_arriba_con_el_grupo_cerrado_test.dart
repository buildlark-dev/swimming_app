/// FR-011: plegar las que vienen no puede tragarse un reporte de dolor.
///
/// Las molestias ya van aparte y arriba desde la feature 010, por el principio
/// VIII. Y una sesión que está por delante no tiene nada reportado todavía, así
/// que el grupo no puede sostener ninguna — pero se dice como requisito en vez
/// de dejarlo para que alguien lo descubra.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_analisis.dart';

void main() {
  testWidgets('con el grupo cerrado, la molestia sigue en su sección',
      (tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    repos.registros.sembrar(
      conMolestia(sesionId: 's2', planId: 'plan-1'),
    );

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    // El grupo está cerrado: ni se toca.
    expect(find.byKey(const Key('otras-sesiones-programadas')), findsOneWidget);
    expect(find.byKey(const Key('sesion-y-respuesta-s5')), findsNothing);

    // Y la molestia sigue arriba, en su sitio.
    expect(find.byKey(const Key('molestias-de-n-ana')), findsOneWidget);
  });
}
