/// Los vídeos de una nadadora, leídos de Firestore y de Storage.
///
/// **Se verifica leyendo esta fuente, no ejecutándola**: `cloud_firestore` y
/// `firebase_storage` necesitan canales de plataforma y no corren bajo
/// `flutter test`. Es el precedente que el proyecto ya usa con `VideoEnStorage`.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:natacion_app/datos/video/video_en_storage.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/dominio/video/video.dart';

class LosVideosEnFirestore implements LosVideosDe {
  const LosVideosEnFirestore(this.firestore, this.bucket);

  final FirebaseFirestore firestore;
  final FirebaseStorage bucket;

  @override
  Future<List<VideoQueSePuedeVer>> deElla(String nadadorId) async {
    // **El filtro lleva su identificador, y eso es lo que la 019 exige.**
    //
    // Una consulta se demuestra por sus filtros: sin este `where`, la petición
    // pediría la colección entera y la regla de Firestore la negaría del todo,
    // porque una regla no filtra, decide. Así que una consulta sin filtro no
    // devuelve «lo que se puede leer», devuelve un error.
    final hallazgo = await firestore
        .collection('videos')
        .where('nadadorId', isEqualTo: nadadorId)
        // Lo último primero: lo que acaba de nadar es lo que le interesa.
        .orderBy('subidoEn', descending: true)
        .get();

    final suyos = <VideoQueSePuedeVer>[];
    for (final doc in hallazgo.docs) {
      final datos = doc.data();
      // **Se usa su fábrica pública y NO se le añade un constructor de
      // lectura.** La entidad no se toca en esta feature, y además la fábrica
      // deriva `terminaEn` de `subidoEn` con la misma regla del plazo único
      // que lo escribió, así que leer el campo guardado daría exactamente lo
      // mismo y crearía una segunda casa para la retención.
      final video = Video(
        id: doc.id,
        nadadorId: (datos['nadadorId'] as String?) ?? '',
        peticionId: (datos['peticionId'] as String?) ?? '',
        subidoEn: _comoFecha(datos['subidoEn']),
        vistoEn: _comoFechaONula(datos['vistoEn']),
      );
      suyos.add(
        VideoQueSePuedeVer(video: video, donde: await _dondeMirarlo(video)),
      );
    }
    return suyos;
  }

  /// Una URL temporal para mirarlo, o nula.
  ///
  /// **Un vídeo vencido NO se le pide al bucket.** El plazo ya pasó y el camino
  /// de destrucción se lo lleva; pedir su URL sería pedir la imagen de una
  /// menor que el producto ya dijo que no guarda, y además daría un error por
  /// cada vídeo viejo de la lista en vez de una lista que se lee.
  Future<String?> _dondeMirarlo(Video video) async {
    if (video.terminaEn.isBefore(DateTime.now())) return null;
    try {
      return await bucket
          .ref(VideoEnStorage.rutaDe(video.nadadorId, video.id))
          .getDownloadURL();
    } on Object {
      // Los bytes pueden no estar: el camino de destrucción corre por su
      // cuenta. Una lista que se lee vale más que una que revienta entera.
      return null;
    }
  }

  @override
  Future<void> marcarComoVisto(String videoId) async {
    // **Lo escribe el CLIENTE, y está decidido por código ya fusionado.**
    //
    // La regla que hace cumplir la I4 está desplegada en firestore.rules y
    // comprueba que `vistoEn` no estaba en el documento y que es el único campo
    // que cambia. Una función de servidor llegaría con credenciales de
    // administrador, que NO pasan por las reglas: tiraría la protección en vez
    // de sumarla.
    //
    // Y el sello es del servidor, no del dispositivo: la hora de un reloj
    // adelantado marcaría como visto algo del futuro.
    await firestore.collection('videos').doc(videoId).update({
      'vistoEn': FieldValue.serverTimestamp(),
    });
  }

  static DateTime _comoFecha(Object? crudo) =>
      _comoFechaONula(crudo) ?? DateTime.fromMillisecondsSinceEpoch(0);

  static DateTime? _comoFechaONula(Object? crudo) => switch (crudo) {
    Timestamp() => crudo.toDate(),
    DateTime() => crudo,
    // **Nulo mientras el sello del servidor no ha llegado.** `update` con
    // `serverTimestamp` deja el campo nulo en la copia local hasta que
    // Firestore contesta, y leerlo como cero lo marcaría visto en 1970.
    _ => null,
  };
}
