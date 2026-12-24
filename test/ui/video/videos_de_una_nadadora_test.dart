/// Lo que el entrenador ve de los vídeos de una nadadora.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/dominio/video/video.dart';
import 'package:natacion_app/ui/video/videos_de_una_nadadora.dart';

final _hoy = DateTime(2026, 12, 24);

VideoQueSePuedeVer _uno({
  String id = 'v1',
  DateTime? subidoEn,
  DateTime? vistoEn,
  String? donde = 'https://bucket/v1',
}) => VideoQueSePuedeVer(
  video: Video(
    id: id,
    nadadorId: 'u-ana',
    peticionId: 'p1',
    subidoEn: subidoEn ?? _hoy.subtract(const Duration(days: 2)),
    vistoEn: vistoEn,
  ),
  donde: donde,
);

Future<void> _montar(
  WidgetTester tester,
  List<VideoQueSePuedeVer> suyos, {
  MarcarVisto? alMarcarVisto,
  VerElVideo? alVerlo,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: VideosDeUnaNadadora(
            nadadorId: 'u-ana',
            suyos: suyos,
            alMarcarVisto: alMarcarVisto ?? (_) async => true,
            alVerlo: alVerlo ?? (_) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('los vídeos de una nadadora', () {
    testWidgets('sin ninguno lo dice, y no deja el hueco en blanco', (
      tester,
    ) async {
      await _montar(tester, const []);

      expect(find.byKey(const Key('sin-videos-todavia')), findsOneWidget);
      expect(find.byKey(const Key('videos-de-u-ana')), findsNothing);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('sin-videos-todavia')))
            .data,
        'Todavía no ha mandado ningún vídeo.',
      );
    });

    testWidgets('con uno sin ver aparecen los dos controles', (tester) async {
      await _montar(tester, [_uno()]);

      // Primero se afirma que existe lo que se va a mirar (lección de la 017).
      expect(find.byKey(const Key('videos-de-u-ana')), findsOneWidget);
      expect(find.byKey(const Key('ver-el-video-v1')), findsOneWidget);
      expect(find.byKey(const Key('marcar-como-visto-v1')), findsOneWidget);

      // Y los excluyentes NO están.
      expect(find.byKey(const Key('video-ya-visto-v1')), findsNothing);
      expect(find.byKey(const Key('video-vencido-v1')), findsNothing);
    });

    testWidgets('al marcarlo visto el botón SE QUITA, no se apaga', (
      tester,
    ) async {
      // **H12, y aquí peor que un señuelo**: un botón apagado invitaría a una
      // pulsación que la regla va a negar siempre, porque `vistoEn` solo
      // transita una vez (I4).
      final marcados = <String>[];
      await _montar(
        tester,
        [_uno()],
        alMarcarVisto: (id) async {
          marcados.add(id);
          return true;
        },
      );

      await tester.tap(find.byKey(const Key('marcar-como-visto-v1')));
      await tester.pumpAndSettle();

      expect(marcados, <String>['v1']);
      expect(
        find.byKey(const Key('marcar-como-visto-v1')),
        findsNothing,
        reason: 'el botón tiene que irse, no quedarse apagado',
      );
      expect(find.byKey(const Key('video-ya-visto-v1')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('video-ya-visto-v1'))).data,
        'Ya lo vio.',
      );
    });

    testWidgets('uno que ya venía visto nace sin el botón', (tester) async {
      await _montar(tester, [_uno(vistoEn: _hoy)]);

      expect(find.byKey(const Key('video-ya-visto-v1')), findsOneWidget);
      expect(find.byKey(const Key('marcar-como-visto-v1')), findsNothing);
    });

    testWidgets('en vuelo no se manda una segunda marca', (tester) async {
      final puerta = Completer<bool>();
      var veces = 0;
      await _montar(
        tester,
        [_uno()],
        alMarcarVisto: (_) {
          veces += 1;
          return puerta.future;
        },
      );

      final boton = find.byKey(const Key('marcar-como-visto-v1'));
      await tester.tap(boton);
      await tester.pump();

      expect(tester.widget<TextButton>(boton).onPressed, isNull);
      expect(veces, 1);

      puerta.complete(true);
      await tester.pumpAndSettle();
    });

    testWidgets('si el servidor lo niega el botón SIGUE ahí', (tester) async {
      // La regla puede decir que no. Quitar el botón entonces le diría que
      // quedó marcado algo que no lo está.
      await _montar(tester, [_uno()], alMarcarVisto: (_) async => false);

      await tester.tap(find.byKey(const Key('marcar-como-visto-v1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('marcar-como-visto-v1')), findsOneWidget);
      expect(find.byKey(const Key('video-ya-visto-v1')), findsNothing);
    });

    testWidgets('uno vencido lo dice, y sin ofrecer verlo ni marcarlo', (
      tester,
    ) async {
      await _montar(tester, [
        _uno(subidoEn: _hoy.subtract(const Duration(days: 200)), donde: null),
      ]);

      final aviso = find.byKey(const Key('video-vencido-v1'));
      expect(aviso, findsOneWidget);
      expect(
        tester.widget<Text>(aviso).data,
        'Este vídeo ya pasó su plazo y no se guarda.',
      );
      expect(find.byKey(const Key('ver-el-video-v1')), findsNothing);
      expect(find.byKey(const Key('marcar-como-visto-v1')), findsNothing);
    });

    testWidgets('sin URL no se ofrece verlo, pero sí marcarlo', (tester) async {
      // Los bytes pueden no estar aunque el plazo siga: el camino de
      // destrucción corre por su cuenta. Que él pueda dejar constancia de que
      // lo vio no depende de que la app pueda pintarlo ahora.
      await _montar(tester, [_uno(donde: null)]);

      expect(find.byKey(const Key('ver-el-video-v1')), findsNothing);
      expect(find.byKey(const Key('marcar-como-visto-v1')), findsOneWidget);
    });

    testWidgets('cada vídeo lleva sus propias claves', (tester) async {
      await _montar(tester, [
        _uno(),
        _uno(id: 'v2', vistoEn: _hoy),
      ]);

      expect(find.byKey(const Key('marcar-como-visto-v1')), findsOneWidget);
      expect(find.byKey(const Key('video-ya-visto-v2')), findsOneWidget);
      // Y no se cruzan: marcar uno no marca el otro.
      expect(find.byKey(const Key('video-ya-visto-v1')), findsNothing);
      expect(find.byKey(const Key('marcar-como-visto-v2')), findsNothing);
    });
  });
}
