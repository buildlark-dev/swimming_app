/// Serie: la unidad mínima de trabajo dentro de una parte de la sesión.
library;

import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Implementos de la sección 10 del documento normativo.
enum Implemento {
  aletas('AL', 'Aletas'),
  palas('PL', 'Palas'),
  palasPequenas('Pp', 'Palas pequeñas'),
  pullBuoy('PULL', 'Pull buoy'),
  snorkel('SNK', 'Snorkel'),
  paracaidas('PARAC', 'Paracaídas'),
  caucho('CAUCHO', 'Banda elástica');

  const Implemento(this.abreviatura, this.nombre);

  final String abreviatura;
  final String nombre;
}

/// Modificadores de ejecución de la sección 10.
enum Modificador {
  patada('PN', 'Patada'),
  brazada('BR', 'Brazada'),
  subacuatico('UW', 'Subacuático'),
  recuperacion('REC', 'Recuperación'),
  progresivo('1<4', 'Progresivo'),
  regresivo('1>4', 'Regresivo'),
  salidaDeBloque('^', 'Con salida desde el bloque'),
  partido('Partido', 'Nado fraccionado'),
  hipoxico('Hyp', 'Hipóxico');

  const Modificador(this.abreviatura, this.nombre);

  final String abreviatura;
  final String nombre;
}

/// De dónde salió el valor de un campo.
///
/// La corrección manual prevalece sobre la interpretación automática y una
/// reinterpretación posterior no puede sobrescribirla (FR-035).
enum OrigenDato { interpretado, corregidoAMano }

/// Lo que una serie aporta a una zona: sus metros, y cuántos de ellos son
/// trabajo técnico.
///
/// **Esto es lo que tiene que leer todo el que cuente metros.** Antes del
/// 2026-12-09, `metrosPorZona` hacía `acumulado[serie.zona] += serie.metros`:
/// una zona para todos los metros de la serie. Con tramos eso convertía un
/// `4x50 (35N + 15A3)` en 200 m de A3, con 140 m de nado suave contados como
/// umbral. Una distribución de fase calculada así sobreinforma volumen duro, y
/// eso se nota en las piernas de la nadadora, no en la pantalla.
class AporteDeZona {
  const AporteDeZona({
    required this.zona,
    required this.metros,
    required this.metrosTecnicos,
  });

  /// Nula cuando esos metros no tienen zona asignada. No se reparten por
  /// suposición: `metrosSinZona` los delata.
  final Zona? zona;

  final int metros;
  final int metrosTecnicos;

  @override
  String toString() =>
      '$metros m ${zona?.abreviatura ?? "sin zona"}'
      '${metrosTecnicos > 0 ? " ($metrosTecnicos téc.)" : ""}';
}

class Serie {
  /// **No es `const` a propósito.** La invariante S1 —los tramos suman la
  /// distancia— tiene que comprobarse al construir, y un `assert` desaparece al
  /// compilar en release. Ahí es donde una serie mal formada haría que `metros`
  /// mintiera de verdad, así que el cuerpo del constructor lanza.
  Serie({
    this.repeticiones = 1,
    required this.distancia,
    this.tiempoSalida,
    this.implementos = const <Implemento>[],
    this.modificadores = const <Modificador>[],
    this.ejercicio,
    this.estilo,
    this.bloqueTecnico,
    this.zona,
    this.respiracionCada,
    this.origen = OrigenDato.interpretado,
    this.camposCorregidos = const <String>{},
    this.textoOriginal = '',
    this.tramos = const <Tramo>[],
  }) {
    if (tramos.isEmpty) return;

    // **S2.** Un tramo único que cubre toda la distancia no es una compuesta:
    // `4x50 (50N)` es `4x50 N`. Guardarlo como compuesta obligaría a todo lector
    // a distinguir dos formas que significan lo mismo.
    if (tramos.length < 2) {
      throw ArgumentError(
        'una serie con un solo tramo es la forma simple: '
        'escríbela sin tramos',
      );
    }

    // **S1, la invariante en la que descansa la feature entera.** Si se puede
    // romper, `metros` miente: la cabecera dice una distancia y los tramos
    // nadan otra.
    //
    // **El patrón embaldosa la distancia; no la parte.** Esto lo dictó su
    // corpus el 2026-12-09, no el diseño: `400 AL (75 Estilo − 25 UW)` son 400
    // metros repitiendo 75+25 cuatro veces —400 = 4×100 exacto—, mientras que
    // en `4x50 (25A3 + 25A1)` el patrón cabe una sola vez. Exigir que los
    // tramos sumaran la distancia habría rechazado una línea suya de verdad.
    final suma = tramos.fold(0, (total, tramo) => total + tramo.distancia);
    if (suma > distancia || distancia % suma != 0) {
      throw ArgumentError(
        'los tramos suman $suma m y no caben un número entero de veces '
        'en los $distancia m de la repetición',
      );
    }
  }

  final int repeticiones;
  final int distancia;
  final Duration? tiempoSalida;
  final List<Implemento> implementos;
  final List<Modificador> modificadores;

  /// Nulo cuando la serie es nado completo sin ejercicio técnico.
  final Ejercicio? ejercicio;

  final Estilo? estilo;

  /// Etiqueta de bloque tecnico (`TEC L`, `TEC E`, ...). Valida solo como
  /// etiqueta de un bloque compuesto por ejercicios de la Biblioteca, nunca
  /// como nombre de un nado completo (seccion 8).
  final Estilo? bloqueTecnico;

