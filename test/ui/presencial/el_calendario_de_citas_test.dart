/// La pantalla de citas de ella.
///
/// **Las CINCO negativas son mutuamente excluyentes y se afirman JUNTAS**:
/// presencia de una con ausencia de las otras cuatro. Y el par que más fácil se
/// confunde es `hora-ya-reservada` / `hora-pasada`: **confundirlos miente en las
/// dos direcciones** —uno dice que otra familia la tiene, el otro que nadie
/// puede—, así que cada prueba afirma la presencia de uno Y la ausencia del
/// otro.
///
/// Todo control se busca **por clave**, nunca por su texto. Y toda prueba afirma
/// primero que existe lo que va a mirar (017).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/presencial/calendario_de_citas.dart';

import '../../dominio/presencial/ayuda_presencial.dart';

/// Las cinco negativas, en un sitio: **ninguna prueba las escribe a mano**, para
/// que no se pueda olvidar una al afirmar la exclusión.
const _lasNegativas = <String>[
  'hora-pasada',
  'hora-ya-reservada',
  // **La sexta, y nació de un recorrido**: una hora que apartó ELLA decía
  // «la tomó otra familia». Entra aquí porque es excluyente con las demás por
  // la misma razón que ellas: dos a la vez mienten.
  'hora-apartada-por-ti',
  'sin-horas-abiertas',
  'ya-se-traslado-una-vez',
  'cotizacion-bajo-el-suelo',
];

/// Casa la clave tal cual **o con la hora pegada detrás**.
///
/// Las negativas que son de UNA hora llevan su id —`hora-pasada-h7`— desde que
/// dos horas en el mismo estado dieron dos hijos con la misma clave y Flutter
/// tiró la pantalla entera con «Duplicate keys found». Las de pantalla siguen
/// siendo literales. Buscar por prefijo cubre las dos sin que cada prueba tenga
/// que saber cuál es cuál.
Finder _porClave(String clave) => find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> &&
      (k.value == clave || k.value.startsWith('$clave-'));
}, description: 'clave «$clave» (o «$clave-<hora>»)');

void _soloEsta(String clave) {
  expect(_porClave(clave), findsOneWidget, reason: 'falta «$clave»');
  for (final otra in _lasNegativas) {
    if (otra == clave) continue;
    expect(
      _porClave(otra),
      findsNothing,
      reason: 'con «$clave» presente, «$otra» también salió: las negativas '
          'son mutuamente excluyentes y dos a la vez mienten',
    );
  }
}

