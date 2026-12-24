/// El control con el que el entrenador le pide a una familia permiso para
/// grabar a su hija.
///
/// **Existe porque sin él ninguna familia podía autorizar nada.** La 004 modeló
/// `Alcance.video` por adelantado, la 019 escribió `pedirElAlcanceDeVideo`, y
/// ninguna pantalla lo llamaba. El comentario que la propia 019 dejó en el hub
/// lo decía: «lo que no existía era alguien que lo pidiera».
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/ui/video/pedir_el_alcance_de_video.dart';

Nadador _ana() => const Nadador(
  id: 'u-ana',
  nombre: 'Ana',
  categoria: Categoria.tecnificacion,
  estiloObjetivo: Estilo.libre,
);

Future<void> _montar(
  WidgetTester tester, {
  required Future<ResultadoDePedirElAlcance> Function(String) alPedir,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PedirElAlcanceDeVideo(quien: _ana(), alPedir: alPedir),
        ),
      ),
    ),
  );
}

/// **El cerrojo que habría cazado el defecto de la 019, y que no existía.**
///
/// Las pruebas de comportamiento de abajo pasarían igual con el control
/// construido y sin enchufar, que es exactamente lo que pasó durante la feature
/// 019 entera. Así que esto no mira el control: recorre `lib/` y exige los DOS
/// extremos de la cadena.
void _laCadenaLlegaEntera() {
  group('la cadena entera, de la ficha al servidor', () {
    test('el alcance se puede pedir de verdad', () {
      final todo = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .map((f) => f.readAsStringSync())
          .toList();

      expect(todo.length, greaterThan(100), reason: 'no se leyó casi nada');

      // El extremo del servidor: la llamada al callable vive en un solo sitio.
      expect(
        todo.where((f) => f.contains("'emitirSolicitud'")).length,
        1,
        reason: 'la llamada al callable tiene que vivir en un solo sitio',
      );

      // El extremo de la pantalla: alguien construye el control.
      expect(
        todo.any((f) => f.contains('PedirElAlcanceDeVideo(')),
        isTrue,
        reason: 'el control existe pero ninguna pantalla lo pinta, que es '
            'justo el defecto que la 019 arrastró hasta producción',
      );

      // Y el cable entre los dos.
      expect(
        todo.any((f) => f.contains('servidor.pedirElAlcanceDeVideo(')),
        isTrue,
        reason: 'nadie llama a la operación, así que ninguna familia puede '
            'autorizar nada',
      );
    });

    test('se pide el alcance de vídeo y NINGÚN otro', () {
      // **La D3 por escrito y medida.** El callable acepta una lista, así que
      // un solo correo pidiendo los dos alcances estaba disponible: se rechazó
      // porque a quien ya concedió datos de entrenamiento se le volvería a
      // pedir lo que ya dio, y esa concesión tiene una fecha que conservar.
      final fuente = File(
        'lib/datos/servidor/operaciones.dart',
      ).readAsStringSync();

      // **Dos apariciones y no una**: la declaración de la interfaz y la
      // implementación. Afirmarlo sirve de algo —una tercera sería una
      // segunda implementación— y además evita el error que esta prueba
      // cometió al escribirse: `indexOf` encuentra la abstracta, que no tiene
      // cuerpo, así que recortaba el trozo equivocado y fallaba sobre nada.
      final apariciones = fuente
          .split('Future<void> pedirElAlcanceDeVideo({')
          .length -
          1;
      expect(
        apariciones,
        2,
        reason: 'se esperaban la interfaz y una implementación, '
            'y se vieron $apariciones',
      );

      final desde = fuente.lastIndexOf('Future<void> pedirElAlcanceDeVideo({');
      expect(desde, greaterThan(0), reason: 'no existe la operación');
      final siguiente = fuente.indexOf('\n  @override', desde + 1);
      final cuerpo = fuente.substring(
        desde,
        siguiente < 0 ? fuente.length : siguiente,
      );

      expect(
        cuerpo.contains("'alcances': const ['video']"),
        isTrue,
        reason: 'la petición tiene que llevar vídeo y nada más (D3)',
      );
      for (final otro in const [
        'datosDeEntrenamiento',
        'marcas',
        'comunicaciones',
      ]) {
        expect(
          cuerpo.contains(otro),
          isFalse,
          reason: 'la petición arrastra el alcance «$otro», que la D3 prohíbe: '
              'reemitirlo le cambiaría la fecha a lo que ya concedió',
        );
      }
    });
  });
}

