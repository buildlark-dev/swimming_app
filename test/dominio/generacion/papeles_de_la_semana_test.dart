/// El papel de cada sesión dentro de su semana.
///
/// **T009 y T010.** Es la unidad que faltaba entre el mesociclo y la sesión, y
/// su ausencia es por qué las tres sesiones de una semana salían idénticas.
///
/// Dos invariantes sostienen la feature entera:
///
/// 1. **El volumen no flexiona.** Los metros de los papeles suman exactamente
///    los de la semana: es el nivel 3 de la escala de precedencia. La
///    distribución sí tiene tolerancia, y ahí se absorbe la cuantización.
/// 2. **Una sesión de técnica y base no lleva AT ni Máx.** Esa es la que hace
///    imposible reproducir el hallazgo 6, y por eso tiene nombre propio en el
///    código: `bandasQueNoVanEnBase`.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/objetivo_del_microciclo.dart';
import 'package:natacion_app/dominio/generacion/papeles_de_la_semana.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

void main() {
  ObjetivoDelMicrociclo objetivo({
    Categoria categoria = Categoria.precompetitivo,
    FaseAtr? fase = FaseAtr.acumulacion,
    int piscina = 25,
    int? semana,
    int? deCuantas,
  }) =>
      (objetivoDelMicrociclo(
                categoria: categoria,
                fase: fase,
                longitudPiscina: piscina,
                semana: semana,
                deCuantas: deCuantas,
              )
              as ObjetivoListo)
          .objetivo;

  List<PapelDeSesion> papeles({
    Categoria categoria = Categoria.precompetitivo,
    FaseAtr? fase = FaseAtr.acumulacion,
    int piscina = 25,
    int? sesiones,
    int? semana,
    int? deCuantas,
  }) {
    final cual = objetivo(
      categoria: categoria,
      fase: fase,
      piscina: piscina,
      semana: semana,
      deCuantas: deCuantas,
    );
    final resultado = papelesDeLaSemana(
      objetivo: cual,
      sesiones: sesiones ?? categoria.sesionesPorSemana,
      longitudPiscina: piscina,
    );

    expect(resultado, isA<PapelesRepartidos>());
    return (resultado as PapelesRepartidos).papeles;
  }

  group('el volumen no flexiona', () {
    test('los papeles suman exactamente los metros de la semana', () {
      for (final categoria in Categoria.values) {
        final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
        for (final fase in fases) {
          for (final piscina in [25, 50]) {
            final cual = objetivo(
              categoria: categoria,
              fase: fase,
              piscina: piscina,
            );
            final reparto = papeles(
              categoria: categoria,
              fase: fase,
              piscina: piscina,
            );

            final suma = reparto.fold(0, (a, p) => a + p.metros);
            expect(
              suma,
              cual.volumenPorSesion * categoria.sesionesPorSemana,
              reason: '${categoria.nombre} · ${fase?.nombre} · p$piscina',
            );
          }
        }
      }
    });

    test('y los metros por zona de cada papel suman sus metros', () {
      for (final papel in papeles()) {
        final suma = ordenDeZonas.fold(
          0,
          (a, zona) => a + (papel.metrosPorZona[zona] ?? 0),
        );
        expect(suma, papel.metros, reason: 'la sesión ${papel.indice}');
      }
    });
  });

  group('una sesión de técnica y base no lleva AT ni Máx', () {
    test('en ninguna categoría, en ninguna fase, en ninguna semana', () {
      for (final categoria in Categoria.values) {
        final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
        for (final fase in fases) {
          for (var semana = 1; semana <= 4; semana++) {
            for (final papel in papeles(
              categoria: categoria,
              fase: fase,
              semana: semana,
              deCuantas: 4,
            )) {
              if (papel.caracter != CaracterDeSesion.tecnicaYBase) continue;

              expect(
                papel.bandas.intersection(bandasQueNoVanEnBase),
                isEmpty,
                reason:
                    '${categoria.nombre} · ${fase?.nombre} · semana $semana: '
                    'la sesión ${papel.indice} se declara técnica y base y '
                    'lleva ${papel.bandas.map((z) => z.abreviatura).join(', ')}',
              );
            }
          }
        }
      }
    });

    test(
      'EL CONTROL: donde la fase lo prescribe, alguna sesión sí lo lleva',
      () {
        // Sin esto, lo de arriba pasaría con un motor que no pusiera nunca
        // trabajo duro en ninguna parte — que sería otro defecto, no el arreglo.
        final deTransformacion = papeles(fase: FaseAtr.transformacion);

        expect(
          deTransformacion.any(
            (p) => p.bandas.intersection(bandasQueNoVanEnBase).isNotEmpty,
          ),
          isTrue,
          reason: 'Transformación prescribe AT: alguien tiene que llevarlo',
        );
      },
    );
  });

  group('lo duro va al final de la semana', () {
    test('la primera sesión nunca es la que carga', () {
      // Es donde él lo pone: su A3 cae en la última sesión del microciclo. Y
      // así la regla de la sección 4 —no poner fatiga metabólica alta antes de
      // un trabajo de calidad— se cumple también a lo largo de la semana.
      for (final fase in FaseAtr.values) {
        final reparto = papeles(fase: fase);
        if (reparto.length < 2) continue;

        final duras = [
          for (final papel in reparto)
            if (papel.bandas.intersection(bandasQueNoVanEnBase).isNotEmpty)
              papel.indice,
        ];
        if (duras.isEmpty) continue;

        expect(
          duras.first,
          greaterThan(0),
          reason: '${fase.nombre}: la semana abre con la sesión más dura',
        );
      }
    });
  });

  group('se niega en lugar de inventar', () {
    test('una semana sin sesiones', () {
      final resultado = papelesDeLaSemana(
        objetivo: objetivo(),
        sesiones: 0,
        longitudPiscina: 25,
      );

      expect(resultado, isA<NoSePudoRepartir>());
    });

    test('EL CONTROL: con sesiones sí reparte', () {
      expect(
        papelesDeLaSemana(
          objetivo: objetivo(),
          sesiones: 3,
          longitudPiscina: 25,
        ),
        isA<PapelesRepartidos>(),
      );
    });
  });

  group('el carácter sale de lo que la sesión contiene', () {
    test('y no de lo que se quería que fuera', () {
      for (final papel in papeles(fase: FaseAtr.realizacion)) {
        final masDura = [
          for (final zona in ordenDeZonas)
            if ((papel.metrosPorZona[zona] ?? 0) > 0) zona,
        ].last;

        final esperado = switch (masDura) {
          Zona.a1 || Zona.a2 || Zona.a3 => CaracterDeSesion.tecnicaYBase,
          Zona.at => CaracterDeSesion.carga,
          _ => CaracterDeSesion.calidad,
        };

        expect(papel.caracter, esperado, reason: 'la sesión ${papel.indice}');
      }
    });
  });
}
