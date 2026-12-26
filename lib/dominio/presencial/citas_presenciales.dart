/// El puerto de las citas presenciales.
library;

import 'package:natacion_app/dominio/presencial/cita.dart';

abstract class CitasPresenciales {
  /// Las horas de un rango. **No devuelve horas pasadas** (FR-005).
  Future<List<HoraAbierta>> horasAbiertas(DateTime desde, DateTime hasta);

  /// Solo el entrenador. Se niega sin lugar o con cotización bajo el suelo.
  Future<void> abrirUnaHora(HoraAbierta hora);

  /// Solo el entrenador. **Se niega si la hora ya está pagada** (FR-006).
  Future<void> retirarUnaHora(String horaId);

  /// Sostiene la hora mientras se paga.
  ///
  /// **Devuelve falso cuando alguien llegó primero, y NO se reintenta.** Eso no
  /// es un error: es el resultado normal de una carrera, y la decide la REGLA y
  /// no el cliente. Un cliente que lee primero y escribe después tiene carrera;
  /// la regla no.
  Future<bool> sostenerLaHora(String horaId, String nadadorId, DateTime hasta);

  /// Tras liquidarse el pago. Mueve `reservadaPor` de ausente a un valor, una vez.
  Future<CitaPresencial?> confirmarLaCita(String horaId, String nadadorId);

  /// Libera una hora cuya retención pasó o cuya cita se trasladó.
  Future<void> soltarLaHora(String horaId);

  /// **Se niega si `yaSeTraslado` ya es verdadero** (FR-022, I23).
  Future<bool> trasladarLaCita(String citaId, String aHoraId);

  /// **Solo el entrenador, por su propia ausencia.** No hay vía del lado de ella.
  Future<void> devolverElDinero(String citaId);

  /// **Su cita confirmada, y es el NOVENO miembro: el primero que LEE.**
  ///
  /// Los otros ocho escriben. Hasta esta feature nadie leía la cita de una
  /// nadadora —`confirmarLaCita` la devolvía al confirmarla y nadie la volvía a
  /// pedir—, así que **una cita confirmada se desvanecía al recargar**.
  ///
  /// Toma el **id de FICHA**, que para quien se dio de alta sola ES su uid y
  /// para una ficha que creó el entrenador NO lo es. **Nunca devuelve una cita
  /// sin confirmar** (FR-012): una cita que no se ha confirmado no debe existir.
  ///
  /// Se eligió esto y no colgarla de algo que ya se lee, porque lo segundo ata
  /// su vida a la de otra cosa, **que es la forma de la que salió el defecto
  /// real de la 021**. El coste va presupuestado: superficie nueva con su regla
  /// y su prueba, positiva Y negativa.
  Future<CitaPresencial?> laCitaDe(String nadadorId);
}
