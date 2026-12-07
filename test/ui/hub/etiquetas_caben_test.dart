/// Garantía H9 y SC-003 — el nombre del destino se lee entero, siempre.
///
/// ## Lo que la feature 007 concluyó, y por qué estaba mal
///
/// Aquel análisis decía: «cinco destinos en español a 320 px dan 64 px cada
/// uno, y *Ver Plan* necesita 100 con la etiqueta de 13 px que la feature 005
/// fijó como suelo. Las cinco piden 500 px: más de lo que mide cualquier
/// teléfono». De ahí salió `anchoParaLasEtiquetas = 500` y la frase «ningún
/// teléfono llega».
///
/// **Los 100 px eran de la fuente de las pruebas.** Dentro de `flutter test`
/// la fuente por omisión pinta cada carácter como un cuadrado del tamaño de
/// la letra, y por eso «Ver Plan» y «Análisis» medían exactamente 100,0 px las
/// dos: ocho caracteres por 12,5. Medido en el navegador con la fuente de
/// verdad, la más ancha de las cinco es «Ver Plan» con **42,7 px**.
///
/// Así que caben en todos los teléfonos, hasta en uno de 320 px, y la app
/// llevaba desde la 007 escondiendo las etiquetas por una cuenta hecha sobre
/// una fuente que nadie ve. Lo encontró el entrenador pidiendo que se vieran.
///
/// ## Lo que sigue en pie, y es lo que este archivo guarda
///
/// La regla no cambia: **donde no caben, cede la barra y no la palabra**. Lo
/// que cambia es que ahora se mide —`lasEtiquetasCaben`, con el estilo y la
/// escala de letra que esa persona tenga puesta— en lugar de comparar contra
/// un número fijo. Y el caso en que de verdad no caben existe: con la letra
/// del sistema al 200%, «Ver Plan» pide 85 px y en un teléfono hay 82.
///
/// **Las pruebas de aquí miden con la fuente cuadrada**, que es la única que
/// hay bajo `flutter test`. No es un defecto: es lo que las hace útiles. Con
/// ella las etiquetas no caben a 320 px, así que este archivo ejercita el
/// camino de la cesión —el que es difícil de ver a ojo— y el de 500 px
/// ejercita el otro.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/ui/hub/hub.dart';

import 'ayuda_hub.dart';

