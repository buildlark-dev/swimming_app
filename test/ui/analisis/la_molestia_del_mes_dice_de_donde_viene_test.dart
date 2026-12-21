/// FR-004 en su pantalla — la molestia del mes de prueba dice de dónde viene.
///
/// Dos cosas, y la segunda existe para que la primera no pase en vacío:
///
/// 1. Una molestia del mes de prueba **lleva su marca**.
/// 2. **El control**: una molestia de un plan suyo **no la lleva**. Sin este
///    caso, una pantalla que marcara todas pasaría la primera.
///
/// Y la marca se busca **por su clave**, nunca por su texto. La fase 10 de la
/// feature 023 cazó dos pruebas que medían la etiqueta, y una pasaba con el
/// cerrojo quitado porque el botón dice otra cosa mientras firma.
///
/// Antes de mirar la marca se afirma que la sección existe, que es la regla de
/// la feature 017: una afirmación sobre algo que no se montó no mide nada.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';

import 'ayuda_analisis.dart';

void main() {
  /// El identificador del registro es determinista, así que la clave de la
  /// marca se puede construir igual que la construye la pantalla.
  String claveDe(RegistroDeSesion registro) =>
      'molestia-del-mes-de-prueba-${registro.id}';

  testWidgets('la del mes de prueba lleva su marca', (tester) async {
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    // El plan del mes es el de ella: así lo guarda la feature 013.
    final delMes = conMolestia(sesionId: 's-del-mes-1', planId: 'n-ana');
    repos.registros.sembrar(delMes);

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    // Primero, que la sección de molestias esté montada (regla de la 017).
    expect(
      find.byKey(const Key('molestias-de-n-ana')),
      findsOneWidget,
      reason: 'sin la sección, buscar la marca dentro no mide nada',
    );

    expect(find.byKey(Key(claveDe(delMes))), findsOneWidget);
  });

  testWidgets('una de un plan suyo NO la lleva', (tester) async {
    // **El control.**
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    final deSuPlan = conMolestia(
      sesionId: 's-que-ya-no-esta',
      planId: 'plan-1',
    );
    repos.registros.sembrar(deSuPlan);

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('molestias-de-n-ana')),
      findsOneWidget,
      reason: 'la molestia huérfana de su propio plan sigue llegando',
    );

    expect(
      find.byKey(Key(claveDe(deSuPlan))),
      findsNothing,
      reason:
          'ausente, no una marca que diga «no»: esta sí salió de un plan que '
          'él escribió',
    );
  });

  testWidgets('la marca no saca la molestia de su sección', (tester) async {
    // El principio VIII ya le da su sitio, arriba y aparte. Esto solo dice de
    // dónde salió: no la mueve, no la filtra y no la reordena.
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    final delMes = conMolestia(sesionId: 's-del-mes-1', planId: 'n-ana');
    repos.registros.sembrar(delMes);

    await tester.pumpWidget(
      montarLectura(repos: repos, macrocicloId: macrocicloId),
    );
    await tester.pumpAndSettle();

    final seccion = find.byKey(const Key('molestias-de-n-ana'));
    expect(seccion, findsOneWidget);

    expect(
      find.descendant(of: seccion, matching: find.byKey(Key(claveDe(delMes)))),
      findsOneWidget,
      reason: 'la marca vive dentro de la sección de molestias',
    );
  });

  testWidgets('y al 200% de letra sigue cabiendo', (tester) async {
    final repos = ReposDeAnalisis();
    final macrocicloId = await repos.sembrarMacrociclo();

    final delMes = conMolestia(sesionId: 's-del-mes-1', planId: 'n-ana');
    repos.registros.sembrar(delMes);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: montarLectura(repos: repos, macrocicloId: macrocicloId),
      ),
    );
    await tester.pumpAndSettle();

    // Que esté: si no, «no se desborda» sería cierto por vacío.
    expect(find.byKey(Key(claveDe(delMes))), findsOneWidget);

    expect(
      tester.takeException(),
      isNull,
      reason: 'con la letra al doble la marca no puede desbordarse',
    );

    // Y que no esté recortada, que no es lo mismo: el recorte no lanza nada.
    final parrafo = tester.renderObject<RenderParagraph>(
      find.byKey(Key(claveDe(delMes))),
    );
    expect(
      parrafo.size.width,
      greaterThanOrEqualTo(parrafo.getMinIntrinsicWidth(double.infinity)),
      reason: 'la frase tiene que caber, no recortarse',
    );
  });
}
