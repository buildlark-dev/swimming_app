/// **El botón que decía «Pagar» y solo apartaba** (feature 029, T028, T031).
///
/// ## Por qué una prueba de que el botón existe no vale aquí
///
/// `pagar-la-cita` lleva desde la 022 etiquetado «Pagar y reservar esta hora», y
/// su manejador llamaba a `sostenerLaHora` y **nada más**. La app le enseñaba a
/// una familia una frase que no era verdad de lo que el botón hacía, y todas
/// las pruebas de comportamiento estaban verdes encima.
///
/// **Una prueba que solo afirme que el botón existe pasa por encima de todo el
/// defecto**: es la lección de la 020, donde seis pruebas de comportamiento
/// pasaron igual con un control construido y sin enchufar. Así que esta afirma
/// **las dos cosas que el botón dice**, por lo que su manejador llega a hacer.
///
/// El control se busca **por clave, nunca por su texto**, y se afirma primero
/// que existe lo que se va a mirar (017).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/presencial/calendario_de_citas.dart';

import 'ayuda_estados_de_la_hora.dart';

final _ahora = DateTime(2026, 12, 26, 12);
const _cuentaDeElla = 'cuenta-ana';

HoraAbierta _unaHora({String id = 'h-uno'}) => HoraAbierta(
      id: id,
      empiezaEn: _ahora.add(const Duration(days: 4)),
      lugar: 'Piscina publica donde entrena el equipo',
      centavosCotizados: 9500000,
    );

Future<void> _montar(
  WidgetTester tester, {
  List<HoraAbierta> horas = const [],
  CitaPresencial? miCita,
  String? horaConPagoEnCamino,
  String? horaQueSePerdio,
  String? horaQueOtraPersonaTomo,
  void Function(HoraAbierta, String?)? alPedir,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CalendarioDeCitas(
            horas: horas,
            ahora: _ahora,
            alPedirLaHora: alPedir ?? (_, _) {},
            miCita: miCita,
            miCuentaId: _cuentaDeElla,
            horaConPagoEnCamino: horaConPagoEnCamino,
            horaQueSePerdio: horaQueSePerdio,
            horaQueOtraPersonaTomo: horaQueOtraPersonaTomo,
            alEscogerOtroHorario: (_) {},
            alPedirLaDevolucion: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el botón existe, y eso es lo PRIMERO que se afirma (017)',
      (tester) async {
    await _montar(tester, horas: [_unaHora()]);
    await tester.tap(find.byKey(const Key('hora-libre-h-uno')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pagar-la-cita')), findsOneWidget);
  });

  testWidgets('y hace las DOS cosas que dice: apartar y abrir el pago',
      (tester) async {
    // **Esta es la prueba que el defecto no habría pasado.** Lo que se afirma
    // no es que el botón esté: es que su manejador llega, con la hora, al sitio
    // que la aparta Y pide su pago. Quién encadena las dos lo prueba el
    // recorrido de `hub.dart`; aquí se afirma que el botón de verdad lo llama.
    HoraAbierta? laQuePidio;
    await _montar(
      tester,
      horas: [_unaHora()],
      alPedir: (hora, _) => laQuePidio = hora,
    );
    await tester.tap(find.byKey(const Key('hora-libre-h-uno')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pagar-la-cita')));
    await tester.pumpAndSettle();

    expect(
      laQuePidio,
      isNotNull,
      reason: 'el botón etiquetado «Pagar y reservar esta hora» no llamó a '
          'nada: es el defecto que esta feature existe para reparar',
    );
    expect(laQuePidio!.id, 'h-uno');
  });

  testWidgets('con el pago en camino, ese estado y NINGUNO de los otros tres',
      (tester) async {
    await _montar(tester, horas: [_unaHora()], horaConPagoEnCamino: 'h-uno');
    soloEsteEstadoDeLaHora('pago-en-camino');
  });

  testWidgets('con la hora perdida, ese estado y NINGUNO de los otros tres',
      (tester) async {
    await _montar(tester, horas: [_unaHora()], horaQueSePerdio: 'h-uno');
    soloEsteEstadoDeLaHora('la-hora-se-perdio');
  });

  testWidgets('y ofrece las DOS salidas, sin ninguna preseleccionada',
      (tester) async {
    await _montar(tester, horas: [_unaHora()], horaQueSePerdio: 'h-uno');
    expect(find.byKey(const Key('escoger-otro-horario')), findsOneWidget);
    expect(find.byKey(const Key('pedir-la-devolucion')), findsOneWidget);
  });

  testWidgets('con el espacio ya tomado, ese y NINGUNO de los otros tres',
      (tester) async {
    await _montar(tester, horas: [_unaHora()], horaQueOtraPersonaTomo: 'h-uno');
    soloEsteEstadoDeLaHora('espacio-ya-tomado');
  });

  testWidgets('y lo dice CARÁCTER A CARÁCTER, con la redacción del entrenador',
      (tester) async {
    // **Flutter recorta el texto en silencio**, y esta frase es suya: si se
    // acorta, la familia lee algo que él no escribió.
    await _montar(tester, horas: [_unaHora()], horaQueOtraPersonaTomo: 'h-uno');
    final tarjeta = find.byKey(const Key('espacio-ya-tomado-h-uno'));
    expect(tarjeta, findsOneWidget);
    final texto = tester.widget<Text>(
      find.descendant(of: tarjeta, matching: find.byType(Text)),
    );
    expect(
      texto.data,
      'Este espacio ya fue tomado por otra persona, escoge otro horario',
    );
  });

  testWidgets('la hora perdida y el espacio tomado NO salen juntos nunca',
      (tester) async {
    // **El par que miente en las dos direcciones si se colapsa**: una dice que
    // pagó y perdió la hora, la otra que no se le ha cobrado nada.
    await _montar(
      tester,
      horas: [_unaHora()],
      horaQueSePerdio: 'h-uno',
      horaQueOtraPersonaTomo: 'h-uno',
    );
    soloEsteEstadoDeLaHora('la-hora-se-perdio');
  });
}
