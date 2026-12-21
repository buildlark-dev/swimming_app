/// Lo que el recorrido del 2026-12-17 encontró y 3694 pruebas no veían.
///
/// Con el macrociclo entero en el pasado, Análisis encabezaba con la más
/// reciente ya entrenada —correcto— **y le ponía la marca «La próxima»**. Una
/// sesión del 22 de noviembre anunciada como la próxima, un 17 de diciembre.
///
/// El contrato de la feature lo prohíbe con todas las letras: «una pasada no
/// lleva ninguna marca». Había una prueba de eso,
/// `una_pasada_no_lleva_marca_test.dart`, y pasaba — porque mide las pasadas
/// que **no encabezan**. Cuando todo está en el pasado, la que encabeza ES una
/// pasada, y ese caso no lo sembraba nadie.
///
/// **Es la tercera trampa de tasks.md otra vez**: una afirmación condicionada a
/// algo que el caso sembrado no producía. La misma que dejó hueca la T038 de la
/// 025 y la compuerta de esta feature en su primer intento.
///
/// La causa es que la marca tiene dos estados y la regla tiene tres:
/// `laQueEncabezaEsLaDeHoy` siendo falso significaba «es la próxima», cuando
/// también puede significar «no queda ninguna por delante».
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/ui/analisis/sesion_y_respuesta.dart';

import 'ayuda_analisis.dart';

void main() {
  /// Un plan cuyas sesiones están **todas** antes de [hoyDePrueba].
  Future<void> montarTodoPasado(WidgetTester tester) async {
    conPantallaAlta(tester);
    final repos = ReposDeAnalisis();

    final todoPasado = <Plan>[
      mesociclo(
        id: 'plan-1',
        orden: 0,
        sesiones: [
          sesionDe(id: 'p1', fecha: DateTime(2026, 11, 16)),
          sesionDe(id: 'p2', fecha: DateTime(2026, 11, 18)),
          sesionDe(id: 'p3', fecha: DateTime(2026, 11, 19)),
        ],
      ),
    ];

    final macrocicloId = await repos.sembrarMacrociclo(mesociclos: todoPasado);
    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sin nada por delante, la que encabeza no se llama «la próxima»',
      (tester) async {
    await montarTodoPasado(tester);

    // Regla de la 017: primero, que esté lo que vamos a mirar.
    expect(find.byKey(const Key('sesion-y-respuesta-p3')), findsOneWidget);

    // La más reciente ya pasada encabeza, y eso está bien.
    final filas = find.byType(SesionYRespuesta).evaluate().toList();
    expect(filas, isNotEmpty);
    final primera = filas.first.widget as SesionYRespuesta;
    expect(
      primera.respuesta.sesion.id,
      'p3',
      reason: 'con todo en el pasado encabeza la más reciente ya entrenada',
    );

    // Pero no lleva marca ninguna: no es la de hoy y no está por delante.
    expect(
      find.byKey(const Key('es-la-proxima-p3')),
      findsNothing,
      reason:
          'el 19 de noviembre no es «la próxima» un 20 de noviembre: no queda '
          'ninguna por delante, y decir lo contrario es la app inventando',
    );
    expect(find.byKey(const Key('es-la-de-hoy-p3')), findsNothing);
  });

  testWidgets('y en toda la pantalla no queda ni una marca', (tester) async {
    await montarTodoPasado(tester);
    expect(find.byType(SesionYRespuesta), findsWidgets);

    for (final id in ['p1', 'p2', 'p3']) {
      expect(find.byKey(Key('es-la-de-hoy-$id')), findsNothing);
      expect(find.byKey(Key('es-la-proxima-$id')), findsNothing);
    }
  });
}
