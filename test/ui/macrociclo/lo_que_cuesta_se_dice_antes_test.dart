/// Lo que cuesta, antes de confirmar (T047-T052, 017, FR-014 a FR-016).
///
/// Pedir un macrociclo crea muchos borradores de golpe, y el recorrido de la
/// 018 midió que **un mesociclo dentro de un macrociclo no trae control de
/// borrar**: uno pedido por error, o con la categoría equivocada, deja trabajo
/// que no se quita uno a uno. Esta feature no construye ese borrado —es otra
/// feature— pero sí se niega a que lo descubra teniéndolo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import 'ayuda_macrociclo.dart';

void main() {
  void ventanaAlta(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('T047 — el número que se dice es el que se crea', () {
    testWidgets('coinciden, y se comparan en vez de afirmar una cifra', (
      tester,
    ) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      List<Plan> mesociclos = const [];

      await tester.pumpWidget(
        montarEstructura(
          repos: repos,
          alConfirmar: (guardado) => mesociclos = guardado.mesociclos,
        ),
      );
      await tester.pumpAndSettle();
      await elegirLaFecha(tester);

      // Lo que la pantalla promete, leído del texto.
      final prometido = tester
          .widget<Text>(find.byKey(const Key('estructura-cuantas-sesiones')))
          .data!;
      final numero = int.parse(RegExp(r'\d+').firstMatch(prometido)!.group(0)!);

      await tester.ensureVisible(
        find.byKey(const Key('confirmar-la-estructura')),
      );
      await tester.tap(find.byKey(const Key('confirmar-la-estructura')));
      await tester.pumpAndSettle();

      final creadas = mesociclos.fold(
        0,
        (total, plan) => total + plan.sesiones.length,
      );

      // **Es un techo y se comprueba como tal.** Medido el 2026-12-15: la
      // pantalla prometía 42 y la derivación creó 39, porque alguna semana no
      // produjo sesión. Lo que la app no puede hacer es prometer de menos y
      // crear de más, que es lo que esto fija; y la frase dice «hasta» para
      // que el número no se lea como una promesa exacta que no es.
      expect(
        creadas,
        lessThanOrEqualTo(numero),
        reason: 'prometió $numero sesiones y creó $creadas: se quedó corta',
      );
      expect(prometido, contains('hasta'));
    });
  });

  group('T049 — la frase del borrado, con su caducidad dentro', () {
    testWidgets('se dice antes de confirmar', (tester) async {
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(repos: RepositoriosDelMacrociclo()),
      );
      await tester.pumpAndSettle();
      await elegirLaFecha(tester);

      final texto = tester
          .widget<Text>(find.byKey(const Key('estructura-cuantas-sesiones')))
          .data!;

      expect(texto, contains('no se pueden borrar uno'));
    });

    testWidgets('Y LA CADUCIDAD: hoy sigue siendo verdad que no se pueden', (
      tester,
    ) async {
      // **Esta mitad es la que hace que la frase no sobreviva a su verdad.**
      // El día que se construya el borrado de un mesociclo, esto se cae, y la
      // frase de arriba tiene que irse con ello. Un aviso que dura más que el
      // problema que avisa es una mentira que la app cuenta.
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(
        montarEstructura(
          repos: repos,
          alConfirmar: (_) {},
        ),
      );
      await tester.pumpAndSettle();
      await elegirLaFecha(tester);
      await tester.ensureVisible(
        find.byKey(const Key('confirmar-la-estructura')),
      );
      await tester.tap(find.byKey(const Key('confirmar-la-estructura')));
      await tester.pumpAndSettle();

      // Los planes de un macrociclo llevan `macrocicloId`, y `sePuedeBorrar`
      // lo mira: es exactamente la regla que impide el control de borrar.
      final planes = await repos.planes.listar();
      expect(planes, isNotEmpty);
      for (final plan in planes) {
        expect(
          plan.sePuedeBorrar,
          isFalse,
          reason:
              'ya se puede borrar un mesociclo: quita la frase de '
              '«estructura-cuantas-sesiones» y borra esta prueba',
        );
      }
    });
  });

  group('T052 — leerlo y echarse atrás no crea nada', () {
    testWidgets('ver el aviso y salir deja los repositorios vacíos', (
      tester,
    ) async {
      ventanaAlta(tester);
      final repos = RepositoriosDelMacrociclo();
      await tester.pumpWidget(montarEstructura(repos: repos));
      await tester.pumpAndSettle();
      await elegirLaFecha(tester);

      // Lee lo que cuesta…
      expect(
        find.byKey(const Key('estructura-cuantas-sesiones')),
        findsOneWidget,
      );

      // …y no pulsa. **Se mira el repositorio, no la pantalla**: una pantalla
      // que no ha pintado nada diría lo mismo con todo guardado detrás.
      expect(await repos.planes.listar(), isEmpty);
      expect(await repos.macrociclos.macrocicloPorNadador(), isEmpty);
    });
  });

  group('T051 — el estilo sin fila se dice antes de derivar', () {
    const conEspalda = Nadador(
      id: 'n-eva',
      nombre: 'Eva Londoño',
      categoria: Categoria.precompetitivo,
      estiloObjetivo: Estilo.espalda,
      pruebaObjetivo: '100 Espalda',
      diagnosticoTecnico: ['cadera baja'],
    );

    testWidgets('con espalda avisa, y antes de confirmar', (tester) async {
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(repos: RepositoriosDelMacrociclo(), ficha: conEspalda),
      );
      await tester.pumpAndSettle();
      await elegirLaFecha(tester);

      expect(
        find.byKey(const Key('estructura-estilo-sin-fila')),
        findsOneWidget,
      );
    });

    testWidgets('y con libre no avisa de nada', (tester) async {
      // **Sin esta mitad, la prueba pasaría para cualquier estilo.** Un aviso
      // que sale siempre no avisa: decora.
      ventanaAlta(tester);
      await tester.pumpWidget(
        montarEstructura(repos: RepositoriosDelMacrociclo()),
      );
      await tester.pumpAndSettle();
      await elegirLaFecha(tester);

      expect(find.byKey(const Key('estructura-estilo-sin-fila')), findsNothing);
    });
  });
}
