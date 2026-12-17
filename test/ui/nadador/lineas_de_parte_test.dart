/// Una línea dice las repeticiones que de verdad representa.
///
/// **El defecto que esta feature cierra sobrevivió a dos features (014 y 016)
/// porque nadie enfrentó los dos números de una línea entre sí.** `metros` era
/// la suma de verdad de la tirada y `repeticiones` era el conteo de la PRIMERA
/// serie, y el archivo documentaba la diferencia en vez de resolverla. Una
/// prueba que comprobara cada número contra un fixture escrito a mano habría
/// pasado —y pasó—, porque el fixture llevaba la cifra mala dentro.
///
/// Así que aquí los dos números se afirman **uno contra el otro**, sobre la
/// propia línea, y sobre sesiones generadas de verdad y no inventadas.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/ui/nadador/lineas_de_parte.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

/// Un ejercicio de mentira con nombre propio, para las partes construidas a
/// mano. **No es metodología**: es un nombre que solo existe en esta prueba.
Ejercicio ejercicioDePrueba(String nombre) => Ejercicio(
  nombre: nombre,
  nombreBase: nombre,
  estilo: Estilo.libre,
  descripcion: 'de prueba',
  errorQueCorrige: 'de prueba',
  requiereDesambiguacion: false,
);

Serie tecnica(String nombre, {int repeticiones = 2, int distancia = 25}) =>
    Serie(
      repeticiones: repeticiones,
      distancia: distancia,
      ejercicio: ejercicioDePrueba(nombre),
      estilo: Estilo.libre,
      zona: Zona.a1,
    );

