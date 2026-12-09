/// Las series salen pares, y el objetivo deja de fingir una intención.
///
/// Las dos las decidió el entrenador el 2026-12-09 juzgando la semana generada
/// contra su `Sem 04-08 Ago`.
///
/// **Los pares tienen una razón física, no estética:**
///
/// > casi nadie escribe repeticiones impares por hacer (7x50). Si se nada en
/// > piscina de 50 m los nadadores ubican sus cosas en un solo extremo
/// > entonces siempre deberían terminar ahí.
///
/// Un `7×50` deja a la nadadora en el lado contrario al de su botella y sus
/// aletas. Y la excepción es suya también: «En velocidades es más común
/// encontrar 1x50 o 3x50», porque entre sprint y sprint se vuelve andando.
///
/// **Y el objetivo técnico dice el hecho, no la intención.** El motor componía
/// «Base aerobia en Mariposa», que mezcla la zona con el estilo y **parece** un
/// objetivo sin serlo. El suyo dice por qué: «Rolido y coordinación en espalda
/// (transfiere el eje al libre)». Esa frase es el paso 2 de la sección 4 y el
/// principio IV se la reserva a él, así que el motor dice lo que la sesión es y
/// le deja el sitio en el editor.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/como_se_escribe_una_serie.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  List<Sesion> sesionesDe({
    required Categoria categoria,
    FaseAtr? fase,
    int piscina = 25,
  }) {
    final resultado = Generador(biblioteca: biblioteca).generar(
      PeticionGeneracion(
        categoria: categoria,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '400 Libre',
        faseAtr: fase,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          DateTime(2026, 12, 8),
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 12),
        ],
        longitudPiscina: piscina,
        duracionSesionMinutos: 300,
        semanaDelMesociclo: 1,
        semanasDelMesociclo: 4,
      ),
    );

    return resultado is MicrocicloGenerado ? resultado.plan.sesiones : const [];
  }

  group('en aeróbico las repeticiones salen pares', () {
    test('en las cinco categorías y en las dos piscinas', () {
      final impares = <String>[];
      var medidas = 0;

      for (final categoria in Categoria.values) {
        final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];

        for (final fase in fases) {
          for (final piscina in [25, 50]) {
            for (final sesion in sesionesDe(
              categoria: categoria,
              fase: fase,
              piscina: piscina,
            )) {
              for (final parte in sesion.partes) {
                for (final serie in parte.series) {
                  final zona = serie.zona;
                  if (zona == null) continue;
                  if (bandasQueAdmitenImpares.contains(zona)) continue;

                  // Un nado seguido es una línea, no una cuenta: `325` no es
                  // «una repetición impar», es un rato nadando.
                  if (serie.repeticiones == 1) continue;

                  // **Cuando los metros son un número impar de largos, ningún
                  // reparto termina en el extremo de salida**, así que el
                  // impar es la verdad y no un descuido. En piscina de 50, 150
                  // metros son tres largos: se acaba al otro lado se escriba
                  // como se escriba.
                  if ((serie.metros ~/ piscina).isOdd) continue;

                  medidas++;
                  if (serie.repeticiones.isOdd) {
                    impares.add(
                      '${categoria.nombre} · ${fase?.nombre ?? "sin ATR"} · '
                      'piscina $piscina: ${serie.repeticiones}×'
                      '${serie.distancia} (${zona.abreviatura})',
                    );
                  }
                }
              }
            }
          }
        }
      }

      expect(medidas, greaterThan(50), reason: 'no se midió casi nada');
      expect(impares, isEmpty);
    });

    test('y una serie de 350 se escribe 6×50 + 2×25, no 7×50', () {
      // Su ejemplo exacto, y el que destapó la regla.
      final escrito = comoSeEscribe(
        metros: 350,
        distancias: const [100, 50],
        unidad: 25,
        repeticionesPares: true,
      );

      expect(escrito.map((e) => e.metros).fold(0, (a, b) => a + b), 350);
      expect(
        escrito.every((e) => e.repeticiones.isEven),
        isTrue,
        reason: escrito.join(' + '),
      );
    });

    test('EL CONTROL: sin la regla, la misma serie sale impar', () {
      final sinLaRegla = comoSeEscribe(
        metros: 350,
        distancias: const [100, 50],
        unidad: 25,
      );

      expect(sinLaRegla.any((e) => e.repeticiones.isOdd), isTrue);
    });

    test('y en velocidad el impar sí se escribe', () {
      // «En velocidades es más común encontrar 1x50 o 3x50».
      expect(bandasQueAdmitenImpares, contains(Zona.velocidad));
      expect(bandasQueAdmitenImpares, contains(Zona.explosivo));
      expect(bandasQueAdmitenImpares, contains(Zona.resistenciaIntensiva));
      expect(bandasQueAdmitenImpares, isNot(contains(Zona.a2)));
    });
  });

  group('el objetivo técnico dice el hecho', () {
    test('nombra el estilo del foco y nada más', () {
      for (final sesion in sesionesDe(
        categoria: Categoria.precompetitivo,
        fase: FaseAtr.acumulacion,
      )) {
        expect(sesion.objetivoTecnico, startsWith('Técnica de '));
        expect(
          sesion.objetivoTecnico,
          isNot(contains('Base aerobia')),
          reason: 'volvió a componer una intención con la zona dentro',
        );
      }
    });

    test('y por ahí se sigue viendo la rotación de estilos', () {
      // EL CONTROL de haberlo dejado como hecho en lugar de vacío: si no
      // dijera nada, la nadadora no sabría qué estilo trabaja su sesión.
      final focos = sesionesDe(
        categoria: Categoria.precompetitivo,
        fase: FaseAtr.acumulacion,
      ).map((s) => s.objetivoTecnico).toSet();

      expect(focos.length, greaterThan(1));
    });

    test('con diagnóstico suyo, se repite lo que él observó', () {
      // Eso no es el motor inventando: es información suya volviendo.
      final resultado = Generador(biblioteca: biblioteca).generar(
        PeticionGeneracion(
          categoria: Categoria.precompetitivo,
          estiloObjetivo: Estilo.libre,
          pruebaObjetivo: '400 Libre',
          faseAtr: FaseAtr.acumulacion,
          componenteAcentuado: 'Base aerobia',
          diagnosticoTecnico: const ['agarre'],
          diasDisponibles: [
            DateTime(2026, 12, 8),
            DateTime(2026, 12, 10),
            DateTime(2026, 12, 12),
          ],
          longitudPiscina: 25,
          duracionSesionMinutos: 300,
        ),
      );

      final plan = (resultado as MicrocicloGenerado).plan;
      expect(plan.sesiones.first.objetivoTecnico, contains('agarre'));
    });
  });
}
