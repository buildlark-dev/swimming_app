/// La plaza de encuentro y su reserva (021).
///
/// **La reserva vive EN el documento de la plaza, y no en una colección
/// aparte.** La FR-006 exige que dos reservas simultáneas de la misma plaza
/// resuelvan a exactamente una, y un solo documento es el único sitio donde
/// Firestore da esa atomicidad de balde: la regla exige que `reservadaPor` pase
/// de AUSENTE a un valor, una vez. Una colección aparte habría necesitado una
/// transacción, y el cliente de este proyecto no ha tenido ninguna nunca.
library;

import 'package:natacion_app/dominio/suscripcion/niveles.dart';

/// Media hora que el entrenador ha puesto a disposición, con su enlace.
class PlazaDeEncuentro {
  PlazaDeEncuentro({
    required this.id,
    required this.empiezaEn,
    required this.enlace,
    this.reservadaPor,
    this.reservadaEn,
    this.soltadaEn,
  }) : assert(id != '', 'una plaza sin id no tiene ruta donde vivir'),
       assert(enlace != '', 'una plaza sin enlace no se ofrece nunca');

  /// No vacío: una plaza sin él no tiene ruta donde vivir.
  final String id;

  /// Cuándo empieza la media hora.
  ///
  /// **Esto es lo que decide a qué mes pertenece el encuentro** (FR-011, I20),
  /// y no cuándo se reservó. Ver [mesDelEncuentro].
  final DateTime empiezaEn;

  /// El enlace que el entrenador pegó, de su propio Meet o Zoom.
  ///
  /// **Obligatorio**: una plaza sin él no se ofrece (FR-019). La app comprueba
  /// que está y que tiene forma de enlace, y **no puede saber si la sala
  /// existe** —la D1 aceptó ese coste a cambio de cero dependencias y cero
  /// credenciales—. Lo que sí le debe al entrenador es poder VERLO antes de que
  /// nadie reserve (FR-020): la validación que no se puede hacer se compensa
  /// con la mirada que sí.
  final String enlace;

  /// Quién la sostiene, o **nulo si está libre**.
  ///
  /// En Firestore la clave está **AUSENTE** mientras está libre, no puesta a
  /// nulo. La distinción no es estética: un documento que lleva la clave con
  /// valor nulo LA LLEVA, así que una regla que preguntara `== null` dejaría
  /// pasar una segunda reserva. Es lo que la 019b midió y cerró con `vistoEn`
  /// el 2026-12-24, tras nueve features sin que nadie lo ejercitara.
  final String? reservadaPor;

  /// Sello del servidor, escrito con la reserva.
  final DateTime? reservadaEn;

  /// Sello del servidor, si ella la soltó. Presente significa que está libre
  /// otra vez **y** que una vez no lo estuvo.
  final DateTime? soltadaEn;

  /// Si está libre para reservar.
  bool get estaLibre => reservadaPor == null;

  /// Cuándo acaba la media hora. Sale de la fuente única.
  DateTime get terminaEn =>
      empiezaEn.add(const Duration(minutes: minutosDeUnEncuentro));

  /// Si a [ahora] todavía puede soltarla sin gastar su encuentro.
  ///
  /// El plazo sale de [horasParaSoltarSinGastar] y de ningún otro sitio.
  bool sePuedeSoltarSinGastar(DateTime ahora) =>
      empiezaEn.difference(ahora).inMinutes >= horasParaSoltarSinGastar * 60;
}

/// A qué mes pertenece el encuentro de una plaza (FR-011, I20).
///
/// **Es el mes de la PLAZA, no el de la reserva**, y la razón es que la razón de
/// la I8 no se transfiere. Allí el periodo del vídeo sale de la SUBIDA porque
/// subir es de ella y ver es de él: medir su cuota con el reloj de él le
/// costaría un vídeo del mes siguiente por una visualización tardía.
///
/// Aquí los dos extremos son de ella, así que ese argumento no dice nada. Lo
/// que decide es otra cosa: **el encuentro es lo que Premium vende, y ella lo
/// recibe el día de la plaza.** Reservar en noviembre para el 2 de diciembre
/// gasta diciembre, porque cobrarle noviembre por algo que recibe en diciembre
/// dejaría que el derecho de un mes lo consumiera una plaza de otro.
DateTime mesDelEncuentro(PlazaDeEncuentro plaza) =>
    DateTime(plaza.empiezaEn.year, plaza.empiezaEn.month);

/// Si [enlace] tiene forma de enlace.
///
/// Comprueba la forma y **nada más**: que la sala exista está fuera del alcance
/// de cualquier prueba de este repositorio, y el recorrido compartido de las
/// 019–022 lleva esa comprobación justamente por eso.
bool tieneFormaDeEnlace(String enlace) {
  final limpio = enlace.trim();
  if (limpio.isEmpty) return false;
  final uri = Uri.tryParse(limpio);
  if (uri == null) return false;
  return (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.contains('.');
}
