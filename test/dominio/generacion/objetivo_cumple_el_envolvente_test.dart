/// La propiedad del envolvente, y qué garantiza de verdad.
///
/// **T040 y T041.** Esto sustituye a auditar el envolvente en cada plan: cubre
/// **todos** los mesociclos que el motor puede producir, no los que resulte que
/// existan.
///
/// Lo que se demuestra es un techo, no una cuota, y la distinción vale la pena
/// escribirla porque es la que decidió cómo mide la auditoría:
///
/// - **Ninguna semana se pasa por arriba en lo duro.** Eso es el fallo, y es
///   el que esta feature vino a quitar: una sesión de técnica con Máx dentro.
/// - **El mesociclo puede quedarse corto del mínimo publicado**, y eso **no**
///   es un fallo del motor: es la práctica del entrenador. Sus cuatro semanas
///   de Acumulación no tienen ni un metro de AT ni de Máx, y el envolvente
///   publicado de Piramidal pide 6-10% de Z3. `CriterioIntensidadesFase` es
///   `justificable` y no suspende, que es el mecanismo que el proyecto ya
///   tiene para cuando su práctica se aparta de la literatura de élite.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/objetivo_del_microciclo.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

void main() {
  /// Toda la matriz: categoría × fase × piscina × longitud de mesociclo.
  void porCadaMesociclo(
    void Function(Categoria, FaseAtr?, int, List<ObjetivoDelMicrociclo>)
    comprobar,
  ) {
    for (final categoria in Categoria.values) {
      final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
      for (final fase in fases) {
        for (final piscina in [25, 50]) {
          for (var largo = 2; largo <= 6; largo++) {
            final semanas = <ObjetivoDelMicrociclo>[];
            var completo = true;

            for (var s = 1; s <= largo; s++) {
              final resultado = objetivoDelMicrociclo(
                categoria: categoria,
                fase: fase,
                longitudPiscina: piscina,
                semana: s,
                deCuantas: largo,
              );
              if (resultado is! ObjetivoListo) {
                completo = false;
                break;
              }
              semanas.add(resultado.objetivo);
            }

            if (completo) comprobar(categoria, fase, largo, semanas);
          }
        }
      }
    }
  }

  group('el motor puede componer toda la matriz', () {
    test('ninguna combinación se queda sin objetivo', () {
      var mesociclos = 0;
      porCadaMesociclo((_, _, _, _) => mesociclos++);

      // 5 categorías; 3 fases para las que usan ATR y 1 para las que no; 2
      // piscinas; longitudes de 2 a 6.
      expect(
        mesociclos,
        (3 * 3 + 2 * 1) * 2 * 5,
        reason:
            'alguna combinación se niega: el motor no puede componer un '
            'mesociclo que la app sí ofrece',
      );
    });
  });

  group('el techo: ninguna semana se pasa en lo duro', () {
    test('en ningún mesociclo de ninguna longitud', () {
      porCadaMesociclo((categoria, fase, largo, semanas) {
        if (fase == null) return;

        for (final semana in semanas) {
          for (final tid in [ZonaTid.z2, ZonaTid.z3]) {
            final real = _porcentajeDeTid(semana.porcentajesPorZona, tid);
            final rango = fase.modelo.rangoDe(tid);

            expect(
              real,
              lessThanOrEqualTo(rango.maximo),
              reason:
                  '${categoria.nombre} · ${fase.nombre} · $largo semanas · '
                  'semana ${semana.semana}: ${tid.abreviatura} al '
                  '${real.toStringAsFixed(1)}% contra un máximo de '
                  '${rango.maximo}%',
            );
          }
        }
      });
    });
  });

  group('el techo de la semana nunca pasa del de su fase', () {
    test('y sube a lo largo de una Acumulación', () {
      porCadaMesociclo((categoria, fase, largo, semanas) {
        if (fase == null) return;

        final masDuraDeLaFase = [
          for (final zona in ordenDeZonas)
            if ((fase.distribucion[zona] ?? 0) > 0) zona,
        ].last;

        for (final semana in semanas) {
          expect(
            ordenDeZonas.indexOf(semana.techo),
            lessThanOrEqualTo(ordenDeZonas.indexOf(masDuraDeLaFase)),
            reason:
                '${categoria.nombre} · ${fase.nombre}: la semana '
                '${semana.semana} llega a ${semana.techo.abreviatura} y la '
                'fase solo declara hasta ${masDuraDeLaFase.abreviatura}',
          );
        }
      });
    });

    test(
      'EL CONTROL: en Acumulación el techo de la última sube sobre el de la primera',
      () {
        // Sin esto, lo de arriba pasaría con un techo que no se moviera nunca.
        final primera =
            (objetivoDelMicrociclo(
                      categoria: Categoria.precompetitivo,
                      fase: FaseAtr.acumulacion,
                      longitudPiscina: 25,
                      semana: 1,
                      deCuantas: 4,
                    )
                    as ObjetivoListo)
                .objetivo;
        final cuarta =
            (objetivoDelMicrociclo(
                      categoria: Categoria.precompetitivo,
                      fase: FaseAtr.acumulacion,
                      longitudPiscina: 25,
                      semana: 4,
                      deCuantas: 4,
                    )
                    as ObjetivoListo)
                .objetivo;

        expect(
          ordenDeZonas.indexOf(cuarta.techo),
          greaterThan(ordenDeZonas.indexOf(primera.techo)),
          reason: 'la cuarta semana no llega más arriba que la primera',
        );
      },
    );
  });

  group('el volumen se queda donde la categoría lo deja', () {
    test('salvo el taper, que la metodología autoriza a bajar', () {
      porCadaMesociclo((categoria, fase, largo, semanas) {
        final esTaper = fase == FaseAtr.realizacion;

        for (final semana in semanas) {
          if (esTaper) {
            expect(semana.volumenPorSesion, greaterThan(0));
            expect(
              semana.volumenPorSesion,
              lessThanOrEqualTo(categoria.volumenPorSesion.maximo),
            );
            continue;
          }

          expect(
            categoria.volumenPorSesion.contiene(semana.volumenPorSesion),
            isTrue,
            reason:
                '${categoria.nombre} · ${fase?.nombre} · $largo semanas · '
                'semana ${semana.semana}: ${semana.volumenPorSesion} m fuera '
                'del rango ${categoria.volumenPorSesion.minimo}-'
                '${categoria.volumenPorSesion.maximo}',
          );
        }
      });
    });
  });

  group('se niega en lugar de recortar', () {
    test('una semana que no existe en su mesociclo', () {
      expect(
        objetivoDelMicrociclo(
          categoria: Categoria.precompetitivo,
          fase: FaseAtr.acumulacion,
          longitudPiscina: 25,
          semana: 7,
          deCuantas: 4,
        ),
        isA<NoSePudoFijarElObjetivo>(),
      );
    });
  });
}

/// El porcentaje que un reparto por zonas asigna a una zona del modelo de tres.
double _porcentajeDeTid(Map<Zona, int> porZona, ZonaTid tid) {
  var suma = 0;
  for (final zona in ordenDeZonas) {
    if (zona.tid == tid) suma += porZona[zona] ?? 0;
  }
  return suma.toDouble();
}
