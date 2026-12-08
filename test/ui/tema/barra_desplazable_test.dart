/// Una fila que se desplaza lo dice, y una que cabe no dice nada.
///
/// **Lo encontró dos veces el recorrido en el Pixel 7.** El selector del
/// generador tiene cuatro pestañas; «Demostración» queda cortada contra el
/// borde y nada indica que se pueda deslizar.
///
/// La feature 014 lo intentó quitando los iconos, con una cuenta que daba 331
/// px de texto contra 380 disponibles. La prueba se puso verde y en el teléfono
/// **seguía cortada**, porque `SegmentedButton` añade relleno y un ancho mínimo
/// por segmento que esa cuenta no tenía dentro. Es la cuarta vez que este
/// proyecto se equivoca midiendo texto para decidir si algo cabe.
///
/// Por eso esto **no mide anchos**. Mide lo único que importa y que no depende
/// de la fuente: si queda contenido fuera, se ve; si no queda, no se ve.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/componentes/barra_desplazable.dart';

void main() {
  const izquierda = Key('queda-a-la-izquierda');
  const derecha = Key('queda-a-la-derecha');

  Future<void> montar(
    WidgetTester tester, {
    required double anchoDeLaFila,
  }) async {
    tester.view.physicalSize = const Size(300, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: 60,
              child: BarraDesplazable(
                child: SizedBox(width: anchoDeLaFila, height: 48),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('cuando sobra sitio, no se pinta nada', () {
    testWidgets('ni por un lado ni por el otro', (tester) async {
      // Un indicador que siempre está no indica.
      await montar(tester, anchoDeLaFila: 100);

      expect(find.byKey(izquierda), findsNothing);
      expect(find.byKey(derecha), findsNothing);
    });
  });

  group('cuando no cabe, se ve por dónde sigue', () {
    testWidgets('al principio, solo por la derecha', (tester) async {
      // **La prueba por la que existe este archivo.**
      await montar(tester, anchoDeLaFila: 900);

      expect(find.byKey(derecha), findsOneWidget);
      expect(
        find.byKey(izquierda),
        findsNothing,
        reason: 'por la izquierda no queda nada: está en el principio',
      );
    });

    testWidgets('al final, solo por la izquierda', (tester) async {
      await montar(tester, anchoDeLaFila: 900);

      await tester.drag(find.byType(BarraDesplazable), const Offset(-900, 0));
      await tester.pumpAndSettle();

      expect(find.byKey(izquierda), findsOneWidget);
      expect(
        find.byKey(derecha),
        findsNothing,
        reason: 'por la derecha ya no queda nada: está en el final',
      );
    });

    testWidgets('y por los dos lados en medio', (tester) async {
      await montar(tester, anchoDeLaFila: 900);

      await tester.drag(find.byType(BarraDesplazable), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(find.byKey(izquierda), findsOneWidget);
      expect(find.byKey(derecha), findsOneWidget);
    });
  });

  group('lo de debajo se sigue pudiendo tocar', () {
    testWidgets('el degradado no se come los toques', (tester) async {
      // Un aviso que tapa el botón del que avisa sería peor que no avisar: la
      // cuarta pestaña es justo la que queda debajo del degradado derecho.
      //
      // Se toca **una coordenada dentro del degradado**, no el centro del
      // widget: lo que se mide es si ese trozo de pantalla deja pasar el
      // toque, y el centro de una fila que no cabe cae fuera del recorte.
      var tocado = false;

      tester.view.physicalSize = const Size(300, 200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: 60,
                child: BarraDesplazable(
                  child: GestureDetector(
                    // Sin esto no responde: un hijo que no pinta nada no
                    // entra en el hit test, y lo que falla es el doble.
                    behavior: HitTestBehavior.opaque,
                    onTap: () => tocado = true,
                    child: const SizedBox(width: 900, height: 48),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Está, y es lo que se va a tocar encima.
      expect(find.byKey(derecha), findsOneWidget);

      await tester.tapAt(const Offset(292, 24));
      await tester.pumpAndSettle();

      expect(tocado, isTrue);
    });
  });
}
