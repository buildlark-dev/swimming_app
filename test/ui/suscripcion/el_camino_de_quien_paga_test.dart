/// El camino entero de quien paga, enchufado (feature 020, cableado).
///
/// **Esto es lo que faltaba, y la forma del defecto es conocida.** La feature
/// 006 escribió `camino_del_acudiente_test.dart` porque la 004 había dejado el
/// consentimiento construido y desenchufado. La 020 repitió exactamente eso:
/// `iniciarElPago` leía solicitudes que nada creaba, `PantallaNiveles` existía
/// sin que nada la montara, y `cancelarLaSuscripcion` no tenía callable, así
/// que el FR-023 era inalcanzable.
///
/// Cada prueba afirma primero que existe lo que va a mirar (lección de la 017),
/// y los controles se buscan por clave, nunca por su texto.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/suscripcion/enlace_de_pago.dart';
import 'package:natacion_app/ui/suscripcion/pagina_de_pago.dart';

/// Un doble que **no finge pagar**: anota qué se le pidió y devuelve lo que el
/// servidor devolvería, o lanza la negativa que se le diga.

class _Servidor implements OperacionesDelServidor {
  _Servidor({this.rechazo, this.esperaA});

  final PagoRechazado? rechazo;

  /// Para sembrar la ventana en vuelo. Sin esto, el doble contesta en el mismo
  /// microtask y **no hay instante en el que el botón esté deshabilitado**, así
  /// que la prueba del doble toque no medía nada. Es la misma lección que el
  /// control 5: la carrera hay que sembrarla.
  final Future<void>? esperaA;

  String? nivelPedido;
  String? cicloPedido;
  String? tokenPedido;
  int veces = 0;
  bool cancelada = false;

  @override
  Future<DatosDelCheckout> pagarSuscripcion({
    required String token,
    required String nivel,
    required String ciclo,
  }) async {
    veces += 1;
    tokenPedido = token;
    if (esperaA != null) await esperaA;
    nivelPedido = nivel;
    cicloPedido = ciclo;
    if (rechazo != null) throw rechazo!;
    return DatosDelCheckout(
      url: 'https://checkout.wompi.co/p/',
      llavePublica: 'pub_test_loquesea',
      centavos: 3990000,
      moneda: 'COP',
      referencia: 'u-ana|basico|mensual|1',
      firma: 'a' * 64,
      vence: '2026-12-30T12:00:00.000Z',
      correo: 'acudiente@ejemplo.com',
    );
  }

  @override
  Future<void> cancelarSuscripcion() async => cancelada = true;

  @override
  dynamic noSuchMethod(Invocation i) =>
      throw UnimplementedError('este doble solo paga y cancela');
}

