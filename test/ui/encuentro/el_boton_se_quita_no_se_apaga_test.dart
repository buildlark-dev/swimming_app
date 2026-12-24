/// El botón de reservar **se quita y no se deshabilita** (H12 de la 007).
///
/// Un señuelo apagado invita a una pulsación que la regla siempre negará, y
/// enseñar lo que no se puede tener es el patrón que el principio VI prohíbe.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/ui/encuentro/reservar_un_encuentro.dart';

import 'ayuda_ui_encuentro.dart';

void main() {
  group('el botón de reservar', () {
    testWidgets('con el mes gastado no está, ni apagado ni encendido',
        (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaLibre();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReservarUnEncuentro(
              plazas: [plaza],
              miReserva: null,
              negativa: YaGastoElEncuentroDelMes(DateTime(2027)),
              alReservar: (_) {},
            ),
          ),
        ),
      );
      // Primero: existe la negativa que vamos a mirar al lado (017).
      expect(find.byKey(const Key('encuentro-ya-gastado')), findsOneWidget);
      // Y el botón NO está. `findsNothing` y no «deshabilitado».
      expect(
        find.byKey(Key('reservar-la-plaza-${plaza.id}')),
        findsNothing,
        reason: 'un señuelo apagado está prohibido desde la 007',
      );
      expect(find.byKey(const Key('plazas-de-encuentro')), findsNothing);
    });

    testWidgets('con su encuentro ya reservado tampoco está', (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaSostenida();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReservarUnEncuentro(
              plazas: const [],
              miReserva: plaza,
              negativa: null,
              alReservar: (_) {},
              alSoltar: (_) {},
            ),
          ),
        ),
      );
      expect(find.byKey(Key('mi-encuentro-${plaza.id}')), findsOneWidget);
      expect(find.byKey(Key('abrir-el-encuentro-${plaza.id}')), findsOneWidget);
      expect(find.byKey(Key('soltar-la-plaza-${plaza.id}')), findsOneWidget);
      expect(find.byKey(Key('reservar-la-plaza-${plaza.id}')), findsNothing);
    });

    testWidgets('cuando sí puede, está y reserva esa plaza', (tester) async {
      final plaza = PlazaDeEncuentroDePrueba.unaLibre();
      String? reservada;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReservarUnEncuentro(
              plazas: [plaza],
              miReserva: null,
              negativa: null,
              alReservar: (id) => reservada = id,
            ),
          ),
        ),
      );
      final boton = find.byKey(Key('reservar-la-plaza-${plaza.id}'));
      expect(boton, findsOneWidget);
      await tester.tap(boton);
      await tester.pump();
      expect(reservada, plaza.id);
    });
  });
}
