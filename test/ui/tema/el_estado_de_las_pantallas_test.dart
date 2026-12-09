/// El instrumento con el que se mide esta feature.
///
/// **No afirma nada todavía, y eso es a propósito.** La fase 0 de la 016 se hizo
/// midiendo y no razonando, que es lo que la 015 enseñó: razonar no encuentra
/// nada y medir encontró tres defectos silenciosos en una tarde. Esto es la
/// sonda que hizo la medición, convertida en prueba permanente para que el día
/// que una pantalla empeore se note.
///
/// La T052 la convierte en guardia. Hasta entonces, informa.
///
/// **Lo medido el 2026-12-09, antes de tocar nada:**
///
/// | Pantalla | Textos | Tamaños | Tarjetas | Expansores | Topes |
/// |---|---|---|---|---|---|
/// | hub — entrenador | 7 | 3 | 0 | 0 | 0 |
/// | hub — nadador | 10 | 4 | 1 | 0 | 0 |
/// | petición — la lista de preguntas | 22 | 3 | 3 | 0 | 0 |
/// | petición — en qué va la mía | 18 | 4 | 3 | 0 | 0 |
/// | acceso | 6 | 4 | 0 | 0 | 1 |
/// | sesión del día | 33 | 5 | 4 | 2 | 0 |
/// | mi progreso | 11 | 6 | 3 | 0 | 0 |
/// | perfiles | 4 | 3 | 1 | 0 | 0 |
/// | editor de sesión | 19 | 5 | 4 | 0 | 0 |
/// | petición de plan | 24 | 5 | 3 | 0 | 0 |
/// | alta — nombre | 6 | 5 | 0 | 0 | 0 |
/// | alta — términos | 15 | 5 | 5 | 0 | 1 |
/// | alta — acudiente | 15 | 5 | 5 | 0 | 1 |
/// | confirmación del acudiente | 11 | 5 | 1 | 0 | 1 |
/// | plan | 67 | 6 | 2 | 0 | 0 |
/// | ajustes | 14 | 2 | 0 | 0 | 7 |
/// | macrociclo — estructura | 20 | 5 | 2 | 0 | 0 |
/// | macrociclo — el del nadador | 120 | 5 | 4 | 39 | 0 |
/// | análisis — sus nadadores | 4 | 4 | 1 | 0 | 0 |
/// | análisis — la lectura de una nadadora | 15 | 4 | 4 | 0 | 0 |
/// | macrociclo — revisar | 23 | 4 | 4 | 2 | 0 |
///
/// **Sus tres quejas están en esa tabla.** «Se lee saturado» son los 120 textos
/// y los 39 expansores de una pantalla, y los 67 de otra. «Demasiado texto» es
/// el mismo número. Y «no es agradable» es la columna de tamaños: una pantalla
/// con seis tamaños de letra no tiene jerarquía, porque cuando todo es de un
/// tamaño distinto nada es más grande.
///
/// Y una cosa que la tabla dice sin querer: **Ajustes es la que mide mejor**
/// —dos tamaños, siete topes de ancho— y es la única construida con el patrón
/// de fila que él pidió, hecha para el hallazgo 3 de la PWA. El sistema que
/// pide ya está aquí, en una pantalla.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import 'ayuda_pantallas.dart';

/// Lo que se puede contar de una pantalla montada.
class MedidaDePantalla {
  const MedidaDePantalla({
    required this.nombre,
    required this.textos,
    required this.tamanos,
    required this.tarjetas,
    required this.expansores,
    required this.topesDeAncho,
  });

  final String nombre;
  final int textos;

  /// Los `fontSize` distintos en uso. Seis es no tener jerarquía.
  final List<double> tamanos;

  final int tarjetas;
  final int expansores;
  final int topesDeAncho;

  @override
  String toString() =>
      '${nombre.padRight(40)} '
      'textos ${textos.toString().padLeft(3)} · '
      'tamaños ${tamanos.length.toString().padLeft(2)} '
      '[${tamanos.map((t) => t.toStringAsFixed(0)).join(",")}] · '
      'tarjetas ${tarjetas.toString().padLeft(2)} · '
      'expansores ${expansores.toString().padLeft(2)} · '
      'topes $topesDeAncho';
}

/// Mide una pantalla ya montada. Es `WidgetTester` quien la monta.
MedidaDePantalla medir(WidgetTester tester, String nombre) {
  final tamanos = <double>{};
  for (final texto in tester.widgetList<Text>(find.byType(Text))) {
    final propio = texto.style?.fontSize;
    if (propio != null) {
      tamanos.add(propio);
      continue;
    }
    // Sin estilo propio hereda el del contexto, que es el que de verdad se ve.
    final heredado = DefaultTextStyle.of(
      tester.element(find.byWidget(texto)),
    ).style.fontSize;
    if (heredado != null) tamanos.add(heredado);
  }

  return MedidaDePantalla(
    nombre: nombre,
    textos: tester.widgetList<Text>(find.byType(Text)).length,
    tamanos: tamanos.toList()..sort(),
    tarjetas: tester.widgetList<Card>(find.byType(Card)).length,
    expansores: tester
        .widgetList<ExpansionTile>(find.byType(ExpansionTile))
        .length,
    topesDeAncho: tester
        .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
        .where((caja) => caja.constraints.maxWidth.isFinite)
        .length,
  );
}

void main() {
  const telefono = Size(412, 915);

  Future<void> montar(
    WidgetTester tester,
    PantallaMedible pantalla,
    ThemeData tema,
  ) async {
    tester.view.physicalSize = telefono;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: telefono),
        child: MaterialApp(theme: tema, home: pantalla.construir()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('el estado de las pantallas, medido', () {
    for (final pantalla in pantallasDeLaApp()) {
      testWidgets('${pantalla.nombre} se puede medir en claro', (tester) async {
        await montar(tester, pantalla, Tema.claro());
        final medida = medir(tester, pantalla.nombre);

        // La sonda no afirma todavía (T052 la convierte en guardia). Lo que sí
        // exige es poder medir: una pantalla que no monta no se puede juzgar.
        expect(
          medida.textos,
          greaterThan(0),
          reason: 'una pantalla sin un solo texto no es una pantalla',
        );
        // ignore: avoid_print
        print('MEDIDA claro  $medida');
      });

      testWidgets('${pantalla.nombre} se puede medir en oscuro', (
        tester,
      ) async {
        await montar(tester, pantalla, Tema.oscuro());
        final medida = medir(tester, pantalla.nombre);

        expect(medida.textos, greaterThan(0));
        // ignore: avoid_print
        print('MEDIDA oscuro $medida');
      });
    }

    test('el banco tiene las veintiuna pantallas que la 016 midió', () {
      expect(
        pantallasDeLaApp().length,
        21,
        reason:
            'si el banco crece, la tabla del encabezado de este archivo se '
            'queda vieja y hay que volver a medir antes de comparar',
      );
    });
  });
}
