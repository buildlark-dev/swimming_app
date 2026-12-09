/// El calentamiento acaba despertando el cuerpo, cuando hace falta.
///
/// La forma es la de su propia línea: `4x50 (35N + 15A3)`. Setenta por ciento
/// nadando y treinta acelerando, para no entrar en frío a un bloque central que
/// aprieta.
///
/// **Y los 35 y los 15 no caen en ninguna pared**, ni de 50 ni de 25. Eso es
/// suyo y es a propósito: el cambio de ritmo pasa donde él lo pone, no donde la
/// pared obliga. Por eso esta prueba no exige que los tramos cierren en un
/// largo, al contrario que la de la técnica.
///
/// Las dos mitades del principio IV: el motor pone el estímulo **solo** donde
/// la sesión ya lo pedía, y nunca más de uno. Forzar un final fuerte en una
/// sesión toda A1 sería el software decidiendo la intensidad de un día que el
/// entrenador dejó suave.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';

/// Un final fuerte abre nadando y cierra más duro. Una transferencia abre
/// corrigiendo: son dos clases distintas de compuesta y `esCompuesta` ve las
/// dos.
bool esFinalFuerte(Serie serie) =>
    serie.esCompuesta &&
    serie.tramos.first.esNormal &&
    !serie.tramos.last.esTecnica;

void main() {
  final biblioteca = cargarBibliotecaReal();

  List<Sesion> sesionesDe({
    required Categoria categoria,
    required FaseAtr fase,
    required int longitudPiscina,
  }) {
    final resultado = Generador(biblioteca: biblioteca).generar(
      PeticionGeneracion(
        categoria: categoria,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '100 Libre',
        faseAtr: fase,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          DateTime(2026, 8, 4),
          DateTime(2026, 8, 6),
          DateTime(2026, 8, 8),
        ],
        longitudPiscina: longitudPiscina,
        duracionSesionMinutos: 240,
        semanaDelMesociclo: 2,
        semanasDelMesociclo: 4,
      ),
    );
    if (resultado is! MicrocicloGenerado) return const [];
    return resultado.plan.sesiones;
  }

  List<Sesion> todas() {
    final sesiones = <Sesion>[];
    for (final categoria in Categoria.values) {
      for (final fase in FaseAtr.values) {
        for (final piscina in [25, 50]) {
          sesiones.addAll(
            sesionesDe(
              categoria: categoria,
              fase: fase,
              longitudPiscina: piscina,
            ),
          );
        }
      }
    }
    return sesiones;
  }

  /// ¿El bloque central de esta sesión aprieta? Se lee de los tramos también,
  /// que si no la transferencia de la US3 esconde el A3 de una compuesta.
  bool elCentralAprieta(Sesion sesion) {
    final umbral = ordenDeZonas.indexOf(Zona.a3);
    final central = sesion.partes.firstWhere(
      (p) => p.tipo == TipoParte.central,
    );
    return central.series.any(
      (serie) => serie.repartoPorZona.any(
        (aporte) =>
            aporte.zona != null && ordenDeZonas.indexOf(aporte.zona!) >= umbral,
      ),
    );
  }

  group('el final fuerte', () {
    test('toda sesión cuyo bloque central aprieta acaba el calentamiento '
        'más fuerte de lo que lo abre (SC-004)', () {
      final queAprietan = todas().where(elCentralAprieta).toList();
      expect(
        queAprietan,
        isNotEmpty,
        reason: 'ninguna sesión aprieta: no hay nada que medir',
      );

      final sinFinal = <String>[];
      for (final sesion in queAprietan) {
        final inicial = sesion.partes.firstWhere(
          (p) => p.tipo == TipoParte.inicial,
        );
        if (!inicial.series.any(esFinalFuerte)) {
          sinFinal.add(_renglones(inicial.series));
        }
      }

      expect(
        sinFinal,
        isEmpty,
        reason:
            '${sinFinal.length} de ${queAprietan.length} sesiones que '
            'aprietan entran en frío:\n${sinFinal.take(3).join("\n---\n")}',
      );
    });

    test('ninguna sesión toda A1 recibe un final fuerte (FR-025)', () {
      final suaves = todas().where((s) => !elCentralAprieta(s)).toList();
      expect(suaves, isNotEmpty, reason: 'nada que medir');

      for (final sesion in suaves) {
        final inicial = sesion.partes.firstWhere(
          (p) => p.tipo == TipoParte.inicial,
        );
        expect(
          inicial.series.any(esFinalFuerte),
          isFalse,
          reason:
              'el motor le puso intensidad a un día que el entrenador dejó '
              'suave:\n${_renglones(inicial.series)}',
        );
      }
    });

    test('nunca más de uno por sesión (FR-023a, SC-008)', () {
      for (final sesion in todas()) {
        expect(
          sesion.todasLasSeries.where(esFinalFuerte).length,
          lessThanOrEqualTo(1),
          reason:
              'una sesión entera de repeticiones partidas es el defecto de '
              'legibilidad que este proyecto ya entregó una vez',
        );
      }
    });

    test('abre más suave de lo que cierra, y los metros se conservan', () {
      for (final sesion in todas()) {
        for (final serie in sesion.todasLasSeries) {
          if (!esFinalFuerte(serie)) continue;

          final abre = serie.tramos.first;
          final cierra = serie.tramos.last;

          expect(
            ordenDeZonas.indexOf(cierra.zona!),
            greaterThan(ordenDeZonas.indexOf(abre.zona!)),
            reason: 'si cierra igual o más suave no es estímulo',
          );
          expect(
            abre.distancia > cierra.distancia,
            isTrue,
            reason: 'se acelera al final, no se nada medio rápido',
          );
          expect(
            abre.distancia + cierra.distancia,
            serie.distancia,
            reason: 'ni un metro de más ni de menos (T061)',
          );
        }
      }
    });

    test('en un 50 son sus 35 y sus 15 exactos', () {
      final deCincuenta = todas()
          .expand((s) => s.todasLasSeries)
          .where((x) => esFinalFuerte(x) && x.distancia == 50);

      expect(deCincuenta, isNotEmpty, reason: 'nada que medir');
      for (final serie in deCincuenta) {
        expect(
          [serie.tramos.first.distancia, serie.tramos.last.distancia],
          [35, 15],
          reason: 'su línea es 4x50 (35N + 15A3)',
        );
      }
    });
  });
}

String _renglones(List<Serie> series) =>
    series.map((x) => '  ${x.repeticiones}×${x.distancia}').join('\n');
