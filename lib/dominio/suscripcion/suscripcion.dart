/// Lo que alguien compró, y hasta cuándo.
///
/// Vive en `suscripciones/{nadadorId}`: **el identificador del documento es
/// ella**, igual que el mes de demostración de la 013, y por la misma razón
/// —una suscripción y solo una por nadadora es una regla y no un contador—.
///
/// **Ningún cliente la escribe nunca** (I3). Es la escritura más valiosa del
/// sistema: quien pudiera escribirla se otorgaría un nivel. Las reglas niegan
/// toda escritura de cliente en todo camino y el servidor llega con
/// credenciales de administrador, que no pasan por reglas.
library;

import 'package:natacion_app/dominio/suscripcion/niveles.dart';

class Suscripcion {
  const Suscripcion({
    required this.nadadorId,
    required this.nivel,
    required this.comienza,
    required this.termina,
    required this.ciclo,
    this.canceladaEn,
    this.fuenteDePago,
  });

  final String nadadorId;
  final ClaveDeNivel nivel;

  /// Cuándo empezó el periodo pagado. Hora del servidor, nunca del teléfono.
  final DateTime comienza;

  /// Cuándo termina el periodo pagado. Hora del servidor.
  final DateTime termina;

  /// Qué se cobra. **No es lo que se mide**: un plan anual mide por mes.
  final CicloDeCobro ciclo;

  /// Nulo mientras no se haya cancelado.
  ///
  /// **Cancelar pone esta fecha y nada más** (I4). El periodo corre hasta su
  /// final: en un plan anual cancelado en enero eso son once meses más, cada
  /// uno con su vídeo. No se devuelve ni se acredita.
  final DateTime? canceladaEn;

  /// El `payment_source_id` de Wompi. **Nunca datos de tarjeta** (FR-011).
  ///
  /// Es una referencia a algo que vive en la pasarela, no una credencial: con
  /// ella sola, sin la llave privada que se queda en el servidor, no se puede
  /// cobrar nada.
  final String? fuenteDePago;

  /// Si el periodo pagado sigue corriendo a [ahora].
  ///
  /// **Se compara, no se reinicia nada.** Es la forma que la 019 usó para
  /// cerrar el vencimiento de un vídeo y la 013 para el mes de demostración:
  /// el reloj decide y no corre ningún trabajo. Cancelar no entra aquí —una
  /// suscripción cancelada sigue activa hasta `termina`—.
  bool estaActiva(DateTime ahora) => !ahora.isAfter(termina);

  /// Si está cancelada, corriendo todavía hasta el final de su periodo.
  bool get estaCancelada => canceladaEn != null;

  /// El nivel que de verdad se entrega a [ahora].
  ///
  /// **Vencer cambia lo que se entrega, nunca lo que se conserva** (I5): al
  /// pasar `termina` dejan de darse planes nuevos y nada más. No se borra, no
  /// se acorta y no se esconde nada suyo.
  Nivel nivelEntregadoA(DateTime ahora) =>
      estaActiva(ahora) ? niveles[nivel]! : niveles[ClaveDeNivel.gratis]!;
}
