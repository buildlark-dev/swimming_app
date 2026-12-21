/// US1 de la feature 026: la primera sesión es la de hoy, o la próxima.
///
/// **Se afirma sobre la secuencia de identificadores**, no sobre lo que está
/// pintado: la ventana por omisión de flutter_test no construye lo que queda
/// bajo el pliegue, y esta feature va justamente de qué queda arriba.
library;

import 'package:flutter_test/flutter_test.dart';

import 'ayuda_del_orden.dart';
import 'dobles_de_analisis.dart';

void main() {
  group('la que encabeza', () {
    test('con sesión hoy, encabeza la de hoy', () async {
      final lectura = await leer([planCompleto()]);

      expect(lectura.ids, contains('hoy'));
      expect(lectura.ids.first, 'hoy');
    });

    test('sin sesión hoy, encabeza la más cercana y no la más lejana', () async {
      final plan = mesociclo(
        id: 'plan-1',
        sesiones: [
          sesionDe(id: 'dentro-de-tres-meses', fecha: dentroDeTresMeses),
          sesionDe(id: 'dentro-de-tres-dias', fecha: dentroDeTresDias),
          sesionDe(id: 'dentro-de-un-mes', fecha: dentroDeUnMes),
        ],
      );

      final lectura = await leer([plan]);

      expect(lectura.ids, hasLength(3));
      expect(
        lectura.ids.first,
        'dentro-de-tres-dias',
        reason:
            'la más cercana. Encabezar con la más lejana es exactamente lo que '
            'hacía antes de esta feature, y es el defecto',
      );
    });

    test('con todo en el pasado, encabeza la más reciente', () async {
      final plan = mesociclo(
        id: 'plan-1',
        sesiones: [
          sesionDe(id: 'hace-dos-semanas', fecha: haceDosSemanas),
          sesionDe(id: 'hace-una-semana', fecha: haceUnaSemana),
        ],
      );

      final lectura = await leer([plan]);

      expect(lectura.ids, hasLength(2));
      expect(lectura.ids.first, 'hace-una-semana');
    });
  });

  group('lo que sigue a la que encabeza', () {
    test('las pasadas, de la más reciente a la más antigua', () async {
      final lectura = await leer([planCompleto()]);

      final pasadas = lectura.lasQueYaPasaron
          .map((r) => r.sesion.id)
          .toList();

      expect(pasadas, ['hace-una-semana', 'hace-dos-semanas']);
    });

    test('sin sesión hoy: la próxima encabeza y las pasadas la siguen',
        () async {
      final plan = mesociclo(
        id: 'plan-1',
        sesiones: [
          sesionDe(id: 'hace-dos-semanas', fecha: haceDosSemanas),
          sesionDe(id: 'hace-una-semana', fecha: haceUnaSemana),
          sesionDe(id: 'dentro-de-tres-dias', fecha: dentroDeTresDias),
          sesionDe(id: 'dentro-de-un-mes', fecha: dentroDeUnMes),
        ],
      );

      final lectura = await leer([plan]);

      expect(
        lectura.ids.take(3).toList(),
        ['dentro-de-tres-dias', 'hace-una-semana', 'hace-dos-semanas'],
      );
    });

    test('el orden completo: encabeza, pasadas, las que vienen, sin fecha',
        () async {
      final lectura = await leer([planCompleto()]);

      expect(lectura.ids, [
        'hoy',
        'hace-una-semana',
        'hace-dos-semanas',
        'dentro-de-tres-dias',
        'dentro-de-un-mes',
        'dentro-de-tres-meses',
        'sin-fecha',
      ]);
    });
  });
}
