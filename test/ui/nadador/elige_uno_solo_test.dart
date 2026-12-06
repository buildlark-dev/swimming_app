/// Elige uno, y uno solo —y la negativa dice por qué.
///
/// **FR-021 y FR-033.** «Uno y solo uno» ya es verdad tres veces: el
/// identificador del documento es ella, la regla cierra los updates, y
/// `guardarElMes` lanza `YaTieneSuMes`. Lo que falta, y es lo que esta prueba
/// vigila, es que **se le diga**.
///
/// Un botón gris es la forma más común de negarse sin explicarse, y es peor que
/// un error: ella toca, no pasa nada, y no hay nada que leer. `YaTieneSuMes`
/// lleva cuál eligió y qué día justo para que la pantalla pueda contarlo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  testWidgets('elige uno y pasa a ser el suyo', (tester) async {
    // **El control del que depende todo este archivo.** Sin este éxito, las
    // negativas de abajo pasarían contra una pantalla que no deja elegir nada.
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    await pulsar(tester, find.byKey(const Key('elegir-e-2')));

    expect(repo.guardados.containsKey('n-ana'), isTrue);
    expect(repo.guardados['n-ana']!.estructuraId, 'e-2');
    expect(estado.miMes, isNotNull);
    expect(find.byKey(const Key('ya-es-tuyo')), findsOneWidget);
  });

  testWidgets('vuelve, y no se le ofrece elegir otro', (tester) async {
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();
    await pulsar(tester, find.byKey(const Key('elegir-e-2')));

    // Como si volviera a abrir la app: se mira otra vez.
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ya-es-tuyo')), findsOneWidget);
    expect(find.byKey(const Key('elegir-e-1')), findsNothing);
    expect(find.byKey(const Key('elegir-e-3')), findsNothing);
  });

  testWidgets('y la negativa dice por qué, con cuál y cuándo', (tester) async {
    // La parte que no es un botón gris. El mes que ya tiene se nombra, y con
    // su fecha: así ella puede ir a verlo en lugar de quedarse golpeando.
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();
    await pulsar(tester, find.byKey(const Key('elegir-e-2')));

    expect(find.textContaining('Un mes de Técnica'), findsWidgets);
    expect(find.textContaining('7/12/2026'), findsWidgets);
    expect(find.byKey(const Key('ver-mi-mes')), findsOneWidget);
  });

  testWidgets('un segundo intento por otra vía también se niega', (
    tester,
  ) async {
    // El cerrojo no es la pantalla. Si alguien llegara a `elegirElMes` otra
    // vez —otra pestaña, un doble toque, un camino nuevo—, lo que contesta es
    // el repositorio, y la pantalla lo cuenta igual.
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    final primera = await estado.elegirElMes(lasTres()[0]);
    final segunda = await estado.elegirElMes(lasTres()[2]);
    await tester.pumpAndSettle();

    expect(primera, isA<YaEsTuyo>());
    expect(
      segunda,
      isA<YaHabiasElegido>(),
      reason: 'no es un fallo cualquiera: es una negativa que se explica',
    );
    expect((segunda as YaHabiasElegido).cualTiene, 'e-1');

    // Y el primero sigue siendo el primero: el segundo intento no lo cambió.
    expect(repo.guardados['n-ana']!.estructuraId, 'e-1');
  });

  testWidgets('el doble toque no escribe dos veces', (tester) async {
    // Mientras una elección está en vuelo, la pantalla no manda otra. Es la
    // misma precaución que `peticion_del_nadador` tomó en la feature 008, y
    // aquí la negativa del servidor sería un `permission-denied` que ella no
    // tiene por qué leer.
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    final boton = find.byKey(const Key('elegir-e-1'));
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.tap(boton, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(repo.guardados.length, 1);
    expect(repo.guardados['n-ana']!.estructuraId, 'e-1');
  });
}
