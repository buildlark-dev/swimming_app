/// **La divulgación del cupo** (T036, FR-013 / D4).
///
/// Lo que esta feature arregla es que nadie leía el conteo desde el cliente, así
/// que `plazasOcupadas` era siempre nulo y ninguna pantalla decía cuántas plazas
/// quedan. **El cupo ya se hacía cumplir** en la transacción del servidor, y esta
/// feature no la toca.
///
/// El caso que más importa aquí es el NULO: no afirma nada y no cierra ninguna
/// venta.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_niveles.dart';

Future<void> _pintar(WidgetTester tester, int? ocupadas) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: PantallaNiveles(
        ciclo: CicloDeCobro.mensual,
        plazasOcupadas: ocupadas,
        alSuscribirse: (_, __) {},
      ),
    ),
  ),
);

void main() {
  final premium = niveles[ClaveDeNivel.premium]!;
  final clave = ClaveDeNivel.premium.enLaClave;

  group('cuántas plazas quedan, antes de pedir datos de pago', () {
    testWidgets('con el conteo suministrado, se dice el número',
        (tester) async {
      await _pintar(tester, premium.plazas! - 7);
      final control = find.byKey(Key('plazas-de-$clave'));
      expect(control, findsOneWidget);
      // El número sale de la fuente única, no de un literal en la prueba.
      expect(
        tester.widget<Text>(control).data,
        contains('${premium.plazas! - (premium.plazas! - 7)}'),
      );
      expect(find.byKey(Key('cupo-lleno-$clave')), findsNothing);
    });

    testWidgets('con el cupo lleno, se dice que no queda ninguna',
        (tester) async {
      await _pintar(tester, premium.plazas);
      expect(find.byKey(Key('cupo-lleno-$clave')), findsOneWidget);
      expect(find.byKey(Key('plazas-de-$clave')), findsNothing);
    });

    /// **El caso que importa.** Un nulo no afirma nada: no se enseña un número
    /// que nadie ha contado, y tampoco se cierra la venta, porque cerrarla por
    /// un dato que no se tiene sería tan inventado como abrirla.
    testWidgets('con el conteo en nulo no se afirma nada, y la venta sigue '
        'abierta', (tester) async {
      await _pintar(tester, null);
      expect(find.byKey(Key('plazas-de-$clave')), findsNothing);
      expect(find.byKey(Key('cupo-lleno-$clave')), findsNothing);
      // Y el botón sigue ahí: el servidor negará si de verdad está lleno.
      expect(find.byKey(Key('suscribirse-$clave')), findsOneWidget);
    });
  });

  group('la ejecución del cupo no se toca', () {
    test('el adaptador LEE el conteo del servidor y no cuenta de nuevo', () {
      final fuente = File(
        'lib/datos/suscripcion/las_plazas_en_firestore.dart',
      ).readAsStringSync()
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('//'))
          .where((l) => !l.trimLeft().startsWith('///'))
          .join('\n');

      expect(
        fuente,
        contains("collection('cupos')"),
        reason: 'se lee el mismo documento que escribe la transacción',
      );
      expect(
        fuente,
        isNot(contains('count()')),
        reason:
            'contar aquí por segunda vez sería una segunda fuente de verdad '
            'sobre lo mismo, y las dos podrían discrepar justo cuando importa',
      );
    });

    test('la transacción del cupo sigue intacta en el servidor', () {
      final funcion = File(
        'firebase/functions/src/suscripcion.ts',
      ).readAsStringSync();
      expect(funcion, contains("'cupoLleno'"));
      expect(
        funcion,
        contains('ocupadas >= nivel.plazas'),
        reason:
            'la 021 solo divulga; quien hace cumplir el cupo es esta '
            'comparación, dentro de una transacción',
      );
    });
  });
}
