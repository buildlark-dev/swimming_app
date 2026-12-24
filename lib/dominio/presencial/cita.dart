/// La hora abierta y la cita presencial.
///
/// **Esto es HERMANO de `PlazaDeEncuentro`, no lo mismo ni una extensión.** Los
/// campos se parecen —`lugar` va justo donde en la 021 iba `enlace`— y por eso
/// el predicado de la regla que sostiene la reserva se copia tal cual. Pero el
/// ciclo de vida NO coincide: una plaza de encuentro no tiene retención, ni
/// cotización, ni cuenta de traslados, y colgarle esos cuatro campos la dejaría
/// contestando dos preguntas, que es la segunda casa que la 020 gastó una
/// feature entera en quitarle al conteo de vídeo.
library;

import 'package:natacion_app/dominio/suscripcion/niveles.dart';

/// Una media hora que el entrenador ha abierto para una sesión presencial.
class HoraAbierta {
  HoraAbierta({
    required this.id,
    required this.empiezaEn,
    required this.lugar,
    required this.centavosCotizados,
    this.sostenidaHasta,
    this.sostenidaPor,
    this.reservadaPor,
    this.reservadaEn,
  })  : assert(id != '', 'una hora sin id no tiene ruta donde vivir'),
        assert(lugar != '', 'una hora sin lugar no se puede ofrecer (FR-016)');

  /// No vacío: una hora sin él no tiene ruta donde vivir.
  final String id;

  /// Cuándo empieza. **Tiene que estar en el futuro** para abrirse o reservarse
  /// (FR-005).
  final DateTime empiezaEn;

  /// Dónde ocurre. **Por defecto [piscinaDeSiempre]**, que es su lugar de
  /// trabajo y NO es dato personal. Si la familia pide su casa, la dirección
  /// vive aquí **solo durante esta reserva**: no se acumula, no se reutiliza en
  /// la siguiente y la siguiente vuelve a preguntar (I25, precedente de la 004).
  final String lugar;

  /// Lo que el entrenador cotizó para este viaje. **Nunca por debajo del
  /// suelo** (FR-009) y **escrito solo del lado del servidor** (FR-008): un
  /// importe que llega de quien paga es un importe que quien paga puede cambiar.
  final int centavosCotizados;

  /// Hasta cuándo se le sostiene a una familia mientras paga.
  ///
  /// **AUSENTE mientras la hora está libre.** Y ojo: estar presente NO significa
  /// que siga sostenida. Ver [sigueSostenida].
  final DateTime? sostenidaHasta;

  /// Quién la está organizando. Ausente mientras está libre.
  final String? sostenidaPor;

  /// Quién la tiene pagada. **Ausente hasta que se paga**, y de ausente a un
  /// valor UNA VEZ: en Firestore la clave **no está**, y la regla pregunta
  /// `!('reservadaPor' in resource.data)` y **nunca** `== null`, porque un
  /// documento que lleva la clave puesta a nulo LA LLEVA.
  final String? reservadaPor;

  /// Sello del servidor, puesto con [reservadaPor].
  final DateTime? reservadaEn;

  /// Cuándo termina.
  DateTime get terminaEn =>
      empiezaEn.add(const Duration(minutes: minutosDeUnEncuentro));

  /// Si la hora ya pasó.
  bool yaPaso(DateTime ahora) => ahora.isAfter(empiezaEn);

  /// **Si la retención sigue en pie.**
  ///
  /// Copiado de [Suscripcion.estaActiva], que es el molde del proyecto para una
  /// caducidad que **se calcula y no se barre**.
  ///
  /// **COMPARA CON AHORA Y NUNCA MIRA SOLO SI EL CAMPO ESTÁ.** La retención no
  /// se barre —un barrido pediría un segundo trabajo programado, y hay un
  /// cerrojo que afirma que solo hay uno—, así que **un campo rancio sobrevive
  /// hasta que algo lo pise**. Fiarse de su presencia dejaría la hora bloqueada
  /// para siempre por una familia que no pagó (I21).
  bool sigueSostenida(DateTime ahora) {
    final hasta = sostenidaHasta;
    if (hasta == null) return false;
    return !ahora.isAfter(hasta);
  }

  /// Si se puede pedir.
  ///
  /// **Los tres sitios tienen que coincidir en qué significa «sigue
  /// sostenida»**: esto, la consulta del adaptador y la regla de Firestore. La
  /// 021 encontró un defecto real justo donde dos capas no se pusieron de
  /// acuerdo en el significado de un campo.
  bool estaLibre(DateTime ahora) =>
      reservadaPor == null && !sigueSostenida(ahora) && !yaPaso(ahora);

  HoraAbierta copiaCon({
    DateTime? sostenidaHasta,
    String? sostenidaPor,
    String? lugar,
  }) =>
      HoraAbierta(
        id: id,
        empiezaEn: empiezaEn,
        lugar: lugar ?? this.lugar,
        centavosCotizados: centavosCotizados,
        sostenidaHasta: sostenidaHasta ?? this.sostenidaHasta,
        sostenidaPor: sostenidaPor ?? this.sostenidaPor,
        reservadaPor: reservadaPor,
        reservadaEn: reservadaEn,
      );
}

/// Lo que una hora pagada se vuelve. **Una compra, no una prestación.**
class CitaPresencial {
  CitaPresencial({
    required this.id,
    required this.horaId,
    required this.nadadorId,
    required this.centavosPagados,
    required this.lugar,
    required this.yaSeTraslado,
    this.pagadaEn,
    this.devueltaEn,
  }) : assert(id != '', 'una cita sin id no tiene ruta donde vivir');

  final String id;
  final String horaId;
  final String nadadorId;

  /// Lo que de verdad se cobró. **No cambia nunca** (FR-012, I24).
  final int centavosPagados;

  /// Copiado de la hora al comprar.
  final String lugar;

  /// **Si ya se trasladó una vez.**
  ///
  /// Es un CAMPO y no una derivación porque **un «una vez» que no se guarda en
  /// ningún sitio es una promesa sin mecanismo**. La D2 dice que una cita se
  /// traslada una vez y faltar a la trasladada obliga a pagar otra; sin este
  /// campo eso no se puede hacer cumplir, solo prometer.
  final bool yaSeTraslado;

  final DateTime? pagadaEn;

  /// Cuándo se devolvió el dinero. Ausente salvo devolución.
  ///
  /// **Solo el entrenador llega aquí, y solo por su propia ausencia** (FR-024).
  /// Esto NO lo convierte en árbitro —que es lo que la D2 de la 021 se eligió
  /// para evitar—: **la única culpa que se juzga aquí es la suya**. Él nunca
  /// dictamina si la excusa de una familia basta; una familia que falta ya gastó
  /// su único traslado o perdió el dinero, por una regla que le dijeron antes de
  /// pagar.
  final DateTime? devueltaEn;

  bool get sePuedeTrasladar => !yaSeTraslado && devueltaEn == null;
}
