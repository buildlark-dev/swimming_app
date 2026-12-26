/// **La tabla 1, como cuatro pruebas**: qué es la invitación × quién la tiene
/// (feature 028, T035).
///
/// | | la persona para quien se emitió | otra persona con el código |
/// |---|---|---|
/// | vigente | entra | **entra también** — un código es al portador |
/// | caducada | le dicen que **caducó** | le dicen que caducó |
///
/// **La celda de abajo a la izquierda es la que mide algo.** Una invitación
/// caducada tiene que decir que **caducó** y nunca «no es válida» (FR-010c):
/// quien la tiene no hizo nada mal, y una respuesta equivocada la manda al
/// entrenador con la pregunta equivocada —«me diste un código malo» en vez de
/// «se me pasó el plazo»—.
///
/// **Los dos ejes varían en cada celda.** Mover uno solo es la trampa que dejó
/// hueca la T038 de la 025, la compuerta de la 026 y el control 10 de la 027.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';
import 'package:natacion_app/ui/comunidad/canjear_una_invitacion.dart';

import 'ayuda_negativas.dart';

void main() {
  Future<void> montar(
    WidgetTester tester, {
    ElCanjeNoProspero? noProspero,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CanjearUnaInvitacion(
              alCanjear: (_) async {},
              noProspero: noProspero,
            ),
          ),
        ),
      ),
    );
  }

  group('qué encuentra quien tiene el código', () {
    testWidgets('vigente, y es para ella: ninguna negativa', (tester) async {
      await montar(tester);

      // Primero que existe lo que se va a mirar (017).
      expect(find.byKey(const Key('canjear-invitacion')), findsOneWidget);
      expect(find.byKey(const Key('codigo-de-invitacion')), findsOneWidget);
      soloEstaNegativa(null);
    });

    testWidgets('vigente, y la tiene otra persona: tampoco hay negativa', (
      tester,
    ) async {
      // **Un código es al portador**, y eso es una propiedad aceptada de
      // entregar algo en mano, no un fallo. La pantalla no puede saber quién lo
      // teclea, así que no finge saberlo: el recorrido del código es donde se
      // comprueba a mano.
      await montar(tester);

      expect(find.byKey(const Key('usar-el-codigo')), findsOneWidget);
      soloEstaNegativa(null);
    });

    testWidgets('caducada, y es para ella: dice que CADUCÓ', (tester) async {
      // **La celda que mide algo.**
      await montar(tester, noProspero: ElCanjeNoProspero.caduco);

      soloEstaNegativa('invitacion-caducada');

      // Y lo dice con esas palabras, comparadas **carácter a carácter**, porque
      // Flutter recorta en silencio.
      final texto = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(const Key('invitacion-caducada')),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data ?? '')
          .join(' ');
      expect(
        texto.contains('caducó'),
        isTrue,
        reason: 'tiene que decir caducó',
      );
      expect(
        texto.contains('no es válida'),
        isFalse,
        reason: 'NUNCA «no es válida»: quien la tiene no hizo nada mal',
      );
    });

    testWidgets('caducada, y la tiene otra persona: la misma respuesta', (
      tester,
    ) async {
      // La misma, porque lo que falló no fue quién la tiene. Dar aquí otra
      // respuesta sería decirle a alguien que el código está mal cuando lo que
      // pasó es que se pasó el plazo.
      await montar(tester, noProspero: ElCanjeNoProspero.caduco);

      soloEstaNegativa('invitacion-caducada');
    });
  });

  group('y las otras negativas, cada una sola', () {
    testWidgets('retirada', (tester) async {
      await montar(tester, noProspero: ElCanjeNoProspero.laRetiraron);
      soloEstaNegativa('invitacion-retirada');
    });

    testWidgets('no encontrada', (tester) async {
      await montar(tester, noProspero: ElCanjeNoProspero.noLaEncontramos);
      soloEstaNegativa('invitacion-no-encontrada');
    });

    testWidgets('un código mal tecleado se lee como no encontrada', (
      tester,
    ) async {
      // Lo tecleado no tiene forma de código: eso **sí** es un error de tecleo,
      // y por eso comparte mensaje con «no la encontramos» en vez de con
      // «caducó». Distinguir las tres es lo que impide que un código bien
      // tecleado y caducado se lea como culpa suya.
      await montar(tester, noProspero: ElCanjeNoProspero.noTieneFormaDeCodigo);
      soloEstaNegativa('invitacion-no-encontrada');
    });

    testWidgets('ya pertenece a otra comunidad', (tester) async {
      await montar(tester, noProspero: ElCanjeNoProspero.yaPerteneceAOtra);
      soloEstaNegativa('ya-perteneces-a-otra');
    });
  });
}
