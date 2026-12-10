/// Que haya algo más grande que lo demás, y que el ancho sepa qué hacer.
///
/// **Sus tres quejas del 2026-12-09 eran una sola cosa medible.** «El estilo no
/// es agradable», «casi todo es blanco y negro con demasiado texto» y «se lee
/// saturado» describen una app con paleta y sin jerarquía: medir las veintiuna
/// pantallas del banco encontró cinco con cinco tamaños de letra y dos con seis.
/// Con seis tamaños en una pantalla nada es más grande, porque todo es de un
/// tamaño distinto.
///
/// Esta prueba cuenta **tamaños de cuerpo**, no todos los tamaños. Los títulos y
/// la cifra protagonista se cuentan aparte porque son de lo que la jerarquía
/// está hecha: el FR-013 pide dos tamaños de cuerpo, no dos tamaños en total.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

import 'ayuda_pantallas.dart';

void main() {
  final temas = <String, ThemeData>{
    'claro': Tema.claro(),
    'oscuro': Tema.oscuro(),
  };

  /// Los tamaños que son **cuerpo**: lo que se lee en párrafos y en filas.
  ///
  /// Un título y una cifra protagonista están por encima a propósito, así que
  /// contarlos aquí convertiría la jerarquía en una infracción.
  Set<double> tamanosDeCuerpo(WidgetTester tester) {
    final deCuerpo = <double>{};
    // Sin `const`: un `Set<double>` constante no se permite porque los
    // dobles no tienen igualdad primitiva.
    final titulos = <double>{
      Tipografia.tituloPantalla,
      Tipografia.tituloSeccion,
      Tipografia.tituloElemento,
    };

    for (final elemento in find.byType(Text).evaluate()) {
      final texto = elemento.widget as Text;
      if ((texto.data ?? '').trim().isEmpty) continue;
      final estilo = DefaultTextStyle.of(elemento).style.merge(texto.style);
      final tamano = estilo.fontSize;
      if (tamano == null || titulos.contains(tamano)) continue;
      deCuerpo.add(tamano);
    }
    return deCuerpo;
  }

  Future<void> montar(
    WidgetTester tester,
    PantallaMedible pantalla,
    ThemeData tema, {
    Size tamano = const Size(412, 915),
  }) async {
    tester.view.physicalSize = tamano;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: tamano),
        child: MaterialApp(theme: tema, home: pantalla.construir()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('C4 — dos tamaños de cuerpo por pantalla, no cinco', () {
    for (final pantalla in pantallasDeLaApp()) {
      for (final tema in temas.entries) {
        testWidgets('${pantalla.nombre} en ${tema.key}', (tester) async {
          await montar(tester, pantalla, tema.value);
          final medidos = tamanosDeCuerpo(tester);

          expect(
            medidos.length,
            lessThanOrEqualTo(2),
            reason:
                '${pantalla.nombre} (${tema.key}): ${medidos.length} tamaños '
                'de cuerpo ${medidos.toList()..sort()}. Él pidió dos. Si hace '
                'falta uno más, la pregunta es qué dice que no diga el color '
                'o el peso',
          );
        });
      }
    }

    testWidgets('y la prueba no pasa por vacía', (tester) async {
      // Si el lector de tamaños devolviera siempre un conjunto vacío, todas
      // las pruebas de arriba pasarían sin mirar nada.
      final plan = pantallasDeLaApp().firstWhere((p) => p.nombre == 'plan');
      await montar(tester, plan, Tema.claro());
      expect(
        tamanosDeCuerpo(tester),
        isNotEmpty,
        reason:
            '`plan` tiene sesenta y siete textos: si aquí no sale ningún '
            'tamaño de cuerpo, el lector está roto y las demás pruebas de '
            'este grupo pasan por vacías',
      );
    });
  });

  group('C6 — el ancho sabe qué hacer cuando sobra', () {
    /// **Sus capturas son un teléfono, pero él planifica en el computador.**
    ///
    /// Diecinueve de las veintiuna pantallas no tenían ningún comportamiento
    /// al sobrar ancho: una columna de texto de lado a lado de un monitor.
    testWidgets('el tope existe y es uno solo', (tester) async {
      expect(
        Espaciado.anchoDeLectura,
        equals(640.0),
        reason:
            'Si el ancho de lectura cambia, que sea a propósito: era el valor '
            'que él ya había aceptado para leer un texto largo',
      );
    });

    testWidgets('a 1400 px el contenido se topa y se centra', (tester) async {
      final plan = pantallasDeLaApp().firstWhere((p) => p.nombre == 'plan');
      await montar(tester, plan, Tema.claro(), tamano: const Size(1400, 900));

      final topes = find.byType(AnchoDeLectura);
      expect(
        topes,
        findsWidgets,
        reason:
            '`plan` no pasa por `AnchoDeLectura`, así que a 1400 px su texto '
            'cruza el monitor de lado a lado',
      );

      // **Se mide el hijo, no el envoltorio.** `AnchoDeLectura` es un
      // `Align` con un `ConstrainedBox` dentro: el `Align` ocupa los 1400 px
      // a propósito —es lo que le permite centrar— y medirlo a él diría 1400
      // siempre, con tope o sin él.
      final dentro = find.descendant(
        of: topes.first,
        matching: find.byType(ConstrainedBox),
      );
      final caja = tester.getSize(dentro.first);
      expect(
        caja.width,
        lessThanOrEqualTo(Espaciado.anchoDeLectura),
        reason:
            'El contenido mide ${caja.width} px de ancho con 1400 '
            'disponibles: el tope no está topando',
      );
    });

    test(
      'ninguna pantalla declara un ancho propio, salvo la excepción escrita',
      () {
        final propios = <String>[];

        for (final archivo in Directory('lib/ui').listSync(recursive: true)) {
          if (archivo is! File || !archivo.path.endsWith('.dart')) continue;
          final ruta = archivo.path.replaceAll(r'\', '/');
          // El componente que ES el tope, y la excepción documentada.
          if (ruta.endsWith('componentes/ancho_de_lectura.dart')) continue;

          final fuente = archivo.readAsStringSync();
          if (!fuente.contains('maxWidth:')) continue;
          if (ruta.endsWith('hub/todavia_no.dart')) continue;
          propios.add(ruta);
        }

        expect(
          propios,
          isEmpty,
          reason:
              'Estas pantallas declaran su propio ancho en vez de usar '
              '`AnchoDeLectura`. Antes de la 016 había dos con números '
              'distintos —420 y 640— y de ahí sale el valor único:\n'
              '${propios.join('\n')}',
        );
      },
    );
  });
}
