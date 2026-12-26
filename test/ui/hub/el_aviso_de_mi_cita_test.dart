/// **El aviso donde ella entra** (feature 029, T042).
///
/// Los cuatro avisos son mutuamente excluyentes y se afirman **juntos**, por un
/// solo ayudante: presencia de uno con **ausencia de los otros tres**.
///
/// Los controles se buscan **por clave, nunca por su texto**, y se afirma
/// primero que existe lo que se va a mirar (017).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/presencial/aviso_de_mi_cita.dart';

import 'ayuda_avisos_de_citas.dart';

Future<void> _montar(
  WidgetTester tester, {
  bool tieneCita = false,
  String? horaConPagoEnCamino,
  String? horaQueSePerdio,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AvisoDeMiCita(
          tieneCita: tieneCita,
          horaConPagoEnCamino: horaConPagoEnCamino,
          horaQueSePerdio: horaQueSePerdio,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin nada pendiente lo DICE, en vez de quedarse en blanco',
      (tester) async {
    // «No hay avisos» y «el aviso no se construyó» se verían iguales sin esto,
    // que es el defecto que la 022 arregló con la lectura fallida de las horas.
    await _montar(tester);
    soloEsteAviso('sin-avisos-de-citas');
  });

  testWidgets('con una cita confirmada, ese aviso y ninguno de los otros tres',
      (tester) async {
    await _montar(tester, tieneCita: true);
    soloEsteAviso('aviso-de-mi-cita');
  });

  testWidgets('con el pago en camino, ese y ninguno de los otros tres',
      (tester) async {
    await _montar(tester, horaConPagoEnCamino: 'h-uno');
    soloEsteAviso('aviso-pago-en-camino');
  });

  testWidgets('con la hora perdida, ese y ninguno de los otros tres',
      (tester) async {
    await _montar(tester, horaQueSePerdio: 'h-uno');
    soloEsteAviso('aviso-hora-perdida');
  });

  testWidgets('la hora perdida manda sobre todo lo demás', (tester) async {
    // **Es lo más urgente que tiene que leer**: su dinero está en el aire y hay
    // una elección que hacer. Un aviso de «tienes una cita» encima de eso le
    // diría que todo salió bien.
    await _montar(
      tester,
      tieneCita: true,
      horaConPagoEnCamino: 'h-uno',
      horaQueSePerdio: 'h-uno',
    );
    soloEsteAviso('aviso-hora-perdida');
  });
}
