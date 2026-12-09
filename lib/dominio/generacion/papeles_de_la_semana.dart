/// Qué es cada sesión de la semana. **Lo que faltaba, y su ausencia es por qué
/// las sesiones salían todas iguales.**
///
/// El motor repartía el objetivo de la fase dentro de cada sesión, así que las
/// tres sesiones de una semana de Precompetitivo salían con el mismo reparto y
/// una de «técnica a muy baja intensidad» acababa con series a Máx. Una semana
/// de verdad no es eso: unas sesiones son A1-A2 puras y otra carga el trabajo
/// duro, y es **la semana** la que suma el reparto.
///
/// Las cuatro semanas de Acumulación del entrenador, de su propio macrociclo:
/// A1-A2, A2, A2, y A2 con un toque de A3 **en una sola sesión de la cuarta**.
/// Ni un metro de AT ni de Máx en ninguna. Eso es lo que esto produce.
///
/// ## Tres caracteres y no cuatro
///
/// Había un cuarto previsto, `recuperacion`, y se quitó antes de escribirlo:
/// nada lo asignaba. Un identificador para algo que no existe es el concepto
/// muerto que este proyecto ya retiró una vez con `BotonSecundario` en la 005.
/// Cuando la metodología diga cuándo una sesión es de recuperación, entra con
/// quien la asigne.
///
/// Pura y total: ni reloj, ni azar, ni red.
library;

import 'package:natacion_app/dominio/generacion/objetivo_del_microciclo.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Para qué es una sesión dentro de su semana.
enum CaracterDeSesion {
  /// Base aeróbica y técnica. **Ni AT ni Máx**, y esa es la invariante que
  /// hace imposible reproducir el hallazgo 6.
  tecnicaYBase('Técnica y base aeróbica'),

  /// Lleva el trabajo de umbral de la semana.
  carga('Carga'),

  /// Lleva el trabajo de calidad: velocidad o máxima intensidad.
  calidad('Calidad');

  const CaracterDeSesion(this.nombre);

  final String nombre;

  /// Si este carácter admite trabajo por encima de A3.
  bool get admiteIntensidadAlta => this != CaracterDeSesion.tecnicaYBase;
}

/// El papel de una sesión: sus metros, su reparto y para qué es.
class PapelDeSesion {
  const PapelDeSesion({
    required this.indice,
    required this.metros,
    required this.metrosPorZona,
    required this.caracter,
  });

  /// Posición en su microciclo, desde 0. El motor pone la sesión *i* en el día
  /// *i*, así que esto es también su día.
  final int indice;

  final int metros;
  final Map<Zona, int> metrosPorZona;
  final CaracterDeSesion caracter;

  /// Las bandas que esta sesión contiene de verdad.
  Set<Zona> get bandas => {
    for (final zona in ordenDeZonas)
      if ((metrosPorZona[zona] ?? 0) > 0) zona,
  };
}

sealed class ResultadoDeLosPapeles {
  const ResultadoDeLosPapeles();
}

class PapelesRepartidos extends ResultadoDeLosPapeles {
  const PapelesRepartidos(this.papeles);

  final List<PapelDeSesion> papeles;
}

class NoSePudoRepartir extends ResultadoDeLosPapeles {
  const NoSePudoRepartir(this.impedimento);

  final Impedimento impedimento;
}

/// Las bandas que una sesión de técnica y base nunca puede contener.
///
/// A3 sí: el entrenador lo mete en la última sesión de su cuarta semana sin
/// dejar de llamarla técnica y base. AT y Máx no, en ninguna.
const Set<Zona> bandasQueNoVanEnBase = {
  Zona.at,
  Zona.resistenciaIntensiva,
  Zona.velocidad,
  Zona.explosivo,
};

