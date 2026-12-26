/// Una petición de devolución (feature 029, FR-015c).
///
/// **Es registro propio y no un campo de una cita**, y la razón es concreta: en
/// la carrera que la crea **nunca se creó ninguna cita**. Forzarla por
/// `devolverElDinero`, que se indexa por `citaId`, significaría escribir una
/// cita fantasma que afirma que se compró una sesión que nunca existió.
///
/// **Lleva QUÉ PAGO y ningún destino de ninguna clase** (FR-015e, FR-017a): la
/// devolución va por la pasarela al mismo método que pagó, que la transacción
/// ya nombra. La app nunca le pregunta a una familia a dónde mandar el dinero y
/// nunca sostiene un destino.
library;

class PeticionDeDevolucion {
  PeticionDeDevolucion({
    required this.id,
    required this.nadadorId,
    required this.referencia,
    required this.horaQueNoAlcanzo,
    required this.pedidaEn,
    this.resueltaEn,
  });

  final String id;

  /// El id de **FICHA**, que para una ficha que él inscribió no es su uid.
  final String nadadorId;

  /// **Qué pago se devuelve.** Es lo único que él necesita para encontrarlo en
  /// la consola de la pasarela, y lo único que esta petición lleva de él.
  final String referencia;

  /// La hora que el pago no alcanzó. No hay cita: no llegó a existir.
  ///
  /// **Se llamaba `horaQueSePerdio` y se renombró al medir.** El recorrido de
  /// fuente que cuenta los lectores del aviso de `EstadoNadador` lo contaba
  /// como un lector suyo, porque era **el mismo nombre para dos cosas
  /// distintas**: allí es lo que ella ve, aquí es el dato de un registro que él
  /// resuelve. Un contador que casa por nombre no puede distinguirlas, y
  /// aflojarlo para que pudiera habría dejado de vigilar lo que importa.
  final String horaQueNoAlcanzo;

  final DateTime pedidaEn;

  /// **Ausente es lo que la mantiene delante de él** (SC-005b).
  ///
  /// La devolución la hace él a mano en la pasarela, fuera de la app: la D2
  /// metió a una persona en este camino a propósito. Esto es la contabilidad de
  /// que la cerró, no el movimiento del dinero.
  final DateTime? resueltaEn;

  bool get estaPendiente => resueltaEn == null;
}
