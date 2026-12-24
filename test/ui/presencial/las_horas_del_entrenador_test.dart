/// La pantalla de él: abrir horas, cotizarlas, y la devolución que solo él tiene.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/presencial/horas_del_entrenador.dart';

import '../../dominio/presencial/ayuda_presencial.dart';

Future<void> _montar(
  WidgetTester tester, {
  List<HoraAbierta> horas = const [],
  List<CitaPresencial> citas = const [],
  void Function(DateTime, String, int)? alAbrir,
  void Function(String)? alRetirar,
  void Function(CitaPresencial)? alNoPoderAsistir,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: HorasDelEntrenador(
            horas: horas,
            ahora: DateTime(2026, 12, 24, 12),
            alAbrirUnaHora: alAbrir ?? (_, _, _) {},
            alRetirarUnaHora: alRetirar ?? (_) {},
            citas: citas,
            alNoPoderAsistir: alNoPoderAsistir,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el lugar viene puesto a la piscina de siempre', (tester) async {
    await _montar(tester);
    expect(find.byKey(const Key('lugar-de-la-hora')), findsOneWidget);
    final campo = tester.widget<TextField>(
      find.byKey(const Key('lugar-de-la-hora')),
    );
    // **Carácter a carácter.** Y no es dato personal: es su sitio de trabajo.
    expect(campo.controller!.text, piscinaDeSiempre);
  });

  testWidgets('una cotización bajo el suelo se niega y lo dice', (tester) async {
    var abiertas = 0;
    await _montar(tester, alAbrir: (_, _, _) => abiertas++);

    await tester.enterText(
      find.byKey(const Key('cotizacion-de-la-hora')),
      (sueloDeLaSesionPresencial - 1).toString(),
    );
    await tester.tap(find.byKey(const Key('abrir-una-hora')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cotizacion-bajo-el-suelo')), findsOneWidget);
    expect(abiertas, 0, reason: 'se abrió una hora por debajo del suelo');
  });

  testWidgets('una cotización en el suelo exacto SÍ se abre', (tester) async {
    var abiertas = 0;
    await _montar(tester, alAbrir: (_, _, _) => abiertas++);

    await tester.enterText(
      find.byKey(const Key('cotizacion-de-la-hora')),
      sueloDeLaSesionPresencial.toString(),
    );
    await tester.tap(find.byKey(const Key('abrir-una-hora')));
    await tester.pumpAndSettle();

    expect(abiertas, 1);
    expect(find.byKey(const Key('cotizacion-bajo-el-suelo')), findsNothing);
  });

  testWidgets('ve EXACTAMENTE lo que verá la familia, carácter a carácter', (
    tester,
  ) async {
    final hora = unaHora(lugar: 'Piscina pública, carril 3');
    await _montar(tester, horas: [hora]);

    expect(find.byKey(const Key('ver-la-hora-h-uno')), findsOneWidget);
    final fila = tester.widget<ListTile>(
      find.byKey(const Key('ver-la-hora-h-uno')),
    );
    expect((fila.title! as Text).data, 'Piscina pública, carril 3');
    expect((fila.subtitle! as Text).data, pesos(hora.centavosCotizados));
  });

  testWidgets('puede retirar una hora que nadie pagó', (tester) async {
    await _montar(tester, horas: [unaHora()]);
    expect(find.byKey(const Key('retirar-la-hora-h-uno')), findsOneWidget);
  });

  testWidgets('pero el botón de retirar NO ESTÁ si ya está pagada (FR-006)', (
    tester,
  ) async {
    await _montar(tester, horas: [unaHora(reservadaPor: 'u-ana')]);
    // La fila sigue, para que la vea; el botón se QUITA, no se apaga.
    expect(find.byKey(const Key('ver-la-hora-h-uno')), findsOneWidget);
    expect(
      find.byKey(const Key('retirar-la-hora-h-uno')),
      findsNothing,
      reason: 'una cita comprada no es suya para borrarla',
    );
  });

  testWidgets('la devolución por SU ausencia existe solo aquí', (tester) async {
    await _montar(
      tester,
      citas: [unaCita()],
      alNoPoderAsistir: (_) {},
    );
    expect(find.byKey(const Key('no-pude-asistir-c-uno')), findsOneWidget);
  });

  testWidgets('y no vuelve a salir sobre una cita ya devuelta', (tester) async {
    await _montar(
      tester,
      citas: [unaCita(devueltaEn: DateTime(2026, 12, 23))],
      alNoPoderAsistir: (_) {},
    );
    expect(find.byKey(const Key('no-pude-asistir-c-uno')), findsNothing);
  });
}
