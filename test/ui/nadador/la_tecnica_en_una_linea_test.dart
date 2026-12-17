/// La pantalla enseña una línea y cuatro nombres, y la sesión guarda cuatro
/// series.
///
/// **Las dos mitades a la vez, y es el punto de US3.** Que la pantalla muestre
/// menos texto no vale nada si para conseguirlo se perdió un nombre de la
/// Biblioteca: el FR-004 de la 002 los exige carácter por carácter porque son lo
/// que la nadadora tiene que hacer en el agua.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import '../tema/ayuda_pantallas.dart';

void main() {
  Future<void> montar(WidgetTester tester) async {
    const tamano = Size(412, 915);
    tester.view.physicalSize = tamano;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final pantalla = pantallasDeLaApp().firstWhere(
      (p) => p.nombre == 'sesión del día',
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: tamano),
        child: MaterialApp(theme: Tema.claro(), home: pantalla.construir()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  List<String> textosEnPantalla(WidgetTester tester) => tester
      .widgetList<SelectableText>(find.byType(SelectableText))
      .map((t) => t.data ?? '')
      .toList();

  group('C9 — una línea, y los cuatro nombres', () {
    testWidgets('el bloque técnico se escribe en UNA línea', (tester) async {
      await montar(tester);
      final textos = textosEnPantalla(tester);

      // La cifra y los nombres son **un solo texto de dos líneas**, no dos
      // textos: el cerrojo V6 de la 005 lo exige así, porque dos
      // `SelectableText` serían dos objetivos táctiles de 22 px. Y
      // comprobarlo entero prueba más: que las dos mitades están en la
      // misma línea de la pantalla, no cada una en su sitio.
      expect(
        textos,
        contains(
          // **Feature 025**: la cifra pasó de `8×50` a `32×50`, que es lo
          // que esas cuatro series son de verdad, y los nombres llevan
          // ahora cuánto le toca a cada uno. Es la forma que él pidió:
          // «6x25 (2: así, 2: así y 2: así)».
          '32×50 TEC L (A1)\n8: PUNTO MUERTO  8: TOCAR AXILA  '
          '8: ROZAR SUPERFICIE  8: PUÑOS',
        ),
        reason: enfasis(textos),
      );

      // Y las cuatro líneas de antes ya no están.
      for (final viejo in const <String>[
        '8×50 PUNTO MUERTO (A1)',
        '8×50 TOCAR AXILA (A1)',
        '8×50 ROZAR SUPERFICIE (A1)',
        '8×50 PUÑOS (A1)',
      ]) {
        expect(
          textos,
          isNot(contains(viejo)),
          reason:
              'Sigue apareciendo «$viejo». Cuatro líneas que repiten la misma '
              'cifra para decir cuatro nombres es la forma concreta de '
              '«demasiado texto»',
        );
      }
    });

    testWidgets('y los cuatro nombres están, exactos y en orden', (
      tester,
    ) async {
      await montar(tester);
      final textos = textosEnPantalla(tester);

      expect(
        textos.join(' | '),
        contains(
          '8: PUNTO MUERTO  8: TOCAR AXILA  8: ROZAR SUPERFICIE  8: PUÑOS',
        ),
        reason:
            'Perder un nombre al colapsar es perder lo que ella tiene que '
            'hacer en esa repetición. Textos en pantalla: $textos',
      );
    });

    testWidgets('lo que NO es técnica se escribe igual que antes', (
      tester,
    ) async {
      await montar(tester);
      final textos = textosEnPantalla(tester);

      // Byte a byte lo de siempre: esta feature solo cambia el caso de varias
      // series técnicas iguales y seguidas.
      expect(textos, contains('4×100 Nado Libre (A1)'));
      expect(textos, contains('8×50 Nado Libre (Máx)'));
    });

    testWidgets('la sesión guardada sigue teniendo las cuatro series', (
      tester,
    ) async {
      await montar(tester);

      // **La otra mitad.** La pantalla muestra una línea; el dominio conserva
      // las cuatro con los nombres exactos de la Biblioteca.
      final sesion = sesionDelBanco();
      final central = sesion.partes.firstWhere((p) => p.series.length > 1);
      final tecnicas = central.series
          .where((s) => s.ejercicio != null)
          .map((s) => s.ejercicio!.nombre)
          .toList();

      expect(
        tecnicas,
        ['PUNTO MUERTO', 'TOCAR AXILA', 'ROZAR SUPERFICIE', 'PUÑOS'],
        reason:
            'Colapsar en el dominio habría destruido estos nombres, y el FR-004 '
            'de la 002 los exige carácter por carácter',
      );
    });
  });
}

/// Un mensaje que enseña lo que sí había, para no adivinar al leer el fallo.
String enfasis(List<String> textos) =>
    'No apareció «8×50 TEC L (A1)». Lo que hay en pantalla: $textos';

// ---------------------------------------------------------------------------
// T045 — la medición que justifica haber cambiado el banco, y lo que midió
// de verdad.
//
// La tarea predijo que esta prueba, corrida contra el fixture **viejo** (el de
// antes de T034, con una sola serie por parte), «pasaría por vacía». Medido el
// 2026-12-09: **no pasa, falla 2 de 4.**
//
// El motivo es que las dos primeras pruebas afirman en positivo —que
// «8×50 TEC L (A1)» está, y que los cuatro nombres están—, y una afirmación en
// positivo sobre algo que no existe falla en vez de pasar.
//
// Pero la mitad a la que apuntaba la tarea sí era real, y sigue siéndolo: las
// aserciones **negativas** —que las cuatro líneas viejas ya no aparecen— pasan
// sin mirar nada cuando el banco no tiene esas cuatro líneas. Una prueba hecha
// solo de aserciones negativas habría pasado entera contra el fixture viejo, y
// habría dicho que esta feature funciona sin que nada la ejerciera.
//
// Por eso las aserciones positivas van primero y por eso el fixture cambió.
// ---------------------------------------------------------------------------
