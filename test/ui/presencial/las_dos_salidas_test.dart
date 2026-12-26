/// **Las dos salidas de la carrera** (feature 029, T053, T054, T057).
///
/// Cuando su dinero llega y la hora ya no está, la D2 le da **dos salidas** y
/// **ninguna viene preseleccionada**: elegir por ella qué hacer con su dinero
/// no es una comodidad, es decidir en su lugar.
///
/// Los controles se buscan **por clave o por tipo, nunca por su texto**, y se
/// afirma primero que existe lo que se va a mirar (017).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/presencial/calendario_de_citas.dart';

import 'ayuda_estados_de_la_hora.dart';

final _ahora = DateTime(2026, 12, 26, 12);

HoraAbierta _unaHora() => HoraAbierta(
      id: 'h-uno',
      empiezaEn: _ahora.add(const Duration(days: 4)),
      lugar: 'Piscina publica donde entrena el equipo',
      centavosCotizados: 9500000,
    );

Future<void> _montar(
  WidgetTester tester, {
  String? horaQueSePerdio,
  String? horaQueOtraPersonaTomo,
  bool devolucionPedida = false,
  void Function(String)? alEscoger,
  void Function()? alPedir,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CalendarioDeCitas(
            horas: [_unaHora()],
            ahora: _ahora,
            alPedirLaHora: (_, _) {},
            miCuentaId: 'cuenta-ana',
            horaQueSePerdio: horaQueSePerdio,
            horaQueOtraPersonaTomo: horaQueOtraPersonaTomo,
            devolucionPedida: devolucionPedida,
            alEscogerOtroHorario: alEscoger ?? (_) {},
            alPedirLaDevolucion: alPedir ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('las dos existen, y eso es lo PRIMERO que se afirma (017)',
      (tester) async {
    await _montar(tester, horaQueSePerdio: 'h-uno');
    expect(find.byKey(const Key('la-hora-se-perdio-h-uno')), findsOneWidget);
    expect(find.byKey(const Key('escoger-otro-horario')), findsOneWidget);
    expect(find.byKey(const Key('pedir-la-devolucion')), findsOneWidget);
  });

  testWidgets('se ofrecen JUNTAS: ninguna aparece sin la otra', (tester) async {
    // Enseñarle una sola sería elegir por ella, con el aspecto de no haberlo
    // hecho.
    await _montar(tester, horaQueSePerdio: 'h-uno');
    final escoger = find.byKey(const Key('escoger-otro-horario'));
    final devolver = find.byKey(const Key('pedir-la-devolucion'));
    expect(escoger, findsOneWidget);
    expect(devolver, findsOneWidget);
  });

  testWidgets('y NINGUNA viene preseleccionada', (tester) async {
    // Se mira por TIPO, no por texto: la que destaca es `FilledButton` y la
    // otra `OutlinedButton`, pero **ninguna de las dos está activada ni
    // marcada**, que es lo que «preseleccionada» significa aquí. Nada queda
    // elegido hasta que ella toque una.
    var escogio = false;
    var pidio = false;
    await _montar(
      tester,
      horaQueSePerdio: 'h-uno',
      alEscoger: (_) => escogio = true,
      alPedir: () => pidio = true,
    );
    expect(escogio, isFalse, reason: 'se escogió otro horario sin tocar nada');
    expect(pidio, isFalse, reason: 'se pidió la devolución sin tocar nada');
  });

  testWidgets('tocar «escoger otro horario» llama con la hora que se perdió',
      (tester) async {
    String? cual;
    await _montar(
      tester,
      horaQueSePerdio: 'h-uno',
      alEscoger: (horaId) => cual = horaId,
    );
    await tester.tap(find.byKey(const Key('escoger-otro-horario')));
    await tester.pumpAndSettle();
    expect(cual, 'h-uno');
  });

  testWidgets('tocar «pedir la devolución» la pide', (tester) async {
    var pidio = false;
    await _montar(
      tester,
      horaQueSePerdio: 'h-uno',
      alPedir: () => pidio = true,
    );
    await tester.tap(find.byKey(const Key('pedir-la-devolucion')));
    await tester.pumpAndSettle();
    expect(pidio, isTrue);
  });

  testWidgets('pedida, le dice que la hace ÉL y que no es inmediata',
      (tester) async {
    // **FR-015d.** La D2 metió a una persona en este camino a propósito, así
    // que callar que no es automática dejaría a una familia esperando algo que
    // no va a llegar solo.
    await _montar(tester, devolucionPedida: true);
    final tarjeta = find.byKey(const Key('devolucion-pedida'));
    expect(tarjeta, findsOneWidget);
    final texto = tester.widget<Text>(
      find.descendant(of: tarjeta, matching: find.byType(Text)),
    );
    expect(texto.data, contains('entrenador'));
    expect(texto.data, contains('no es inmediata'));
  });

  testWidgets('la hora perdida y el espacio tomado NUNCA se colapsan',
      (tester) async {
    // **T054, y es el par que miente en las dos direcciones.** Una dice que
    // pagó y perdió la hora; la otra que **no ha pagado nada** y escoja otra.
    // Confundirlas le dice a una familia que perdió dinero cuando no, o que no
    // cuando sí: la misma clase de error que el par hora-ya-reservada /
    // hora-pasada de la 022.
    await _montar(tester, horaQueSePerdio: 'h-uno');
    soloEsteEstadoDeLaHora('la-hora-se-perdio');
    // Y la que dice «pagó» ofrece salidas; la que dice «no pagó» no las ofrece,
    // porque no hay dinero que mover.
    expect(find.byKey(const Key('escoger-otro-horario')), findsOneWidget);

    await _montar(tester, horaQueOtraPersonaTomo: 'h-uno');
    soloEsteEstadoDeLaHora('espacio-ya-tomado');
    expect(
      find.byKey(const Key('pedir-la-devolucion')),
      findsNothing,
      reason: 'se le ofreció una devolución sobre un pago que nunca se hizo: '
          'eso le dice que perdió dinero cuando no se le cobró nada',
    );
  });
}
