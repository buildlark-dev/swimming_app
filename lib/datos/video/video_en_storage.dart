/// El vídeo contra Cloud Storage y Firestore (feature 019).
///
/// **El único archivo del proyecto que importa `firebase_storage`.** Está así
/// por el principio II: el dominio no sabe que Firebase existe, y la puerta
/// que esta clase implementa —`GuardarUnVideo`— vive allí para que el orden
/// bytes→documento se pueda probar en Dart puro.
library;

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/datos/suscripcion/meses_gastados.dart';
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
  Future<void> anotarQueExiste(
    Video video, {
    required String periodoDeCuota,
  }) async {
    // **`comunidadId` NO se copia aquí**, y no es un olvido: la pertenencia
    // tiene una sola casa, `nadadores/{id}`, y la regla de Storage lee esa.
    // Copiarla crearía la segunda casa que la feature 012 existe para evitar,
    // y revocar pasaría a necesitar un barrido de todos los vídeos.
    //
    // **Y desde la 020, el mes gastado va con él** (I7). Los dos en un lote:
    // si uno falla no queda el otro. Medio apunte sería un vídeo que existe
    // sin haber costado una cuota, o una cuota gastada sin vídeo.
    //
    // Se escribe con `WriteBatch` y no con `runTransaction` porque no hay
    // nada que leer antes de decidir: las dos escrituras son `create` sobre
    // documentos cuyo identificador ya se conoce. Una transacción sin lectura
    // es un lote con más ceremonia.
    final lote = firestore.batch();

    lote.set(firestore.collection('videos').doc(video.id), {
      'nadadorId': video.nadadorId,
      'peticionId': video.peticionId,
      'subidoEn': Timestamp.fromDate(video.subidoEn),
      'terminaEn': Timestamp.fromDate(video.terminaEn),
      if (video.vistoEn != null) 'vistoEn': Timestamp.fromDate(video.vistoEn!),
    });

    // El identificador ata el apunte a su vídeo, que es lo que impide que el
    // mismo vídeo gaste dos meses. La regla de Firestore comprueba esa forma.
    lote.set(
      firestore.collection('mesesGastados').doc(idDelMesGastado(video)),
      {
        'nadadorId': video.nadadorId,
        'videoId': video.id,
        // **El periodo sale de la subida** (I8): subir es de ella y ver es de
        // él, y medir su cuota con el reloj de él haría que una visualización
        // tardía le costara un vídeo del mes siguiente.
        'periodo': periodoDeCuota,
        'subidoEn': Timestamp.fromDate(video.subidoEn),
        // **El sello del servidor, y es lo único que el conteo se cree**
        // (FR-022). `periodo` y `subidoEn` los escribe el dispositivo, así
        // que un reloj adelantado los pondría donde quisiera y la cuota
        // parecería reiniciarse. Este no: lo pone Firestore. El conteo de
        // abajo filtra por él y deja los otros dos como lo que son, un apunte
        // legible de lo que el dispositivo creía.
        //
        // Es la misma negativa a fiarse del reloj de un dispositivo que el
        // proyecto ya tomó en `las_fechas_del_servidor_se_normalizan_test`,
        // escrita porque el recorrido de la 010 encontró ilegible en el Pixel
        // 7 todo registro que había viajado.
        'apuntadoEn': FieldValue.serverTimestamp(),
      },
    );

    await lote.commit();
  }

  /// `{nadadorId}|{videoId}`, que es la forma que la regla exige.
  static String idDelMesGastado(Video video) =>
      '${video.nadadorId}|${video.id}';

  /// Cuántos vídeos contaron contra el periodo que va de [desde] a [hasta].
  ///
  /// **Nunca lee el bucket** (I9). Firestore es la única autoridad sobre si un
  /// vídeo existe —regla de la 019, heredada sin tocarla—, y contar objetos
  /// del bucket contaría también las subidas que no terminaron.
  ///
  /// **Y filtra por `apuntadoEn`, que lo pone el servidor**, no por el
  /// `periodo` que escribió el dispositivo (FR-022). La ventana sale de
  /// `comienza`, que también la escribió el servidor, así que cambiar el reloj
  /// del teléfono no mueve ni el numerador ni el denominador.
  /// **Delega, y no repite la consulta.** La escribió esta clase primero;
  /// cuando la pantalla de suscripción necesitó el mismo conteo, se movió a
  /// `contarMesesGastados` en vez de copiarse. Dos consultas que se parecen son
  /// dos sitios donde equivocarse, y el filtro por `apuntadoEn` es justo lo que
  /// no puede divergir.
  Future<int> cuantosGastoEn(
    String nadadorId,
    DateTime desde,
    DateTime hasta,
  ) => contarMesesGastados(firestore, nadadorId, desde, hasta);

  @override
  Future<void> destruirLosBytes(String ruta) => bucket.ref(ruta).delete();

  @override
  Future<void> olvidarQueExistia(String videoId) =>
      firestore.collection('videos').doc(videoId).delete();
}
