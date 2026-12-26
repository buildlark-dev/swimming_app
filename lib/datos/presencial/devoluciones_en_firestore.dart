/// Las peticiones de devolución, en Firestore (feature 029).
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';

/// La colección de peticiones. **Las crea el SERVIDOR**, nunca un cliente.
const coleccionDeDevoluciones = 'peticionesDeDevolucion';

class DevolucionesEnFirestore {
  DevolucionesEnFirestore(this._bd);

  final FirebaseFirestore _bd;

  /// Las que él todavía no ha cerrado.
  ///
  /// **Se filtra por la marca ausente**, que es lo que las mantiene delante de
  /// él: una lista que las enseñara todas haría que las resueltas taparan las
  /// que faltan, y la SC-005b convierte quedarse sin resolver en fallo.
  Future<List<PeticionDeDevolucion>> lasQueFaltanPorResolver() async {
    final cuales = await _bd
        .collection(coleccionDeDevoluciones)
        .where('resueltaEn', isNull: true)
        .get();

    // **Ningún tipo de Firestore cruza a `lib/dominio/`** (principio II).
    return cuales.docs.map((doc) {
      final datos = doc.data();
      return PeticionDeDevolucion(
        id: doc.id,
        nadadorId: datos['nadadorId'] as String,
        referencia: datos['referencia'] as String,
        horaQueNoAlcanzo: datos['horaQueNoAlcanzo'] as String,
        pedidaEn: (datos['pedidaEn'] as Timestamp).toDate(),
        resueltaEn: (datos['resueltaEn'] as Timestamp?)?.toDate(),
      );
    }).toList();
  }
}
