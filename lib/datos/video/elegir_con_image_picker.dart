/// Elegir un vídeo con `image_picker`.
///
/// **Se verifica leyendo esta fuente, no ejecutándola**: el paquete necesita
/// canales de plataforma y no corre bajo `flutter test`. Es el mismo precedente
/// que el proyecto usa con `cloud_firestore` y `firebase_storage`.
library;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:natacion_app/dominio/video/elegir_un_video.dart';

class ElegirConImagePicker implements ElegirUnVideo {
  ElegirConImagePicker([ImagePicker? selector])
    : _selector = selector ?? ImagePicker();

  final ImagePicker _selector;

  /// Recupera un vídeo que Android se llevó por delante.
  ///
  /// **Sin esto el vídeo se pierde SIN UN SOLO ERROR.** Está documentado: en
  /// Android la actividad de la app se puede destruir con el selector abierto
  /// —poca memoria, o la foto de una nadadora en 4K— y al volver, el resultado
  /// no llega por donde se pidió. Queda guardado, y solo aparece si alguien
  /// pregunta. Nadie preguntaba.
  ///
  /// Devuelve nulo cuando no hay nada perdido, que es el caso normal, y también
  /// cuando lo que se perdió fue un fallo: un error sobre un intento que ella
  /// ya no recuerda no le dice nada útil.
  ///
  /// **Solo se pregunta en Android, y eso NO es una precaución: es lo medido.**
  ///
  /// Aquí ponía que «en web y en iOS la llamada no aplica y el paquete devuelve
  /// una respuesta vacía, así que no hace falta preguntar por la plataforma».
  /// Es falso en web, y el recorrido del 2026-12-24 lo vio en la consola:
  /// `image_picker_for_web` lanza `UnimplementedError: getLostData() has not
  /// been implemented`, sin recoger, **cada vez que se monta la pantalla de
  /// mandar un vídeo**. No tumbaba nada, y por eso aguantó: tapaba cualquier
  /// otro error que saliera por ahí.
  ///
  /// La recuperación existe porque Android destruye la actividad. Donde no hay
  /// actividad que destruir no hay nada que recuperar, así que preguntarlo es
  /// además lo honesto.
  Future<VideoElegido?> loQueSePerdio() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;

    final perdido = await _selector.retrieveLostData();
    if (perdido.isEmpty) return null;

    final archivo = perdido.file;
    if (archivo == null) return null;

    return VideoElegido(
      bytes: await archivo.readAsBytes(),
      tipo: archivo.mimeType ?? 'video/mp4',
      donde: archivo.path,
    );
  }

  @override
  Future<VideoElegido?> elegir() async {
    // **`maxDuration` NO se pasa, y no es un olvido.**
    //
    // El parámetro existe y parecería el sitio natural para el tope de dos
    // minutos. Pero `image_picker_for_web` documenta que en web no se soporta,
    // así que apoyarse en él dejaría el tope valiendo en el teléfono y en
    // silencio no en el navegador —que es la mitad donde se sirve esta app—.
    // Un tope que vale en un sitio y calla en el otro es peor que no tenerlo:
    // nadie se entera de cuál de los dos está mirando.
    //
    // El tope lo pone `guardarElVideo`, con la duración que mide
    // `MedirUnVideo`, en las dos plataformas por igual.
    final elegido = await _selector.pickVideo(source: ImageSource.gallery);

    // Canceló. No es un error y no se le dice nada.
    if (elegido == null) return null;

    return VideoElegido(
      bytes: await elegido.readAsBytes(),
      // `mimeType` puede venir nulo; entonces se declara lo que el bucket ya
      // espera para un vídeo, en vez de mandar un tipo vacío.
      tipo: elegido.mimeType ?? 'video/mp4',
      // En el teléfono es una ruta del sistema; en el navegador, una URL de
      // blob. Las dos sirven para medirlo y el dominio no distingue cuál es.
      donde: elegido.path,
    );
  }
}
