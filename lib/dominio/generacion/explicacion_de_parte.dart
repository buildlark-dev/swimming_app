/// Qué es cada parte de la sesión, en español, para quien nunca ha tenido
/// entrenador.
///
/// ## Por qué hace falta
///
/// Una sesión se entrega como notación —`7x25 FLECHA (Libre) (A1)`— y nada
/// más. Eso es una instrucción perfecta para quien ya sabe leerla, y es ruido
/// para una desconocida que instaló la app ayer. El entrenador lo dijo así:
/// *«que explique detalladamente tocando un botón para cada parte de la
/// sesión»*.
///
/// ## Lo que puede decir, y lo que no
///
/// Cada frase sale de algo que el motor **calculó**: la zona, el ejercicio tal
/// como la Biblioteca lo nombra, la fase, el componente acentuado. Ni una sola
/// afirma nada sobre ella. El motor no la ha visto nadar, y la feature 013
/// construyó un mes entero sobre decir eso en voz alta: *«no está hecho para
/// ti en particular: nadie te ha visto nadar todavía»*. Una explicación que le
/// dijera «te falta agarre» sería criterio del entrenador, delegado en una
/// plantilla.
///
/// Y cuando no se puede explicar algo, **se dice que no se puede**. Un párrafo
/// genérico es peor que el silencio: se lee como información.
///
/// ## Derivada, nunca guardada
///
/// Se compone al leer, de una parte que ya está en el dispositivo. Un mes de
/// prueba es inmutable —nace publicado y no se reescribe— así que guardar
/// explicaciones habría sido una migración sobre documentos que no se tocan, o
/// meses que nunca las tendrían. Como efecto: una explicación puede mejorar
/// para un mes compuesto hace meses sin que ese mes cambie. El mes es el
/// mismo; lo que sabemos decir de él es mejor.
///
/// Y por lo mismo se lee sin conexión, por construcción y no por caché.
library;

import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

class ExplicacionDeParte {
  const ExplicacionDeParte({
    this.paraQueEs = '',
    this.porQueEstaEsaSerie = const <String>[],
    this.comoSeSiente,
    this.noSePudoExplicar,
  });

  /// Para qué es esta parte.
  final String paraQueEs;

  /// Una línea por serie: por qué está ahí.
  final List<String> porQueEstaEsaSerie;

  /// Cómo se siente cuando se hace bien, de la banda de RPE publicada de la
  /// zona más dura de la parte.
  final String? comoSeSiente;

  /// Por qué no se pudo explicar, cuando no se pudo. **Con esto puesto, lo
  /// demás está vacío**: no hay media explicación.
  final String? noSePudoExplicar;

  bool get seExplica => noSePudoExplicar == null;
}

/// Explica una parte de la sesión.
ExplicacionDeParte explicarLaParte({
  required Parte parte,
  FaseAtr? fase,
  String componenteAcentuado = '',
}) {
  if (parte.series.isEmpty) {
    return const ExplicacionDeParte(
      noSePudoExplicar:
          'Esta parte no tiene series, así que no hay nada que explicar.',
    );
  }

  // Las zonas que la parte toca de verdad, tramo a tramo: en
  // `4x50 (25A3 + 25A1)` la parte trabaja A3 **y** A1, y la explicación tenía
  // que nombrar las dos o la nadadora leería una sesión que no es la suya.
  final zonas = <Zona>{
    for (final serie in parte.series)
      for (final aporte in serie.repartoPorZona)
        if (aporte.zona != null) aporte.zona!,
  };

  // **Una compuesta se explica por sus tramos.** El ejercicio y la zona de una
  // transferencia viven dentro, así que preguntarle a la serie devolvía dos
  // nulos y la línea se perdía: la nadadora veía `2×50 (25 DELFINEO A1 + 25N)`
  // sin una palabra de para qué sirve el delfineo.
  final porQue = <String>[];
  for (final serie in parte.series) {
    if (serie.tramos.isEmpty) {
      final linea = _porQueEstaSerie(serie.ejercicio, serie.zona);
      if (linea != null) porQue.add(linea);
      continue;
    }
    for (final tramo in serie.tramos) {
      final linea = _porQueEstaSerie(tramo.ejercicio, tramo.zona);
      if (linea != null && !porQue.contains(linea)) porQue.add(linea);
    }
  }

  return ExplicacionDeParte(
    paraQueEs: _paraQueEs(parte.tipo, fase, componenteAcentuado),
    porQueEstaEsaSerie: List.unmodifiable(porQue),
    comoSeSiente: _comoSeSiente(zonas),
  );
}

/// Para qué es la parte, de la sección 14 de la metodología.
///
/// La estructura 40/50/10 no es un reparto arbitrario: cada parte hace algo.
/// Lo que aquí se añade es el componente acentuado de la semana, que es lo que
/// el entrenador eligió, y la fase, que es dónde está el plan.
String _paraQueEs(TipoParte tipo, FaseAtr? fase, String componente) {
  final base = switch (tipo) {
    TipoParte.inicial =>
      'Entrar en calor y trabajar la técnica mientras estás fresca. Es la '
          'parte donde los gestos se pueden corregir, porque todavía no hay '
          'fatiga que los tape.',
    TipoParte.central =>
      'El trabajo de la sesión. Lo que se busca aquí es lo que hace que la '
          'semana sirva para algo.',
    TipoParte.cierre =>
      'Bajar pulsaciones y soltar. Nadar suave después del esfuerzo es parte '
          'del entrenamiento, no el final del entrenamiento.',
  };

  final acento = componente.trim();
  final deLaSemana = acento.isEmpty ? '' : ' Esta semana se acentúa: $acento.';
  final deLaFase = fase == null ? '' : ' Fase ${fase.nombre}.';

  return '$base$deLaSemana$deLaFase';
}

/// Por qué está esa serie: lo que la Biblioteca dice del ejercicio, o lo que
/// la zona busca.
///
/// **El nombre del ejercicio se reproduce exacto**, sin abreviar, reescribir
/// ni corregir. Es FR-004 de la feature 002 y sigue en pie: lo que él escribió
/// es lo que ella lee.
String? _porQueEstaSerie(Ejercicio? ejercicio, Zona? zona) {
  if (ejercicio != null) {
    final corrige = ejercicio.errorQueCorrige.trim();
    return corrige.isEmpty
        ? '${ejercicio.nombre}: ${ejercicio.descripcion}'
        : '${ejercicio.nombre}: ${ejercicio.descripcion} '
              'Trabaja sobre: $corrige.';
  }

  if (zona == null) return null;

  return '${zona.abreviatura} — ${zona.nombre}. ${zona.descripcion}.';
}

/// Cómo se siente, de la banda de RPE publicada de la zona más dura.
///
/// **Es lo programado, no lo percibido.** El principio VIII prohíbe mezclar
/// los dos en un mismo número, y esto no lo hace: dice qué esfuerzo pide la
/// zona, no qué esfuerzo sintió ella. Lo que ella sintió se lo pregunta el
/// formulario, aparte.
String? _comoSeSiente(Set<Zona> zonas) {
  if (zonas.isEmpty) return null;

  var masDura = Zona.a1;
  for (final zona in ordenDeZonas) {
    if (zonas.contains(zona)) masDura = zona;
  }

  return 'Si lo estás haciendo bien, el esfuerzo va de '
      '${masDura.rpeMinimo} a ${masDura.rpeMaximo} sobre 10: '
      '${masDura.descripcion.toLowerCase()}.';
}
