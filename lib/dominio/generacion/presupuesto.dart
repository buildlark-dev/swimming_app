/// Reparto descendente del microciclo: volumen, zonas, técnica y estilos.
///
/// Decisión D1 de `research.md`. El cumplimiento sale del reparto, no de
/// comprobar al final y volver a intentarlo.
library;

import 'package:natacion_app/dominio/generacion/objetivo_del_microciclo.dart';
import 'package:natacion_app/dominio/generacion/papeles_de_la_semana.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/componentes.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

class Presupuesto {
  const Presupuesto({
    required this.volumenTotal,
    required this.volumenPorSesion,
    required this.unidad,
    required this.sesiones,
    required this.metrosPorZona,
    required this.metrosTecnicos,
    required this.metrosPorEstilo,
    required this.metrosPorSesion,
    required this.porcentajesPorZona,
    required this.papeles,
  });

  final int volumenTotal;
  final int volumenPorSesion;

  /// Longitud de piscina: la unidad de reparto.
  final int unidad;

  final int sesiones;

  final Map<Zona, int> metrosPorZona;
  final int metrosTecnicos;
  final Map<Estilo, int> metrosPorEstilo;
  final List<int> metrosPorSesion;

  /// Porcentajes por zona que **la semana** persigue.
  ///
  /// Decían «guardados para repartir cada sesión con la misma distribución», y
  /// ahí estaba el hallazgo 6 escrito como una intención: repartirlo dentro de
  /// cada sesión hacía las tres sesiones idénticas y metía Máx en una sesión
  /// de técnica. El reparto es de la semana; quién lleva qué dentro de ella lo
  /// decide `papelesDeLaSemana`.
  final Map<Zona, int> porcentajesPorZona;

  /// El papel de cada sesión de la semana, en orden de calendario.
  final List<PapelDeSesion> papeles;

  double get porcentajeTecnico =>
      volumenTotal == 0 ? 0 : (metrosTecnicos * 100) / volumenTotal;

  double porcentajeDe(Zona zona) =>
      volumenTotal == 0 ? 0 : ((metrosPorZona[zona] ?? 0) * 100) / volumenTotal;

  double porcentajeDeEstilo(Estilo estilo) => volumenTotal == 0
      ? 0
      : ((metrosPorEstilo[estilo] ?? 0) * 100) / volumenTotal;

  /// Metros por zona de una sesión concreta, **según su papel en la semana**.
  ///
  /// Aquí vivía el hallazgo 6. Esto repartía el objetivo de la fase dentro de
  /// cada sesión con el mismo porcentaje, y su propio comentario lo decía:
  /// «para poder repartir cada sesión con la misma distribución». De ahí
  /// salían las dos cosas que el entrenador encontró en la PWA: las sesiones
  /// de la semana todas iguales, y una sesión descrita como «técnica a muy
  /// baja intensidad» con series a Máx dentro.
  ///
  /// Ahora cada sesión tiene un papel y el reparto es de la semana. El volumen
  /// de cada sesión sigue saliendo exacto —restricción dura, nivel 3— y la
  /// distribución queda dentro de la tolerancia del nivel 5.
  Map<Zona, int> zonasDeSesion(int indiceSesion) =>
      papeles[indiceSesion].metrosPorZona;
}

/// Lo que sale de presupuestar: el presupuesto, o por qué no se pudo.
sealed class ResultadoDelPresupuesto {
  const ResultadoDelPresupuesto();
}

class PresupuestoListo extends ResultadoDelPresupuesto {
  const PresupuestoListo(this.presupuesto);

  final Presupuesto presupuesto;
}

class NoSePudoPresupuestar extends ResultadoDelPresupuesto {
  const NoSePudoPresupuestar(this.impedimentos);

  final List<Impedimento> impedimentos;
}

