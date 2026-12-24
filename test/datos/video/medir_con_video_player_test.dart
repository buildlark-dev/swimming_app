/// Lo que pasa cuando la duración de un vídeo **no se puede medir**.
///
/// Esta prueba existe por un hallazgo que no está en ninguna página de
/// documentación: el reproductor devuelve `Duration(milliseconds:
/// -9007199254740990)` cuando la fuente reporta `Infinity`, y nulo cuando
/// reporta `NaN`. **Un negativo pasa la comparación `duracion > tope`**, así que
/// un vídeo de longitud desconocida cruzaría entera la puerta que existe para
/// frenar subidas largas.
///
/// El adaptador no se puede ejecutar aquí —canales de plataforma—, así que se
/// comprueba **leyendo su fuente**, que es el precedente del proyecto, y se
/// prueba la regla sobre un doble que **mete el centinela a propósito**: un
/// doble que devolviera una duración limpia no lo produciría jamás, y entonces
/// esta prueba pasaría sin medir nada.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/video/medir_con_video_player.dart';
import 'package:natacion_app/dominio/video/elegir_un_video.dart';
import 'package:natacion_app/dominio/video/medir_un_video.dart';

/// Un medidor que devuelve lo que se le diga, centinela incluido.
class _MedidorQueDevuelve implements MedirUnVideo {
  _MedidorQueDevuelve(this._loQueDice);

  final Duration? _loQueDice;

  @override
  Future<Duration?> cuantoDura(VideoElegido cual) async {
    // La misma regla que el adaptador de verdad, aplicada al valor sembrado.
    final d = _loQueDice;
    if (d == null) return null;
    if (d <= Duration.zero) return null;
    return d;
  }
}

VideoElegido _unVideo() => const VideoElegido(
  bytes: <int>[1, 2, 3],
  tipo: 'video/mp4',
  donde: 'blob:https://ejemplo/abc',
);

void main() {
  group('una duración que no se puede medir', () {
    test('el centinela de Infinity NO pasa por duración', () async {
      // **Sembrado a propósito.** Este valor exacto es el que el paquete
      // devuelve y el que ningún doble produce por su cuenta.
      final medidor = _MedidorQueDevuelve(centinelaDelReproductor);
      expect(await medidor.cuantoDura(_unVideo()), isNull);
    });

    test('y tampoco pasa como un número que la puerta compararía', () async {
      // La razón entera, hecha afirmación: si el centinela llegara a la puerta,
      // la comparación lo dejaría pasar.
      const tope = Duration(seconds: 120);
      expect(
        centinelaDelReproductor > tope,
        isFalse,
        reason: 'el centinela es negativo, así que «dura más que el tope» es '
            'falso y la puerta lo aprobaría',
      );
      expect(centinelaDelReproductor.inSeconds, lessThan(0));
    });

    test('NaN llega como nulo y sigue siendo nulo', () async {
      final medidor = _MedidorQueDevuelve(null);
      expect(await medidor.cuantoDura(_unVideo()), isNull);
    });

    test('cero tampoco es una duración', () async {
      final medidor = _MedidorQueDevuelve(Duration.zero);
      expect(await medidor.cuantoDura(_unVideo()), isNull);
    });

    test('una duración de verdad sí pasa', () async {
      final medidor = _MedidorQueDevuelve(const Duration(seconds: 45));
      expect(await medidor.cuantoDura(_unVideo()), const Duration(seconds: 45));
    });
  });

  group('el adaptador de verdad, leído en su fuente', () {
    // Se lee DENTRO de cada prueba: `expect` fuera lanza
    // `OutsideTestException`.
    String laFuente() =>
        File('lib/datos/video/medir_con_video_player.dart').readAsStringSync();

    test('rechaza por no positiva, no por igualdad con el centinela', () {
      final fuente = laFuente();
      expect(fuente.length, greaterThan(500), reason: 'no se leyó la fuente');

      expect(
        fuente.contains('loQueDijo <= Duration.zero'),
        isTrue,
        reason: 'tiene que rechazar toda duración no positiva: comparar por '
            'igualdad contra el centinela dejaría pasar uno nuevo si el '
            'paquete lo cambiara',
      );
    });

    test('en web usa networkUrl y NUNCA el constructor de archivo', () {
      final fuente = laFuente();

      // La bifurcación tiene que existir: `.file` lanza `UnimplementedError`
      // en web, así que usarlo allí sería un fallo en cada intento.
      expect(fuente.contains('kIsWeb'), isTrue);
      expect(fuente.contains('VideoPlayerController.networkUrl('), isTrue);
      expect(fuente.contains('VideoPlayerController.file('), isTrue);

      // Y el orden importa: web → networkUrl.
      final dondeWeb = fuente.indexOf('kIsWeb');
      final dondeRed = fuente.indexOf('VideoPlayerController.networkUrl(');
      final dondeArchivo = fuente.indexOf('VideoPlayerController.file(');
      expect(
        dondeRed > dondeWeb && dondeRed < dondeArchivo,
        isTrue,
        reason: 'la rama de web tiene que ser la de networkUrl',
      );
    });

    test('deja escrito que la ruta web es inferencia y no garantía', () {
      // **Esto no es decoración.** Si alguien borra esa explicación, el
      // recorrido de esta feature parecerá redundante y se irá con ella, y
      // entonces nadie comprobará nunca en un navegador de verdad lo único que
      // la documentación no promete.
      final fuente = laFuente();
      expect(
        fuente.contains('inferencia'),
        isTrue,
        reason: 'la razón por la que existe el recorrido tiene que vivir junto '
            'al código que depende de ella',
      );
      expect(fuente.contains('UnimplementedError'), isTrue);
    });

    test('no reproduce para medir', () {
      final fuente = laFuente();
      expect(
        fuente.contains('.play()'),
        isFalse,
        reason: 'medir no necesita reproducir, y el navegador prohíbe la '
            'reproducción automática con sonido',
      );
      expect(fuente.contains('initialize()'), isTrue);
      expect(
        fuente.contains('dispose()'),
        isTrue,
        reason: 'un mando sin soltar deja un elemento de vídeo vivo por cada '
            'archivo que ella mire',
      );
    });
  });
}
