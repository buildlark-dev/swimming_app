/// Lo que es un vídeo, cuándo deja de estarlo, y nada más (feature 019).
///
/// Dominio puro: ni Flutter ni Firebase (principio II). El cliente de
/// almacenamiento vive en `lib/datos/video/` y este archivo no sabe que
/// existe.
library;

/// Cuánto se guarda un vídeo. **Un solo número, igual para todas.**
///
/// No por nadadora, no por familia, no por vídeo: lo decidió así el entrenador
/// el 2026-12-22, y la razón de peso es que así nadie lo puede alargar por lo
/// bajo y la respuesta a «¿cuánto tiempo lo guardáis?» es la misma frase para
/// todas las familias.
///
/// **Y es lo que hace que destruir no necesite un trabajo programado.** Con un
/// plazo único, el propio bucket puede borrar por edad; con un plazo por
/// familia, habría que recorrer los vídeos uno a uno preguntando el suyo, y eso
/// sería la primera tarea programada del proyecto. La respuesta del entrenador
/// compró eso sin que se lo preguntáramos así.
///
/// 90 días es un valor de trabajo, no una decisión cerrada: largo para comparar
/// un mesociclo con el siguiente, corto para poder defenderlo ante una familia.
/// **Ningún requisito depende del número**, solo de que haya uno declarado y se
/// respete, así que cambiarlo es cambiar esta línea.
const int diasQueSeGuardaUnVideo = 90;

/// Un vídeo de una nadadora.
///
/// **No contiene el vídeo**: contiene dónde está y hasta cuándo. Los bytes
/// viven en el bucket, y lo único que esta clase promete es que se sabe cuándo
/// dejan de poder mirarse.
class Video {
  /// Construye el vídeo calculando su final del plazo único.
  ///
  /// **No se puede construir uno sin final** (invariante I1). No hay
  /// constructor que acepte un `terminaEn` suelto, y eso no es comodidad: el
  /// principio V exige que *todo* vídeo tenga plazo declarado, y un camino que
  /// permitiera crear uno sin él sería el camino por el que llegarían todos.
  factory Video({
    required String id,
    required String nadadorId,
    required String peticionId,
    required DateTime subidoEn,
    DateTime? vistoEn,
  }) {
    if (id.trim().isEmpty) throw const VideoSinIdentificador();
    // Invariante I3: es la dueña y es la mitad de la ruta. Sin ella no hay
    // dónde ponerlo ni a quién preguntarle si puede existir.
    if (nadadorId.trim().isEmpty) throw const VideoSinNadadora();

    return Video._(
      id: id,
      nadadorId: nadadorId,
      peticionId: peticionId,
      subidoEn: subidoEn,
      terminaEn: subidoEn.add(const Duration(days: diasQueSeGuardaUnVideo)),
      vistoEn: vistoEn,
    );
  }

  const Video._({
    required this.id,
    required this.nadadorId,
    required this.peticionId,
    required this.subidoEn,
    required this.terminaEn,
    required this.vistoEn,
  });

  final String id;

  /// De quién es. Nunca vacío (I3).
  final String nadadorId;

  /// La petición de feedback a la que lo adjuntó.
  final String peticionId;

  final DateTime subidoEn;

  /// Cuándo deja de poder mirarse. Calculado, nunca dado (I1).
  ///
  /// **Y nunca se mueve hacia adelante** (I2). No hay setter, y [vistoPor] —el
  /// único camino que devuelve otro `Video`— lo copia tal cual. Alargarlo sería
  /// cambiarle a una familia la promesa después de habérsela hecho.
  final DateTime terminaEn;

  /// Cuándo lo vio el entrenador. Nulo hasta que lo vea.
  ///
  /// **Es la costura con la feature 020.** Lo que el nivel básico vende es que
  /// él mire un vídeo suyo al mes —no que él mande uno, porque esta feature no
  /// construye ningún canal de respuesta—, así que este instante es lo que esa
  /// feature contará. Aquí se escribe y no se cuenta.
  final DateTime? vistoEn;

  /// Si todavía se puede mirar.
  ///
  /// **El vencimiento es del reloj, no de nadie**: no hace falta que corra nada
  /// para que esto pase a ser falso. Quien lo hace cumplir de verdad son las
  /// reglas del bucket; esto existe para que la pantalla sepa qué enseñar sin
  /// tener que pedir el archivo para descubrirlo.
  bool siguePudiendoVerse(DateTime ahora) => ahora.isBefore(terminaEn);

  /// El entrenador lo vio.
  ///
  /// **Si ya estaba visto, no se mueve** (invariante I4). Un entrenador no
  /// puede des-verlo ni volver a verlo por primera vez, y si pudiera, la
  /// feature 020 contaría el mismo vídeo dos veces contra su cuota del mes.
  /// Es la misma regla que `PeticionDeFeedback.vistaPor` ya sostiene.
  Video vistoPor(DateTime cuando) => vistoEn != null
      ? this
      : Video._(
          id: id,
          nadadorId: nadadorId,
          peticionId: peticionId,
          subidoEn: subidoEn,
          // Copiado tal cual: mirar un vídeo no alarga su plazo (I2).
          terminaEn: terminaEn,
          vistoEn: cuando,
        );

  @override
  bool operator ==(Object other) =>
      other is Video &&
      other.id == id &&
      other.nadadorId == nadadorId &&
      other.peticionId == peticionId &&
      other.subidoEn == subidoEn &&
      other.terminaEn == terminaEn &&
      other.vistoEn == vistoEn;

  @override
  int get hashCode =>
      Object.hash(id, nadadorId, peticionId, subidoEn, terminaEn, vistoEn);
}

/// Un vídeo sin identificador no tiene ruta donde vivir.
class VideoSinIdentificador implements Exception {
  const VideoSinIdentificador();

  @override
  String toString() => 'Un vídeo necesita identificador: es la mitad de su ruta';
}

/// Un vídeo sin dueña no se puede guardar.
///
/// Sin ella no hay a quién preguntarle si puede existir ni quién puede verlo:
/// las dos puertas de esta feature —el consentimiento y la pertenencia— se
/// preguntan sobre ella.
class VideoSinNadadora implements Exception {
  const VideoSinNadadora();

  @override
  String toString() =>
      'Un vídeo es de alguien: sin nadadora no hay consentimiento que '
      'comprobar ni comunidad a la que preguntarle quién puede verlo';
}
