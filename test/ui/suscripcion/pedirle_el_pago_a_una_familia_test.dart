/// El control con el que el entrenador le pide el pago a una familia.
///
/// **Existe porque sin él no se le podía cobrar a nadie.** `emitirSolicitudDePago`
/// estaba desplegada y funcionando desde el primer commit de la 020, y ninguna
/// pantalla la llamaba: para cobrar había que escribir en Firestore a mano. Es
/// el defecto recurrente del proyecto —algo que llega solo a uno de sus dos
/// extremos— y lo encontró la auditoría del 2026-12-24, no una prueba.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/suscripcion/pedir_el_pago.dart';

Nadador _ana() => Nadador(
  id: 'u-ana',
  nombre: 'Ana',
  categoria: Categoria.tecnificacion,
  estiloObjetivo: Estilo.libre,
);

Future<void> _montar(
  WidgetTester tester, {
  required Future<ResultadoDePedirElPago> Function(String) alPedir,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PedirElPago(quien: _ana(), alPedir: alPedir),
        ),
      ),
    ),
  );
}

void main() {
  _elPagoSePuedePedirDeVerdad();

  group('pedirle el pago a una familia', () {
    testWidgets('el control existe, y apagado hasta que haya una dirección', (
      tester,
    ) async {
      await _montar(tester, alPedir: (_) async => const SeMandoElEnlace());

      // Primero se afirma que existe lo que se va a mirar (lección de la 017).
      final boton = find.byKey(const Key('pedir-el-pago-u-ana'));
      expect(boton, findsOneWidget);
      expect(find.byKey(const Key('correo-del-acudiente-u-ana')), findsOneWidget);

      // Apagado, no ausente: aquí el entrenador tiene que ver qué le falta.
      expect(tester.widget<TextButton>(boton).onPressed, isNull);
    });

    testWidgets('con una dirección se enciende y manda esa dirección', (
      tester,
    ) async {
      final mandados = <String>[];
      await _montar(
        tester,
        alPedir: (canal) async {
          mandados.add(canal);
          return const SeMandoElEnlace();
        },
      );

      await tester.enterText(
        find.byKey(const Key('correo-del-acudiente-u-ana')),
        '  acudiente@correo.com  ',
      );
      await tester.pump();

      final boton = find.byKey(const Key('pedir-el-pago-u-ana'));
      expect(tester.widget<TextButton>(boton).onPressed, isNotNull);

      await tester.tap(boton);
      await tester.pumpAndSettle();

      // **Recortada.** Un espacio al final convierte una dirección buena en una
      // a la que no llega nada, y nadie se entera hasta que la familia reclama.
      expect(mandados, <String>['acudiente@correo.com']);
    });

    testWidgets('sin arroba no se manda nada', (tester) async {
      final mandados = <String>[];
      await _montar(
        tester,
        alPedir: (canal) async {
          mandados.add(canal);
          return const SeMandoElEnlace();
        },
      );

      await tester.enterText(
        find.byKey(const Key('correo-del-acudiente-u-ana')),
        'acudiente',
      );
      await tester.pump();

      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('pedir-el-pago-u-ana')))
            .onPressed,
        isNull,
      );
      expect(mandados, isEmpty);
    });

    testWidgets('mientras va en vuelo no se manda un segundo correo', (
      tester,
    ) async {
      // Dos correos al mismo acudiente por un doble toque es la clase de cosa
      // que hace que una familia desconfíe de un cobro.
      final puerta = Completer<ResultadoDePedirElPago>();
      var veces = 0;
      await _montar(
        tester,
        alPedir: (_) {
          veces += 1;
          return puerta.future;
        },
      );

      await tester.enterText(
        find.byKey(const Key('correo-del-acudiente-u-ana')),
        'acudiente@correo.com',
      );
      await tester.pump();

      final boton = find.byKey(const Key('pedir-el-pago-u-ana'));
      await tester.tap(boton);
      await tester.pump();

      expect(tester.widget<TextButton>(boton).onPressed, isNull);
      expect(veces, 1);

      puerta.complete(const SeMandoElEnlace());
      await tester.pumpAndSettle();
    });

    testWidgets('al salir bien lo dice, y dice que no se ha cobrado nada', (
      tester,
    ) async {
      await _montar(tester, alPedir: (_) async => const SeMandoElEnlace());

      await tester.enterText(
        find.byKey(const Key('correo-del-acudiente-u-ana')),
        'acudiente@correo.com',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('pedir-el-pago-u-ana')));
      await tester.pumpAndSettle();

      final aviso = find.byKey(const Key('enlace-de-pago-mandado-u-ana'));
      expect(aviso, findsOneWidget);
      expect(find.byKey(const Key('enlace-de-pago-no-se-mando-u-ana')),
          findsNothing);

      // Carácter a carácter: Flutter recorta el texto en silencio, y «todavía
      // no se ha cobrado nada» es la mitad que un recorte se lleva primero.
      expect(
        tester.widget<Text>(aviso).data,
        'Enlace mandado. Todavía no se ha cobrado nada: se cobra cuando su '
        'familia elija un nivel y pague.',
      );

      // Y la dirección se borra, para que el siguiente no se mande a quien ya
      // lo recibió por tener el campo todavía puesto.
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('correo-del-acudiente-u-ana')),
                matching: find.byType(TextField),
              ),
            )
            .controller
            ?.text,
        isEmpty,
      );
    });

    testWidgets('y al fallar también dice que no se ha cobrado nada', (
      tester,
    ) async {
      await _montar(tester, alPedir: (_) async => const NoSeMandoElEnlace());

      await tester.enterText(
        find.byKey(const Key('correo-del-acudiente-u-ana')),
        'acudiente@correo.com',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('pedir-el-pago-u-ana')));
      await tester.pumpAndSettle();

      final aviso = find.byKey(const Key('enlace-de-pago-no-se-mando-u-ana'));
      expect(aviso, findsOneWidget);
      expect(find.byKey(const Key('enlace-de-pago-mandado-u-ana')), findsNothing);
      expect(
        tester.widget<Text>(aviso).data,
        'No se pudo mandar el enlace. No se ha cobrado nada. Inténtelo otra '
        'vez en un momento.',
      );
    });
  });
}

/// **El cerrojo que habría cazado el defecto, y que no existía.**
///
/// Las seis pruebas de arriba habrían pasado igual con el control construido y
/// sin enchufar, que es exactamente lo que pasó durante toda la feature: el
/// callable desplegado, la operación escrita, y ninguna pantalla llamándola.
/// Así que esto no mira el control: recorre `lib/` y exige los DOS extremos.
void _elPagoSePuedePedirDeVerdad() {
  group('la cadena entera, de la ficha al servidor', () {
    test('la operación del servidor existe y alguien la llama', () {
      final todo = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .map((f) => f.readAsStringSync())
          .toList();

      expect(todo.length, greaterThan(100), reason: 'no se leyó casi nada');

      // El extremo del servidor.
      expect(
        todo.where((f) => f.contains("'emitirSolicitudDePago'")).length,
        1,
        reason: 'la llamada al callable tiene que vivir en un solo sitio',
      );

      // El extremo de la pantalla: alguien construye el control.
      expect(
        todo.any((f) => f.contains('PedirElPago(')),
        isTrue,
        reason: 'el control existe pero ninguna pantalla lo pinta, que es '
            'justo el defecto que esta feature arrastró',
      );

      // Y el cable entre los dos.
      expect(
        todo.any((f) => f.contains('servidor.pedirElPago(')),
        isTrue,
        reason: 'nadie llama a la operación, así que el control no cobra nada',
      );
    });
  });
}
