/// Leer los vídeos de una nadadora.
///
/// **El camino que no existía en absoluto.** Las reglas de Firestore y las de
/// Storage que protegen `videos` llevaban desde la 020 escritas y probadas, y
/// nada en la app las ejercitaba: no había nada, ni en datos ni en dominio, que
/// devolviera los vídeos de alguien.
library;

import 'package:natacion_app/dominio/video/video.dart';

/// Un vídeo tal y como se lee, con lo que hace falta para enseñarlo.
///
/// **Lleva la URL aparte y no dentro de [Video]**, porque no es del vídeo: es
/// un permiso temporal para mirarlo, que el bucket emite al pedirlo y caduca.
/// Guardarla en la entidad invitaría a persistirla, y una URL persistida es una
/// puerta abierta a la imagen de una menor mucho después de que la regla que la
/// protege haya dicho que no.
class VideoQueSePuedeVer {
  const VideoQueSePuedeVer({required this.video, required this.donde});

  final Video video;

  /// Dónde mirarlo, ahora. Nula si el bucket no lo dio.
  final String? donde;
}

/// Quién devuelve los vídeos de una nadadora.
abstract class LosVideosDe {
  /// Los suyos, **y el identificador no es opcional**.
  ///
  /// La regla de la 019: una consulta se demuestra por sus filtros. Un método
  /// que devolviera «los vídeos» y confiara en que la regla de Firestore filtre
  /// sería una consulta que pide más de lo que puede leer, y fallaría entera en
  /// vez de devolver lo suyo.
  Future<List<VideoQueSePuedeVer>> deElla(String nadadorId);

  /// Deja escrito que él lo vio. **Una sola vez** (invariante I4).
  ///
  /// El segundo tránsito lo impide la regla de Firestore, no esto: un cliente
  /// que lo intentara dos veces se lleva un no del servidor. Aquí no se
  /// comprueba otra vez para no dar la impresión de que la comprobación vive en
  /// el dispositivo, que es donde no sirve de nada.
  Future<void> marcarComoVisto(String videoId);
}
