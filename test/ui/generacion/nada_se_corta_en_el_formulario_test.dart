/// Ningún texto de los formularios del entrenador se corta a mitad de frase.
///
/// **Lo encontró el recorrido en el Pixel 7, cinco veces en una pantalla:**
/// «Da nombre al microciclo. Cambiarlo cambia el plan…», «Lo que distingue a
/// esta de las otras dos. No se…», «Escrito para ella: qué gana con este mes y
/// en q…», «La de la estructura, no la de ella: quien llega si…», «Al menos 35:
/// con menos, el volumen mínimo d…».
///
/// La ayuda de un campo era de una línea por omisión. Una ayuda que se corta
/// antes de decir por qué es peor que no tenerla: ocupa sitio y no explica nada,
/// y en estas pantallas lo que explica es **qué pasa si pones otra cosa**.
///
/// Se arregló en el tema y no campo a campo, porque el defecto tampoco era de un
/// campo: era de todos. Esta prueba lo mide donde se ve —sobre los párrafos ya
/// pintados— y no leyendo el tema, que es lo que haría que pasara con la
/// propiedad puesta y el texto cortado igual.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/generacion/catalogo_de_demostracion.dart';
import 'package:natacion_app/ui/tema/tema.dart';

void main() {
  /// Todo lo que se está pintando, y si algo no cupo.
  List<String> loQueSeCorta(WidgetTester tester) {
    final cortados = <String>[];

    for (final pintado in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    )) {
      if (pintado.didExceedMaxLines) {
        cortados.add(pintado.text.toPlainText());
      }
    }
    return cortados;
  }

  Future<void> pulsar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> montar(WidgetTester tester) async {
    // **El ancho no es el del teléfono, y es a propósito.**
    //
    // Bajo `flutter test` cada carácter es un cuadrado del tamaño de la
    // letra, así que el texto mide bastante más que con una fuente de verdad:
    // medido en el navegador, «Ver Plan» ocupa 42,7 px reales contra 100 aquí
    // —un factor de 2,34—. Es la misma trampa que escondió las etiquetas de
    // la barra del HUB durante seis features y que cortó el cuarto segmento
    // del generador.
    //
    // Así que la ventana va a 412 × 2,34 ≈ 965: lo que se mide aquí es la
    // **misma relación** entre texto y hueco que en un Pixel 7, no un
    // teléfono imaginario de 965 px.
    tester.view.physicalSize = const Size(965, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        // El tema de la app: es donde vive `helperMaxLines`, y sin él esto
        // mediría el tema por omisión de Flutter y no el nuestro.
        theme: Tema.claro(),
        home: Scaffold(
          body: CatalogoDelEntrenador(
            demostracion: RepositorioDemostracionMemoria(estructuras: const []),
            versionMetodologia: '3.6.0',
            alConfirmar:
                ({
                  required categoria,
                  required componenteAcentuado,
                  required faseAtr,
                  required titulo,
                  required paraQueSirve,
                  required estiloObjetivo,
                  required pruebaObjetivo,
                  required duracionSesionMinutos,
                  reemplazaA,
                }) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el formulario vacío no corta nada', (tester) async {
    await montar(tester);
    await pulsar(tester, find.byKey(const Key('abrir-iniciacion')));

    expect(loQueSeCorta(tester), isEmpty);
  });

  testWidgets('y relleno con una propuesta, tampoco', (tester) async {
    // Es cuando hay texto de verdad cuando se nota: con los campos vacíos solo
    // se ven las ayudas, y con la propuesta puesta se ve además lo que él va a
    // firmar.
    await montar(tester);
    await pulsar(tester, find.byKey(const Key('abrir-iniciacion')));
    await pulsar(tester, find.byKey(const Key('proponer-la-siguiente')));

    expect(loQueSeCorta(tester), isEmpty);
  });

  testWidgets('CONTROL: la medida caza un texto que no cabe', (tester) async {
    // Sin esto, el archivo pasaría con una comprobación que nunca mira nada.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 60,
            child: Text(
              'Una frase bastante más larga de lo que cabe en una sola línea '
              'de sesenta píxeles de ancho.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loQueSeCorta(tester), hasLength(1));
  });

  group('lo que él va a firmar se lee desde el principio', () {
    testWidgets('el campo crece, y el cursor queda al empezar', (tester) async {
      // FR-002. El campo medía tres líneas fijas, el texto propuesto ocupa
      // cuatro, y además aparecía desplazado al final: lo primero que leía era
      // «final. El mes trabaja el fondo…», a mitad de frase.
      await montar(tester);
      await pulsar(tester, find.byKey(const Key('abrir-iniciacion')));
      await pulsar(tester, find.byKey(const Key('proponer-la-siguiente')));

      final campo = tester.widget<TextField>(
        find.byKey(const Key('campo-para-que-sirve')),
      );

      expect(campo.maxLines, greaterThan(3));
      expect(
        campo.controller!.selection.baseOffset,
        0,
        reason: 'con el cursor al final, el campo arranca desplazado al final',
      );
      expect(campo.controller!.text, startsWith('Para nadar mejor'));
    });
  });

  group('y los campos no se pisan las etiquetas', () {
    testWidgets('las cinco categorías abren sin solapes', (tester) async {
      // Un campo con borde dibuja su etiqueta sobre su propio borde superior:
      // pegados uno a otro, la de abajo cae encima del borde del de arriba y
      // se ve tachada. Se mide que ningún par de campos se toque.
      await montar(tester);

      for (final categoria in Categoria.values) {
        await pulsar(tester, find.byKey(Key('abrir-${categoria.name}')));

        final cajas = <Rect>[
          for (final campo in find.byType(TextField).evaluate())
            tester.getRect(find.byWidget(campo.widget)),
        ];
        cajas.sort((a, b) => a.top.compareTo(b.top));

        for (var i = 1; i < cajas.length; i++) {
          expect(
            cajas[i].top,
            greaterThan(cajas[i - 1].bottom),
            reason:
                '${categoria.nombre}: dos campos se tocan, y la etiqueta del '
                'de abajo cae sobre el borde del de arriba',
          );
        }

        await pulsar(tester, find.byIcon(Icons.arrow_back));
      }
    });
  });
}
