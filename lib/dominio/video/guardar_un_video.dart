/// Guardar un vídeo, y en qué orden (feature 019).
///
/// La interfaz vive en el dominio y la implementación en `lib/datos/video/`,
/// por la razón de siempre: `firebase_storage` necesita canales de plataforma y
/// **no corre bajo `flutter test`**, igual que `cloud_firestore`. Con la puerta
/// aquí, el orden —que es lo que de verdad hay que probar— se prueba entero en
/// Dart puro con un doble.
library;

import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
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
  ///
  /// Y desde la feature 020 anota, **en la misma escritura**, que consumió la
  /// cuota de [periodoDeCuota] (I7). Las dos cosas son de Firestore, así que
  /// la atomicidad está disponible: media subida sería un vídeo que existe sin
  /// haber costado nada, o una cuota gastada sin vídeo.
  ///
  /// El parámetro es obligatorio a propósito. Opcional dejaría que un sitio se
  /// olvidara de pasarlo y la cuota no se gastara nunca, que es justo la
  /// dirección en la que un olvido no duele hasta que alguien lo encuentra.
  Future<void> anotarQueExiste(Video video, {required String periodoDeCuota});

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

/// Este mes ya gastó su cuota (feature 020, FR-020).
///
/// **Lleva cuándo empieza el siguiente**, porque decirle «se te acabó» sin
/// decirle cuándo vuelve la deja sin saber si son dos días o treinta. No es un
/// fallo y no se le enseña como tal.
class SinCuotaEsteMes extends ResultadoDeGuardar {
  const SinCuotaEsteMes(this.proximoMes);
  final DateTime proximoMes;
}

/// Su nivel no incluye vídeos (feature 020, FR-021).
///
/// **Se distingue de [SinCuotaEsteMes] en el tipo y no en un mensaje**, por lo
/// mismo que `SinElAlcanceDeVideo` se distingue de `NoSePudoGuardar`: a quien
/// no tiene cuota que gastar no se le dice que se le acabó, se le dice qué
/// incluye un nivel de pago. Donde no hay nada que decir no hay marca.
/// No se pudo leer cuánto dura (feature 019b, invariante I14).
///
/// **Es un resultado propio y NO una reutilización de [DemasiadoLargo]**, y la
/// diferencia importa: decirle que el vídeo es demasiado largo cuando lo que
/// pasó es que no se pudo leer su longitud es una negativa falsa. La regla de
/// la 019 es que una negativa dice qué pasa de verdad.
///
/// Y existe porque una duración ilegible no vuelve como cero ni como
/// excepción: vuelve como un número NEGATIVO, que **pasa** la comparación de
/// [DemasiadoLargo]. Sin este caso, un vídeo de longitud desconocida cruzaría
/// entera la puerta que frena las subidas largas.
class SinDuracionLegible extends ResultadoDeGuardar {
  const SinDuracionLegible();
}

class ElNivelNoIncluyeVideo extends ResultadoDeGuardar {
  const ElNivelNoIncluyeVideo();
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
  required CuotaDelMes cuota,
  required String periodoDeCuota,
}) async {
  if (!suFamiliaLoAutorizo) return const SinElAlcanceDeVideo();

  // **La tercera puerta, desde la 020**, y va antes de mandar un solo byte por
  // la misma razón que la duración: una negativa después de subir es una
  // espera larga en una conexión de teléfono que acaba en un no.
  if (!cuota.tieneCuota) return const ElNivelNoIncluyeVideo();
  if (cuota.seAgoto) return SinCuotaEsteMes(cuota.proximoMes);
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
    // **El documento y el mes gastado, juntos** (I7). Escribirlos aparte
    // dejaría la puerta por la que destruir un vídeo visto devolvería una
    // cuota ya gastada: un borrado, un vídeo gratis, repetible.
    await donde.anotarQueExiste(video, periodoDeCuota: periodoDeCuota);

    return SeGuardoElVideo(video, ruta);
  } catch (_) {
    // No se dice «guardado» cuando no se sabe que lo está (FR-013). Lo que
    // haya quedado a medias no es un vídeo, porque no tiene documento.
    return const NoSePudoGuardar();
  }
}
