/// **I23: una cita se traslada como mucho una vez.**
///
/// Esta prueba traslada una cita **DOS VECES**, y eso es lo que hace medible al
/// control 6: contra una suite que solo traslada una vez, quitar la comprobación
/// de `yaSeTraslado` pasaría en verde porque nunca se llegaría al segundo
/// intento.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/trasladar_la_cita.dart';

import 'ayuda_presencial.dart';

void main() {
  final ahora = DateTime(2026, 12, 24, 12);
  final futura = DateTime(2026, 12, 30, 10);

  test('una cita sin trasladar se traslada', () async {
    final citas = CitasDeMentira();
    final r = await trasladarLaCita(
      cita: unaCita(),
      aHora: unaHora(id: 'h-dos', empiezaEn: futura),
      citas: citas,
      ahora: ahora,
    );
    expect(r, isA<SeTraslado>());
  });

  test('y la hora vieja vuelve a quedar libre (FR-025)', () async {
    final citas = CitasDeMentira();
    await trasladarLaCita(
      cita: unaCita(horaId: 'h-vieja'),
      aHora: unaHora(id: 'h-dos', empiezaEn: futura),
      citas: citas,
      ahora: ahora,
    );
    expect(citas.loQueSePidio, contains('soltarLaHora:h-vieja'));
  });

  test('TRASLADAR DOS VECES: el segundo intento se niega (I23)', () async {
    final citas = CitasDeMentira();
    var cita = unaCita();

    // Primero.
    final uno = await trasladarLaCita(
      cita: cita,
      aHora: unaHora(id: 'h-dos', empiezaEn: futura),
      citas: citas,
      ahora: ahora,
    );
    expect(uno, isA<SeTraslado>());

    // El campo pasa a verdadero, que es lo único que hace exigible el «una vez».
    cita = unaCita(yaSeTraslado: true);

    // **Segundo. Este es el que mide.**
    final dos = await trasladarLaCita(
      cita: cita,
      aHora: unaHora(id: 'h-tres', empiezaEn: futura),
      citas: citas,
      ahora: ahora,
    );
    expect(
      dos,
      isA<YaSeTrasladoUnaVez>(),
      reason: 'una cita se traslada UNA vez: faltar a la trasladada obliga a '
          'pagar una cita nueva, y eso se le dijo a la familia antes de pagar',
    );
    expect(
      citas.loQueSePidio.where((p) => p.startsWith('trasladarLaCita')).length,
      1,
      reason: 'el segundo traslado llegó hasta el puerto: la primera puerta no '
          'lo paró',
    );
  });

  test('una cita devuelta ya no se traslada', () async {
    final citas = CitasDeMentira();
    final r = await trasladarLaCita(
      cita: unaCita(devueltaEn: ahora),
      aHora: unaHora(id: 'h-dos', empiezaEn: futura),
      citas: citas,
      ahora: ahora,
    );
    expect(r, isA<NoSePudoTrasladar>());
  });

  test('no se traslada a una hora que no está libre', () async {
    final citas = CitasDeMentira();
    final r = await trasladarLaCita(
      cita: unaCita(),
      aHora: unaHora(id: 'h-dos', empiezaEn: futura, reservadaPor: 'u-otra'),
      citas: citas,
      ahora: ahora,
    );
    expect(r, isA<NoSePudoTrasladar>());
  });
}