/// Calcula el presupuesto completo de un microciclo.
///
/// El orden es el de la decisión D1: volumen, zonas, técnica, estilos y
/// finalmente el reparto entre sesiones.
///
/// **Puede negarse desde la feature 014**: el objetivo de una semana depende
/// de dónde cae en su mesociclo, y un escalón que saca el volumen del rango de
/// la categoría es un impedimento y no un recorte.
ResultadoDelPresupuesto calcularPresupuesto(PeticionGeneracion peticion) {
  final categoria = peticion.categoria;
  final unidad = peticion.longitudPiscina;
  final sesiones = categoria.sesionesPorSemana;
  final fase = peticion.faseAtr;

  // 1. El objetivo de **esta semana**: cuánto volumen y hasta qué banda,
  //    según dónde cae en su mesociclo. Sin posición declarada es el reparto
  //    de la fase y el punto medio del rango, que es lo de siempre.
  final resultado = objetivoDelMicrociclo(
    categoria: categoria,
    fase: fase,
    longitudPiscina: unidad,
    semana: peticion.semanaDelMesociclo,
    deCuantas: peticion.semanasDelMesociclo,
  );

  if (resultado is NoSePudoFijarElObjetivo) {
    return NoSePudoPresupuestar([resultado.impedimento]);
  }

  final objetivo = (resultado as ObjetivoListo).objetivo;
  final volumenPorSesion = objetivo.volumenPorSesion;

  final volumenTotal = volumenPorSesion * sesiones;
  final unidadesTotales = aUnidades(volumenTotal, unidad);

  // 2. Reparto por zonas de la semana, del objetivo.
  final metrosPorZona = <Zona, int>{};
  final unidadesPorZona = repartirZonas(
    unidades: unidadesTotales,
    porcentajes: objetivo.porcentajesPorZona,
  );
  for (final entrada in unidadesPorZona.entries) {
    metrosPorZona[entrada.key] = aMetros(entrada.value, unidad);
  }

  // 2b. **Y el papel de cada sesión dentro de la semana** (feature 014). Es
  //     lo que hace que no salgan todas iguales.
  final repartoDePapeles = papelesDeLaSemana(
    objetivo: objetivo,
    sesiones: sesiones,
    longitudPiscina: unidad,
  );

  if (repartoDePapeles is NoSePudoRepartir) {
    return NoSePudoPresupuestar([repartoDePapeles.impedimento]);
  }

  final papeles = (repartoDePapeles as PapelesRepartidos).papeles;

  // 3. Presupuesto técnico. Con fase ATR manda la fase. **Sin ella manda el
  //    componente acentuado** (hallazgo 7): aquí había un 50 fijo, y por eso
  //    las tres propuestas del mes de demostración de Iniciación y
  //    Tecnificación salían el mismo mes serie por serie — el componente solo
  //    llegaba al generador como nombre del microciclo.
  //
  //    Las cifras son suyas, del 2026-12-12, y viven en `componentes.dart`:
  //    de las tres cosas que una fase declara —modelo, reparto y porcentaje
  //    técnico— eligió que el componente moviera **solo el porcentaje**. El
  //    reparto de Acumulación se queda igual en los tres, que es el que la
  //    literatura ancla para quien empieza.
  //
  //    Lo que no nombra la metodología no mueve nada: `porcentajeTecnicoDe`
  //    devuelve el de Acumulación, que es el 50 que había aquí.
  final porcentajeTecnico =
      fase?.porcentajeTecnico ??
      porcentajeTecnicoDe(peticion.componenteAcentuado);
  final metrosTecnicos = aMetros(
    (aUnidades(volumenTotal, unidad) * porcentajeTecnico / 100).round(),
    unidad,
  );

  // 4. Reparto por estilos según la priorización del estilo objetivo.
  final metrosPorEstilo = _repartirEstilos(
    peticion.estiloObjetivo,
    unidadesTotales,
    unidad,
  );

  // 5. Los metros de cada sesión salen de su papel: cada una lleva el volumen
  //    por sesión de la semana, que es como él los escribe —«Vol/ses 1900»
  //    para las tres sesiones del microciclo.
  final metrosPorSesion = [for (final papel in papeles) papel.metros];

  return PresupuestoListo(
    Presupuesto(
      volumenTotal: volumenTotal,
      volumenPorSesion: volumenPorSesion,
      unidad: unidad,
      sesiones: sesiones,
      metrosPorZona: metrosPorZona,
      metrosTecnicos: metrosTecnicos,
      metrosPorEstilo: metrosPorEstilo,
      metrosPorSesion: metrosPorSesion,
      porcentajesPorZona: objetivo.porcentajesPorZona,
      papeles: papeles,
    ),
  );
}

Map<Estilo, int> _repartirEstilos(
  Estilo objetivo,
  int unidadesTotales,
  int unidad,
) {
  final prioridad = PriorizacionEstilos.para(objetivo);

  // Sin priorización definida (CI, General), todo el volumen es del estilo
  // objetivo: no hay reparto que prescribir.
  if (prioridad == null) {
    return {objetivo: aMetros(unidadesTotales, unidad)};
  }

  // Se toma el punto medio de cada rango prescrito.
  final pctObjetivo =
      ((prioridad.rangoObjetivo.minimo + prioridad.rangoObjetivo.maximo) / 2)
          .round();

  final claves = <String>[objetivo.name, 'complementario'];
  final repartido = repartirPorRestoMayor(
    unidades: unidadesTotales,
    porcentajes: {
      objetivo.name: pctObjetivo,
      'complementario': 100 - pctObjetivo,
    },
    orden: claves,
  );

  final resultado = <Estilo, int>{
    objetivo: aMetros(repartido[objetivo.name] ?? 0, unidad),
  };

  // El volumen complementario se reparte entre los estilos que la metodología
  // señala para ese objetivo.
  final complementarios = prioridad.estilosComplementarios;
  final unidadesComplementarias = repartido['complementario'] ?? 0;
  final entreComplementarios = repartirPorRestoMayor(
    unidades: unidadesComplementarias,
    porcentajes: {
      for (final estilo in complementarios)
        estilo.name: (100 / complementarios.length).floor(),
    },
    orden: complementarios.map((e) => e.name).toList(),
  );

  for (final estilo in complementarios) {
    resultado[estilo] = aMetros(entreComplementarios[estilo.name] ?? 0, unidad);
  }

  return resultado;
}
