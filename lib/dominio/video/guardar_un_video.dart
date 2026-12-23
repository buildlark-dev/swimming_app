/// Guardar un vídeo, y en qué orden (feature 019).
///
/// La interfaz vive en el dominio y la implementación en `lib/datos/video/`,
/// por la razón de siempre: `firebase_storage` necesita canales de plataforma y
/// **no corre bajo `flutter test`**, igual que `cloud_firestore`. Con la puerta
/// aquí, el orden —que es lo que de verdad hay que probar— se prueba entero en
/// Dart puro con un doble.
library;

import 'package:natacion_app/dominio/video/video.dart';

/// Dónde aterrizan los bytes y dónde se anota que existen.
///
/// **Dos pasos, y el orden importa** (decisión D3): los bytes primero, el
/// documento después. Firestore es la única autoridad sobre si un vídeo
/// existe, así que una subida que no termina deja un objeto que no está en
/// ningún listado, que nunca se reporta como lograda, y que el ciclo de vida
/// del bucket se lleva por edad.
///
/// Al revés sería peor de lo que parece: el documento existiría apuntando a
/// unos bytes que no llegaron, la pantalla ofrecería reproducir algo que no
/// está, y el vídeo contaría como existente para todo el que preguntara.
abstract class GuardarUnVideo {
  /// Sube los bytes. Devuelve la ruta donde quedaron.
  ///
  /// **Esto solo no crea un vídeo.** Hasta que no se escriba el documento, lo
  /// que hay en el bucket es un objeto que nadie puede leer.
  Future<String> subirLosBytes({
    required String nadadorId,
    required String videoId,
    required List<int> bytes,
    required String tipo,
  });

  /// Anota que el vídeo existe. **Este es el paso que lo crea.**
  Future<void> anotarQueExiste(Video video);

  /// Destruye los bytes. No aparta: destruye (FR-017a).
  Future<void> destruirLosBytes(String ruta);

  /// Quita la anotación.
  Future<void> olvidarQueExistia(String videoId);
}

/// Lo que salió de intentar guardar un vídeo.
sealed class ResultadoDeGuardar {
  const ResultadoDeGuardar();
}

/// Quedó guardado: bytes y documento, en ese orden.
class SeGuardoElVideo extends ResultadoDeGuardar {
  const SeGuardoElVideo(this.video, this.ruta);
  final Video video;

  /// Dónde quedaron los bytes.
  ///
  /// Lo necesita quien adjunta el vídeo a la petición, porque lo que esa
  /// petición guarda es una `ReferenciaDeVideo` —ruta y fecha—, no el vídeo.
  final String ruta;
}

/// Su familia no autorizó grabar.
///
/// **No es un fallo técnico** y no se le enseña como tal: es una respuesta
/// sobre un permiso, y lo que puede hacer es pedirlo.
class SinElAlcanceDeVideo extends ResultadoDeGuardar {
  const SinElAlcanceDeVideo();
}

/// Es más largo de lo que se puede guardar.
class DemasiadoLargo extends ResultadoDeGuardar {
  const DemasiadoLargo(this.segundosPermitidos);
  final int segundosPermitidos;
}

/// No se pudo, y no por su culpa.
class NoSePudoGuardar extends ResultadoDeGuardar {
  const NoSePudoGuardar();
}

/// Cuánto puede durar un vídeo.
///
/// **Se comprueba en la app antes de mandar un solo byte.** El tope de tamaño
/// vive en la regla de Storage, que es el único sitio donde un cliente no
/// puede hablar para saltárselo; pero la regla rechaza *después* de que los
/// bytes hayan viajado, y en una conexión de teléfono eso es una espera larga
/// que termina en una negativa. Así que la duración se mira aquí, y el tamaño
/// allí: no es la misma comprobación escrita dos veces.
const int segundosQuePuedeDurarUnVideo = 120;

/// Guarda un vídeo **en el orden correcto**, o no lo guarda.
///
/// Las dos puertas se comprueban antes de tocar nada (FR-010): el
/// consentimiento decide si el archivo puede existir y la duración decide si
/// cabe. Lo que esta función NO comprueba es la pertenencia, porque eso decide
/// quién lo *mira* y lo hace la regla, en cada petición.
Future<ResultadoDeGuardar> guardarElVideo({
  required GuardarUnVideo donde,
  required String nadadorId,
  required String videoId,
  required String peticionId,
  required List<int> bytes,
  required String tipo,
  required int duracionEnSegundos,
  required bool suFamiliaLoAutorizo,
  required DateTime ahora,
}) async {
  if (!suFamiliaLoAutorizo) return const SinElAlcanceDeVideo();
  if (duracionEnSegundos > segundosQuePuedeDurarUnVideo) {
    return const DemasiadoLargo(segundosQuePuedeDurarUnVideo);
  }

  try {
    // 1. Los bytes. Si se corta aquí, queda un objeto sin documento: nadie lo
    //    puede leer y el bucket lo borra por edad.
    final ruta = await donde.subirLosBytes(
      nadadorId: nadadorId,
      videoId: videoId,
      bytes: bytes,
      tipo: tipo,
    );

    // 2. El documento. **Esto es lo que lo crea.**
    final video = Video(
      id: videoId,
      nadadorId: nadadorId,
      peticionId: peticionId,
      subidoEn: ahora,
    );
    await donde.anotarQueExiste(video);

    return SeGuardoElVideo(video, ruta);
  } catch (_) {
    // No se dice «guardado» cuando no se sabe que lo está (FR-013). Lo que
    // haya quedado a medias no es un vídeo, porque no tiene documento.
    return const NoSePudoGuardar();
  }
}
