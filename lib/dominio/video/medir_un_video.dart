/// Medir cuánto dura un vídeo, **antes de mandar un solo byte**.
///
/// Existe porque `guardarElVideo` exige `duracionEnSegundos` y el selector no la
/// da. Y la puerta de la duración va antes de subir por la razón que la 019 dejó
/// escrita: una negativa después de subir es una espera larga en una conexión de
/// teléfono que acaba en un no.
library;

import 'package:natacion_app/dominio/video/elegir_un_video.dart';

/// Quién sabe cuánto dura.
abstract class MedirUnVideo {
  /// Cuánto dura, o **nulo si no se pudo saber**.
  ///
  /// Nulo no es cero y no es un fallo técnico: es «no se pudo leer su
  /// longitud», y quien lo reciba tiene que tratarlo como una negativa propia
  /// (invariante I14). La razón no está en ninguna página de documentación y se
  /// encontró leyendo la fuente del reproductor: un vídeo cuya longitud el
  /// navegador no puede determinar no vuelve como cero ni como error, vuelve
  /// como un `Duration` NEGATIVO enorme, y un negativo **pasa** la comparación
  /// `duracionEnSegundos > segundosQuePuedeDurarUnVideo`. Si eso llegara a la
  /// puerta, un vídeo de longitud desconocida cruzaría entera la única
  /// comprobación que existe para frenar subidas largas.
  Future<Duration?> cuantoDura(VideoElegido cual);
}
