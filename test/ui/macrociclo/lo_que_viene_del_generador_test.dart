/// Qué viaja del generador a la estructura, y qué NO (T014, 017, FR-004).
///
/// `EstructuraConfirmada` tiene siete campos. Tres los trae la petición de
/// generación —los días, la duración y la piscina—, dos salen del esqueleto y
/// del reloj, y **dos son suyos**: `modeloDeLaPrueba` y `modeloDelNadador`, que
/// son los pasos 2 y 3 de la sección 4.
///
/// **La mitad que importa es la segunda.** Que los tres lleguen puestos ahorra
/// escribirlos dos veces, y eso es comodidad. Que los otros dos **no** lleguen
/// del generador es constitucional: el principio IV dice que modelar la prueba
/// y modelar al nadador no son datos que una fórmula derive, y que el software
/// no debe decidirlos. Un generador que los rellenara estaría firmando por él.
///
/// Por eso la prueba le da a la petición una prueba objetivo **distinta** de la
/// de la ficha: si el campo acabara diciendo lo de la petición, se vería.
/// Comparar contra un texto fijo no distinguiría una fuente de la otra.
///
/// Su control (T015) hace justo eso —que el generador rellene el modelo de la
/// prueba— y esta prueba tiene que caerse.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/componentes/campo.dart';

import 'ayuda_macrociclo.dart';

void main() {
  /// **Hay que bajar.** La pantalla es un `ListView` perezoso y «Cómo entrena»
  /// vive al final: sin desplazarse, esos campos no están construidos y una
  /// prueba que los buscara arriba encontraría una lista vacía y diría que no
  /// llegaron. No es un fallo de la app; es dónde mira la prueba.
  /// **Una ventana alta en vez de arrastrar.**
  ///
  /// «Cómo entrena» vive al final de un `ListView` perezoso, así que en los
  /// 800×600 por omisión no está construido y leerlo daría una lista vacía:
  /// la prueba diría que los valores no llegaron cuando lo que pasa es que no
  /// miró donde están. Arrastrar tampoco servía — hay cuatro `Scrollable` en
  /// esta pantalla y `dragUntilVisible` revienta con «Bad state: No element»
  /// porque evalúa `.first` sobre un buscador aún vacío. Con la ventana alta
  /// se construye todo y se lee el hecho, no la maquetación.
  void ventanaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  // La petición dice **400 Pecho** y la ficha dice **200 Libre**. Distintas a
  // propósito: es lo que deja ver de dónde salió cada campo.
  final delGenerador = PeticionGeneracion(
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.pecho,
    pruebaObjetivo: '400 Pecho',
    faseAtr: FaseAtr.acumulacion,
    componenteAcentuado: 'Técnica',
    // Martes y jueves: ni los [1,3,5] por defecto ni lo que daría la categoría.
    diasDisponibles: [DateTime(2026, 3, 3), DateTime(2026, 3, 5)],
    longitudPiscina: 50,
    duracionSesionMinutos: 120,
    alcance: AlcancePedido.macrociclo,
  );

  group('T014 — lo que trae el generador', () {
    testWidgets('la duración y la piscina llegan puestas', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(repos: repos, desdeElGenerador: delGenerador, competenciaInicial: competenciaDePrueba),
      );
      await tester.pumpAndSettle();

      // **Se lee el valor del campo, no un texto pintado.** Un `find.text`
      // encontraría el 50 de cualquier otro sitio de la pantalla y pasaría por
      // casualidad; el valor del widget es el hecho.
      final numeros = tester
          .widgetList<CampoDeOpciones<int>>(find.byType(CampoDeOpciones<int>))
          .map((c) => c.valor)
          .toList();

      expect(numeros, contains(120), reason: 'la duración no llegó');
      expect(numeros, contains(50), reason: 'la piscina no llegó');
    });

    testWidgets('los días también, y no los de la categoría', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(repos: repos, desdeElGenerador: delGenerador, competenciaInicial: competenciaDePrueba),
      );
      await tester.pumpAndSettle();

      // Martes y jueves marcados; lunes no. Si siguieran los de la categoría,
      // lunes estaría y jueves no.
      final marcados = tester
          .widgetList<FilterChip>(find.byType(FilterChip))
          .where((c) => c.selected)
          .length;
      expect(marcados, 2, reason: 'no son los dos días de la petición');
    });

    testWidgets(
      'pero el modelo de la prueba NO sale de la petición (principio IV)',
      (tester) async {
        ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
        await tester.pumpWidget(
          montarEstructura(repos: repos, desdeElGenerador: delGenerador, competenciaInicial: competenciaDePrueba),
        );
        await tester.pumpAndSettle();

        final campos = tester
            .widgetList<TextField>(find.byType(TextField, skipOffstage: false))
            .map((c) => c.controller?.text ?? '')
            .toList();

        // En ninguna parte de la pantalla aparece lo que pidió el generador
        // como modelo. Lo que haya, salió de la ficha.
        expect(
          campos.any((texto) => texto.contains('400 Pecho')),
          isFalse,
          reason:
              'el generador rellenó un modelo: eso es el paso 2 de la sección '
              '4, y es suyo',
        );
      },
    );

    testWidgets('y el del nadador tampoco', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(repos: repos, desdeElGenerador: delGenerador, competenciaInicial: competenciaDePrueba),
      );
      await tester.pumpAndSettle();

      // Lo que la ficha sí tiene —su diagnóstico— puede estar, porque sale de
      // ella. Lo que no puede estar es nada que solo exista en la petición.
      final campos = tester
          .widgetList<TextField>(find.byType(TextField, skipOffstage: false))
          .map((c) => c.controller?.text ?? '')
          .toList();

      expect(campos.any((t) => t.contains('Pecho')), isFalse);
    });

    testWidgets('sin generador, la pantalla es la de siempre', (tester) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(montarEstructura(repos: repos, competenciaInicial: competenciaDePrueba));
      await tester.pumpAndSettle();

      final numeros = tester
          .widgetList<CampoDeOpciones<int>>(find.byType(CampoDeOpciones<int>))
          .map((c) => c.valor)
          .toList();

      expect(numeros, contains(90));
      expect(numeros, contains(25));
    });
  });
}
