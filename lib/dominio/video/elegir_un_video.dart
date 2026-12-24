/// Elegir un vídeo de un dispositivo.
///
/// **Es un puerto y no una llamada directa al paquete, y la razón no es
/// simetría**: `image_picker` necesita canales de plataforma y no corre bajo
/// `flutter test`. Una pantalla que lo llamara directo dejaría media feature
/// fuera del alcance de las pruebas, que es exactamente cómo llegó ahí la mitad
/// de la 019.
library;

/// Lo que ella eligió, con lo justo para que el resto de la cadena siga.
///
/// **No lleva duración a propósito.** Ningún método del selector la devuelve
/// —medido leyendo su documentación, no de memoria—, así que ponerla aquí
/// obligaría a alguien a inventársela. La mide [MedirUnVideo], que es otra cosa
/// y otro paquete.
class VideoElegido {
  const VideoElegido({
    required this.bytes,
    required this.tipo,
    required this.donde,
  });

  /// Los bytes, que son lo que viaja al bucket.
  final List<int> bytes;

  /// Qué clase de archivo es, para que el objeto del bucket lo declare.
  final String tipo;

  /// Cómo se vuelve a nombrar este archivo ante la plataforma, para medirlo.
  ///
  /// **Opaco a propósito.** En el teléfono es una ruta del sistema y en el
  /// navegador una URL de blob, y el dominio no tiene por qué saber cuál: lo
  /// único que hace con esto es pasárselo al que mide.
  final String donde;
}

/// De dónde sale un vídeo.
abstract class ElegirUnVideo {
  /// Abre el selector y devuelve lo que eligió.
  ///
  /// **Nulo significa que canceló, y cancelar NO es un error.** La regla de la
  /// 019 es que una negativa dice qué pasa de verdad, y cuando alguien cambia
  /// de idea no pasa nada: no se le enseña ningún mensaje.
  Future<VideoElegido?> elegir();
}
