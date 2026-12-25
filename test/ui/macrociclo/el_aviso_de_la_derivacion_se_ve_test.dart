/// **Lo que la derivación tuvo que decir llega a la vista.**
///
/// Es la mitad del hallazgo 3 del recorrido de 2026-12-15 que no es aritmética:
/// «la razón queda dentro de los avisos de la derivación; la pantalla de
/// revisión no la sube a la vista». Antes `estructura.dart` guardaba y navegaba
/// sin que nadie leyera `derivado.avisos`, así que una semana absorbida se
/// perdía en silencio y él no sabía por qué salían menos sesiones de las que la
/// pantalla anterior prometía.
///
/// Se busca **por clave**, nunca por su texto, y se afirma primero que existe lo
/// que se va a mirar (017).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/macrociclo/guardar_macrociclo.dart';

import 'ayuda_macrociclo.dart';

void main() {
  /// El mismo macrociclo, con y sin avisos: **los dos ejes varían**, que es lo
  /// que impide que esto pase en vacío.
  MacrocicloGuardado conAvisos(
    MacrocicloGuardado base,
    List<String> avisos,
  ) => MacrocicloGuardado(
    macrociclo: base.macrociclo,
    mesociclos: base.mesociclos,
    avisos: avisos,
  );

  testWidgets('con avisos, la pantalla los enseña', (tester) async {
    final repos = RepositoriosDelMacrociclo();
    final base = await macrocicloGuardado(repos);

    await tester.pumpWidget(
      montarRevision(
        repos: repos,
        guardado: conAvisos(base, const [
          'El bloque de acumulación tenía 3 días sueltos al final y se '
          'sumaron a la última semana, que queda de 10 días.',
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('avisos-de-la-derivacion')),
      findsOneWidget,
      reason: 'la derivación tuvo algo que decir y la pantalla se lo calló',
    );
  });

  testWidgets('el texto del aviso llega entero, carácter a carácter', (
    tester,
  ) async {
    final repos = RepositoriosDelMacrociclo();
    final base = await macrocicloGuardado(repos);
    const elAviso =
        'El bloque de acumulación tenía 3 días sueltos al final y se '
        'sumaron a la última semana, que queda de 10 días.';

    await tester.pumpWidget(
      montarRevision(
        repos: repos,
        guardado: conAvisos(base, const [elAviso]),
      ),
    );
    await tester.pumpAndSettle();

    // Flutter recorta el texto en silencio: se compara el dato, no lo pintado.
    expect(find.byKey(const Key('avisos-de-la-derivacion')), findsOneWidget);
    final textos = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(const Key('avisos-de-la-derivacion')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .toList();
    expect(
      textos,
      contains(elAviso),
      reason: 'el aviso se enseña recortado o reescrito: los textos que hay '
          'son $textos',
    );
  });

  testWidgets('SIN avisos no se pinta un bloque vacío', (tester) async {
    // **El otro eje.** Sin esto, la prueba de arriba pasaría igual con un aviso
    // que saliera siempre, dijera algo o no.
    final repos = RepositoriosDelMacrociclo();
    final base = await macrocicloGuardado(repos);

    await tester.pumpWidget(
      montarRevision(repos: repos, guardado: conAvisos(base, const [])),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('avisos-de-la-derivacion')),
      findsNothing,
      reason: 'un bloque de avisos sin ningún aviso que dar',
    );
  });

  testWidgets('varios avisos salen todos, no solo el primero', (tester) async {
    final repos = RepositoriosDelMacrociclo();
    final base = await macrocicloGuardado(repos);

    await tester.pumpWidget(
      montarRevision(
        repos: repos,
        guardado: conAvisos(base, const ['Primero.', 'Segundo.', 'Tercero.']),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('avisos-de-la-derivacion')), findsOneWidget);
    for (final cual in ['Primero.', 'Segundo.', 'Tercero.']) {
      expect(
        find.descendant(
          of: find.byKey(const Key('avisos-de-la-derivacion')),
          matching: find.text(cual),
        ),
        findsOneWidget,
        reason: 'falta «$cual»: el bloque se queda con el primero',
      );
    }
  });
}
