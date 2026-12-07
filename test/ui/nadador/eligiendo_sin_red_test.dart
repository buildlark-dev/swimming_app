/// Elegir sin red: con plazo, y sin aparentar lo que no pasó.
///
/// **FR-024, y es el mismo defecto que las features 003 y 011 ya cerraron dos
/// veces.** El SDK de Firestore no lanza cuando no hay red: acepta la escritura
/// en su cola y **deja el Future abierto**. En el Pixel 7 eso dejó «Marcar como
/// realizada» girando para siempre, con la anotación ya guardada y sin manera
/// de que ella lo supiera.
///
/// Aquí costaría más. Elegir el mes es una escritura que **solo puede pasar una
/// vez**, así que las dos mentiras posibles son caras:
///
/// - decirle que no se guardó cuando sí se guardó la deja intentando otra vez
///   y encontrándose una negativa que no entiende;
/// - decirle que se guardó cuando no se sabe le pone delante un mes que no
///   tiene, y la pantalla de su sesión de hoy no encontraría nada.
///
/// Así que hay **tres respuestas y no dos**: fue, no fue, y no se supo. La
/// tercera es la que esta prueba existe para fijar.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  testWidgets('elegir tiene plazo: no se queda girando', (tester) async {
    // El doble **cuelga**, que es lo que hace Firestore sin red: no lanza, deja
    // el Future abierto. Un `throw` aquí probaría el caso fácil, que es el que
    // nunca falló.
    final repo = RepositorioDemostracionMemoria(
      estructuras: lasTres(),
      cuelga: true,
    );
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());

    final resultado = estado.elegirElMes(lasTres()[0]);

    // Si no hubiera plazo, esto no terminaría nunca y la prueba se quedaría
    // colgada en lugar de fallar —que es exactamente lo que le pasó a ella—.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(loQueSeEsperaAlElegir + const Duration(seconds: 1));

    expect(
      await resultado,
      isA<NoSeSupoSiLlego>(),
      reason: 'sin plazo, elegir no termina y la pantalla no puede decir nada',
    );
  });

  testWidgets('y lo que no se supo no se cuenta como hecho', (tester) async {
    final repo = RepositorioDemostracionMemoria(
      estructuras: lasTres(),
      cuelga: true,
    );
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());

    final resultado = estado.elegirElMes(lasTres()[0]);
    await tester.pump(loQueSeEsperaAlElegir + const Duration(seconds: 1));
    await resultado;
    await tester.pumpAndSettle();

    // **Las dos caras.** Ni el mes es suyo…
    expect(estado.miMes, isNull);
    expect(repo.guardados, isEmpty);
    // …ni la pantalla dice que lo sea.
    expect(find.byKey(const Key('ya-es-tuyo')), findsNothing);
  });

  testWidgets('se le dice que no se sabe, y no que falló', (tester) async {
    // La diferencia que cuesta dinero. «No se pudo» la invita a intentarlo
    // otra vez a ciegas; «no sabemos si llegó» la invita a volver a mirar, que
    // es lo que de verdad resuelve el caso.
    //
    // **Lee bien y se cuelga al escribir**, que es el caso real: el catálogo
    // llegó —ella está viendo las tres— y es su elección la que se queda sin
    // respuesta. Un doble que falla en todo dejaría la pantalla en «no se
    // pudo mirar» y no habría aviso que comprobar.
    final repo = RepositorioDemostracionMemoria(
      estructuras: lasTres(),
      cuelgaAlGuardar: true,
    );
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    // El catálogo lo pide `hub.dart` al abrir su perfil, no la pantalla: desde
    // la revisión esta no lee nada por su cuenta.
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    final resultado = estado.elegirElMes(lasTres()[0]);
    await tester.pump(loQueSeEsperaAlElegir + const Duration(seconds: 1));
    await resultado;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('no-se-supo-si-llego')), findsOneWidget);

    final texto = tester
        .widget<Text>(find.byKey(const Key('no-se-supo-si-llego')))
        .data!;
    expect(texto.toLowerCase(), contains('no sabemos'));
    expect(find.byKey(const Key('volver-a-mirar')), findsOneWidget);
  });

  testWidgets('un fallo que sí contestó se dice distinto', (tester) async {
    // Tres respuestas, no dos. El servidor que contesta «no» es un caso
    // distinto del servidor que no contesta, y se le dice distinto.
    final repo = RepositorioDemostracionMemoria(
      estructuras: lasTres(),
      fallaAlGuardar: true,
    );
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    final resultado = await estado.elegirElMes(lasTres()[0]);
    await tester.pumpAndSettle();

    expect(resultado, isA<NoLlego>());
    expect(find.byKey(const Key('no-se-supo-si-llego')), findsNothing);
    expect(find.byKey(const Key('no-se-pudo-elegir')), findsOneWidget);
  });

  testWidgets('CONTROL: con red, elegir termina y es suyo', (tester) async {
    // Sin este control, todo lo de arriba pasaría contra una pantalla que
    // nunca consigue elegir nada.
    final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());

    expect(await estado.elegirElMes(lasTres()[0]), isA<YaEsTuyo>());
    await tester.pumpAndSettle();

    expect(estado.miMes, isNotNull);
    expect(find.byKey(const Key('ya-es-tuyo')), findsOneWidget);
  });

  testWidgets('mirar si ya tiene mes también tiene plazo', (tester) async {
    // La otra mitad de FR-024. Si la lectura se cuelga, la pantalla se queda
    // en «buscando» para siempre, y eso es la misma pantalla girando con otro
    // nombre.
    final repo = RepositorioDemostracionMemoria(
      estructuras: lasTres(),
      cuelga: true,
    );
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());

    final mirando = estado.mirarElMesDeDemostracion();
    await tester.pump(loQueSeEsperaAlElegir + const Duration(seconds: 1));
    await mirando;
    await tester.pumpAndSettle();

    // **No dice que no haya nada**: dice que no se pudo averiguar, que es la
    // verdad, y deja volver a mirar (FR-005 otra vez, un nivel más arriba).
    expect(find.byKey(const Key('buscando-el-mes')), findsNothing);
    expect(find.byKey(const Key('no-se-pudo-leer-el-mes')), findsOneWidget);
    expect(find.byKey(const Key('sin-mes-para-tu-categoria')), findsNothing);
  });
}
