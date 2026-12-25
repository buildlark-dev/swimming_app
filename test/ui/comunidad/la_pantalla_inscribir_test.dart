/// **La pantalla de inscribir** (feature 028, T032, T037).
///
/// ## Lo que más fácil se mide mal aquí
///
/// Cuál es el control primario. Se afirma **POR TIPO** y no por posición:
/// dónde cae un botón cambia con el tamaño de la pantalla, así que una prueba
/// que mirase el orden pasaría o fallaría por razones que no tienen que ver con
/// lo que aquí se promete.
///
/// Y lo que se promete es que **el código en mano es el camino de por defecto**,
/// porque no guarda ningún dato de contacto de ella: él lo lee en voz alta y no
/// queda ninguna dirección que borrar después. El del correo alcanza a quien no
/// está delante, y el precio es guardar una forma de contactar a alguien que no
/// ha consentido nada.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';
import 'package:natacion_app/ui/comunidad/pantalla_inscribir.dart';

import '../../ayuda/dos_identidades.dart';

void main() {
  // **Los dos identificadores, con valores distintos** (FR-020).
  final ella = laQueElInscribio('ana');

  Future<void> montar(
    WidgetTester tester, {
    String? fichaRecienCreada,
    String? codigoEmitido,
    NoSePuedeInvitar? noSePudo,
    void Function(String fichaId)? alInvitarConCodigo,
    void Function(String fichaId, String correo)? alInvitarPorCorreo,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PantallaInscribir(
              alCrearFicha: (_) async => ella.ficha,
              alInvitarConCodigo: (fichaId) async =>
                  alInvitarConCodigo?.call(fichaId),
              alInvitarPorCorreo: (fichaId, correo) async =>
                  alInvitarPorCorreo?.call(fichaId, correo),
              fichaRecienCreada: fichaRecienCreada,
              codigoEmitido: codigoEmitido,
              noSePudo: noSePudo,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('sin ficha todavía, no hay a quién invitar', (tester) async {
    await montar(tester);

    // Primero que existe lo que se va a mirar (017).
    expect(find.byKey(const Key('pantalla-inscribir')), findsOneWidget);
    expect(find.byKey(const Key('crear-ficha')), findsOneWidget);
    expect(find.byKey(const Key('nombre-de-la-ficha')), findsOneWidget);
    expect(find.byKey(const Key('sin-ficha-que-invitar')), findsOneWidget);

    // Y ningún control de invitar, porque no llevaría a ninguna parte.
    expect(find.byKey(Key('invitar-con-codigo-${ella.ficha}')), findsNothing);
  });

  testWidgets(
    'el código es el PRIMARIO y el correo el secundario, afirmado por tipo',
    (tester) async {
      await montar(tester, fichaRecienCreada: ella.ficha);

      final conCodigo = find.byKey(Key('invitar-con-codigo-${ella.ficha}'));
      final porCorreo = find.byKey(Key('invitar-por-correo-${ella.ficha}'));
      expect(conCodigo, findsOneWidget);
      expect(porCorreo, findsOneWidget);

      // **Por tipo, no por posición.**
      expect(
        tester.widget(conCodigo),
        isA<FilledButton>(),
        reason:
            'el código en mano es el camino de por defecto porque no '
            'guarda ningún dato de contacto de ella',
      );
      expect(
        tester.widget(porCorreo),
        isA<OutlinedButton>(),
        reason:
            'el correo es el secundario: guarda una dirección mientras la '
            'invitación viva',
      );
    },
  );

  testWidgets('el campo del correo no está hasta que él lo pide', (
    tester,
  ) async {
    // **Ninguna casilla premarcada, y ningún campo abierto por si acaso.** Un
    // campo de correo a la vista invita a rellenarlo, y rellenarlo es guardar
    // un dato de alguien que no ha consentido nada.
    await montar(tester, fichaRecienCreada: ella.ficha);
    expect(find.byKey(const Key('correo-de-la-invitacion')), findsNothing);

    await tester.tap(find.byKey(Key('invitar-por-correo-${ella.ficha}')));
    await tester.pump();

    expect(find.byKey(const Key('correo-de-la-invitacion')), findsOneWidget);
  });

  testWidgets('el código emitido se enseña con su advertencia', (tester) async {
    await montar(
      tester,
      fichaRecienCreada: ella.ficha,
      codigoEmitido: 'BCDFGHJKMN',
    );

    final tarjeta = find.byKey(const Key('el-codigo-emitido'));
    expect(tarjeta, findsOneWidget);

    final textos = tester
        .widgetList<Text>(
          find.descendant(of: tarjeta, matching: find.byType(Text)),
        )
        .map((t) => t.data ?? '')
        .join(' ');

    // Carácter a carácter: Flutter recorta en silencio.
    expect(textos.contains('BCDFGHJKMN'), isTrue);
    // **La advertencia del portador**, que es el coste aceptado de entregar
    // algo en mano y no un detalle: quien tenga el código puede usarlo.
    expect(textos.contains('puede usarlo'), isTrue);
  });

  testWidgets('invitar pasa el id de FICHA y no el de cuenta', (tester) async {
    // **FR-020.** Si esto pasara el id de cuenta, el servidor buscaría una
    // ficha que no existe y la feature entera estaría muerta sin que nada se
    // quejara, que es lo que pasó con dos features el 2026-12-24.
    String? loQueLlego;
    await montar(
      tester,
      fichaRecienCreada: ella.ficha,
      alInvitarConCodigo: (fichaId) => loQueLlego = fichaId,
    );

    await tester.tap(find.byKey(Key('invitar-con-codigo-${ella.ficha}')));
    await tester.pump();

    expect(loQueLlego, ella.ficha);
    expect(
      loQueLlego,
      isNot(ella.cuenta),
      reason: 'los dos identificadores tienen valores distintos a propósito',
    );
  });

  testWidgets('ya es de otra comunidad: se le dice a ÉL, al invitar', (
    tester,
  ) async {
    // Que lo descubra ella al aceptar sería mandarle el problema a quien no
    // puede resolverlo (FR-012).
    await montar(
      tester,
      fichaRecienCreada: ella.ficha,
      noSePudo: NoSePuedeInvitar.yaEsDeOtraComunidad,
    );

    expect(find.byKey(const Key('ya-es-de-otra-comunidad')), findsOneWidget);
  });

  testWidgets('la pantalla no lee NADA de ella antes de que acepte', (
    tester,
  ) async {
    // **FR-009.** Lo único que se enseña de la invitación es el código, que no
    // identifica a nadie, y lo que él mismo escribió. Ni si la abrió, ni desde
    // dónde, ni la dirección a la que fue.
    await montar(
      tester,
      fichaRecienCreada: ella.ficha,
      codigoEmitido: 'BCDFGHJKMN',
    );

    final todo = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');

    for (final prohibido in const [
      'Visto',
      'Abierta',
      'Leída',
      'último acceso',
    ]) {
      expect(
        todo.contains(prohibido),
        isFalse,
        reason:
            'la pantalla no puede decir «$prohibido»: él no lee nada de '
            'ella antes de que acepte',
      );
    }
  });
}
