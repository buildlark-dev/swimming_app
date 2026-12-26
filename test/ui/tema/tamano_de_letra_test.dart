/// Garantía V7 — la app aguanta el texto al 200%.
///
/// **No es un caso extremo.** Hay quien lleva el teléfono así siempre, porque
/// de otro modo no lee; y el sistema operativo lo ofrece precisamente para eso.
/// Una app que se rompe cuando el usuario agranda la letra está diciéndole que
/// use otra cosa.
///
/// Lo que se mide es el desbordamiento: un `Row` que no cabe, una `Column` que
/// se sale de su caja. Flutter lo grita en tiempo de pintado, y en una prueba
/// de widget ese grito es una excepción que se puede atrapar. Es exactamente lo
/// que cazó los 27 píxeles de los desplegables en la fase 2.
///
/// Se mide en un teléfono **pequeño**, 360 por 640, que es donde duele. Si cabe
/// ahí, cabe en todo lo demás.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

import 'ayuda_pantallas.dart';

void main() {
  /// Un teléfono barato, que es el que hay.
  const telefono = Size(360, 640);

  Widget enTelefono(
    Widget pantalla, {
    required double escala,
    required ThemeData tema,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: telefono,
        textScaler: TextScaler.linear(escala),
      ),
      child: MaterialApp(theme: tema, home: pantalla),
    );
  }

  Future<void> montar(
    WidgetTester tester,
    PantallaMedible pantalla, {
    required double escala,
    required ThemeData tema,
  }) async {
    tester.view.physicalSize = telefono;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      enTelefono(pantalla.construir(), escala: escala, tema: tema),
    );
    // Dos bombeos: el primero pinta, el segundo deja asentar lo que carga de
    // un repositorio. Las pantallas que listan algo llegan vacías al primero.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('V7 — al 200%, nada se desborda', () {
    for (final pantalla in pantallasDeLaApp()) {
      testWidgets('${pantalla.nombre}, en claro', (tester) async {
        await montar(tester, pantalla, escala: 2.0, tema: Tema.claro());

        expect(
          tester.takeException(),
          isNull,
          reason:
              'La pantalla «${pantalla.nombre}» se rompe con la letra al '
              '200%. No se arregla encogiendo el texto: se arregla dejando '
              'que lo que no cabe en una línea baje a la siguiente',
        );
      });
    }
  });

  group('V7 — y al 130%, que es lo que de verdad usa la gente', () {
    for (final pantalla in pantallasDeLaApp()) {
      testWidgets(pantalla.nombre, (tester) async {
        await montar(tester, pantalla, escala: 1.3, tema: Tema.claro());

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('la prueba no pasa por vacía', () {
    testWidgets('el desbordamiento sí se detecta', (tester) async {
      // Si esto no fallara, todo lo de arriba sería decorativo: una prueba que
      // no sabe reconocer un desbordamiento aprueba cualquier cosa.
      tester.view.physicalSize = telefono;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(size: telefono),
          child: MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  SizedBox(width: 500, height: 10),
                  SizedBox(width: 500, height: 10),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNotNull);
    });

    test('se mide algo, y son todas las pantallas', () {
      expect(pantallasDeLaApp().length, greaterThanOrEqualTo(7));
    });
  });

  group('V7 — y nada baja del suelo de la letra', () {
    /// **El suelo es 13 y la razón está escrita en `tipografia.dart`**: «No baja
    /// de aquí [...] algunos de quienes leen esto tienen nueve años».
    ///
    /// Medir las veintiuna pantallas del banco en la fase 0 de la 016 encontró
    /// **dos que renderizaban a 11 px** — `plan` y `análisis — la lectura de
    /// una nadadora`— sin que nadie hubiera escrito un número. Pedían
    /// `labelSmall`, que la escala de la app no definía, así que lo definía
    /// `Typography` y ponía su 11.
    ///
    /// Esta prueba mira las pantallas; el cerrojo de `frontera_tema_test.dart`
    /// mira la escala. Las dos hacen falta: una dice que hoy no pasa, la otra
    /// que mañana tampoco podrá.
    for (final tema in <String, ThemeData Function()>{
      'claro': Tema.claro,
      'oscuro': Tema.oscuro,
    }.entries) {
      for (final pantalla in pantallasDeLaApp()) {
        testWidgets('${pantalla.nombre}, en ${tema.key}', (tester) async {
          await montar(tester, pantalla, escala: 1, tema: tema.value());

          final porDebajo = <String>[];
          // **Elementos y no widgets** (029, la misma corrección que
          // `el_estado_de_las_pantallas_test.dart`): `byWidget` casa por
          // identidad, y dos `Text` constantes idénticos son el MISMO widget,
          // así que una lista con dos botones que dicen lo mismo rompía esto
          // con «Bad state: Too many elements». No era la pantalla: era el
          // instrumento sin poder medirla.
          for (final elemento in find.byType(Text).evaluate()) {
            final texto = elemento.widget as Text;
            final propio = texto.style?.fontSize;
            final tamano =
                propio ?? DefaultTextStyle.of(elemento).style.fontSize;

            if (tamano != null && tamano < Tipografia.menor) {
              porDebajo.add('${texto.data ?? "(sin data)"} → $tamano px');
            }
          }

          expect(
            porDebajo,
            isEmpty,
            reason:
                '${porDebajo.length} textos por debajo de '
                '${Tipografia.menor} px:\n  ${porDebajo.take(5).join("\n  ")}',
          );
        });
      }
    }
  });
}
