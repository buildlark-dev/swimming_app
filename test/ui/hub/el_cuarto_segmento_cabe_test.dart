/// El cuarto segmento de `Generar`, y que quepa a 320 px.
///
/// **No es un sexto destino** (FR-015, decisión D5). El catálogo del mes de
/// demostración vive dentro de `Generar`, junto al generador, el editor y la
/// cola, por la misma razón que la feature 008 puso ahí la cola y la 012 las
/// solicitudes: confirmar qué se puede generar es generación. Un destino más
/// habría movido los cinco del HUB, y con ellos el cerrojo de la feature 007
/// que mide si sus cinco etiquetas caben a 320 px.
///
/// Pero mover el problema no es resolverlo: cuatro segmentos con etiqueta e
/// icono tampoco caben en 320 px. **Lo que cede es la fila, no la palabra**, la
/// misma decisión que tomó la barra de destinos: el selector se desplaza en
/// horizontal y «Demostración» se lee entera.
///
/// Esta prueba mide las dos cosas: que los cuatro están, y que nada se sale.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/hub/destino.dart';

import 'ayuda_hub.dart';

void main() {
  Future<void> enGenerar(WidgetTester tester, double ancho) async {
    tester.view.physicalSize = Size(ancho, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await abrirHub(tester, await montarHub(rol: Rol.entrenador));

    await tester.tap(find.byKey(Key('destino-${Destino.generar.name}')));
    await tester.pumpAndSettle();
  }

  for (final ancho in [320.0, 430.0]) {
    group('a $ancho px', () {
      testWidgets('los cuatro segmentos de Generar están', (tester) async {
        await enGenerar(tester, ancho);

        expect(find.byKey(const Key('generar-del-entrenador')), findsOneWidget);
        for (final cual in [
          'Generador',
          'Editor',
          'Solicitudes',
          'Demostración',
        ]) {
          expect(find.text(cual), findsOneWidget, reason: 'falta «$cual»');
        }
      });

      testWidgets('y son exactamente cuatro, ni uno más (T010, 017)', (
        tester,
      ) async {
        // **Lo de arriba comprueba que los cuatro están; esto, que no hay un
        // quinto.** No es lo mismo, y la diferencia importa: con los cuatro
        // nombrados uno a uno, un quinto segmento pasaría sin que nada se
        // quejara, y esta tira ya no cabe. Las cuentas están en
        // `contenidos.dart`: cuatro piden 331 px de texto, un Pixel 7 tiene
        // 380, y `SegmentedButton` añade su propio relleno encima. El
        // recorrido del quickstart de la 013 encontró «Demostración» cortada
        // con los iconos ya quitados.
        //
        // La 017 lo necesita porque su primer impulso era poner el alcance
        // aquí. Va dentro de la pestaña Generador, y este candado es lo que
        // impide que vuelva.
        await enGenerar(tester, ancho);

        final selector = tester.widget<SegmentedButton<int>>(
          find.byType(SegmentedButton<int>),
        );

        expect(
          selector.segments,
          hasLength(4),
          reason:
              'la tira de Generar creció: a este ancho el quinto no se ve al '
              'abrir, que es como la 018 midió que se pierde una opción',
        );
      });

      testWidgets('y nada se sale de la pantalla', (tester) async {
        await enGenerar(tester, ancho);

        // Un `RenderFlex overflowed` llega aquí como excepción. Sin el
        // desplazamiento horizontal, a 320 px esto falla.
        expect(
          tester.takeException(),
          isNull,
          reason: 'algo se desborda en el selector de `Generar`',
        );
      });

      testWidgets('«Demostración» se lee entera', (tester) async {
        await enGenerar(tester, ancho);

        // La misma medida que `etiquetas_caben_test.dart`: lo que el texto
        // necesitaría sin límites contra lo que tiene. Abreviarla a «Demo»
        // sería decidir que el vocabulario cede ante la maquetación.
        for (final pintado in tester.renderObjectList<RenderParagraph>(
          find.text('Demostración'),
        )) {
          expect(
            pintado.size.width + 0.5,
            greaterThanOrEqualTo(pintado.getMaxIntrinsicWidth(double.infinity)),
          );
        }
      });
    });
  }

  testWidgets('en modo local dice por qué no hay catálogo', (tester) async {
    // Sin servidor no hay firma que guardar. Decirlo es más honesto que
    // enseñarle una lista vacía que no podría llenar.
    await abrirHub(
      tester,
      await montarHub(rol: Rol.entrenador, modoLocal: true),
    );

    await tester.tap(find.byKey(Key('destino-${Destino.generar.name}')));
    await tester.pumpAndSettle();

    // El selector se desplaza en horizontal, así que el cuarto segmento puede
    // estar fuera de la ventana: sin esto, `tap` apunta a un punto que no
    // existe y el gesto no llega.
    await tester.ensureVisible(find.text('Demostración'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demostración'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sin-catalogo-en-local')), findsOneWidget);
    expect(find.byKey(const Key('confirmar-estructura')), findsNothing);
  });
}