void main() {
  group('FR-001b — los dos números de una línea no pueden separarse', () {
    for (final (nombre, categoria, fase) in casosQueGeneran) {
      test('$nombre: repeticiones × distancia == metros, línea por línea', () {
        final sesion = sesionGenerada(categoria: categoria, fase: fase);
        expect(sesion.partes, isNotEmpty);

        for (final parte in sesion.partes) {
          final lineas = lineasDe(parte);
          expect(lineas, isNotEmpty);

          for (final linea in lineas) {
            // **Los dos números, uno contra el otro.** Ninguno se compara con
            // una cifra escrita aquí a mano: ése es el error que dejó pasar
            // este defecto durante dos features.
            expect(
              linea.repeticiones * linea.distancia,
              linea.metros,
              reason:
                  'La línea dice ${linea.repeticiones}×${linea.distancia} '
                  '= ${linea.repeticiones * linea.distancia} m, y representa '
                  '${linea.metros} m repartidos en ${linea.series.length} '
                  'series. Una línea que se contradice a sí misma es peor que '
                  'varias líneas, porque varias al menos son ciertas.',
            );
          }
        }
      });
    }
  });

  group('una tirada dice el conteo combinado', () {
    test('tres series de 2×25 son una línea de 6×25', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [tecnica('UNO'), tecnica('DOS'), tecnica('TRES')],
      );

      final lineas = lineasDe(parte);
      expect(lineas, hasLength(1), reason: 'las tres tenían que juntarse');

      final linea = lineas.single;
      expect(linea.series, hasLength(3));
      expect(linea.repeticiones, 6, reason: 'dos por tres series');
      expect(linea.distancia, 25);
      expect(linea.metros, 150);
      expect(linea.repeticiones * linea.distancia, linea.metros);
    });

    test('y cada ejercicio lleva su parte del reparto', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [tecnica('UNO'), tecnica('DOS'), tecnica('TRES')],
      );

      final linea = lineasDe(parte).single;
      expect(linea.repartos, hasLength(3));
      for (final reparto in linea.repartos) {
        expect(
          reparto.repeticiones,
          2,
          reason: 'cada serie aporta sus propias repeticiones',
        );
      }
      expect(linea.repartos.map((r) => r.nombre).toList(), [
        'UNO',
        'DOS',
        'TRES',
      ], reason: 'en el orden en que él las escribió');
      expect(
        linea.repartos.fold(0, (s, r) => s + r.repeticiones),
        linea.repeticiones,
        reason: 'los repartos tienen que sumar el conteo que la línea declara',
      );
    });
  });

  group('L4 — una serie sola no es una tirada, y nunca estuvo mal', () {
    test('no lleva nombres ni repartos, y su conteo no cambia', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [
          tecnica('UNO', repeticiones: 4),
          Serie(repeticiones: 1, distancia: 100, zona: Zona.a2),
        ],
      );

      final lineas = lineasDe(parte);
      expect(lineas, hasLength(2));
      for (final linea in lineas) {
        expect(linea.series, hasLength(1));
        expect(linea.nombres, isEmpty, reason: 'L4: una sola no lleva lista');
        expect(linea.repartos, isEmpty);
        expect(linea.repeticiones, linea.series.single.repeticiones);
        expect(linea.repeticiones * linea.distancia, linea.metros);
      }
    });
  });

  group('L3 — qué se junta y qué no', () {
    test('distancias distintas no se juntan', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [tecnica('UNO'), tecnica('DOS', distancia: 50)],
      );
      expect(lineasDe(parte), hasLength(2));
    });

    test('zonas distintas no se juntan', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [
          tecnica('UNO'),
          Serie(
            repeticiones: 2,
            distancia: 25,
            ejercicio: ejercicioDePrueba('DOS'),
            estilo: Estilo.libre,
            zona: Zona.a2,
          ),
        ],
      );
      expect(lineasDe(parte), hasLength(2));
    });

    test('una que no es técnica no se junta con una que sí', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [
          tecnica('UNO'),
          Serie(repeticiones: 2, distancia: 25, zona: Zona.a1),
        ],
      );
      expect(lineasDe(parte), hasLength(2));
    });

    test('las que no son adyacentes NO se recogen juntas', () {
      // **El orden dentro de una parte es suyo.** Reordenar para juntar dos
      // series que él separó cambiaría en qué orden ella nada.
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [
          tecnica('UNO'),
          tecnica('ENMEDIO', distancia: 50),
          tecnica('TRES'),
        ],
      );

      final lineas = lineasDe(parte);
      expect(lineas, hasLength(3), reason: 'ninguna se junta con la otra');
      expect(lineas[0].repeticiones, 2);
      expect(lineas[2].repeticiones, 2);
      for (final linea in lineas) {
        expect(linea.repeticiones * linea.distancia, linea.metros);
      }
    });
  });

  group('la repetición compuesta de la 015 no se aplana', () {
    test('conserva sus tramos aunque tenga hermanas de la misma forma', () {
      final compuesta = Serie(
        repeticiones: 2,
        distancia: 50,
        estilo: Estilo.libre,
        zona: Zona.a1,
        tramos: [
          Tramo(distancia: 25, ejercicio: ejercicioDePrueba('UNO')),
          Tramo(distancia: 25, esNormal: true),
        ],
      );
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [compuesta, tecnica('OTRA', distancia: 50)],
      );

      final lineas = lineasDe(parte);
      final todasLasSeries = [for (final l in lineas) ...l.series];

      // **Sin `if`, y la medición T038 es la razón.** La primera versión de
      // esta prueba afirmaba los tramos dentro de `if (serie.esCompuesta)`,
      // así que al poner ese getter en falso pasaba en vacío: la prueba
      // estaba condicionada a lo mismo que vigilaba. Es la forma del fallo
      // que la T040 de la 024 encontró, con la suite en verde.
      final compuestas = todasLasSeries.where((s) => s.tramos.isNotEmpty);
      expect(
        compuestas,
        hasLength(1),
        reason: 'la serie compuesta tiene que seguir estando ahí',
      );
      expect(
        compuestas.single.tramos,
        hasLength(2),
        reason: 'aplanarla perdería las zonas propias de sus tramos',
      );
      expect(compuestas.single.esCompuesta, isTrue);

      for (final linea in lineas) {
        expect(linea.repeticiones * linea.distancia, linea.metros);
      }
    });
  });
}
