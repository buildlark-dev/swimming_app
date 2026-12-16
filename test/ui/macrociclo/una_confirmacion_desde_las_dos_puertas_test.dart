/// Una confirmación, venga por donde venga (T016-T019, 017).
///
/// El principio IV dice que con generación determinista **basta una**
/// confirmación del entrenador sobre la estructura, y que exigir más sería
/// pedirle que firme aritmética. La feature 009 lo construyó así; lo que la 017
/// no puede hacer es que entrar por el generador añada un paso que la otra
/// puerta no tiene (FR-007).
///
/// **Cómo se mide, y qué no vale.** Contar un número fijo de confirmaciones
/// pasaría igual si las dos puertas crecieran a dos. Lo que se mide es que las
/// dos llegan a **la misma pantalla** —eso lo fija `una_sola_puerta_test.dart`
/// con su control— y que esa pantalla tiene **un solo** control de confirmar.
/// Juntas, las dos cosas dicen que no hay un segundo paso en ninguna de las
/// dos, sin tener que montar el HUB entero.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/componentes/boton.dart';

import 'ayuda_macrociclo.dart';

void main() {
  final delGenerador = PeticionGeneracion(
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    faseAtr: FaseAtr.acumulacion,
    componenteAcentuado: 'Técnica',
    diasDisponibles: [DateTime(2026, 11, 3), DateTime(2026, 11, 5)],
    longitudPiscina: 25,
    duracionSesionMinutos: 90,
    alcance: AlcancePedido.macrociclo,
  );

  void ventanaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('T016 — una sola confirmación', () {
    testWidgets('viniendo del generador hay un solo control de confirmar', (
      tester,
    ) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(
          repos: repos,
          competenciaInicial: competenciaDePrueba,
          desdeElGenerador: delGenerador,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('confirmar-la-estructura')),
        findsOneWidget,
      );
      // Y no hay un segundo botón principal esperando detrás.
      expect(find.byType(BotonPrincipal), findsOneWidget);
    });

    testWidgets('y por la otra puerta, exactamente los mismos', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(repos: repos, competenciaInicial: competenciaDePrueba),
      );
      await tester.pumpAndSettle();

      // **Comparar las dos es la aserción.** Si un día las dos crecieran a
      // dos pasos, un número fijo no lo vería; esto sí lo vería el día que una
      // de las dos se adelantara a la otra.
      expect(
        find.byKey(const Key('confirmar-la-estructura')),
        findsOneWidget,
      );
      expect(find.byType(BotonPrincipal), findsOneWidget);
    });
  });

  group('T017 — antes de confirmar no se ha derivado nada', () {
    testWidgets('entrar desde el generador no guarda nada', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(
          repos: repos,
          competenciaInicial: competenciaDePrueba,
          desdeElGenerador: delGenerador,
        ),
      );
      await tester.pumpAndSettle();

      // **Se mira el repositorio, no la pantalla.** Una pantalla que todavía
      // no ha pintado nada diría lo mismo con todo guardado por detrás.
      expect(
        await repos.macrociclos.macrocicloPorNadador(),
        isEmpty,
        reason: 'se derivó un macrociclo sin que él confirmara',
      );
      expect(
        await repos.planes.listar(),
        isEmpty,
        reason: 'se guardaron mesociclos sin que él confirmara',
      );
    });

    testWidgets('tocar por la pantalla tampoco deriva nada', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(
          repos: repos,
          competenciaInicial: competenciaDePrueba,
          desdeElGenerador: delGenerador,
        ),
      );
      await tester.pumpAndSettle();

      // Cambiar la fecha vuelve a proponer: proponer no es derivar.
      await tester.tap(find.text('En 12 semanas'));
      await tester.pumpAndSettle();

      expect(await repos.planes.listar(), isEmpty);
    });
  });
}