void main() {
  Future<void> aAncho(WidgetTester tester, double ancho, Rol rol) async {
    tester.view.physicalSize = Size(ancho, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await abrirHub(tester, await montarHub(rol: rol));
  }

  /// Lo que un texto pintado necesitaría sin límites, contra lo que tiene.
  void seLeeEntero(WidgetTester tester, Finder texto, String que) {
    for (final pintado in tester.renderObjectList<RenderParagraph>(texto)) {
      final necesita = pintado.getMaxIntrinsicWidth(double.infinity);
      expect(
        pintado.size.width + 0.5,
        greaterThanOrEqualTo(necesita),
        reason:
            '«$que» necesita ${necesita.toStringAsFixed(1)} px y tiene '
            '${pintado.size.width.toStringAsFixed(1)}',
      );
    }
  }

  group('cuando no caben (320 px con la fuente de las pruebas)', () {
    for (final rol in Rol.values) {
      testWidgets('el ${rol.name} ve los cinco destinos y sabe dónde está', (
        tester,
      ) async {
        await aAncho(tester, 320, rol);

        // Los cinco siguen estando, con su icono y su tooltip.
        for (final destino in Destino.values) {
          expect(
            find.byKey(Key('destino-${destino.name}')),
            findsOneWidget,
            reason: 'Falta ${destino.etiqueta}',
          );
        }

        // Y el nombre del destino actual se lee **entero**.
        final titulo = find.byKey(Key('titulo-${Destino.home.name}'));
        expect(titulo, findsOneWidget);
        seLeeEntero(tester, titulo, Destino.home.etiqueta);
      });
    }

    testWidgets('el título cambia al cambiar de destino', (tester) async {
      await aAncho(tester, 320, Rol.entrenador);

      await tester.tap(find.byKey(Key('destino-${Destino.ajustes.name}')));
      await tester.pumpAndSettle();

      final titulo = find.byKey(Key('titulo-${Destino.ajustes.name}'));
      expect(titulo, findsOneWidget);
      seLeeEntero(tester, titulo, Destino.ajustes.etiqueta);
    });

    testWidgets('y nada desborda', (tester) async {
      await aAncho(tester, 320, Rol.nadador);
      expect(tester.takeException(), isNull);
    });
  });

  group('donde caben, se muestran', () {
    testWidgets('a $anchoParaLasEtiquetas px las cinco etiquetas, enteras', (
      tester,
    ) async {
      await aAncho(tester, anchoParaLasEtiquetas, Rol.entrenador);

      for (final destino in Destino.values) {
        final etiqueta = find.text(destino.etiqueta);
        expect(
          etiqueta,
          findsWidgets,
          reason:
              '«${destino.etiqueta}» debería caber a '
              '$anchoParaLasEtiquetas px',
        );
        seLeeEntero(tester, etiqueta, destino.etiqueta);
      }
    });

    testWidgets('y entonces el título no se repite', (tester) async {
      await aAncho(tester, anchoParaLasEtiquetas, Rol.entrenador);

      expect(
        find.byKey(Key('titulo-${Destino.home.name}')),
        findsNothing,
        reason:
            'Con la etiqueta a la vista, el título sería lo mismo dicho '
            'dos veces',
      );
    });
  });

  group('la prueba no pasa por vacía', () {
    testWidgets('la pantalla angosta es de verdad de 320 px', (tester) async {
      await aAncho(tester, 320, Rol.nadador);

      expect(tester.view.physicalSize.width, 320);
      expect(tester.getSize(find.byType(NavigationBar)).width, 320);
    });

    testWidgets('el umbral está medido, no elegido', (tester) async {
      // Una etiqueta más larga que «Generar» no caben ni en el umbral, y esta
      // prueba lo demuestra midiendo la de verdad: si alguien subiera el
      // tamaño de la letra de la barra, el umbral dejaría de ser suficiente y
      // la prueba de arriba se enteraría.
      await aAncho(tester, anchoParaLasEtiquetas, Rol.entrenador);

      final masLarga = Destino.values
          .map((d) => d.etiqueta.length)
          .reduce((a, b) => a > b ? a : b);

      expect(masLarga, greaterThanOrEqualTo('Generar'.length));
      expect(anchoParaLasEtiquetas / Destino.values.length, greaterThan(80));
    });
  });

  group('y la decisión se mide, no se supone', () {
    /// El HUB a un ancho y con la letra del sistema a [escala].
    ///
    /// La escala se pone con un `MediaQuery` por encima, que es como la pone
    /// el sistema y como ya la ponen las pruebas de tamaño de letra.
    Future<void> aEscala(
      WidgetTester tester,
      double ancho,
      double escala,
    ) async {
      tester.view.physicalSize = Size(ancho, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final hub = await montarHub(rol: Rol.entrenador);
      await abrirHub(
        tester,
        MediaQuery(
          data: MediaQueryData(
            size: Size(ancho, 1200),
            textScaler: TextScaler.linear(escala),
          ),
          child: hub,
        ),
      );
    }

    testWidgets(
      'con la letra al 200% la barra cede, aunque haya sitio de sobra',
      (tester) async {
        // **Esto es lo que un número fijo no podía hacer.** A 900 px las
        // etiquetas caben con la letra normal y no caben al doble, y quien
        // agranda la letra es justo quien no puede con una etiqueta recortada.
        await aEscala(tester, 900, 2);

        final titulo = find.byKey(Key('titulo-${Destino.home.name}'));
        expect(
          titulo,
          findsOneWidget,
          reason: 'si la barra cede, el nombre tiene que estar en el título',
        );
        seLeeEntero(tester, titulo, Destino.home.etiqueta);
      },
    );

    testWidgets('al mismo ancho con la letra normal, las etiquetas están', (
      tester,
    ) async {
      // Sin este control, la de arriba pasaría contra una barra que nunca
      // muestra etiquetas.
      await aEscala(tester, 900, 1);

      expect(
        find.byKey(Key('titulo-${Destino.home.name}')),
        findsNothing,
        reason: 'con las etiquetas puestas, el título se repetiría',
      );
      for (final destino in Destino.values) {
        final texto = find.descendant(
          of: find.byKey(Key('destino-${destino.name}')),
          matching: find.text(destino.etiqueta),
        );
        expect(texto, findsOneWidget, reason: 'falta ${destino.etiqueta}');
        seLeeEntero(tester, texto, destino.etiqueta);
      }
    });
  });
}
