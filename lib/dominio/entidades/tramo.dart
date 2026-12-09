/// Tramo: una parte de una repetición, nadada sin parar antes de la siguiente.
///
/// Existe porque una repetición no siempre es una sola cosa. El entrenador
/// escribe `6x50 L (25 ROZAR SUPERFICIE + 25N)`, que es cómo un ejercicio se
/// convierte en nado: la nadadora siente la corrección 25 metros y tiene otros
/// 25 para mantenerla nadando normal, sin pararse. En sus palabras, *«esto lo
/// utilizo mucho en transferencia de ejercicios al nado completo»*.
///
/// **Escribirlo en dos líneas destruiría el sentido**: la transferencia ocurre
/// porque no hay pausa entre las dos mitades.
///
/// Un tramo no tiene identidad propia. Vive dentro de una `Serie`, nunca es una
/// línea, nunca lleva repeticiones ni tiempo de salida, y nunca se cuenta como
/// una serie.
library;

import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/serie.dart' show Modificador;
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

class Tramo {
  Tramo({
    required this.distancia,
    this.zona,
    this.ejercicio,
    this.estilo,
    this.modificadores = const <Modificador>[],
    this.esNormal = false,
    this.textoOriginal = '',
  }) {
    // **T1.** Un tramo de cero metros no es un tramo, y uno negativo haría que
    // la suma de la serie cuadrara por accidente.
    if (distancia <= 0) {
      throw ArgumentError.value(
        distancia,
        'distancia',
        'un tramo mide más de cero metros',
      );
    }

    // **T2.** `N` significa nado completo. Nombrar un ejercicio y a la vez
    // llamarlo normal es una contradicción, y el renderizador tendría que
    // elegir cuál de las dos cosas escribir.
    if (esNormal && ejercicio != null) {
      throw ArgumentError(
        'un tramo escrito N es nado completo: no puede llevar '
        '"${ejercicio!.nombreBase}"',
      );
    }
  }

  /// Metros de este tramo dentro de una repetición. Nunca se multiplica por las
  /// repeticiones de la serie: eso lo hace quien lo cuenta.
  final int distancia;

  /// Banda propia del tramo. Nula significa que se nada en la zona de la serie
  /// (FR-005), no que no tenga zona.
  final Zona? zona;

  /// De la Biblioteca, escrito como la Biblioteca lo escribe (FR-004 de la
  /// 002). Nulo significa nado completo.
  final Ejercicio? ejercicio;

  /// Estilo propio del tramo. Nulo significa el de la serie.
  ///
  /// **Lo pidió su propio corpus**, no un diseño: `400 AL (75 Estilo − 25 UW)`
  /// nada 75 de estilos y 25 subacuático. La suposición de que un tramo no
  /// llevaba nada propio salvo zona y ejercicio duró hasta que esa línea suya
  /// falló en las pruebas.
  final Estilo? estilo;

  /// Modificadores propios del tramo —`UW`, `PN`, `BR`—, por lo mismo.
  ///
  /// Los implementos **no** están aquí: en todo su corpus no hay ninguno
  /// puesto en una sola mitad, y en `400 AL (75 Estilo − 25 UW)` las aletas son
  /// de la serie entera. Inventarlo sería adivinar.
  final List<Modificador> modificadores;

  /// Verdadero cuando el entrenador escribió `N`.
  ///
  /// Decide cómo se escribe de vuelta; la banda a la que `N` resolvió vive en
  /// [zona]. Las dos cosas se guardan porque `todasLasSeries` aplana las
  /// partes: quien cuenta metros no sabe en qué parte está, así que no puede
  /// preguntarle a la parte cuál es su zona más suave.
  final bool esNormal;

  /// Lo que él escribió para este tramo. Sirve para devolvérselo igual y para
  /// el mensaje del fragmento pendiente cuando no se puede resolver.
  final String textoOriginal;

  /// Trabajo técnico es el tramo que nombra un ejercicio, igual que en una
  /// serie (definición de la sección 12).
  bool get esTecnica => ejercicio != null;

  Tramo copiarCon({
    int? distancia,
    Zona? zona,
    Ejercicio? ejercicio,
    Estilo? estilo,
    List<Modificador>? modificadores,
    bool? esNormal,
    String? textoOriginal,
  }) {
    return Tramo(
      distancia: distancia ?? this.distancia,
      zona: zona ?? this.zona,
      ejercicio: ejercicio ?? this.ejercicio,
      estilo: estilo ?? this.estilo,
      modificadores: modificadores ?? this.modificadores,
      esNormal: esNormal ?? this.esNormal,
      textoOriginal: textoOriginal ?? this.textoOriginal,
    );
  }

  @override
  String toString() =>
      '$distancia'
      '${ejercicio != null ? ' ${ejercicio!.nombreBase}' : ''}'
      '${esNormal ? ' N' : ''}'
      '${zona != null ? ' (${zona!.abreviatura})' : ''}';

  @override
  bool operator ==(Object other) =>
      other is Tramo &&
      other.distancia == distancia &&
      other.zona == zona &&
      other.ejercicio?.nombreBase == ejercicio?.nombreBase &&
      other.estilo == estilo &&
      other.modificadores.join(',') == modificadores.join(',') &&
      other.esNormal == esNormal;

  @override
  int get hashCode => Object.hash(
    distancia,
    zona,
    ejercicio?.nombreBase,
    estilo,
    modificadores.join(','),
    esNormal,
  );
}
