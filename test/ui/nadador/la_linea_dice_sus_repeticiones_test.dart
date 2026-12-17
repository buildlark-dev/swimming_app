/// En pantalla, la línea dice las repeticiones que representa.
///
/// **La prueba de `lineas_de_parte_test.dart` mira el valor; ésta mira lo que
/// se pinta.** No es la misma cosa: el valor podía estar bien y el widget
/// seguir escribiendo otro número, que es la forma del defecto de la 016 —una
/// pantalla que inventa notación se lee bien y dice otra cosa—.
///
/// Se busca **por clave**, nunca por el texto: la fase 10 de la 023 cazó dos
/// pruebas que medían la etiqueta en vez del comportamiento.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/ui/tema/tema.dart';

Serie _tecnica(String nombre) => Serie(
  repeticiones: 2,
  distancia: 25,
  estilo: Estilo.libre,
  zona: Zona.a1,
  ejercicio: Ejercicio(
    nombre: nombre,
    nombreBase: nombre,
    estilo: Estilo.libre,
    descripcion: 'de prueba',
    errorQueCorrige: 'de prueba',
    requiereDesambiguacion: false,
  ),
);

void main() {
  /// La parte que él describió: 100 y tres bloques de 2×25, 250 m en total.
  final sesion = Sesion(
    fecha: DateTime(2026, 12, 17),
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(repeticiones: 1, distancia: 100, zona: Zona.a2),
          _tecnica('O. KICK'),
          _tecnica('BAND'),
          _tecnica('RUT L'),
        ],
      ),
      // Las otras dos vacías: el visor pinta las tres y `parteDe` lanza si
      // falta una. Vacías no se dibujan.
      const Parte(tipo: TipoParte.central),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  Future<void> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: SesionEnLectura(sesion: sesion),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('la parte declara 250 m', (tester) async {
    await montar(tester);
    expect(find.textContaining('250 m'), findsWidgets);
  });

  testWidgets('la línea agrupada dice 6×25, no 2×25', (tester) async {
    await montar(tester);

    // Primero que existe lo que vamos a mirar (la regla de la 017).
    final linea = find.byKey(const Key('linea-de-parte-inicial-1'));
    expect(linea, findsOneWidget);

    final texto = tester.widget<SelectableText>(
      find.descendant(of: linea, matching: find.byType(SelectableText)),
    );
    final escrito = texto.data!;

    expect(
      escrito,
      startsWith('6×25'),
      reason:
          'Tres series de 2×25 son seis. Escribir «2×25» le dice a quien la '
          'nada que haga 50 m donde el plan pone 150. Lo escrito: «$escrito»',
    );
    expect(escrito, isNot(contains('2×25')));
  });

  testWidgets('y cada ejercicio lleva cuántas le tocan', (tester) async {
    await montar(tester);

    final linea = find.byKey(const Key('linea-de-parte-inicial-1'));
    expect(linea, findsOneWidget);

    final escrito = tester
        .widget<SelectableText>(
          find.descendant(of: linea, matching: find.byType(SelectableText)),
        )
        .data!;

    for (final nombre in const ['O. KICK', 'BAND', 'RUT L']) {
      expect(
        escrito,
        contains('2: $nombre'),
        reason: 'falta el reparto de «$nombre». Lo escrito: «$escrito»',
      );
    }
  });

  testWidgets('la línea de una sola serie se sigue escribiendo igual', (
    tester,
  ) async {
    await montar(tester);

    final linea = find.byKey(const Key('linea-de-parte-inicial-0'));
    expect(linea, findsOneWidget);

    final escrito = tester
        .widget<SelectableText>(
          find.descendant(of: linea, matching: find.byType(SelectableText)),
        )
        .data!;

    // **L4**: una sola no es una tirada, no lleva lista y su conteo nunca
    // estuvo mal. Una línea, sin salto.
    expect(escrito, isNot(contains('\n')));
    expect(escrito, contains('100'));
  });

  testWidgets('las líneas en pantalla suman lo que la parte declara', (
    tester,
  ) async {
    await montar(tester);

    // Lo mismo que la prueba del dominio, pero leyendo lo pintado: 100 + 150.
    final primera = tester
        .widget<SelectableText>(
          find.descendant(
            of: find.byKey(const Key('linea-de-parte-inicial-0')),
            matching: find.byType(SelectableText),
          ),
        )
        .data!;
    final segunda = tester
        .widget<SelectableText>(
          find.descendant(
            of: find.byKey(const Key('linea-de-parte-inicial-1')),
            matching: find.byType(SelectableText),
          ),
        )
        .data!;

    expect(primera, contains('100'));
    expect(segunda, startsWith('6×25'));
    // 100 + 6×25 = 250, que es lo que la cabecera dice.
  });
}
