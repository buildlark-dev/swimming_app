/// Ejercicio de la Biblioteca Oficial.
///
/// Fuente normativa: sección 19 de `docs/metodologia/PROMPT_MAESTRO_V3.4.md`.
/// Es la **única** fuente válida de ejercicios (regla R2, no invención).
library;

import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

class Ejercicio {
  const Ejercicio({
    required this.nombre,
    required this.nombreBase,
    required this.estilo,
    required this.descripcion,
    required this.errorQueCorrige,
    required this.requiereDesambiguacion,
    this.implemento,
  });

  /// Nombre exacto como aparece en la sección 19, con el estilo entre
  /// paréntesis cuando el documento lo incluye: `FLECHA (Espalda)`.
  final String nombre;

  /// Nombre sin el estilo entre paréntesis. Es lo que el entrenador teclea.
  final String nombreBase;

  final Estilo estilo;
  final String descripcion;

  /// Error o objetivo técnico que corrige. Permite elegir el ejercicio a
  /// partir del diagnóstico en lugar de a partir del catálogo (sección 15).
  final String errorQueCorrige;

  /// Verdadero cuando el mismo nombre base existe en más de un estilo. En ese
  /// caso usarlo sin indicar el estilo es ambiguo y no se acepta.
  final bool requiereDesambiguacion;

  /// El implemento con el que se hace, cuando él decidió que lleva uno.
  ///
  /// **Es su decisión, no una regla nuestra** (hallazgo 10 de la 018). La
  /// primera versión de esta feature iba a guardar una *familia* —solo patada,
  /// solo brazada, ninguna— y derivar el implemento con la regla del 90% que
  /// él describió. Al leer la hoja que llenó el 2026-12-12 resultó que sus
  /// marcas ya **eran** el implemento:
  ///
  /// > «que yo marqué sólo patada no es que el ejercicio se haga sólo en patada
  /// > sino que es para expresar que el ejercicio lleva Aletas»
  ///
  /// Guardarlo así sirve mejor al principio IV: una regla acierta en la
  /// mayoría y se equivoca en los casos raros, y los casos raros son suyos.
  /// Y se ve en los datos: `FLECHA` lleva aletas en libre, espalda y mariposa
  /// y **ninguno en pecho**, que es su excepción del pecho aplicada a mano,
  /// ejercicio por ejercicio, sin que ningún código la deduzca.
  ///
  /// Nulo significa «sin implemento», y es una decisión igual que las otras
  /// dos: 36 de los setenta lo llevan.
  final Implemento? implemento;

  /// Forma con la que debe escribirse en un plan.
  String get nombreParaPlan =>
      requiereDesambiguacion ? '$nombreBase (${estilo.nombre})' : nombreBase;

  factory Ejercicio.desdeJson(Map<String, dynamic> json) {
    final nombre = json['nombre'] as String;
    return Ejercicio(
      nombre: nombre,
      nombreBase: (json['nombreBase'] as String?) ?? nombre,
      estilo:
          Estilo.porNombre(json['estilo'] as String? ?? '') ?? Estilo.general,
      descripcion: json['descripcion'] as String? ?? '',
      errorQueCorrige: json['errorQueCorrige'] as String? ?? '',
      requiereDesambiguacion: json['requiereDesambiguacion'] as bool? ?? false,
      implemento: _implementoDe(json, nombre),
    );
  }

  /// El implemento declarado, **y falla si no hay declaración**.
  ///
  /// La diferencia que importa es entre «declarado sin implemento» —la clave
  /// está y vale nulo— y «nadie lo ha clasificado» —la clave no está—. Si lo
  /// segundo se tomara por lo primero, una clasificación a medias parecería
  /// terminada y el generador escribiría planes sin implementos sin que nada
  /// avisara. Es la forma de defecto que esta tanda recoge: un valor ausente
  /// que se confunde con un valor dado.
  static Implemento? _implementoDe(Map<String, dynamic> json, String nombre) {
    if (!json.containsKey('implemento')) {
      throw FormatException(
        'El ejercicio «$nombre» no tiene implemento declarado. Los setenta '
        'los clasificó el entrenador en '
        'docs/metodologia/clasificacion_de_ejercicios.md: una marca que falte '
        'se arregla ahí y se transcribe, no se rellena aquí.',
      );
    }

    final valor = json['implemento'];
    if (valor == null) return null;

    for (final implemento in Implemento.values) {
      if (implemento.name == valor) return implemento;
    }

    throw FormatException(
      'El ejercicio «$nombre» declara el implemento «$valor», que no es '
      'ninguno de los de la sección 10: '
      '${Implemento.values.map((i) => i.name).join(', ')}.',
    );
  }

  @override
  String toString() => nombreParaPlan;
}
