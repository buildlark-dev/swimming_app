/// **Sus invitaciones pendientes, con la fecha** (feature 028, FR-010, T038).
///
/// La fecha no es decoración: caducar es **silencioso** (D4), así que esta lista
/// es lo único que le dice que una se está quedando rancia. El coste está
/// aceptado y escrito —él no se entera—, y esta es su mitigación.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/ui/comunidad/invitaciones_pendientes.dart';

import '../../ayuda/dos_identidades.dart';
import 'ayuda_negativas.dart';

void main() {
  final ella = laQueElInscribio('ana');

  Invitacion suInvitacion({DateTime? emitida}) => Invitacion(
    fichaId: ella.ficha,
    origen: OrigenDelIngreso.invitacion,
    estado: EstadoDelIngreso.esperando,
    emitidaEn: emitida ?? DateTime(2026, 12, 25),
    caducaEn: (emitida ?? DateTime(2026, 12, 25)).add(const Duration(days: 30)),
  );

  Future<void> montar(
    WidgetTester tester,
    List<Invitacion> invitaciones, {
    void Function(String fichaId)? alRetirar,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InvitacionesPendientes(
              invitaciones: invitaciones,
              nombrePorFicha: (_) => 'Ana María Restrepo',
              alRetirar: (fichaId) => alRetirar?.call(fichaId),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('sin ninguna, lo dice y no finge una lista', (tester) async {
    await montar(tester, const []);

    soloEstaNegativa('sin-invitaciones-pendientes');
    expect(find.byKey(const Key('invitaciones-pendientes')), findsNothing);
  });

  testWidgets('con una, enseña la FECHA en que la emitió', (tester) async {
    await montar(tester, [suInvitacion()]);

    expect(find.byKey(const Key('invitaciones-pendientes')), findsOneWidget);
    expect(find.byKey(Key('invitacion-${ella.ficha}')), findsOneWidget);

    final fecha = find.byKey(Key('emitida-el-${ella.ficha}'));
    expect(fecha, findsOneWidget);

    // Carácter a carácter: Flutter recorta en silencio.
    final texto = tester.widget<Text>(fecha).data ?? '';
    expect(
      texto,
      'Invitada el 25/12/2026',
      reason:
          'la fecha es lo único que le avisa de que una se está quedando '
          'rancia, porque caducar es silencioso',
    );
    soloEstaNegativa(null);
  });

  testWidgets('retirar pasa el id de FICHA', (tester) async {
    String? loQueLlego;
    await montar(tester, [
      suInvitacion(),
    ], alRetirar: (fichaId) => loQueLlego = fichaId);

    await tester.tap(find.byKey(Key('retirar-invitacion-${ella.ficha}')));
    await tester.pump();

    expect(loQueLlego, ella.ficha);
    expect(loQueLlego, isNot(ella.cuenta));
  });

  testWidgets('no enseña NADA de ella que él no supiera ya', (tester) async {
    // **FR-009.** Ni la dirección a la que fue, ni si la abrió. Lo que enseña es
    // el nombre que él mismo escribió al crear la ficha.
    await montar(tester, [suInvitacion()]);

    final todo = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');

    expect(todo.contains('@'), isFalse, reason: 'ninguna dirección de correo');
    for (final prohibido in const ['Visto', 'Abierta', 'Leída']) {
      expect(todo.contains(prohibido), isFalse);
    }
  });
}
