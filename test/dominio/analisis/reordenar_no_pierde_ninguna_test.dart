/// FR-004 e invariante I1 de la feature 026: reordenar no cambia qué sesiones
/// están.
///
/// **Se comparan conjuntos y no cuentas.** Con cuentas, un duplicado pasa por
/// un reemplazo y nadie se entera.
library;

import 'package:flutter_test/flutter_test.dart';

import 'ayuda_del_orden.dart';
import 'dobles_de_analisis.dart';

void main() {
  test('el conjunto de sesiones es el mismo que el del plan', () async {
    final plan = planCompleto();
    final lectura = await leer([plan]);

    final enElPlan = plan.sesiones.map((s) => s.id).toSet();
    final enLaLectura = lectura.respuestas.map((r) => r.sesion.id).toSet();

    expect(enLaLectura, enElPlan);
    expect(
      lectura.respuestas,
      hasLength(plan.sesiones.length),
      reason: 'mismo conjunto y mismo tamaño: ninguna repetida',
    );
  });

  test('los cuatro grupos, juntos, son exactamente la lectura', () async {
    final lectura = await leer([planCompleto()]);

    final enLosGrupos = <String?>[
      if (lectura.laQueEncabeza case final encabeza?) encabeza.sesion.id,
      for (final r in lectura.lasQueYaPasaron) r.sesion.id,
      for (final r in lectura.lasQueVienen) r.sesion.id,
      for (final r in lectura.lasSinFecha) r.sesion.id,
    ];

    expect(
      enLosGrupos.toSet(),
      lectura.respuestas.map((r) => r.sesion.id).toSet(),
      reason: 'ni se pierde ninguna ni aparece una que no estaba',
    );
    expect(
      enLosGrupos,
      hasLength(lectura.respuestas.length),
      reason: 'y ninguna cae en dos grupos a la vez',
    );
  });

  test('con dos mesociclos tampoco se pierde ninguna', () async {
    final primero = mesociclo(
      id: 'plan-1',
      orden: 0,
      sesiones: [
        sesionDe(id: 'a1', fecha: haceDosSemanas),
        sesionDe(id: 'a2', fecha: haceUnaSemana),
      ],
    );
    final segundo = mesociclo(
      id: 'plan-2',
      orden: 1,
      sesiones: [
        sesionDe(id: 'b1', fecha: hoyDelOrden),
        sesionDe(id: 'b2', fecha: dentroDeTresDias),
      ],
    );

    final lectura = await leer([primero, segundo]);

    expect(
      lectura.respuestas.map((r) => r.sesion.id).toSet(),
      {'a1', 'a2', 'b1', 'b2'},
    );
    expect(
      lectura.ids.first,
      'b1',
      reason: 'la de hoy encabeza aunque viva en el segundo mesociclo',
    );
  });
}
