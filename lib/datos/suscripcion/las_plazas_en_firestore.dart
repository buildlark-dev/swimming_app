/// El conteo de plazas que el servidor ya lleva, leído para enseñarlo (021).
///
/// **No cuenta nada nuevo**: lee el mismo documento `cupos/{nivel}` que la
/// transacción de `otorgarLaSuscripcion` escribe. Contar aquí por segunda vez
/// sería una segunda fuente de verdad sobre lo mismo, y las dos podrían
/// discrepar justo en el momento que importa.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/suscripcion/las_plazas_que_quedan.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

class LasPlazasEnFirestore implements LasPlazasQueQuedan {
  LasPlazasEnFirestore(this.firestore);

  final FirebaseFirestore firestore;

  @override
  Future<int?> cuantasQuedanEn(ClaveDeNivel nivel) async {
    final cuantas = niveles[nivel]?.plazas;
    // Un nivel sin cupo no tiene nada que divulgar.
    if (cuantas == null) return null;
    try {
      final doc = await firestore.collection('cupos').doc(nivel.name).get();
      final ocupadas = doc.data()?['ocupadas'] as int?;
      if (ocupadas == null) return null;
      final quedan = cuantas - ocupadas;
      return quedan < 0 ? 0 : quedan;
    } on Object {
      // Nulo, que es «no se sabe». No cierra la venta ni la abre.
      return null;
    }
  }
}
