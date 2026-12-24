/// Medir la duración de un vídeo con `video_player`.
///
/// **Se verifica leyendo esta fuente, no ejecutándola**: canales de plataforma.
///
/// ## Lo que hay que saber antes de tocar este archivo
///
/// Dos cosas que no están en ninguna página de documentación y que se
/// encontraron leyendo la fuente del propio paquete el 2026-12-24. Las dos
/// están escritas aquí porque quien las descubra otra vez va a pagar lo mismo.
library;

import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:natacion_app/dominio/video/elegir_un_video.dart';
import 'package:natacion_app/dominio/video/medir_un_video.dart';
import 'package:video_player/video_player.dart';

/// **El centinela que devuelve el reproductor cuando no puede medir.**
///
/// `duration_utils.dart` del paquete mapea `Infinity` a este valor exacto
/// —`Number.MIN_SAFE_INTEGER + 1`— y `NaN` a nulo. El navegador reporta
/// `Infinity` o `NaN` para fuentes cuya longitud no puede determinar.
///
/// Está nombrado aquí para que la comparación de abajo se pueda leer, pero
/// **no se compara contra él**: se rechaza toda duración no positiva. Un
/// centinela nuevo en una versión futura del paquete seguiría cayendo del lado
/// correcto, y una comparación por igualdad no.
const centinelaDelReproductor = Duration(milliseconds: -9007199254740990);

class MedirConVideoPlayer implements MedirUnVideo {
  const MedirConVideoPlayer();

  @override
  Future<Duration?> cuantoDura(VideoElegido cual) async {
    final mando = _mandoPara(cual);
    try {
      // `initialize` carga los metadatos **sin reproducir**: la fuente del
      // paquete lo confirma, lee la duración del elemento al dispararse
      // `canplay` y no llama a `play()` en ningún momento. Eso importa porque
      // el navegador prohíbe la reproducción automática con sonido y lanza en
      // JS si se intenta.
      await mando.initialize();
      return _loQueDeVerdadDura(mando.value.duration);
    } on Object {
      // Un archivo que no es un vídeo, o uno que el dispositivo no sabe
      // decodificar. No se puede medir, así que no se puede dejar pasar.
      return null;
    } finally {
      await mando.dispose();
    }
  }

  /// **La bifurcación de plataforma, que es el hallazgo más caro de esta
  /// feature.**
  ///
  /// En el teléfono se usa el constructor de archivo. En el navegador **no se
  /// puede**: su implementación documenta que `VideoPlayerController.file`
  /// lanza `UnimplementedError`, porque no hay `dart:io`.
  ///
  /// Lo que se usa en web es la URL de blob que el selector devolvió, metida
  /// por `networkUrl`. **Y esto es inferencia de la implementación, no una
  /// garantía documentada**: ninguna página de `video_player`, `video_player_web`
  /// ni `image_picker_for_web` conecta las dos mitades. Lo que dice la fuente de
  /// `video_player_web` es que la rama de red no valida el esquema, pasa la URI
  /// a `<video>.src` sin tocarla, y lleva un comentario explícito de sus autores
  /// avisando de que puede ser una blob y de que no debe modificarse.
  ///
  /// Así que esto funciona por cómo está escrito el paquete, no por lo que
  /// promete. Una versión futura podría cambiarlo sin romper ningún contrato
  /// documentado. **Por eso existe el recorrido de esta feature**, y por eso no
  /// conviene borrarlo por parecer redundante.
  VideoPlayerController _mandoPara(VideoElegido cual) => kIsWeb
      ? VideoPlayerController.networkUrl(Uri.parse(cual.donde))
      : VideoPlayerController.file(File(cual.donde));

  /// **Toda duración no positiva o nula es «no se pudo medir»** (I14).
  ///
  /// Un vídeo cuya longitud no se puede determinar no vuelve como cero ni como
  /// excepción: vuelve como el centinela negativo, o como nulo si fue `NaN`. Y
  /// un negativo **pasa** la comparación `duracion > tope` de la puerta, así
  /// que dejarlo llegar significaría que un vídeo de longitud desconocida cruza
  /// entera la única comprobación que frena subidas largas.
  Duration? _loQueDeVerdadDura(Duration? loQueDijo) {
    if (loQueDijo == null) return null;
    if (loQueDijo <= Duration.zero) return null;
    return loQueDijo;
  }
}
