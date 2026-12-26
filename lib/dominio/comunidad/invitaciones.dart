/// El puerto de las invitaciones (feature 028).
///
/// **Dart puro, sin un solo tipo de Firebase** (principio II). Lo implementa
/// `lib/datos/firestore/invitaciones_firestore.dart`.
///
/// ## Qué hay aquí y qué NO, y la razón de cada cosa
///
/// Aquí están las dos que van **contra Firestore**: crear una ficha y leer sus
/// invitaciones pendientes. Van así porque la regla reparada es su puerta —una
/// llamada al servidor usaría el SDK de administrador, que no pasa por reglas, y
/// entonces la reparación no protegería nada—.
///
/// Emitir, canjear, aceptar y retirar **no** están aquí: son llamadas al
/// servidor y viven en `OperacionesDelServidor`, donde viven todas las demás.
/// Un miembro que solo reenviara a otro puerto sería una indirección sin nada
/// dentro.
///
/// ## Lo que deliberadamente NO existe
///
/// - Ningún miembro que lea algo de ella **antes de que acepte** (FR-009).
/// - Ninguno que liste candidatas a invitar: a quién entrena es juicio suyo y
///   el principio IV no lo delega.
/// - Ninguno que reciba la comunidad como argumento: el servidor y las reglas
///   la sacan de su token, y poder mandarla sería poder inscribir en el grupo
///   de otro.
library;

import 'package:natacion_app/dominio/comunidad/invitacion.dart';

abstract class Invitaciones {
  /// Crea una ficha que **ya es suya** (FR-013 de la feature 012).
  ///
  /// Devuelve el **id de FICHA**, que no es ni puede ser el uid de nadie: esta
  /// ficha existe antes que cualquier cuenta. La comunidad no viaja como
  /// argumento; la pone quien implementa esto a partir de quién es él, y la
  /// regla comprueba que sea la suya.
  Future<String> crearFicha({required String nombre});

  /// Las invitaciones suyas que siguen esperando, con la fecha en que las
  /// emitió (FR-010).
  ///
  /// **La fecha no es decoración.** Caducar es silencioso (D4), así que esto es
  /// lo único que le avisa de que una se está quedando rancia.
  ///
  /// No trae nada de ella: ni nombre, ni la dirección a la que se mandó.
  Future<List<Invitacion>> lasQueEsperan();
}
