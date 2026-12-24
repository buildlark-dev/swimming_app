/// Contar los meses gastados de una nadadora en una ventana.
///
/// **Una sola casa para el conteo.** Lo necesitan dos lectores —el repositorio
/// de vídeo, para decidir si queda cuota antes de guardar, y el de suscripción,
/// para enseñarle cuánto le queda— y escribirlo dos veces sería dar dos casas
/// al mismo hecho: el defecto que este proyecto repite.
///
/// **Filtra por `apuntadoEn`, que lo pone el servidor** (FR-022), no por el
/// `periodo` que escribió el dispositivo. La ventana sale de `comienza`, que
/// también lo escribió el servidor, así que cambiar el reloj del teléfono no
/// mueve ni el numerador ni el denominador.
///
/// **Nunca lee el bucket** (I9, regla de la 019): contar bytes para saber
/// cuántos vídeos subió sería cobrar por lo que ocupa y no por lo que usó.
library;

import 'package:cloud_firestore/cloud_firestore.dart';

Future<int> contarMesesGastados(
  FirebaseFirestore firestore,
  String nadadorId,
  DateTime desde,
  DateTime hasta,
) async {
  final apuntes = await firestore
      .collection('mesesGastados')
      .where('nadadorId', isEqualTo: nadadorId)
      .where('apuntadoEn', isGreaterThanOrEqualTo: Timestamp.fromDate(desde))
      .where('apuntadoEn', isLessThan: Timestamp.fromDate(hasta))
      .get();
  return apuntes.docs.length;
}