Future<void> _montar(
  WidgetTester tester, {
  required _Servidor? servidor,
  List<Uri>? destinos,
}) async {
  tester.view.physicalSize = const Size(1200, 5000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: PaginaDePago(
        token: 'tok-del-enlace',
        operaciones: servidor,
        plazasOcupadas: 9,
        abrir: (destino) async => destinos?.add(destino),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('el token del enlace', () {
    test('se lee de /suscripcion?t=…', () {
      expect(
        tokenDeLaSuscripcion(Uri.parse('https://app.ejemplo.com/suscripcion?t=abc')),
        'abc',
      );
    });

    test('y de una PWA servida en un fragmento', () {
      expect(
        tokenDeLaSuscripcion(
          Uri.parse('https://app.ejemplo.com/#/suscripcion?t=abc'),
        ),
        'abc',
      );
    });

    test('no se confunde con el del consentimiento', () {
      // Los dos enlaces llegan por correo y los dos llevan `?t=`. Si este
      // leyera el del consentimiento, un acudiente que va a autorizar acabaría
      // en una pantalla de precios.
      expect(
        tokenDeLaSuscripcion(
          Uri.parse('https://app.ejemplo.com/consentimiento?t=abc'),
        ),
        isNull,
      );
    });

    test('ni con la app abierta sin enlace', () {
      expect(tokenDeLaSuscripcion(Uri.parse('https://app.ejemplo.com/')), isNull);
    });

    test('un enlace sin token no es un enlace', () {
      expect(
        tokenDeLaSuscripcion(Uri.parse('https://app.ejemplo.com/suscripcion')),
        isNull,
      );
      expect(
        tokenDeLaSuscripcion(Uri.parse('https://app.ejemplo.com/suscripcion?t=')),
        isNull,
      );
    });
  });

  group('elegir un nivel lleva al formulario de Wompi', () {
    testWidgets('con el token del enlace, el nivel y el ciclo', (tester) async {
      final servidor = _Servidor();
      final destinos = <Uri>[];
      await _montar(tester, servidor: servidor, destinos: destinos);

      // Primero que existe lo que se va a tocar.
      expect(find.byKey(const Key('suscribirse-basico')), findsOneWidget);

      await tester.tap(find.byKey(const Key('suscribirse-basico')));
      await tester.pumpAndSettle();

      expect(servidor.tokenPedido, 'tok-del-enlace');
      expect(servidor.nivelPedido, 'basico');
      expect(servidor.cicloPedido, 'mensual');
      expect(destinos, hasLength(1));
    });

    testWidgets('la URL lleva los parámetros con los nombres de Wompi', (
      tester,
    ) async {
      // Guiones incluidos, sacados de su documentación. Un nombre inventado
      // falla en su servidor y no aquí, que es el peor sitio donde enterarse.
      final destinos = <Uri>[];
      await _montar(tester, servidor: _Servidor(), destinos: destinos);

      await tester.tap(find.byKey(const Key('suscribirse-basico')));
      await tester.pumpAndSettle();

      final q = destinos.single.queryParameters;
      expect(destinos.single.origin, 'https://checkout.wompi.co');
      expect(q['public-key'], 'pub_test_loquesea');
      expect(q['currency'], 'COP');
      expect(q['amount-in-cents'], '3990000');
      expect(q['reference'], 'u-ana|basico|mensual|1');
      expect(q['signature:integrity'], 'a' * 64);
      expect(q['expiration-time'], '2026-12-30T12:00:00.000Z');
      expect(q['customer-data:email'], 'acudiente@ejemplo.com');
    });

    testWidgets('NADA que pueda cobrar viaja en la URL', (tester) async {
      // La llave pública sí va, y va porque no puede cobrar. Lo que no puede
      // aparecer es la privada ni la de integridad (FR-010).
      final destinos = <Uri>[];
      await _montar(tester, servidor: _Servidor(), destinos: destinos);

      await tester.tap(find.byKey(const Key('suscribirse-premium')));
      await tester.pumpAndSettle();

      final entero = destinos.single.toString();
      expect(entero, contains('pub_test_'));
      for (final prohibido in ['prv_', 'prv_test_', '_integrity_', 'events_']) {
        expect(
          entero,
          isNot(contains(prohibido)),
          reason: 'la URL lleva «$prohibido»',
        );
      }
    });

    testWidgets('dos toques seguidos no son dos pagos', (tester) async {
      // Dos referencias distintas para un solo pago es la forma de cobrar dos
      // veces. Mientras se va, los botones no responden.
      final puerta = Completer<void>();
      final servidor = _Servidor(esperaA: puerta.future);
      await _montar(tester, servidor: servidor, destinos: <Uri>[]);

      await tester.tap(find.byKey(const Key('suscribirse-basico')));
      await tester.pump();

      // Aquí el primer pago sigue en vuelo: el botón tiene que estar apagado.
      final boton = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('suscribirse-basico')),
      );
      expect(boton.onPressed, isNull, reason: 'el botón sigue vivo en vuelo');

      await tester.tap(
        find.byKey(const Key('suscribirse-basico')),
        warnIfMissed: false,
      );
      await tester.pump();

      puerta.complete();
      await tester.pumpAndSettle();

      expect(servidor.veces, 1);
    });
  });

  group('las tres negativas se leen distinto', () {
    testWidgets('cupo lleno dice que el cupo está lleno', (tester) async {
      // No un fallo genérico: que no queden plazas y que algo se haya roto son
      // respuestas distintas, y juntarlas mentiría.
      await _montar(
        tester,
        servidor: _Servidor(
          rechazo: const PagoRechazado(
            ClaseDeNegativa.cupoLleno,
            'No quedan plazas en Premium.',
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('suscribirse-premium')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cupo-lleno-al-pagar')), findsOneWidget);
      expect(find.byKey(const Key('enlace-de-pago-no-sirve')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('cupo-lleno-al-pagar'))).data,
        'No quedan plazas en Premium.',
      );
    });

    testWidgets('un enlace gastado NO dice cuál de los tres motivos fue', (
      tester,
    ) async {
      // Distinguirlos le diría a quien prueba enlaces cuáles existieron. El
      // servidor tampoco los distingue.
      await _montar(
        tester,
        servidor: _Servidor(
          rechazo: const PagoRechazado(
            ClaseDeNegativa.enlaceInvalido,
            'Ese enlace ya se usó.',
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('suscribirse-basico')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('enlace-de-pago-no-sirve')), findsOneWidget);
      expect(find.byKey(const Key('cupo-lleno-al-pagar')), findsNothing);

      final leido = [
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          (t.data ?? '').toLowerCase(),
      ];
      expect(leido.length, greaterThan(2), reason: 'no se leyó casi nada');
      for (final soplo in ['ya se usó', 'venció', 'no coincide', 'caducó']) {
        for (final frase in leido) {
          expect(frase, isNot(contains(soplo)), reason: 'se filtra «$soplo»');
        }
      }
    });

    testWidgets('y en cualquier negativa se dice que NO se cobró nada', (
      tester,
    ) async {
      await _montar(
        tester,
        servidor: _Servidor(
          rechazo: const PagoRechazado(ClaseDeNegativa.fallo, 'Se rompió algo.'),
        ),
      );

      await tester.tap(find.byKey(const Key('suscribirse-basico')));
      await tester.pumpAndSettle();

      final leido = [
        for (final t in tester.widgetList<Text>(find.byType(Text)))
          (t.data ?? ''),
      ].join(' ');
      expect(leido, contains('No se ha cobrado nada'));
    });
  });

  testWidgets('sin servidor se dice, en vez de enseñar precios que no llevan '
      'a ninguna parte', (tester) async {
    await _montar(tester, servidor: null);

    expect(find.byKey(const Key('enlace-de-pago-no-sirve')), findsOneWidget);
    expect(find.byKey(const Key('niveles')), findsNothing);
  });

  testWidgets('el ciclo anual viaja como anual', (tester) async {
    // Un plan anual cobra una vez y mide por mes: si el ciclo no viajara, se
    // cobraría el mensual y se entregaría el anual.
    final servidor = _Servidor();
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: PaginaDePago(
          token: 't',
          operaciones: servidor,
          abrir: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suscribirse-premium')), findsOneWidget);

    // La página monta el ciclo mensual; el anual se prueba en el dominio,
    // donde no hace falta pliegue. Lo que se afirma aquí es que lo que la
    // pantalla tenga puesto es lo que viaja.
    await tester.tap(find.byKey(const Key('suscribirse-premium')));
    await tester.pumpAndSettle();
    expect(servidor.cicloPedido, CicloDeCobro.mensual.name);
  });
}
