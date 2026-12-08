/// «Generar la semana» no se pone encima del último campo.
///
/// **Lo encontró el recorrido en el Pixel 7:** el botón flotaba sobre
/// «Longitud de piscina» y tapaba parte del valor. Al final de la lista no hay
/// a dónde seguir bajando, así que no era un desplazamiento que faltara: el
/// campo no tenía sitio.
///
/// Un `FloatingActionButton.extended` no empuja nada; flota sobre el `body`.
/// Quien escribe la lista es el único que puede dejarle el hueco, y con el
/// relleno igual por los cuatro lados nadie se lo dejaba.
///
/// Se mide al final del desplazamiento, que es donde se vio, y no sobre el
/// valor del relleno, que pasaría con el número puesto y el campo tapado igual.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';
import 'package:natacion_app/ui/tema/tema.dart';

void main() {
  Biblioteca biblioteca() => Biblioteca.desdeJson(
    jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  /// Lo de más abajo que se esté pintando, y el botón.
  ///
  /// Sirve para los dos casos —la pantalla de verdad y el control— porque los
  /// dos tienen la misma forma: una lista con un botón flotante encima.
  (Rect ultimo, Rect boton) loDeAbajo(WidgetTester tester) {
    final campos = <Rect>[
      for (final campo in find.byType(TextField).evaluate())
        tester.getRect(find.byWidget(campo.widget)),
    ];
    campos.sort((a, b) => a.bottom.compareTo(b.bottom));

    return (campos.last, tester.getRect(find.byType(FloatingActionButton)));
  }

  Future<void> hastaElFinal(WidgetTester tester) async {
    // Hasta que deje de moverse: lo que se busca es el final de la lista, no
    // una cantidad de desplazamiento.
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('al final de la lista, el campo queda libre', (tester) async {
    // El ancho de la ventana va a 412 × 2,34 ≈ 965: bajo `flutter test` cada
    // carácter es un cuadrado del tamaño de la letra, así que esa es la
    // relación entre texto y hueco que tiene de verdad un Pixel 7. Lo que se
    // mide aquí es vertical, y en lo vertical la letra mide lo mismo con
    // cualquier fuente; el ancho va así para que el botón salga tan largo como
    // de verdad puede ser.
    tester.view.physicalSize = const Size(965, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: PantallaPeticion(biblioteca: biblioteca(), alGenerar: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    await hastaElFinal(tester);

    final (ultimo, boton) = loDeAbajo(tester);

    expect(
      ultimo.overlaps(boton),
      isFalse,
      reason:
          'el botón se pone sobre el último campo, y al final de la lista no '
          'hay a dónde bajar para sacarlo de ahí',
    );
  });

  testWidgets('CONTROL: con el relleno parejo, sí lo tapa', (tester) async {
    // Sin esto, la prueba de arriba pasaría contra cualquier medida: hay que
    // ver que caza el defecto que se arregló. Esto es la pantalla como estaba
    // —`EdgeInsets.all(16)`— reducida a su forma.
    tester.view.physicalSize = const Size(965, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {},
            label: const Text('Generar la semana'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Sesenta, no veinte: con veinte la lista no llega a
              // desplazarse y el último campo se queda arriba, lejos del
              // botón. El control pasaba por no haber defecto que cazar.
              for (var i = 0; i < 60; i++)
                TextField(decoration: InputDecoration(labelText: 'Campo $i')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await hastaElFinal(tester);

    final (ultimo, boton) = loDeAbajo(tester);

    expect(ultimo.overlaps(boton), isTrue);
  });
}
