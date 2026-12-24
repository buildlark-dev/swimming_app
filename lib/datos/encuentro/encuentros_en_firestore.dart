/// Las plazas de encuentro, en Firestore (021).
///
/// ## Por qué aquí no hay ninguna función de servidor
///
/// La invariante que sostiene esta feature —**una plaza la sostiene exactamente
/// una nadadora**— la hace cumplir una regla de Firestore, que exige que
/// `reservadaPor` pase de AUSENTE a un valor, una vez. Una función de servidor
/// llegaría con credenciales de administrador, **que no pasan por las reglas**,
/// así que mover la reserva allí quitaría la protección en vez de sumarla.
///
/// Es el mismo razonamiento con el que la 019b decidió quién escribe `vistoEn`,
/// y está aquí escrito para que nadie lo deshaga por parecer que una función
/// «sería más segura».
///
/// ## Y por qué tampoco hay una transacción de cliente
///
/// No hace falta: la regla hace cumplir la invariante lea o no lea el cliente
/// primero. Este proyecto no ha usado `runTransaction` desde el cliente ni una
/// sola vez —medido— y esta feature no lo estrena.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/plazas_de_encuentro.dart';

/// La colección de plazas.
const String coleccionDePlazas = 'plazasDeEncuentro';

class EncuentrosEnFirestore implements PlazasDeEncuentro {
  EncuentrosEnFirestore(this.firestore);

  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _plazas =>
      firestore.collection(coleccionDePlazas);

  @override
  Future<List<PlazaDeEncuentro>> lasQueHay(DateTime desde) async {
    final instantanea = await _plazas
        .where('empiezaEn', isGreaterThanOrEqualTo: Timestamp.fromDate(desde))
        .orderBy('empiezaEn')
        .get();
    return instantanea.docs.map(_desdeElDocumento).toList();
  }

  @override
  Future<void> ofrecer(PlazaDeEncuentro cual) async {
    // La entidad ya se niega a existir sin enlace; esto es la segunda mitad de
    // la FR-019, del lado del que escribe.
    if (!tieneFormaDeEnlace(cual.enlace)) {
      throw ArgumentError('una plaza sin enlace no se ofrece');
    }
    await _plazas.doc(cual.id).set({
      'empiezaEn': Timestamp.fromDate(cual.empiezaEn),
      'enlace': cual.enlace,
      'ofrecidaEn': FieldValue.serverTimestamp(),
      // **`reservadaPor` NO se escribe.** Ausente es libre; escribirla a nulo
      // pondría la clave en el documento y la regla que exige ausente→valor
      // dejaría de poder distinguir una plaza libre de una ya tocada.
    });
  }

  @override
  Future<bool> reservar({
    required String plazaId,
    required String nadadorId,
  }) async {
    try {
      await _plazas.doc(plazaId).update({
        'reservadaPor': nadadorId,
        'reservadaEn': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException catch (e) {
      // La regla niega cuando la clave ya está: alguien llegó primero. **No es
      // un error que haya que propagar ni reintentar**, es la respuesta.
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }

  @override
  Future<void> soltar(String plazaId) =>
      _plazas.doc(plazaId).update({
        'reservadaPor': FieldValue.delete(),
        'reservadaEn': FieldValue.delete(),
        'soltadaEn': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> retirar(String plazaId) => _plazas.doc(plazaId).delete();

  PlazaDeEncuentro _desdeElDocumento(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final datos = doc.data();
    return PlazaDeEncuentro(
      id: doc.id,
      empiezaEn: (datos['empiezaEn'] as Timestamp).toDate(),
      enlace: datos['enlace'] as String? ?? '',
      reservadaPor: datos['reservadaPor'] as String?,
      reservadaEn: (datos['reservadaEn'] as Timestamp?)?.toDate(),
      soltadaEn: (datos['soltadaEn'] as Timestamp?)?.toDate(),
    );
  }
}
