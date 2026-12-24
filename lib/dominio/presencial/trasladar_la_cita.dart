/// Trasladar una cita presencial. **Una sola vez.**
library;

import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/presencial/citas_presenciales.dart';

sealed class ResultadoDeTrasladar {
  const ResultadoDeTrasladar();
}

class SeTraslado extends ResultadoDeTrasladar {
  const SeTraslado();
}

class YaSeTrasladoUnaVez extends ResultadoDeTrasladar {
  const YaSeTrasladoUnaVez();
}

class NoSePudoTrasladar extends ResultadoDeTrasladar {
  const NoSePudoTrasladar();
}

/// Traslada la cita a otra hora libre, **sin que se mueva dinero**.
///
/// El «una vez» lo hace cumplir [CitaPresencial.yaSeTraslado], que es un campo y
/// no una derivación: **un «una vez» que no se guarda en ningún sitio es una
/// promesa sin mecanismo**. La regla lo niega también del lado del servidor, así
/// que esto es la primera puerta y no la única.
Future<ResultadoDeTrasladar> trasladarLaCita({
  required CitaPresencial cita,
  required HoraAbierta aHora,
  required CitasPresenciales citas,
  required DateTime ahora,
}) async {
  if (cita.yaSeTraslado) return const YaSeTrasladoUnaVez();
  // **Una cita ya devuelta no se traslada.** El dominio lo decía en
  // [CitaPresencial.sePuedeTrasladar] y este caso de uso no lo leía: la promesa
  // estaba escrita en un sitio y el mecanismo en otro, que es el defecto
  // recurrente del proyecto en pequeño. Lo encontró la prueba, no el
  // razonamiento.
  if (cita.devueltaEn != null) return const NoSePudoTrasladar();
  if (!aHora.estaLibre(ahora)) return const NoSePudoTrasladar();

  final seTraslado = await citas.trasladarLaCita(cita.id, aHora.id);
  if (!seTraslado) return const NoSePudoTrasladar();

  // La hora vieja vuelve a estar disponible para otras (FR-025).
  await citas.soltarLaHora(cita.horaId);
  return const SeTraslado();
}
