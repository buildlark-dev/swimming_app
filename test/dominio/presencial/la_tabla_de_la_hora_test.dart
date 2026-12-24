/// **Tabla 1: hora libre/tomada × futura/pasada. LAS CUATRO CELDAS.**
///
/// Una prueba que solo mueve un eje de una tabla de dos ejes no mide nada: es la
/// trampa que dejó hueca la T038 de la 025, la compuerta de la 026 en su primer
/// intento y el control 10 de la 027. **Los dos ejes varían en cada celda.**
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/pedir_una_cita.dart';

import 'ayuda_presencial.dart';

void main() {
  final ahora = DateTime(2026, 12, 24, 12);
  final futura = DateTime(2026, 12, 30, 10);
  final pasada = DateTime(2026, 12, 20, 10);

  group('las cuatro celdas de la hora', () {
    test('libre y futura: se puede pedir', () async {
      final citas = CitasDeMentira();
      final r = await pedirUnaCita(
        hora: unaHora(empiezaEn: futura),
        nadadorId: 'u-ana',
        citas: citas,
        ahora: ahora,
      );
      expect(r, isA<SeSostuvoLaHora>());
    });

    test('tomada y futura: dice que ya está reservada', () async {
      final citas = CitasDeMentira();
      final r = await pedirUnaCita(
        hora: unaHora(empiezaEn: futura, reservadaPor: 'u-camila'),
        nadadorId: 'u-ana',
        citas: citas,
        ahora: ahora,
      );
      expect(r, isA<LaHoraYaEstaReservada>());
    });

    test('libre y pasada: dice que pasó', () async {
      final citas = CitasDeMentira();
      final r = await pedirUnaCita(
        hora: unaHora(empiezaEn: pasada),
        nadadorId: 'u-ana',
        citas: citas,
        ahora: ahora,
      );
      expect(r, isA<LaHoraYaPaso>());
    });

    test(
      'TOMADA Y PASADA: dice que PASÓ, y esta es la celda que mide algo',
      () async {
        // **Decirle a una familia que se la tomaron implica que si no la habría
        // podido tener, y eso es FALSO cuando la hora ya pasó.** Mentiría en una
        // dirección. Las puertas corren en orden y la primera razón gana.
        final citas = CitasDeMentira();
        final r = await pedirUnaCita(
          hora: unaHora(empiezaEn: pasada, reservadaPor: 'u-camila'),
          nadadorId: 'u-ana',
          citas: citas,
          ahora: ahora,
        );
        expect(
          r,
          isA<LaHoraYaPaso>(),
          reason: 'una hora pasada Y tomada tiene que decir que PASÓ: decir que '
              'la tomaron implicaría que si no se habría podido reservar',
        );
      },
    );
  });

  test('la hora libre no se pide tras un «falso» de la regla', () async {
    // Falso significa que alguien llegó primero. **No se reintenta**: la decide
    // la regla y no el cliente.
    final citas = CitasDeMentira(dejaSostener: false);
    final r = await pedirUnaCita(
      hora: unaHora(empiezaEn: futura),
      nadadorId: 'u-ana',
      citas: citas,
      ahora: ahora,
    );
    expect(r, isA<NoSePudoSostener>());
    expect(
      citas.loQueSePidio.where((p) => p.startsWith('sostenerLaHora')).length,
      1,
      reason: 'se reintentó una carrera que la regla ya resolvió',
    );
  });
}
