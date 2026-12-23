/// El vídeo contra Cloud Storage y Firestore (feature 019).
///
/// **El único archivo del proyecto que importa `firebase_storage`.** Está así
/// por el principio II: el dominio no sabe que Firebase existe, y la puerta
/// que esta clase implementa —`GuardarUnVideo`— vive allí para que el orden
/// bytes→documento se pueda probar en Dart puro.
library;

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/video/video.dart';

class VideoEnStorage implements GuardarUnVideo {
  VideoEnStorage(this.bucket, this.firestore);

  final FirebaseStorage bucket;
  final FirebaseFirestore firestore;

  /// La ruta: `videos/{nadadorId}/{videoId}`.
  ///
  /// **Legible a propósito.** El FR-014 se cumple comprobando al lector en
  /// cada petición, no porque la ruta sea difícil de adivinar; la regla de
  /// Storage es la puerta. Una ruta opaca aquí daría una sensación de
  /// seguridad que no sostiene nada, y haría imposible mirar el bucket y
  /// entender de quién es cada cosa.
  static String rutaDe(String nadadorId, String videoId) =>
      'videos/$nadadorId/$videoId';

  @override
  Future<String> subirLosBytes({
    required String nadadorId,
    required String videoId,
    required List<int> bytes,
    required String tipo,
  }) async {
    final ruta = rutaDe(nadadorId, videoId);
    await bucket.ref(ruta).putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: tipo),
    );
    return ruta;
  }

  @override
  Future<void> anotarQueExiste(Video video) async {
    // **`comunidadId` NO se copia aquí**, y no es un olvido: la pertenencia
    // tiene una sola casa, `nadadores/{id}`, y la regla de Storage lee esa.
    // Copiarla crearía la segunda casa que la feature 012 existe para evitar,
    // y revocar pasaría a necesitar un barrido de todos los vídeos.
    await firestore.collection('videos').doc(video.id).set({
      'nadadorId': video.nadadorId,
      'peticionId': video.peticionId,
      'subidoEn': Timestamp.fromDate(video.subidoEn),
      'terminaEn': Timestamp.fromDate(video.terminaEn),
      if (video.vistoEn != null) 'vistoEn': Timestamp.fromDate(video.vistoEn!),
    });
  }

  @override
  Future<void> destruirLosBytes(String ruta) => bucket.ref(ruta).delete();

  @override
  Future<void> olvidarQueExistia(String videoId) =>
      firestore.collection('videos').doc(videoId).delete();
}
