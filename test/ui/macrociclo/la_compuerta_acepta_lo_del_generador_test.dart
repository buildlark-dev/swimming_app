/// A4 — el macrociclo acepta lo que el generador ya trae (hallazgo 8).
///
/// Su recorrido del 2026-12-15, con sus palabras: «Al tratar de generar
/// macrociclo como entrenador, arroja error de que falta prueba y estilo
/// objetivo, cuando si están puestas en el generador.»
///
/// Y tenía razón por partida doble. `faltasParaElMacrociclo` exige los dos
/// **en la ficha**; el generador los guarda en la petición, que es otro
/// objeto. Detrás había una discrepancia anterior: para los planes el estilo
/// **sale de la petición** y está medido; para los macrociclos salía de la
/// ficha. Las dos puertas no estaban de acuerdo sobre dónde vive el hecho.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import 'ayuda_macrociclo.dart';

void main() {
  void ventanaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Una ficha a la que le faltan justo los dos campos de la queja.
  const sinEstiloNiPrueba = Nadador(
    id: 'n-sin',
    nombre: 'Quien sea',
    categoria: Categoria.precompetitivo,
  );

  final delGenerador = PeticionGeneracion(
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.pecho,
    pruebaObjetivo: '400 Pecho',
    faseAtr: FaseAtr.acumulacion,
    componenteAcentuado: 'Técnica',
    diasDisponibles: [DateTime(2026, 3, 3), DateTime(2026, 3, 5)],
    longitudPiscina: 50,
    duracionSesionMinutos: 120,
    alcance: AlcancePedido.macrociclo,
  );

  group('A4 — la compuerta mira también lo que trae el generador', () {
    test('la regla del dominio sigue pidiendo los dos', () {
      // La compuerta **no cambia**: lo que cambia es con qué ficha se la
      // llama. Sin esto, alguien podría «arreglar» el hallazgo relajando la
      // regla, que es justo lo que el principio I R3 prohíbe.
      final faltas = faltasParaElMacrociclo(sinEstiloNiPrueba);
      expect(faltas.map((f) => f.campo), containsAll(<String>[
        'estiloObjetivo',
        'pruebaObjetivo',
      ]));
    });

    testWidgets('desde el generador no dice que falte lo que él escribió', (
      tester,
    ) async {
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(
          repos: RepositoriosDelMacrociclo(),
          ficha: sinEstiloNiPrueba,
          desdeElGenerador: delGenerador,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('estructura-faltas')),
        findsNothing,
        reason: 'dijo que faltaba lo que venía puesto en el generador',
      );
    });

    testWidgets('y sin generador la compuerta sigue cerrada', (tester) async {
      // **Sin esta mitad, abrir la compuerta del todo pasaría.** Una ficha sin
      // estilo ni prueba y sin nadie que los aporte tiene que seguir parando
      // el macrociclo: un esqueleto sobre un hueco con su firma encima es lo
      // que la regla R3 prohíbe.
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(
          repos: RepositoriosDelMacrociclo(),
          ficha: sinEstiloNiPrueba,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('estructura-faltas')), findsOneWidget);
    });

    testWidgets('lo que la ficha ya dice no lo pisa el generador', (
      tester,
    ) async {
      // La ficha de Ana dice «200 Libre»; el generador pide «400 Pecho».
      // Gana la ficha: rellenar un hueco es una cosa y pisar lo que él
      // escribió a conciencia es otra, y esa es suya.
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(
          repos: RepositoriosDelMacrociclo(),
          desdeElGenerador: delGenerador,
        ),
      );
      await tester.pumpAndSettle();

      final textos = tester
          .widgetList<Text>(find.byType(Text, skipOffstage: false))
          .map((t) => t.data ?? '')
          .toList();

      expect(
        textos.any((t) => t.contains('Pecho')),
        isFalse,
        reason: 'el generador pisó el estilo que la ficha ya traía',
      );
    });

    testWidgets('Y LO CONSTITUCIONAL: los dos modelos siguen sin tocarse', (
      tester,
    ) async {
      // **Esta es la mitad que vigila el arreglo, no el hallazgo.** La mezcla
      // llega a la compuerta y a la derivación; a `modeloDeLaPrueba` y
      // `modeloDelNadador` **no**, porque son los pasos 2 y 3 de la sección 4
      // y el principio IV los reserva para él. Si alguien amplía la mezcla
      // hasta las sugerencias, esto se cae.
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(
          repos: RepositoriosDelMacrociclo(),
          ficha: sinEstiloNiPrueba,
          desdeElGenerador: delGenerador,
          // **Sin fecha no hay formulario, y sin formulario esto medía cero.**
          // La primera vez que se midió este control pasó con CERO campos en
          // pantalla: los dos modelos viven detrás de la fecha. Una prueba que
          // pasa por no encontrar nada no vigila nada.
          competenciaInicial: competenciaDePrueba,
        ),
      );
      await tester.pumpAndSettle();

      final campos = tester
          .widgetList<TextField>(find.byType(TextField, skipOffstage: false))
          .map((c) => c.controller?.text ?? '')
          .toList();

      expect(
        campos,
        isNotEmpty,
        reason: 'no hay campos en pantalla: esto no está midiendo nada',
      );
      expect(
        campos.any((t) => t.contains('400 Pecho')),
        isFalse,
        reason: 'la petición se coló en un campo que es suyo',
      );
    });
  });
}
