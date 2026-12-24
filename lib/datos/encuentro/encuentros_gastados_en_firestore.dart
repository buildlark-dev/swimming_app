/// El conteo de encuentros gastados, en Firestore (021).
///
/// **Misma forma que `contarMesesGastados`, colección propia.** La forma —un
/// identificador, un sello del servidor y una ventana— se reutiliza porque está
/// probada desde la 020. La casa no se comparte: un encuentro no es un mes
/// gastado de cuota de vídeo, y meter los dos en `mesesGastados` haría que
/// `contarMesesGastados` contestara dos preguntas distintas, que es exactamente
/// la segunda casa que la 020 gastó una feature en quitar.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/encuentro/encuentros_gastados.dart';

/// La colección de apuntes.
const String coleccionDeEncuentrosGastados = 'encuentrosGastados';

class EncuentrosGastadosEnFirestore implements EncuentrosGastados {
  EncuentrosGastadosEnFirestore(this.firestore);

  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _apuntes =>
      firestore.collection(coleccionDeEncuentrosGastados);

  @override
  Future<int> cuantosGastoEn(
    String nadadorId,
    DateTime desde,
    DateTime hasta,
  ) async {
    final instantanea = await _apuntes
        .where('nadadorId', isEqualTo: nadadorId)
        // **Se filtra por el mes de la PLAZA, no por cuándo se reservó.**
        //
        // Esto se corrigió al construirlo, midiéndolo: el apunte sellaba
        // `gastadoEn` con la hora de reservar, así que una reserva hecha en
        // noviembre para una plaza del 2 de diciembre caía en la ventana de
        // noviembre y el conteo de diciembre no la encontraba nunca. La I20
        // dice que el mes es el de la plaza; el conteo tenía que mirar lo
        // mismo que la invariante nombra.
        //
        // `mesDelEncuentro` NO lo pone el reloj del dispositivo: se copia de
        // `empiezaEn` de la plaza, que escribió el entrenador y vive en
        // Firestore, y la regla exige que coincida. Un reloj adelantado no
        // mueve ni cuál es el mes ni qué apuntes caen dentro.
        .where(
          'mesDelEncuentro',
          isGreaterThanOrEqualTo: Timestamp.fromDate(desde),
        )
        .where('mesDelEncuentro', isLessThan: Timestamp.fromDate(hasta))
        .get();
    return instantanea.docs.length;
  }

  @override
  Future<void> anotarQueSeGasto({
    required String nadadorId,
    required String plazaId,
    required DateTime mes,
  }) async {
    // El identificador del documento lleva la plaza, que es **lo que impide que
    // el mismo encuentro gaste dos meses** (I18): un segundo apunte por la
    // misma plaza sobrescribe al primero en vez de sumar.
    await _apuntes.doc('$nadadorId-$plazaId').set({
      'nadadorId': nadadorId,
      'plazaId': plazaId,
      // El mes que gasta, copiado de la plaza. Es lo que el conteo lee.
      'mesDelEncuentro': Timestamp.fromDate(mes),
      // El sello del servidor se queda, pero **para auditoría y no para
      // contar**: dice cuándo se apuntó, no qué mes gasta.
      'gastadoEn': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> devolverElEncuentro({
    required String nadadorId,
    required String plazaId,
  }) => _apuntes.doc('$nadadorId-$plazaId').delete();
}
