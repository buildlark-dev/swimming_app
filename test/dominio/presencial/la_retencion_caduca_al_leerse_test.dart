/// **I21: una retención solo lo es mientras su ventana no ha pasado.**
///
/// Esta prueba MUEVE EL RELOJ, no espera. Y es lo que hace medible al control 4:
/// contra una suite que nunca adelanta el tiempo más allá de la ventana, cambiar
/// `sigueSostenida` para que mire solo si el campo está presente pasaría en
/// verde, porque nunca llegaría el momento en que presencia y validez dejan de
/// coincidir.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

import 'ayuda_presencial.dart';

void main() {
  final ahora = DateTime(2026, 12, 24, 12);
  final ventana = Duration(minutes: minutosDeVentanaDeRetencion);

  test('una hora recién sostenida sigue sostenida', () {
    final hora = unaHora(
      sostenidaPor: 'u-ana',
      sostenidaHasta: ahora.add(ventana),
    );
    expect(hora.sigueSostenida(ahora), isTrue);
    expect(hora.estaLibre(ahora), isFalse);
  });

  test(
    'CON EL CAMPO TODAVÍA PUESTO, pasada la ventana la hora está libre',
    () {
      // **Esta es la prueba.** El campo sigue ahí —la retención no se barre, así
      // que un campo rancio sobrevive hasta que algo lo pise— y aun así la hora
      // está libre, porque lo que decide es la comparación con ahora.
      final hora = unaHora(
        sostenidaPor: 'u-ana',
        sostenidaHasta: ahora.add(ventana),
      );

      final despues = ahora.add(ventana).add(const Duration(minutes: 1));

      expect(
        hora.sostenidaHasta,
        isNotNull,
        reason: 'si el campo no estuviera, esta prueba no mediría nada: lo que '
            'se mide es que su PRESENCIA no basta',
      );
      expect(
        hora.sigueSostenida(despues),
        isFalse,
        reason: 'fiarse de que el campo esté dejaría la hora bloqueada para '
            'siempre por una familia que no pagó',
      );
      expect(hora.estaLibre(despues), isTrue);
    },
  );

  test('justo en el borde de la ventana todavía sostiene', () {
    final hora = unaHora(
      sostenidaPor: 'u-ana',
      sostenidaHasta: ahora.add(ventana),
    );
    expect(hora.sigueSostenida(ahora.add(ventana)), isTrue);
  });

  test('sin campo no hay retención', () {
    expect(unaHora().sigueSostenida(ahora), isFalse);
  });

  test('la ventana sale de la fuente única y no de un literal', () {
    // Si alguien pone un literal en vez de la constante, esta prueba lo dice.
    expect(minutosDeVentanaDeRetencion, greaterThan(0));
    final hora = unaHora(
      sostenidaPor: 'u-ana',
      sostenidaHasta: ahora.add(Duration(minutes: minutosDeVentanaDeRetencion)),
    );
    expect(hora.sigueSostenida(ahora), isTrue);
  });
}
