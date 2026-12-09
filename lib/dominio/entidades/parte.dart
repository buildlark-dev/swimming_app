/// Parte de una sesión: inicial, central o final.
///
/// Guarda el texto tal como lo escribió el entrenador y las series que el
/// analizador extrajo de él. **Todo cálculo usa las series** (FR-037); el texto
/// original se conserva solo como referencia, para que el entrenador detecte
/// una interpretación equivocada.
library;

import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

/// Por qué un trozo de texto no se pudo interpretar.
enum MotivoPendiente {
  terminoDesconocido('Término desconocido'),
  estructuraNoReconocida('Estructura no reconocida'),
  ejercicioFueraDeBiblioteca('Ejercicio fuera de la Biblioteca Oficial'),
  ambiguo('Ejercicio ambiguo: falta indicar el estilo'),
  nomenclaturaProhibida('Nomenclatura de nado no admitida');

  const MotivoPendiente(this.descripcion);

  final String descripcion;
}

/// Trozo de texto que el analizador no supo interpretar, con su posición
/// exacta dentro del original para poder resaltarlo.
class FragmentoPendiente {
  const FragmentoPendiente({
    required this.texto,
    required this.posicionInicio,
    required this.posicionFin,
    required this.motivo,
    this.detalle = '',
  });

  final String texto;
  final int posicionInicio;
  final int posicionFin;
  final MotivoPendiente motivo;

  /// Información adicional para el aviso, sin sugerir correcciones.
  final String detalle;

  @override
  String toString() =>
      '"$texto" [$posicionInicio-$posicionFin]: ${motivo.descripcion}'
      '${detalle.isEmpty ? '' : ' ($detalle)'}';
}

class Parte {
  const Parte({
    required this.tipo,
    this.textoOriginal = '',
    this.series = const <Serie>[],
    this.fragmentosPendientes = const <FragmentoPendiente>[],
  });

  final TipoParte tipo;
  final String textoOriginal;
  final List<Serie> series;
  final List<FragmentoPendiente> fragmentosPendientes;

  /// Metros de la parte: suma de los metros de sus series.
  int get metros => series.fold(0, (total, serie) => total + serie.metros);

  /// Metros de trabajo técnico dentro de la parte.
  ///
  /// Sale del desglose de cada serie y no de `esTecnica`, porque una serie
  /// compuesta puede ser técnica a medias: `6x50 L (25 ROZAR SUPERFICIE +
  /// 25N)` son 150 m técnicos y 150 m de nado, no 300 de una cosa (FR-013).
  int get metrosTecnicos => series.fold(
    0,
    (total, serie) =>
        total +
        serie.repartoPorZona.fold(
          0,
          (parcial, aporte) => parcial + aporte.metrosTecnicos,
        ),
  );

  bool get tienePendientes => fragmentosPendientes.isNotEmpty;

  Parte copiarCon({
    String? textoOriginal,
    List<Serie>? series,
    List<FragmentoPendiente>? fragmentosPendientes,
  }) {
    return Parte(
      tipo: tipo,
      textoOriginal: textoOriginal ?? this.textoOriginal,
      series: series ?? this.series,
      fragmentosPendientes: fragmentosPendientes ?? this.fragmentosPendientes,
    );
  }

  @override
  String toString() => '${tipo.nombre}: $metros m (${series.length} series)';
}

/// Resuelve la zona de cada tramo escrito `N` a la más suave que lleva la parte.
///
/// **El `N` no tiene zona propia: la hereda de su vecindad.** Él decidió el
/// 2026-12-09 que `N` significa nado completo en la zona más suave que lleva la
/// parte, y las dos mitades son a propósito: sin ejercicio, y al esfuerzo más
/// blando de esa parte, haga lo que haga la serie que tiene al lado (FR-007).
///
/// Por eso la resolución vive aquí y no en el analizador: **la zona más suave
/// es propiedad de la parte**, y el analizador lee línea a línea sin saber qué
/// hay en las otras. La decisión 4 de la investigación guardó la zona resuelta
/// dentro del tramo en vez de calcularla al contar, porque calcularla al contar
/// obligaría a la agregación, a la auditoría y a cada contador de la app a
/// cargar con el contexto de la parte para una sola clase de tramo.
///
/// **Y si la parte no lleva ninguna zona, el `N` se queda sin ella** (FR-007b).
/// La zona la asigna el entrenador: inventarle una a estos metros los sacaría
/// de la cuenta de metros sin asignar, que es justo donde la auditoría tiene
/// que verlos.
List<Serie> conLaZonaDeLosN(List<Serie> series) {
  // Las zonas que la parte lleva de verdad, sin contar los `N` que son lo que
  // se está resolviendo.
  Zona? laMasSuave;
  void anotar(Zona? zona) {
    if (zona == null) return;
    if (laMasSuave == null || zona.index < laMasSuave!.index) laMasSuave = zona;
  }

  for (final serie in series) {
    if (serie.tramos.isEmpty) {
      anotar(serie.zona);
      continue;
    }
    anotar(serie.zona);
    for (final tramo in serie.tramos) {
      if (tramo.esNormal) continue;
      anotar(tramo.zona);
    }
  }

  if (laMasSuave == null) return series;

  return [
    for (final serie in series)
      if (!serie.tramos.any((t) => t.esNormal && t.zona == null))
        serie
      else
        serie.copiarCon(
          tramos: [
            for (final tramo in serie.tramos)
              if (tramo.esNormal && tramo.zona == null)
                tramo.copiarCon(zona: laMasSuave)
              else
                tramo,
          ],
        ),
  ];
}
