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
import 'package:natacion_app/datos/demostracion/con_plazo.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';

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

    // **Y se le dice dónde está**, en palabras. Aquí había un «Ver mi plan»
    // con `onPressed: null` —un botón gris permanente, que es lo que el
    // estándar de este proyecto llama defecto— y la revisión lo cazó.
    expect(find.byKey(const Key('donde-esta-tu-plan')), findsOneWidget);
    expect(find.byKey(const Key('ver-mi-mes')), findsNothing);
  });

  testWidgets('y un segundo intento se lo dice por escrito', (tester) async {
    // FR-021. **Este aviso era inalcanzable y lo encontró la revisión**: la
    // negativa del servidor hace que se vuelva a mirar, así que a partir de ahí
    // hay mes y la lista de tres ya no se pinta. El aviso estaba escrito en la
    // lista, donde nunca se iba a ver.
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    await estado.elegirElMes(lasTres()[0]);
    final segunda = await estado.elegirElMes(lasTres()[2]);
    await tester.pumpAndSettle();

    expect(segunda, isA<YaHabiasElegido>());
    expect(find.byKey(const Key('ya-habias-elegido')), findsOneWidget);
    expect(find.textContaining('Es uno por cuenta'), findsOneWidget);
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

  group('el día en que empieza se lee del reloj una sola vez', () {
    // **Lo encontró la revisión.** La fecha se armaba con tres golpes de
    // reloj —`DateTime(_ahora().year, _ahora().month, _ahora().day)`—, así que
    // los componentes podían venir de instantes distintos.
    //
    // El caso que importa no es raro por lo improbable, sino por lo caro: a
    // las 23:59:59.9 del 30 de noviembre el año y el mes salen de antes de
    // medianoche y el día de después, y la fecha cae **un mes atrás**. Las
    // veintiocho sesiones quedarían fechadas en el pasado, los dos cerrojos
    // del día las aceptarían todas de golpe, y su mes nacería vencido.

    testWidgets('aunque el reloj cambie entre llamada y llamada', (
      tester,
    ) async {
      // El reloj da el 30 de noviembre dos veces y después el 1 de diciembre:
      // justo el orden que armaba `DateTime(2026, 11, 1)`.
      var cuantas = 0;
      DateTime reloj() {
        cuantas++;
        return cuantas <= 2
            ? DateTime(2026, 11, 30, 23, 59, 59, 900)
            : DateTime(2026, 12, 1);
      }

      final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
      final estado = EstadoNadador(
        sincronizador: sincronizadorQuieto(),
        reloj: reloj,
        demostracion: DemostracionConPlazo(repo),
        biblioteca: bibliotecaDePruebas,
        versionMetodologia: '3.6.0',
      );
      estado.abrirComo(ella);
      conSusDias(estado);

      expect(await estado.elegirElMes(lasTres()[0]), isA<YaEsTuyo>());

      final mes = repo.guardados['n-ana']!;
      expect(
        mes.empieza,
        DateTime(2026, 11, 30),
        reason: 'con tres lecturas esto salía 2026-11-01, un mes atrás',
      );
      expect(mes.haTerminado(DateTime(2026, 12, 1)), isFalse);
      expect(
        mes.plan.sesiones.first.fecha,
        DateTime(2026, 11, 30),
        reason: 'su primera sesión es el día que eligió, no uno de noviembre',
      );
    });
  });
}