/// Reparte el objetivo de la semana entre sus sesiones.
///
/// **El volumen no flexiona** (nivel 3 de la escala de precedencia): los metros
/// de los papeles suman exactamente los de la semana. La distribución sí tiene
/// tolerancia, y es donde se absorbe la cuantización a la piscina.
ResultadoDeLosPapeles papelesDeLaSemana({
  required ObjetivoDelMicrociclo objetivo,
  required int sesiones,
  required int longitudPiscina,
}) {
  if (sesiones <= 0) {
    return const NoSePudoRepartir(
      Impedimento(
        tipo: TipoImpedimento.frecuenciaImposible,
        campo: 'sesiones',
        explicacion: 'Una semana sin sesiones no tiene nada que repartir.',
      ),
    );
  }

  final porSesion = objetivo.volumenPorSesion;
  if (porSesion <= 0) {
    return const NoSePudoRepartir(
      Impedimento(
        tipo: TipoImpedimento.duracionInsuficiente,
        campo: 'volumenPorSesion',
        explicacion: 'La semana no tiene volumen que repartir.',
      ),
    );
  }

  final total = porSesion * sesiones;
  final unidades = aUnidades(total, longitudPiscina);

  // Los metros de la semana por zona, del objetivo de la semana.
  final deLaSemana = repartirZonas(
    unidades: unidades,
    porcentajes: objetivo.porcentajesPorZona,
  );

  // Lo duro se concentra; lo blando se reparte. Esa es toda la idea.
  final duras = [
    for (final zona in ordenDeZonas)
      if (zona != Zona.a1 && zona != Zona.a2 && (deLaSemana[zona] ?? 0) > 0)
        zona,
  ];

  final unidadesDuras = duras.fold(
    0,
    (suma, zona) => suma + (deLaSemana[zona] ?? 0),
  );

  final unidadesPorSesion = aUnidades(porSesion, longitudPiscina);

  // **Cuántas sesiones hacen falta para lo duro, y ni una más.** Con cero,
  // ninguna: la semana entera es técnica y base, que es lo que son tres de
  // cada cuatro semanas de su Acumulación.
  final conDureza = unidadesDuras == 0
      ? 0
      : ((unidadesDuras + unidadesPorSesion - 1) ~/ unidadesPorSesion).clamp(
          1,
          sesiones,
        );

  // **Lo duro va al final de la semana**, que es donde él lo pone: su A3 cae
  // en la última sesión del microciclo. Y así la regla de la sección 4 —no
  // poner fatiga metabólica alta antes de un trabajo de calidad— se cumple a
  // lo largo de la semana y no solo dentro de la sesión.
  final primeraDura = sesiones - conDureza;

  final papeles = <PapelDeSesion>[];
  final durasRepartidas = <Zona, int>{for (final zona in duras) zona: 0};

  for (var i = 0; i < sesiones; i++) {
    final esDura = i >= primeraDura;
    final metrosPorZona = <Zona, int>{for (final zona in ordenDeZonas) zona: 0};

    var unidadesPuestas = 0;

    if (esDura) {
      // Las bandas duras, repartidas entre las sesiones que las llevan.
      final cuantasQuedan = sesiones - i;
      for (final zona in duras) {
        final pendiente = (deLaSemana[zona] ?? 0) - durasRepartidas[zona]!;
        if (pendiente <= 0) continue;

        final toca = (pendiente / cuantasQuedan).ceil().clamp(
          0,
          unidadesPorSesion - unidadesPuestas,
        );
        if (toca <= 0) continue;

        metrosPorZona[zona] = aMetros(toca, longitudPiscina);
        durasRepartidas[zona] = durasRepartidas[zona]! + toca;
        unidadesPuestas += toca;
      }
    }

    // Lo que falte de esta sesión, en A1 y A2, en la proporción de la semana.
    final blandas = <Zona, int>{
      Zona.a1: objetivo.porcentajesPorZona[Zona.a1] ?? 0,
      Zona.a2: objetivo.porcentajesPorZona[Zona.a2] ?? 0,
    };
    final sumaBlandas = blandas.values.fold(0, (a, b) => a + b);
    final resto = unidadesPorSesion - unidadesPuestas;

    if (resto > 0) {
      if (sumaBlandas == 0) {
        metrosPorZona[Zona.a1] =
            (metrosPorZona[Zona.a1] ?? 0) + aMetros(resto, longitudPiscina);
      } else {
        final repartido = repartirPorRestoMayor(
          unidades: resto,
          porcentajes: {
            for (final entrada in blandas.entries)
              entrada.key.name: entrada.value,
          },
          orden: [Zona.a1.name, Zona.a2.name],
        );
        for (final zona in [Zona.a1, Zona.a2]) {
          metrosPorZona[zona] =
              (metrosPorZona[zona] ?? 0) +
              aMetros(repartido[zona.name] ?? 0, longitudPiscina);
        }
      }
    }

    papeles.add(
      PapelDeSesion(
        indice: i,
        metros: porSesion,
        metrosPorZona: metrosPorZona,
        caracter: _caracterDe(metrosPorZona),
      ),
    );
  }

  return PapelesRepartidos(List.unmodifiable(papeles));
}

/// El carácter sale de lo que la sesión **contiene**, no de lo que se quería
/// que fuera. Es la misma regla que la descripción: lo que se afirma de una
/// sesión se deriva de sus series.
CaracterDeSesion _caracterDe(Map<Zona, int> metrosPorZona) {
  var masDura = Zona.a1;
  for (final zona in ordenDeZonas) {
    if ((metrosPorZona[zona] ?? 0) > 0) masDura = zona;
  }

  return switch (masDura) {
    Zona.a1 || Zona.a2 || Zona.a3 => CaracterDeSesion.tecnicaYBase,
    Zona.at => CaracterDeSesion.carga,
    _ => CaracterDeSesion.calidad,
  };
}
