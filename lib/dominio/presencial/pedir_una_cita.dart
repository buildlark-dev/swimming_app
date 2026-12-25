/// Pedir una cita presencial: las puertas, en orden.
library;

import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/presencial/citas_presenciales.dart';

sealed class ResultadoDePedirCita {
  const ResultadoDePedirCita();
}

class SeSostuvoLaHora extends ResultadoDePedirCita {
  const SeSostuvoLaHora(this.hasta);
  final DateTime hasta;
}

class LaHoraYaPaso extends ResultadoDePedirCita {
  const LaHoraYaPaso();
}

class LaHoraYaEstaReservada extends ResultadoDePedirCita {
  const LaHoraYaEstaReservada();
}

class NoHayHorasAbiertas extends ResultadoDePedirCita {
  const NoHayHorasAbiertas();
}

class NoSePudoSostener extends ResultadoDePedirCita {
  const NoSePudoSostener();
}

/// **Las puertas corren EN ORDEN y el mensaje nombra la PRIMERA razón.**
///
/// Que la hora pasara va antes que estar tomada: decirle a una familia que se la
/// tomaron implica que si no la habría podido tener, **y eso es falso cuando la
/// hora ya pasó**. Mentiría en una dirección.
Future<ResultadoDePedirCita> pedirUnaCita({
  required HoraAbierta hora,
  /// **El identificador de la CUENTA, no el de la ficha.**
  ///
  /// Lo que se escribe en `sostenidaPor` lo compara la regla con
  /// `request.auth.uid`, así que mandar el id de la ficha —`n-ana`— hace que
  /// la regla niegue y la familia se quede mirando un botón que no hace nada.
  /// Pasó: el recorrido del 2026-12-24 pulsó «Pagar y reservar esta hora» y no
  /// se escribió nada, sin un solo mensaje. Las pruebas de reglas no lo veían
  /// porque **usan el uid como si fuera el id de la ficha**.
  required String cuentaId,
  required CitasPresenciales citas,
  required DateTime ahora,
}) async {
  if (hora.yaPaso(ahora)) return const LaHoraYaPaso();
  if (hora.reservadaPor != null) return const LaHoraYaEstaReservada();

  final hasta = ahora.add(
    const Duration(minutes: minutosDeVentanaDeRetencion),
  );

  // **La última puerta la decide la REGLA, no el cliente.** Se intenta sostener
  // y su «falso» es la negativa; leer primero y escribir después dejaría una
  // carrera entre la lectura y la escritura.
  final seSostuvo = await citas.sostenerLaHora(hora.id, cuentaId, hasta);
  if (!seSostuvo) return const NoSePudoSostener();

  return SeSostuvoLaHora(hasta);
}
