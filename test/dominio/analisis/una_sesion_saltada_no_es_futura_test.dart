/// FR-002 de la feature 026: una sesión que ella se saltó sigue siendo pasada.
///
/// **El silencio es parte de lo que el entrenador lee.** Si una sesión sin
/// contestar se plegara con lo que está por venir, la ausencia que tenía que
/// ver se escondería detrás de un control.
library;

import 'package:flutter_test/flutter_test.dart';

import 'ayuda_del_orden.dart';
import 'dobles_de_analisis.dart';

void main() {
  test('una pasada sin contestar va con las pasadas, no con las que vienen',
      () async {
    final plan = mesociclo(
      id: 'plan-1',
      sesiones: [
        sesionDe(id: 'la-que-se-salto', fecha: haceUnaSemana),
        sesionDe(id: 'hoy', fecha: hoyDelOrden),
        sesionDe(id: 'dentro-de-tres-dias', fecha: dentroDeTresDias),
      ],
    );

    final lectura = await leer([plan]);

    // Regla de la 017 y la trampa de la afirmación condicionada: primero se
    // afirma que la sesión saltada ESTÁ y que de verdad no se contestó.
    final saltada = lectura.respuestas.firstWhere(
      (r) => r.sesion.id == 'la-que-se-salto',
    );
    expect(
      saltada.fueContestada,
      isFalse,
      reason: 'el caso es una pasada SIN contestar; si estuviera contestada, '
          'esta prueba no estaría mirando lo que dice mirar',
    );

    expect(
      lectura.lasQueYaPasaron.map((r) => r.sesion.id),
      contains('la-que-se-salto'),
    );
    expect(
      lectura.lasQueVienen.map((r) => r.sesion.id),
      isNot(contains('la-que-se-salto')),
    );
  });

  test('y sigue contando como pasada aunque sea la única', () async {
    final plan = mesociclo(
      id: 'plan-1',
      sesiones: [sesionDe(id: 'la-unica-y-saltada', fecha: haceUnaSemana)],
    );

    final lectura = await leer([plan]);

    expect(lectura.respuestas.single.fueContestada, isFalse);
    expect(
      lectura.laQueEncabeza?.sesion.id,
      'la-unica-y-saltada',
      reason: 'sin nada por delante, encabeza la más reciente aunque calle',
    );
  });
}
