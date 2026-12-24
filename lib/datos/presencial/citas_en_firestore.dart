/// Las citas presenciales en Firestore.
///
/// **Por qué no hay función de servidor para sostener ni reservar una hora:**
/// una función llega con credenciales de administrador, que **no pasan por las
/// reglas**, así que tiraría la protección en vez de sumarla. La regla ya hace
/// cumplir que `reservadaPor` va de ausente a un valor una vez, y eso vale tanto
/// si el cliente lee antes como si no.
///
/// **Y por qué no hay `runTransaction`:** el proyecto no usa ninguna en el
/// cliente, y la invariante la sostiene la regla. Una transacción aquí daría la
/// sensación de seguridad sin añadirla, porque quien decide es el servidor de
/// reglas y no el orden de las lecturas del cliente.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/presencial/citas_presenciales.dart';

const String coleccionDeHoras = 'horasAbiertas';
const String coleccionDeCitas = 'citasPresenciales';

class CitasEnFirestore implements CitasPresenciales {
  CitasEnFirestore(this._bd);

  final FirebaseFirestore _bd;

  @override
  Future<List<HoraAbierta>> horasAbiertas(
    DateTime desde,
    DateTime hasta,
  ) async {
    final foto = await _bd
        .collection(coleccionDeHoras)
        .where('empiezaEn', isGreaterThanOrEqualTo: Timestamp.fromDate(desde))
        .where('empiezaEn', isLessThan: Timestamp.fromDate(hasta))
        .get();

    return foto.docs.map(_desdeElDocumento).toList()
      ..sort((a, b) => a.empiezaEn.compareTo(b.empiezaEn));
  }

  HoraAbierta _desdeElDocumento(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final datos = doc.data();
    return HoraAbierta(
      id: doc.id,
      empiezaEn: (datos['empiezaEn'] as Timestamp).toDate(),
      lugar: datos['lugar'] as String,
      centavosCotizados: datos['centavosCotizados'] as int,
      // **La clave AUSENTE es lo normal en una hora libre.** No se normaliza a
      // nulo ni al revés: el dominio compara `sostenidaHasta` con ahora, así que
      // un campo rancio que siga aquí no sostiene nada (I21).
      sostenidaHasta: (datos['sostenidaHasta'] as Timestamp?)?.toDate(),
      sostenidaPor: datos['sostenidaPor'] as String?,
      reservadaPor: datos['reservadaPor'] as String?,
      reservadaEn: (datos['reservadaEn'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Future<void> abrirUnaHora(HoraAbierta hora) async {
    // **NO se escriben `reservadaPor` ni `sostenidaPor`.** Una hora libre lleva
    // esas claves AUSENTES, que es lo que hace que la regla pueda preguntar
    // `in` en vez de `== null`.
    await _bd.collection(coleccionDeHoras).doc(hora.id).set({
      'empiezaEn': Timestamp.fromDate(hora.empiezaEn),
      'lugar': hora.lugar,
      'centavosCotizados': hora.centavosCotizados,
      'abiertaEn': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> retirarUnaHora(String horaId) async {
    await _bd.collection(coleccionDeHoras).doc(horaId).delete();
  }

  @override
  Future<bool> sostenerLaHora(
    String horaId,
    String nadadorId,
    DateTime hasta,
  ) async {
    try {
      await _bd.collection(coleccionDeHoras).doc(horaId).update({
        'sostenidaPor': nadadorId,
        'sostenidaHasta': Timestamp.fromDate(hasta),
      });
      return true;
    } on FirebaseException catch (e) {
      // **Falso significa que alguien llegó primero, y NO se reintenta.** La
      // regla negó, que es su trabajo: una regla no filtra, niega.
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }

  @override
  Future<CitaPresencial?> confirmarLaCita(
    String horaId,
    String nadadorId,
  ) async {
    final doc = _bd.collection(coleccionDeHoras).doc(horaId);
    try {
      await doc.update({
        'reservadaPor': nadadorId,
        'reservadaEn': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }

    final hora = await doc.get();
    final datos = hora.data()!;
    final cita = CitaPresencial(
      id: '$nadadorId-$horaId',
      horaId: horaId,
      nadadorId: nadadorId,
      centavosPagados: datos['centavosCotizados'] as int,
      lugar: datos['lugar'] as String,
      yaSeTraslado: false,
    );

    await _bd.collection(coleccionDeCitas).doc(cita.id).set({
      'horaId': cita.horaId,
      'nadadorId': cita.nadadorId,
      'centavosPagados': cita.centavosPagados,
      'lugar': cita.lugar,
      'yaSeTraslado': false,
      'pagadaEn': FieldValue.serverTimestamp(),
    });

    return cita;
  }

  @override
  Future<void> soltarLaHora(String horaId) async {
    await _bd.collection(coleccionDeHoras).doc(horaId).update({
      'sostenidaPor': FieldValue.delete(),
      'sostenidaHasta': FieldValue.delete(),
    });
  }

  @override
  Future<bool> trasladarLaCita(String citaId, String aHoraId) async {
    try {
      await _bd.collection(coleccionDeCitas).doc(citaId).update({
        'horaId': aHoraId,
        'yaSeTraslado': true,
        'trasladadaEn': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException catch (e) {
      // La regla niega el segundo traslado: `yaSeTraslado` solo va de falso a
      // verdadero, nunca de vuelta y nunca dos veces (I23).
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }

  @override
  Future<void> devolverElDinero(String citaId) async {
    await _bd.collection(coleccionDeCitas).doc(citaId).update({
      'devueltaEn': FieldValue.serverTimestamp(),
    });
  }
}
