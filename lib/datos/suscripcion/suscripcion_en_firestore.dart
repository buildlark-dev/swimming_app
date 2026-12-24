/// Leer su suscripción y su cuota, para la pantalla que las enseña.
///
/// **Solo lee.** Ningún cliente escribe `suscripciones/{nadadorId}`: es la
/// escritura más valiosa del sistema y las reglas la niegan en los cuatro
/// caminos, una a una. Cancelar tampoco se escribe desde aquí — va por
/// `cancelarSuscripcion`, en el servidor, que además lee de quién es la
/// suscripción del token y no de la petición.
///
/// **El conteo del mes gastado no se vuelve a escribir aquí.** Ya existe en
/// `VideoEnStorage.cuantosGastoEn`, filtrando por `apuntadoEn` —el sello del
/// servidor— dentro de la ventana que sale de `comienza`. Duplicarlo sería dar
/// dos casas al mismo hecho, que es el defecto que este proyecto repite; así
/// que este repositorio recibe ese conteo en vez de rehacerlo.
///
/// Como el resto de lo que toca `cloud_firestore`, esto **no corre bajo
/// `flutter test`** —necesita canales de plataforma—, y el precedente del
/// proyecto es leer la fuente en vez de ejecutar.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';

/// Lo que la pantalla de suscripción necesita saber, de una vez.
class LoSuyo {
  const LoSuyo({required this.suscripcion, required this.cuota});

  /// Nula si nunca se suscribió: entonces está en el nivel gratuito.
  final Suscripcion? suscripcion;

  final CuotaDelMes cuota;
}

abstract class SuscripcionesQueSeLeen {
  /// Lo suyo, en el momento de preguntar.
  ///
  /// **Derivado al preguntar y no reiniciado por nada** (D2). La cuota sale del
  /// periodo y de lo ya contado, igual que la 019 cerró el vencimiento
  /// comparando fechas: si la tarea programada no corre, esto sigue
  /// contestando bien.
  Future<LoSuyo> loSuyo(String nadadorId, DateTime ahora);
}

class SuscripcionEnFirestore implements SuscripcionesQueSeLeen {
  const SuscripcionEnFirestore({
    required this.firestore,
    required this.contarGastados,
  });

  final FirebaseFirestore firestore;

  /// El conteo que ya existe, inyectado en vez de reescrito.
  final Future<int> Function(String nadadorId, DateTime desde, DateTime hasta)
  contarGastados;

  @override
  Future<LoSuyo> loSuyo(String nadadorId, DateTime ahora) async {
    final documento = await firestore
        .collection('suscripciones')
        .doc(nadadorId)
        .get();

    final datos = documento.data();
    if (datos == null) {
      // Nivel gratuito. **No tiene cuota que gastar**, así que no se le enseña
      // un aviso de cuota agotada (FR-021): donde no hay nada que decir no hay
      // marca.
      return LoSuyo(
        suscripcion: null,
        cuota: cuotaDelMes(
          suscripcion: null,
          gastadosEnElPeriodo: 0,
          ahora: ahora,
        ),
      );
    }

    final suscripcion = Suscripcion(
      nadadorId: nadadorId,
      nivel: ClaveDeNivel.values.firstWhere(
        (c) => c.enLaClave == datos['nivel'],
        // Un nivel que esta versión no conoce se trata como el gratuito, que
        // es lo que menos entrega y por tanto lo que menos daño hace. No se
        // resuelve «al más parecido»: eso le daría Premium a alguien por un
        // error de escritura.
        orElse: () => ClaveDeNivel.gratis,
      ),
      comienza: (datos['comienza'] as Timestamp).toDate(),
      termina: (datos['termina'] as Timestamp).toDate(),
      ciclo: datos['ciclo'] == 'anual'
          ? CicloDeCobro.anual
          : CicloDeCobro.mensual,
      canceladaEn: (datos['canceladaEn'] as Timestamp?)?.toDate(),
      fuenteDePago: datos['fuenteDePago'] as String?,
    );

    final ventana = ventanaDelPeriodo(suscripcion, ahora);
    final gastados = await contarGastados(
      nadadorId,
      ventana.desde,
      ventana.hasta,
    );

    return LoSuyo(
      suscripcion: suscripcion,
      cuota: cuotaDelMes(
        suscripcion: suscripcion,
        gastadosEnElPeriodo: gastados,
        ahora: ahora,
      ),
    );
  }
}