Future<void> _montar(
  WidgetTester tester, {
  required List<HoraAbierta> horas,
  required DateTime ahora,
  CitaPresencial? miCita,
  void Function(CitaPresencial)? alTrasladar,
  String? miCuentaId,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CalendarioDeCitas(
            horas: horas,
            ahora: ahora,
            alPedirLaHora: (_, _) {},
            miCita: miCita,
            alTrasladarLaCita: alTrasladar,
            miCuentaId: miCuentaId,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final ahora = DateTime(2026, 12, 24, 12);
  final futura = DateTime(2026, 12, 30, 10);
  final pasada = DateTime(2026, 12, 20, 10);

  testWidgets('sin horas abiertas lo DICE, no pinta una rejilla vacía', (
    tester,
  ) async {
    await _montar(tester, horas: const [], ahora: ahora);
    _soloEsta('sin-horas-abiertas');
    expect(find.byKey(const Key('calendario-de-citas')), findsNothing);
  });

  testWidgets('una hora libre y futura se ofrece', (tester) async {
    await _montar(tester, horas: [unaHora(empiezaEn: futura)], ahora: ahora);
    expect(find.byKey(const Key('calendario-de-citas')), findsOneWidget);
    expect(find.byKey(const Key('hora-libre-h-uno')), findsOneWidget);
    for (final n in _lasNegativas) {
      expect(_porClave(n), findsNothing, reason: 'salió «$n» sin razón');
    }
  });

  testWidgets('una hora ya reservada lo dice, y NO dice que pasó', (
    tester,
  ) async {
    await _montar(
      tester,
      horas: [unaHora(empiezaEn: futura, reservadaPor: 'u-otra')],
      ahora: ahora,
    );
    _soloEsta('hora-ya-reservada');
  });

  testWidgets('una hora pasada lo dice, y NO dice que la tomaron', (
    tester,
  ) async {
    await _montar(
      tester,
      horas: [unaHora(empiezaEn: pasada)],
      ahora: ahora,
    );
    _soloEsta('hora-pasada');
  });

  testWidgets(
    'PASADA Y TOMADA dice que PASÓ: la celda que mide algo, también en la UI',
    (tester) async {
      await _montar(
        tester,
        horas: [unaHora(empiezaEn: pasada, reservadaPor: 'u-otra')],
        ahora: ahora,
      );
      _soloEsta('hora-pasada');
    },
  );

  testWidgets('el lugar se enseña con la hora', (tester) async {
    await _montar(tester, horas: [unaHora(empiezaEn: futura)], ahora: ahora);
    expect(find.byKey(const Key('lugar-de-la-cita')), findsOneWidget);
    // **Carácter a carácter**: Flutter recorta el texto en silencio.
    final texto = tester.widget<Text>(find.byKey(const Key('lugar-de-la-cita')));
    expect(texto.data, piscinaDeSiempre);
  });

  group('lo que se dice ANTES de pedir datos de pago', () {
    Future<void> elegirLaHora(WidgetTester tester) async {
      await _montar(tester, horas: [unaHora(empiezaEn: futura)], ahora: ahora);
      await tester.tap(find.byKey(const Key('hora-libre-h-uno')));
      await tester.pumpAndSettle();
    }

    testWidgets('la cotización y las reglas salen JUNTAS', (tester) async {
      await elegirLaHora(tester);
      expect(find.byKey(const Key('cotizacion-de-la-cita')), findsOneWidget);
      expect(find.byKey(const Key('reglas-antes-de-pagar')), findsOneWidget);
    });

    testWidgets('y las DOS salen ANTES que el botón de pagar', (tester) async {
      await elegirLaHora(tester);
      // **Antes** quiere decir más arriba en la pantalla, no solo presente: una
      // regla que se lee después de pagar no se ha dicho antes.
      final yCotizacion = tester
          .getTopLeft(find.byKey(const Key('cotizacion-de-la-cita')))
          .dy;
      final yReglas = tester
          .getTopLeft(find.byKey(const Key('reglas-antes-de-pagar')))
          .dy;
      final yPagar = tester.getTopLeft(find.byKey(const Key('pagar-la-cita'))).dy;

      expect(
        yCotizacion,
        lessThan(yPagar),
        reason: 'el importe sale DESPUÉS del botón de pagar: el principio VI '
            'exige decir lo que se cobra antes de pedir datos de pago',
      );
      expect(
        yReglas,
        lessThan(yPagar),
        reason: 'las reglas salen DESPUÉS del botón: una regla que una familia '
            'conoce cuando ya le costó algo es el patrón que el VI prohíbe',
      );
    });

    testWidgets('el importe es la cotización y NUNCA el suelo', (tester) async {
      await elegirLaHora(tester);
      final titulo = tester.widget<ListTile>(
        find.byKey(const Key('cotizacion-de-la-cita')),
      );
      final texto = (titulo.title! as Text).data!;
      expect(texto, contains(pesos(sueloDeLaSesionPresencial + 15000)));
      expect(
        texto,
        isNot(contains(pesos(sueloDeLaSesionPresencial))),
        reason: 'el suelo se pintó donde se lee como el precio: «desde \$X» es '
            'justo donde el importe final se esconde',
      );
    });

    testWidgets('la casilla de la casa NO viene premarcada', (tester) async {
      await elegirLaHora(tester);
      final casilla = tester.widget<CheckboxListTile>(
        find.byKey(const Key('pedir-en-mi-casa')),
      );
      expect(casilla.value, isFalse);
      // Y el campo de dirección no está hasta que se marca.
      expect(find.byKey(const Key('direccion-de-la-cita')), findsNothing);
    });

    testWidgets('al marcarla aparece el campo de dirección', (tester) async {
      await elegirLaHora(tester);
      await tester.tap(find.byKey(const Key('pedir-en-mi-casa')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('direccion-de-la-cita')), findsOneWidget);
    });
  });

  group('la cita ya pagada', () {
    testWidgets('se confirma la asignación', (tester) async {
      await _montar(
        tester,
        horas: const [],
        ahora: ahora,
        miCita: unaCita(),
      );
      expect(find.byKey(const Key('mi-cita-c-uno')), findsOneWidget);
      expect(find.byKey(const Key('cita-confirmada-c-uno')), findsOneWidget);
    });

    testWidgets('con traslado disponible, el botón está', (tester) async {
      await _montar(
        tester,
        horas: const [],
        ahora: ahora,
        miCita: unaCita(),
        alTrasladar: (_) {},
      );
      expect(find.byKey(const Key('trasladar-la-cita-c-uno')), findsOneWidget);
    });

    testWidgets(
      'ya trasladada, el botón se QUITA y no se deshabilita (H12)',
      (tester) async {
        await _montar(
          tester,
          horas: const [],
          ahora: ahora,
          miCita: unaCita(yaSeTraslado: true),
          alTrasladar: (_) {},
        );
        expect(
          find.byKey(const Key('trasladar-la-cita-c-uno')),
          findsNothing,
          reason: 'un señuelo apagado está prohibido desde la 007: el control '
              'se quita, no se deshabilita',
        );
        _soloEsta('ya-se-traslado-una-vez');
      },
    );

    testWidgets('NO hay ningún control de devolución del lado de ella', (
      tester,
    ) async {
      // **A propósito**: la D2 no le da ninguna vía, así que ofrecerle una
      // muerta sería una promesa falsa.
      await _montar(
        tester,
        horas: const [],
        ahora: ahora,
        miCita: unaCita(),
        alTrasladar: (_) {},
      );
      expect(find.byKey(const Key('cita-confirmada-c-uno')), findsOneWidget);
      expect(find.byKey(const Key('no-pude-asistir-c-uno')), findsNothing);
      expect(find.byKey(const Key('devolver-el-dinero')), findsNothing);
    });
  });

  group('lo que el recorrido del 2026-12-24 tiró', () {
    testWidgets(
      'DOS horas en el mismo estado se pintan, y no tumban la pantalla',
      (tester) async {
        // **Esto reventaba.** Las claves de las negativas por hora eran fijas,
        // así que dos horas tomadas daban dos hijos con la misma clave y
        // Flutter lanzaba «Duplicate keys found»: la pantalla entera en blanco,
        // no una tarjeta mal. Pasó en cuanto una familia apartó una hora
        // habiendo otra ya tomada.
        await _montar(
          tester,
          horas: [
            unaHora(id: 'h-una', empiezaEn: futura, reservadaPor: 'u-otra'),
            unaHora(id: 'h-dos', empiezaEn: futura, reservadaPor: 'u-tercera'),
          ],
          ahora: ahora,
        );

        expect(
          tester.takeException(),
          isNull,
          reason: 'dos horas en el mismo estado no pueden tumbar la pantalla',
        );
        expect(
          find.byKey(const Key('hora-ya-reservada-h-una')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hora-ya-reservada-h-dos')),
          findsOneWidget,
          reason: 'la segunda tiene que pintarse, no desaparecer ni chocar',
        );
      },
    );

    testWidgets('la hora que apartó ELLA no se la atribuye a otra familia', (
      tester,
    ) async {
      // Decirle que se la tomó otra familia, sobre la hora que ella misma
      // acaba de apartar, la deja sin saber qué pasó con su propia reserva.
      await _montar(
        tester,
        horas: [
          unaHora(
            id: 'h-suya',
            empiezaEn: futura,
            sostenidaPor: 'u-ana',
            sostenidaHasta: ahora.add(const Duration(minutes: 20)),
          ),
        ],
        ahora: ahora,
        miCuentaId: 'u-ana',
      );

      _soloEsta('hora-apartada-por-ti');
    });

    testWidgets('pero la que apartó OTRA sí dice que la tomó otra familia', (
      tester,
    ) async {
      // El otro eje: mismo estado de la hora, distinta cuenta mirando. Sin
      // esta celda, la de arriba pasaría con un código que nunca culpa a nadie.
      await _montar(
        tester,
        horas: [
          unaHora(
            id: 'h-suya',
            empiezaEn: futura,
            sostenidaPor: 'u-otra',
            sostenidaHasta: ahora.add(const Duration(minutes: 20)),
          ),
        ],
        ahora: ahora,
        miCuentaId: 'u-ana',
      );

      _soloEsta('hora-ya-reservada');
    });
  });
}
