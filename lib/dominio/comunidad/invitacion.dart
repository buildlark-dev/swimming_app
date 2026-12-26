/// Una invitación: el mismo registro que una solicitud, con su origen
/// (feature 028, D1).
///
/// ## Un registro y no dos
///
/// Una invitación se escribe en `solicitudesDeIngreso`, que ya existe, con la
/// misma clave (`{id de ficha}|{id de comunidad}`) y la misma forma. Lo que se
/// añade es **de dónde viene** y **quién invitó**; lo que se mueve es **quién
/// puede disparar el otorgamiento**, que sigue siendo uno solo (FR-008a).
///
/// **`origen` ausente significa `solicitud`**, así que ningún documento de los
/// que ya existen necesita migración: el camino que lleva funcionando desde la
/// 012 sigue significando lo mismo sin tocarlo.
library;

/// De dónde viene el registro.
enum OrigenDelIngreso {
  /// Ella lo pidió. El camino existente, y el entrenador es quien acepta.
  solicitud,

  /// Él invitó. La aceptación es **de ella**.
  invitacion;

  /// **Ausente significa `solicitud`.** Un documento escrito antes de esta
  /// feature no lleva el campo, y eso no lo deja sin significado.
  static OrigenDelIngreso deLoQueHaya(Object? valor) =>
      valor == 'invitacion' ? OrigenDelIngreso.invitacion : OrigenDelIngreso.solicitud;

  String get comoSeGuarda => name;
}

/// En qué estado está.
///
/// **Solo `esperando` es aceptable**, y esa puerta ya la vigila el otorgamiento
/// que existe: no se reescribe.
enum EstadoDelIngreso {
  esperando,
  aceptada,
  rechazada,

  /// Él la retiró (FR-010).
  retirada,

  /// Se pasó su ventana. **En silencio** (D4): no se le avisa a nadie.
  caducada;

  static EstadoDelIngreso deLoQueHaya(Object? valor) {
    for (final e in EstadoDelIngreso.values) {
      if (e.name == valor) return e;
    }
    return EstadoDelIngreso.esperando;
  }

  String get comoSeGuarda => name;

  /// Entrar en cualquiera de estos **borra** el código y la dirección
  /// guardada (FR-009c). Borrado, no desatención.
  bool get cierraLaInvitacion =>
      this == EstadoDelIngreso.aceptada ||
      this == EstadoDelIngreso.rechazada ||
      this == EstadoDelIngreso.retirada ||
      this == EstadoDelIngreso.caducada;
}

/// Lo que el entrenador ve de una invitación suya que sigue pendiente.
///
/// **No lleva nada de ella.** Ni nombre, ni edad, ni la dirección a la que se
/// mandó: él no puede leer nada suyo antes de que acepte (FR-009). Lleva a qué
/// ficha apunta —que es trabajo suyo— y cuándo la emitió, porque caducar es
/// silencioso y la fecha es lo único que le avisa de que se está quedando
/// rancia (FR-010, D4).
class Invitacion {
  const Invitacion({
    required this.fichaId,
    required this.origen,
    required this.estado,
    required this.emitidaEn,
    required this.caducaEn,
  });

  /// **Id de FICHA**, nunca un id de cuenta. Una ficha que él crea existe antes
  /// que cualquier cuenta, así que su id no puede ser el uid de nadie.
  final String fichaId;

  final OrigenDelIngreso origen;

  final EstadoDelIngreso estado;

  /// Lo que se le enseña al lado de cada una (FR-010).
  final DateTime emitidaEn;

  final DateTime caducaEn;

  /// **Se compara con ahora; nunca se mira solo si el campo está.** Es el mismo
  /// molde que `Suscripcion.estaActiva(ahora)`, y la razón es la de la 022: un
  /// campo presente no dice nada por sí solo.
  bool sigueViva(DateTime ahora) =>
      estado == EstadoDelIngreso.esperando && !ahora.isAfter(caducaEn);

  bool caducoYa(DateTime ahora) =>
      estado == EstadoDelIngreso.esperando && ahora.isAfter(caducaEn);
}
