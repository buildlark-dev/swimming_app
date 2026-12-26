/// Las invitaciones contra Firestore (feature 028).
///
/// **La puerta de esto son las reglas, y por eso no pasa por el servidor.** Una
/// llamada al servidor usaría el SDK de administrador, que no pasa por reglas:
/// la reparación del `create` de `nadadores` no estaría protegiendo nada. Está
/// medido en `research.md`, hallazgo 10.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/datos/firestore/lo_que_haya.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/dominio/comunidad/invitaciones.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

class InvitacionesFirestore implements Invitaciones {
  const InvitacionesFirestore({
    required this.db,
    required this.cuentaDelEntrenador,
  });

  final FirebaseFirestore db;

  /// **Su id de CUENTA**, que es también el de su comunidad: `miComunidad()`
  /// devuelve `request.auth.uid` cuando es entrenador. No se confunde con un id
  /// de ficha en ningún sitio de este archivo, y las fixtures usan valores
  /// visiblemente distintos para que mezclarlos rompa la prueba (FR-020).
  final String cuentaDelEntrenador;

  @override
  Future<String> crearFicha({required String nombre}) async {
    try {
      final ficha = db.collection('nadadores').doc();
      await ficha.set({
        'nombre': nombre,
        // **Nace suya.** Esto es la FR-013 de la 012, que llevaba fusionada y
        // rota: la regla permitía crear la ficha solo si NO llevaba comunidad,
        // y la pertenencia es justo este campo.
        'comunidadId': cuentaDelEntrenador,
        'miembroDesde': FieldValue.serverTimestamp(),
      });
      // El id que vuelve es de FICHA. Nunca un uid.
      return ficha.id;
    } on FirebaseException catch (e) {
      throw FalloDeDatos('No se pudo crear la ficha: ${e.message}');
    }
  }

  @override
  Future<List<Invitacion>> lasQueEsperan() async {
    try {
      final instantanea = await db
          .collection('solicitudesDeIngreso')
          .where('comunidadId', isEqualTo: cuentaDelEntrenador)
          .where('estado', isEqualTo: 'esperando')
          .leerLoQueHaya();

      final suyas = <Invitacion>[];
      for (final d in instantanea.docs) {
        final datos = d.data();
        final origen = OrigenDelIngreso.deLoQueHaya(datos['origen']);
        // Solo las que él emitió. Una solicitud de ella no es una invitación
        // suya, y mezclarlas borraría de qué lado vino cada una (SC-004a).
        if (origen != OrigenDelIngreso.invitacion) continue;

        final emitida = _fecha(datos['emitidaEn']);
        final caduca = _fecha(datos['caducaEn']);
        if (emitida == null || caduca == null) continue;

        suyas.add(
          Invitacion(
            // **Id de FICHA.** Es lo que el documento guarda, y lo que su
            // pantalla usa para retirarla.
            fichaId: (datos['nadadorId'] ?? '') as String,
            origen: origen,
            estado: EstadoDelIngreso.deLoQueHaya(datos['estado']),
            emitidaEn: emitida,
            caducaEn: caduca,
          ),
        );
      }
      return suyas;
    } on FirebaseException catch (e) {
      throw FalloDeDatos('No se pudieron leer tus invitaciones: ${e.message}');
    }
  }

  /// Una fecha del servidor llega como `Timestamp`; una escrita por el cliente,
  /// como texto. Las dos se normalizan aquí, que es lo que el cerrojo de
  /// `las_fechas_del_servidor_se_normalizan_test.dart` vigila.
  DateTime? _fecha(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }
}
