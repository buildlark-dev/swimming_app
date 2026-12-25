/// Invitar a una nadadora: las puertas, en orden (feature 028).
///
/// **Dart puro.** Lo que decide quién puede qué vive en las reglas y en el
/// servidor; lo que vive aquí es el orden en que se pregunta, que es lo que
/// hace que los mensajes no mientan.
///
/// ## Por qué el orden importa y no es un detalle
///
/// La 022 midió lo que cuesta confundir dos negativas: decirle a una familia
/// que otra tomó la hora, cuando en realidad la hora ya había pasado, mentía en
/// las dos direcciones. Aquí pasa lo mismo con **faltar la aceptación** y
/// **faltar el consentimiento** (FR-015): son cosas distintas que faltan, y
/// confundirlas manda al entrenador a la persona equivocada —a ella en vez de a
/// su acudiente, o al revés—.
library;

import 'package:natacion_app/dominio/comunidad/codigo_de_invitacion.dart';

/// Por qué no se puede invitar a alguien, cuando no se puede.
///
/// **Cada una dice qué pasó de verdad.** Ninguna se colapsa con otra, y esa es
/// la única razón por la que esta lista es larga.
enum NoSePuedeInvitar {
  /// No hay ficha a la que apuntar.
  sinFicha,

  /// Ya pertenece a otra comunidad (FR-012). Él se entera **al invitar**, que es
  /// cuando puede hacer algo, y no cuando ella acepta.
  yaEsDeOtraComunidad,

  /// El entrenador no es nadador de su propia comunidad. Su cuenta lleva
  /// `nadadorId: null` desde la 004, así que no hay ficha que invitar, y la
  /// negativa es **explícita** en vez de un `not-found` casual.
  esElEntrenador,

  /// Pidió el canal del correo y la dirección no sirve.
  correoQueNoSirve,
}

/// Qué le falta a una invitación para convertirse en pertenencia.
///
/// **Las dos pueden faltar a la vez, y entonces se dicen las dos.** Colapsarlas
/// en un mensaje es lo que la FR-015 prohíbe.
class LoQueFalta {
  const LoQueFalta({required this.laAceptacion, required this.elConsentimiento});

  /// Ella no la ha aceptado todavía.
  final bool laAceptacion;

  /// Nadie con derecho a consentir lo ha hecho (Ley 1581). **Vale para una
  /// menor**, y el acudiente tiene que saber qué comunidad está en juego
  /// (FR-028 de la 012): por esta vía siempre se sabe, porque la invitación la
  /// nombra.
  final bool elConsentimiento;

  bool get faltaAlgo => laAceptacion || elConsentimiento;
}

/// Lo que hay que mirar, en orden, antes de emitir una invitación.
///
/// Devuelve `null` cuando se puede.
NoSePuedeInvitar? porQueNoSePuedeInvitar({
  required String? fichaId,
  required String? comunidadDeLaFicha,
  required String comunidadDelEntrenador,
  required bool esLaFichaDelEntrenador,
  String? correo,
}) {
  if (fichaId == null || fichaId.isEmpty) return NoSePuedeInvitar.sinFicha;
  if (esLaFichaDelEntrenador) return NoSePuedeInvitar.esElEntrenador;

  final suya = comunidadDeLaFicha ?? '';
  if (suya.isNotEmpty && suya != comunidadDelEntrenador) {
    // **Se le dice a él ahora.** Que lo descubra ella al aceptar sería mandarle
    // el problema a quien no puede resolverlo.
    return NoSePuedeInvitar.yaEsDeOtraComunidad;
  }

  if (correo != null && correo.isNotEmpty && !pareceUnCorreo(correo)) {
    return NoSePuedeInvitar.correoQueNoSirve;
  }

  return null;
}

/// Lo justo para no mandar una invitación a una dirección imposible. **No
/// pretende validar un correo de verdad**: eso solo lo dice que llegue, y el
/// recorrido del correo es donde se comprueba.
bool pareceUnCorreo(String candidato) {
  final limpio = candidato.trim();
  if (limpio.length < 5 || limpio.contains(' ')) return false;
  final arroba = limpio.indexOf('@');
  if (arroba <= 0 || arroba != limpio.lastIndexOf('@')) return false;
  final dominio = limpio.substring(arroba + 1);
  return dominio.contains('.') &&
      !dominio.startsWith('.') &&
      !dominio.endsWith('.');
}

/// Por qué un canje no prosperó.
///
/// **`caduco` NUNCA se dice como «no es válida»** (FR-010c): quien tiene el
/// código en la mano no hizo nada mal, y una respuesta equivocada la manda al
/// entrenador con la pregunta equivocada.
enum ElCanjeNoProspero {
  /// Ni siquiera tiene forma de código. Esto sí es un error de tecleo.
  noTieneFormaDeCodigo,

  /// No existe ninguna invitación con ese código.
  noLaEncontramos,

  /// Él la retiró.
  laRetiraron,

  /// Se pasó su ventana. **Caducó**, que no es lo mismo que no existir.
  caduco,

  /// Ya pertenece a otra comunidad (FR-012).
  yaPerteneceAOtra,
}

/// Lo primero que se mira al canjear, y lo único que se puede saber sin
/// preguntarle al servidor: si lo tecleado tiene forma de código.
///
/// **Distinguir esto importa.** «No tiene forma de código» es un error de
/// tecleo; «no la encontramos» es otra cosa; y «caducó» es otra más. Un solo
/// mensaje para las tres haría que un código bien tecleado y caducado se
/// leyera como un error suyo.
ElCanjeNoProspero? loQueFallaEnLoTecleado(String crudo) {
  final limpio = comoSeTecleo(crudo);
  if (!tieneFormaDeCodigo(limpio)) {
    return ElCanjeNoProspero.noTieneFormaDeCodigo;
  }
  return null;
}
