/// Una serie se escribe como una serie, no como una cuenta.
///
/// **T057, T058 y T059 — el resto del hallazgo 7.** El recorrido del
/// 2026-12-08 sacó esto con 2 850 pruebas en verde:
///
/// ```
/// 650 O. KICK (A1)      ← un drill continuo de 650 metros
/// 11×50 Nado Libre (A2) ← once cincuentas
/// 575 Nado Libre (A2)   ← un 575 suelto
/// ```
///
/// El motor probaba 400, 200, 100, 50 y 25, se quedaba con la primera que
/// dividiera exacto con doce repeticiones o menos, y **emitía una sola
/// repetición de todo** cuando ninguna encajaba.
///
/// Lo que estas pruebas fijan son los tres límites de los que salía:
///
/// 1. Ninguna repetición pasa de 400 m. Más allá es un nado continuo y se
///    escribe de otra forma.
/// 2. Ninguna serie pasa de doce repeticiones.
/// 3. El volumen sigue siendo exacto. La primera versión de esta función
///    devolvía vacío cuando un resto no encajaba y el microciclo **perdía
///    metros en silencio**: doce pruebas lo cazaron a la vez.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/como_se_escribe_una_serie.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  Plan componer({
    required Categoria categoria,
    FaseAtr? fase,
    String prueba = '800 Libre',
    int piscina = 25,
  }) {
    final dias = categoria.sesionesPorSemana > 7
        ? (categoria.sesionesPorSemana / 2).ceil()
        : categoria.sesionesPorSemana;

    final resultado = Generador(biblioteca: biblioteca).generar(
      PeticionGeneracion(
        categoria: categoria,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: prueba,
        faseAtr: fase,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          for (var i = 0; i < dias; i++) DateTime(2026, 12, 7 + i),
        ],
        longitudPiscina: piscina,
        duracionSesionMinutos: 240,
        semanaDelMesociclo: 1,
        semanasDelMesociclo: 4,
      ),
    );

    expect(resultado, isA<MicrocicloGenerado>());
    return (resultado as MicrocicloGenerado).plan;
  }

  void porCadaCombinacion(void Function(Categoria, FaseAtr?, Plan) comprobar) {
    for (final categoria in Categoria.values) {
      final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
      for (final fase in fases) {
        for (final piscina in [25, 50]) {
          comprobar(
            categoria,
            fase,
            componer(categoria: categoria, fase: fase, piscina: piscina),
          );
        }
      }
    }
  }

  group('T058 — ni repeticiones únicas enormes ni series interminables', () {
    test('ninguna repetición pasa de 400 m', () {
      porCadaCombinacion((categoria, fase, plan) {
        for (final sesion in plan.sesiones) {
          for (final parte in sesion.partes) {
            for (final serie in parte.series) {
              expect(
                serie.distancia,
                lessThanOrEqualTo(distanciaMaximaDeRepeticion),
                reason:
                    '${categoria.nombre} · ${fase?.nombre}: una repetición de '
                    '${serie.distancia} m. Es el `650 O. KICK` otra vez',
              );
            }
          }
        }
      });
    });

    test('ninguna serie pasa de doce repeticiones', () {
      porCadaCombinacion((categoria, fase, plan) {
        for (final sesion in plan.sesiones) {
          for (final parte in sesion.partes) {
            for (final serie in parte.series) {
              expect(
                serie.repeticiones,
                lessThanOrEqualTo(repeticionesMaximas),
                reason:
                    '${categoria.nombre} · ${fase?.nombre}: '
                    '${serie.repeticiones}×${serie.distancia}',
              );
            }
          }
        }
      });
    });
  });

  group('T057 — el volumen no cede, y la estructura tampoco', () {
    test('las series de una sesión suman sus metros, exacto', () {
      porCadaCombinacion((categoria, fase, plan) {
        for (final sesion in plan.sesiones) {
          final deLasSeries = sesion.partes.fold(
            0,
            (total, parte) =>
                total + parte.series.fold(0, (m, s) => m + s.metros),
          );

          expect(
            deLasSeries,
            sesion.metros,
            reason:
                '${categoria.nombre} · ${fase?.nombre}: la sesión dice '
                '${sesion.metros} m y sus series suman $deLasSeries',
          );
        }
      });
    });

    test('y cada sesión sigue cayendo en el rango de su categoría', () {
      porCadaCombinacion((categoria, fase, plan) {
        for (final sesion in plan.sesiones) {
          expect(
            categoria.volumenPorSesion.contiene(sesion.metros),
            isTrue,
            reason: '${categoria.nombre}: ${sesion.metros} m',
          );
        }
      });
    });
  });

  group('T059 — compuestas de mayor a menor, y sin restos de una', () {
    test('lo que no cabe en una serie limpia se parte, y suma exacto', () {
      // Su propio ejemplo: 400 + 4×100 + 8×50.
      final escrito = comoSeEscribe(
        metros: 1200,
        distancias: const [400, 200, 100, 50],
        unidad: 25,
      );

      expect(escrito, isNotEmpty);
      expect(escrito.fold(0, (m, s) => m + s.metros), 1200);

      final distancias = [for (final s in escrito) s.distancia];
      expect(
        distancias,
        orderedEquals(<int>[...distancias]..sort((a, b) => b.compareTo(a))),
        reason: 'una compuesta se escribe de mayor a menor',
      );
    });

    test('un resto de una sola repetición se le pide a la serie anterior', () {
      // `7×50 + 25` no es una compuesta: es una serie con un trozo detrás.
      final escrito = comoSeEscribe(
        metros: 375,
        distancias: const [50, 25],
        unidad: 25,
      );

      expect(escrito.fold(0, (m, s) => m + s.metros), 375);
      for (final serie in escrito) {
        expect(
          serie.repeticiones,
          greaterThan(1),
          reason: 'quedó un $serie suelto detrás',
        );
      }
    });

    test('EL CONTROL: cualquier múltiplo de la piscina se puede escribir', () {
      // Sin esto, lo de arriba pasaría con una función que devolviera vacío
      // ante lo que no supiera escribir — que es lo que hizo la primera
      // versión, y por donde el microciclo perdía metros.
      for (var metros = 25; metros <= 3000; metros += 25) {
        final escrito = comoSeEscribe(
          metros: metros,
          distancias: const [200, 100, 50],
          unidad: 25,
        );

        expect(
          escrito.fold(0, (m, s) => m + s.metros),
          metros,
          reason: '$metros m no se pudieron escribir',
        );
      }
    });
  });

  group('la serie principal sale de la prueba objetivo', () {
    test('un 800 se escribe en 100, como sus hojas', () {
      expect(
        distanciaDeLaPrincipal('800 Libre', Categoria.precompetitivo),
        100,
      );
    });

    test('y un 200 no se escribe en 25', () {
      // Un octavo de 200 son 25, y una serie principal de veinticinco metros
      // no es una serie principal.
      expect(
        distanciaDeLaPrincipal('200 Libre', Categoria.precompetitivo),
        greaterThanOrEqualTo(50),
      );
    });

    test('y una prueba que no se puede leer no inventa distancia', () {
      expect(distanciaDeLaPrincipal('fondo', Categoria.precompetitivo), isNull);
    });
  });
}
