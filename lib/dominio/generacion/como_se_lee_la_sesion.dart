/// Cómo se lee una sesión: su descripción y su esfuerzo previsto, **derivados
/// de lo que la sesión contiene**.
///
/// ## Por qué existe este archivo
///
/// La descripción salía de `_zonaDominante`, que contesta cuál es la banda con
/// más metros. Esa es una pregunta de verdad con una respuesta de verdad, y se
/// estaba usando para contestar otra: *qué es esta sesión*.
///
/// La banda con más metros es casi siempre A1, porque A1 es la mayor parte de
/// cualquier fase. Así que una sesión con 1 500 m de A1 y 100 m de Máx se
/// describía como «Técnica y drills a muy baja intensidad; recuperación». La
/// cuenta era correcta y la frase era falsa, y el entrenador la leyó en su mes
/// de prueba con `25 Nado Libre (Máx)` tres líneas más abajo.
///
/// **Lo que cambia lo que ella tiene que hacer es la banda más dura, no la más
/// larga.** Cien metros a Máx convierten la sesión en otra cosa; mil metros de
/// A1 no cambian nada de lo que ya sabía.
///
/// Lo mismo vale para el esfuerzo previsto: salía de la misma función, así que
/// prometía un RPE que la sesión no pedía.
///
/// Pura y total: solo mira las series.
library;

import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Lo que se puede afirmar de una sesión leyéndola.
class LecturaDeLaSesion {
  const LecturaDeLaSesion({
    required this.descripcion,
    required this.rpePrevisto,
    required this.masDura,
    required this.masSuave,
  });

  /// La línea que ella lee encima de su sesión.
  final String descripcion;

  /// El esfuerzo previsto, de la banda más dura que la sesión contiene.
  final int rpePrevisto;

  final Zona masDura;
  final Zona masSuave;

  /// Si la sesión trabaja una sola banda.
  bool get esDeUnaSolaBanda => masDura == masSuave;
}

/// Lee la sesión y dice qué es.
///
/// [fase] solo se añade al final de la frase: es un hecho del plan y no una
/// característica derivada del contenido. **Nunca decide la intensidad que se
/// afirma**, que es justo lo que hacía antes por la vía de la zona dominante.
LecturaDeLaSesion comoSeLeeLaSesion(Sesion sesion, {FaseAtr? fase}) {
  // **El reparto, no `serie.zona`.** Esta es la sexta vez en el proyecto que una
  // feature añade una segunda fuente y un lector que solo conocía la primera se
  // queda atrás, y aquí la consecuencia era concreta: una repetición compuesta
  // no tiene zona de serie, así que sus metros no contaban para la frase que
  // describe la sesión. Una sesión cuyo único A3 estuviera dentro de una
  // compuesta se habría descrito como si no tuviera A3 ninguno.
  //
  // Lo encontró terminar la T027 de verdad: escribir en cada lector por qué se
  // queda es lo que obliga a mirarlo.
  final metros = <Zona, int>{};
  for (final parte in sesion.partes) {
    for (final serie in parte.series) {
      for (final aporte in serie.repartoPorZona) {
        final zona = aporte.zona;
        if (zona == null) continue;
        metros[zona] = (metros[zona] ?? 0) + aporte.metros;
      }
    }
  }

  final presentes = [
    for (final zona in ordenDeZonas)
      if ((metros[zona] ?? 0) > 0) zona,
  ];

  // Una sesión sin ninguna zona asignada no se describe por su intensidad: se
  // dice que no se sabe. Inventarle una banda sería la misma clase de mentira
  // con otra cara.
  if (presentes.isEmpty) {
    return LecturaDeLaSesion(
      descripcion: _conLaFase('Sin zonas asignadas', fase),
      rpePrevisto: Zona.a1.rpeMinimo,
      masDura: Zona.a1,
      masSuave: Zona.a1,
    );
  }

  final masSuave = presentes.first;
  final masDura = presentes.last;

  final frase = masDura == masSuave
      ? masDura.descripcion
      : '${masDura.descripcion} · '
            'de ${masSuave.abreviatura} a ${masDura.abreviatura}';

  return LecturaDeLaSesion(
    descripcion: _conLaFase(frase, fase),
    // **De la banda más dura.** Un RPE medio entre lo que más metros tiene y
    // lo que más cuesta describiría un esfuerzo que nadie hace.
    rpePrevisto: ((masDura.rpeMinimo + masDura.rpeMaximo) / 2).round(),
    masDura: masDura,
    masSuave: masSuave,
  );
}

String _conLaFase(String frase, FaseAtr? fase) =>
    fase == null ? frase : '$frase · Fase ${fase.nombre}';
