/// Invariante I2 de la feature 026: la que encabeza aparece una sola vez.
///
/// Si además cayera dentro de `lasQueVienen`, el conteo del grupo plegado
/// diría una de más y la fila saldría dos veces.
library;

import 'package:flutter_test/flutter_test.dart';

import 'ayuda_del_orden.dart';

void main() {
  test('no está también entre las que vienen ni entre las pasadas', () async {
    final lectura = await leer([planCompleto()]);

    final encabeza = lectura.laQueEncabeza;
    expect(encabeza, isNotNull, reason: 'este plan tiene sesión de hoy');

    final id = encabeza!.sesion.id;
    expect(id, 'hoy');

    expect(lectura.lasQueVienen.map((r) => r.sesion.id), isNot(contains(id)));
    expect(lectura.lasQueYaPasaron.map((r) => r.sesion.id), isNot(contains(id)));
    expect(lectura.lasSinFecha.map((r) => r.sesion.id), isNot(contains(id)));
  });

  test('aparece exactamente una vez en la lectura entera', () async {
    final lectura = await leer([planCompleto()]);

    expect(lectura.ids.where((i) => i == 'hoy'), hasLength(1));
  });

  test('cuando encabeza una futura, tampoco se repite en el grupo', () async {
    final lectura = await leer([planCompleto()], cuando: DateTime(2026, 12, 18));

    final encabeza = lectura.laQueEncabeza;
    expect(encabeza, isNotNull);
    expect(
      encabeza!.sesion.id,
      'dentro-de-tres-dias',
      reason: 'el 18 no hay sesión, así que encabeza la más cercana',
    );
    expect(
      lectura.lasQueVienen.map((r) => r.sesion.id),
      ['dentro-de-un-mes', 'dentro-de-tres-meses'],
      reason: 'el grupo son las que vienen MENOS la que encabeza',
    );
  });
}