  /// La asigna el entrenador. El analizador no la adivina (FR-011).
  final Zona? zona;

  /// Número de brazadas entre respiraciones, de `Hyp n`.
  final int? respiracionCada;

  final OrigenDato origen;

  /// Campos que el entrenador corrigió a mano. Una reinterpretación no los
  /// toca.
  final Set<String> camposCorregidos;

  final String textoOriginal;

  /// Los tramos de cada repetición, en el orden en que se nadan.
  ///
  /// Vacío **es** la serie homogénea que la app tiene desde la feature 001, y
  /// no cambia nada en ningún sitio. Nunca tiene longitud 1 (S2) y, si no está
  /// vacío, sus distancias suman [distancia] exactamente (S1).
  final List<Tramo> tramos;

  bool get esCompuesta => tramos.isNotEmpty;

  /// Cuántas veces cabe el patrón de tramos dentro de una repetición.
  ///
  /// Uno en sus tres líneas de transferencia; cuatro en
  /// `400 AL (75 Estilo − 25 UW)`. Cero tramos, cero ciclos.
  int get ciclosPorRepeticion {
    if (tramos.isEmpty) return 0;
    final suma = tramos.fold(0, (total, tramo) => total + tramo.distancia);
    return distancia ~/ suma;
  }

  /// Metros de la serie: repeticiones por distancia.
  ///
  /// **No cambia con los tramos** (S3). Los tramos reparten este número; nunca
  /// le suman.
  int get metros => repeticiones * distancia;

  /// Lo que esta serie aporta a cada zona, y cuánto de ello es técnico.
  ///
  /// Sin tramos devuelve una sola entrada, que es exactamente lo que la app
  /// hacía antes, dicho por el camino nuevo. Con tramos, una por tramo: un
  /// tramo sin zona propia cae en la zona de la serie (FR-005).
  List<AporteDeZona> get repartoPorZona {
    if (tramos.isEmpty) {
      return List.unmodifiable([
        AporteDeZona(
          zona: zona,
          metros: metros,
          metrosTecnicos: esTecnica ? metros : 0,
        ),
      ]);
    }

    final ciclos = ciclosPorRepeticion;

    return List.unmodifiable([
      for (final tramo in tramos)
        AporteDeZona(
          zona: tramo.zona ?? zona,
          metros: repeticiones * ciclos * tramo.distancia,
          metrosTecnicos: tramo.esTecnica
              ? repeticiones * ciclos * tramo.distancia
              : 0,
        ),
    ]);
  }

  /// Alimenta el porcentaje de trabajo técnico: cuenta como técnica toda serie
  /// que referencia un ejercicio de la Biblioteca, no el nado completo de
  /// estilo (definición de la sección 12).
  ///
  /// Con tramos cuenta también el tramo que nombra un ejercicio, porque la
  /// pantalla usa esto como etiqueta. **El porcentaje no sale de aquí**: sale
  /// de [repartoPorZona], que sabe cuántos metros son técnicos y cuántos no
  /// (FR-013).
  bool get esTecnica =>
      ejercicio != null ||
      bloqueTecnico != null ||
      tramos.any((tramo) => tramo.esTecnica);

  Serie copiarCon({
    int? repeticiones,
    int? distancia,
    Duration? tiempoSalida,
    List<Implemento>? implementos,
    List<Modificador>? modificadores,
    Ejercicio? ejercicio,
    Estilo? estilo,
    Estilo? bloqueTecnico,
    Zona? zona,
    int? respiracionCada,
    OrigenDato? origen,
    Set<String>? camposCorregidos,
    String? textoOriginal,
    List<Tramo>? tramos,
  }) {
    return Serie(
      repeticiones: repeticiones ?? this.repeticiones,
      distancia: distancia ?? this.distancia,
      tiempoSalida: tiempoSalida ?? this.tiempoSalida,
      implementos: implementos ?? this.implementos,
      modificadores: modificadores ?? this.modificadores,
      ejercicio: ejercicio ?? this.ejercicio,
      estilo: estilo ?? this.estilo,
      bloqueTecnico: bloqueTecnico ?? this.bloqueTecnico,
      zona: zona ?? this.zona,
      respiracionCada: respiracionCada ?? this.respiracionCada,
      origen: origen ?? this.origen,
      camposCorregidos: camposCorregidos ?? this.camposCorregidos,
      textoOriginal: textoOriginal ?? this.textoOriginal,
      tramos: tramos ?? this.tramos,
    );
  }

  /// Aplica una corrección manual sobre un campo, dejándolo protegido frente a
  /// futuras reinterpretaciones.
  Serie corregir(String campo, {int? valorEntero, Zona? zona, Estilo? estilo}) {
    final protegidos = <String>{...camposCorregidos, campo};
    return copiarCon(
      repeticiones: campo == 'repeticiones' ? valorEntero : null,
      distancia: campo == 'distancia' ? valorEntero : null,
      zona: campo == 'zona' ? zona : null,
      estilo: campo == 'estilo' ? estilo : null,
      origen: OrigenDato.corregidoAMano,
      camposCorregidos: protegidos,
    );
  }

  bool estaProtegido(String campo) => camposCorregidos.contains(campo);

  @override
  String toString() =>
      '${repeticiones}x$distancia${estilo != null ? ' ${estilo!.nombre}' : ''}'
      '${ejercicio != null ? ' ${ejercicio!.nombreParaPlan}' : ''}'
      ' = $metros m';
}
