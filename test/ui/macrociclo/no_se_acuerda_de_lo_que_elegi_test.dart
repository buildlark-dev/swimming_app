/// El déficit se pregunta cada vez (T039-T042, 017, FR-011, FR-011b).
///
/// Él decidió que cuando el tiempo no alcanza **no hay regla fija**: la app
/// nombra el problema, ofrece las salidas con su precio, y elige él. Es la
/// regla R3 del principio I aplicada a un caso donde todas las respuestas
/// cuestan algo real —una fase fuera, o un mínimo roto—, así que un valor por
/// defecto sería el software eligiendo qué parte de su metodología se
/// sacrifica, callando, en una fecha que él no escogió.
///
/// Y por lo mismo **no se acuerda**: cambiar de competencia es otro déficit,
/// con otras semanas y otro precio. Aplicarle lo que contestó para la anterior
/// sería recordar una decisión que no tomó.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_macrociclo.dart';

void main() {
  void ventanaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Una competencia a tres semanas: las fases piden cinco.
  Future<void> conPocoTiempo(WidgetTester tester) async {
    ventanaAlta(tester);
    await tester.pumpWidget(
      montarEstructura(
        repos: RepositoriosDelMacrociclo(),
        competenciaInicial: hoyDePrueba.add(const Duration(days: 21)),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('T039 — la app no elige por él', () {
    testWidgets('dice el déficit con los dos números', (tester) async {
      await conPocoTiempo(tester);

      expect(find.byKey(const Key('estructura-deficit')), findsOneWidget);
      expect(find.textContaining('las fases piden'), findsOneWidget);
    });

    testWidgets('ofrece las tres salidas y ninguna viene marcada', (
      tester,
    ) async {
      await conPocoTiempo(tester);

      for (var i = 0; i < 3; i++) {
        expect(find.byKey(Key('deficit-salida-$i')), findsOneWidget);
      }

      // **Ninguna con el visto.** Un visto puesto de antemano sería la app
      // habiendo elegido y esperando que él lo deshaga, que no es lo mismo.
      expect(find.textContaining('✓'), findsNothing);
    });

    testWidgets('al elegir una, se marca esa y solo esa', (tester) async {
      await conPocoTiempo(tester);

      await tester.ensureVisible(find.byKey(const Key('deficit-salida-1')));
      await tester.tap(find.byKey(const Key('deficit-salida-1')));
      await tester.pumpAndSettle();

      expect(find.textContaining('✓'), findsOneWidget);
    });
  });

  group('T041 — lo elegido se suelta al cambiar de fecha', () {
    testWidgets('elegir una salida y cambiar de competencia borra la marca', (
      tester,
    ) async {
      await conPocoTiempo(tester);

      await tester.ensureVisible(find.byKey(const Key('deficit-salida-1')));
      await tester.tap(find.byKey(const Key('deficit-salida-1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('✓'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('competencia-12')));
      await tester.tap(find.byKey(const Key('competencia-12')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('estructura-deficit')), findsNothing);
      expect(find.textContaining('✓'), findsNothing);
    });
  });

  // **Lo que esta prueba NO mide, dicho aquí y no escondido.**
  //
  // FR-011b pide que un segundo plazo corto vuelva a preguntar en vez de
  // aplicar lo que contestó la vez anterior. Desde esta pantalla **no se puede
  // llegar a un segundo plazo corto con los cupos**: los seis que ofrece —8,
  // 12, 14, 16, 20 y 24 semanas— están todos por encima de las cinco que las
  // fases piden como mínimo, y el primero corto solo entró por
  // `competenciaInicial`. Para encadenar dos haría falta el selector de día.
  //
  // La primera versión de este grupo pretendía medirlo y **no medía nada**:
  // iba de tres semanas a doce, donde no hay déficit, así que el ✓ desaparecía
  // por no haber panel, no por la regla. Su control —hacer que se acordara—
  // no tumbó ninguna prueba, y es lo que lo dejó al descubierto. Se cambió por
  // lo que sí se puede afirmar desde aquí: que cambiar de fecha suelta lo
  // elegido.
  //
  // **Y la reescritura tampoco se deja medir.** Su control —hacer que no
  // soltara lo elegido— volvió a no tumbar nada, por una razón que solo se ve
  // midiendo: el ✓ se pinta **dentro** del panel del déficit, y a doce semanas
  // no hay panel, así que no hay ✓ se acuerde o no. Lo que esta prueba afirma
  // es cierto y no distingue. Se queda porque documenta la regla y porque el
  // día que haya un cupo corto pasará a medir de verdad, pero T057 la lista
  // como **no medida** en lugar de contarla entre las que sí.
  //
  // La regla está implementada —lo elegido va atado a la fecha— y se comprueba
  // a mano en el quickstart V2 paso 6, que es donde sí se pueden encadenar dos
  // plazos cortos con el selector de día.

  group('T033 — y cuando sí alcanza, dice dónde van las que sobran', () {
    testWidgets('con tiempo de sobra, la frase está', (tester) async {
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(
          repos: RepositoriosDelMacrociclo(),
          competenciaInicial: competenciaDePrueba,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('estructura-donde-van-las-que-sobran')),
        findsOneWidget,
      );
    });

    testWidgets('y con déficit no, porque taparía el problema de verdad', (
      tester,
    ) async {
      // **Prueba aparte y no un segundo `pumpWidget`.** Volver a montar con
      // otra fecha no cambia nada: `_competencia` se fija en `initState`, que
      // no vuelve a correr cuando solo cambia la configuración del widget. Una
      // prueba que lo hiciera estaría midiendo la fecha anterior y diría que
      // la app falla cuando la que falla es ella.
      await conPocoTiempo(tester);

      expect(
        find.byKey(const Key('estructura-donde-van-las-que-sobran')),
        findsNothing,
      );
    });
  });
}