void main() {
  _laCadenaLlegaEntera();

  group('pedirle a una familia permiso para grabarla', () {
    testWidgets('el control existe, y apagado hasta que haya una dirección', (
      tester,
    ) async {
      await _montar(tester, alPedir: (_) async => const SePidioElAlcance());

      // Primero se afirma que existe lo que se va a mirar (lección de la 017).
      final boton = find.byKey(const Key('pedir-alcance-de-video-u-ana'));
      expect(boton, findsOneWidget);
      expect(
        find.byKey(const Key('correo-para-el-alcance-u-ana')),
        findsOneWidget,
      );

      expect(tester.widget<TextButton>(boton).onPressed, isNull);
    });

    testWidgets('con una dirección manda esa dirección, recortada', (
      tester,
    ) async {
      final pedidos = <String>[];
      await _montar(
        tester,
        alPedir: (canal) async {
          pedidos.add(canal);
          return const SePidioElAlcance();
        },
      );

      await tester.enterText(
        find.byKey(const Key('correo-para-el-alcance-u-ana')),
        '  acudiente@correo.com  ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('pedir-alcance-de-video-u-ana')));
      await tester.pumpAndSettle();

      expect(pedidos, <String>['acudiente@correo.com']);
    });

    testWidgets('sin arroba no se pide nada', (tester) async {
      final pedidos = <String>[];
      await _montar(
        tester,
        alPedir: (canal) async {
          pedidos.add(canal);
          return const SePidioElAlcance();
        },
      );

      await tester.enterText(
        find.byKey(const Key('correo-para-el-alcance-u-ana')),
        'acudiente',
      );
      await tester.pump();

      expect(
        tester
            .widget<TextButton>(
              find.byKey(const Key('pedir-alcance-de-video-u-ana')),
            )
            .onPressed,
        isNull,
      );
      expect(pedidos, isEmpty);
    });

    testWidgets('en vuelo no se manda un segundo correo al mismo acudiente', (
      tester,
    ) async {
      final puerta = Completer<ResultadoDePedirElAlcance>();
      var veces = 0;
      await _montar(
        tester,
        alPedir: (_) {
          veces += 1;
          return puerta.future;
        },
      );

      await tester.enterText(
        find.byKey(const Key('correo-para-el-alcance-u-ana')),
        'acudiente@correo.com',
      );
      await tester.pump();

      final boton = find.byKey(const Key('pedir-alcance-de-video-u-ana'));
      await tester.tap(boton);
      await tester.pump();

      expect(tester.widget<TextButton>(boton).onPressed, isNull);
      expect(veces, 1);

      puerta.complete(const SePidioElAlcance());
      await tester.pumpAndSettle();
    });

    testWidgets('al salir bien dice que sin permiso no se guarda nada', (
      tester,
    ) async {
      await _montar(tester, alPedir: (_) async => const SePidioElAlcance());

      await tester.enterText(
        find.byKey(const Key('correo-para-el-alcance-u-ana')),
        'acudiente@correo.com',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('pedir-alcance-de-video-u-ana')));
      await tester.pumpAndSettle();

      final aviso = find.byKey(const Key('alcance-de-video-pedido-u-ana'));
      expect(aviso, findsOneWidget);
      expect(
        find.byKey(const Key('alcance-de-video-no-se-pidio-u-ana')),
        findsNothing,
      );

      // Carácter a carácter: Flutter recorta en silencio, y la mitad que un
      // recorte se lleva primero es justo la que dice que no se guarda nada.
      expect(
        tester.widget<Text>(aviso).data,
        'Pedido. Hasta que su familia lo autorice no se puede guardar ningún '
        'vídeo suyo.',
      );

      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('correo-para-el-alcance-u-ana')),
                matching: find.byType(TextField),
              ),
            )
            .controller
            ?.text,
        isEmpty,
      );
    });

    testWidgets('y al fallar dice que no se ha mandado nada', (tester) async {
      await _montar(tester, alPedir: (_) async => const NoSeLePudoPedir());

      await tester.enterText(
        find.byKey(const Key('correo-para-el-alcance-u-ana')),
        'acudiente@correo.com',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('pedir-alcance-de-video-u-ana')));
      await tester.pumpAndSettle();

      final aviso = find.byKey(const Key('alcance-de-video-no-se-pidio-u-ana'));
      expect(aviso, findsOneWidget);
      expect(
        find.byKey(const Key('alcance-de-video-pedido-u-ana')),
        findsNothing,
      );
      expect(
        tester.widget<Text>(aviso).data,
        'No se pudo mandar la petición. No se ha mandado nada. Inténtelo otra '
        'vez en un momento.',
      );
    });
  });
}
