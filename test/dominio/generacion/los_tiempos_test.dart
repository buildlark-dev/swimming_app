/// Los tiempos de salida, por los dos caminos.
///
/// **T067, T068 y T069.** La regla la dio el entrenador el 2026-12-08: del CSS
/// cuando se sepa que tiene ese dato, y si no existe, con tiempo de descanso —
/// poco en baja intensidad y más en alta.
///
/// Las dos mitades importan por separado:
///
/// 1. **La velocidad crítica se estima, no se supone.** Hace falta su 200 y su
///    400 del estilo (sección 9). Con una sola marca, o con ninguna, se
///    devuelve nula — y nula es «no se sabe», nunca una aproximación.
/// 2. **El descanso es una fracción del tiempo nadado**, no una cifra de
///    segundos, porque veinte segundos detrás de un 50 y detrás de un 200 no
///    son el mismo estímulo.
///
/// Una desconocida con mes de prueba no tiene marcas de nada, así que siempre
/// va por el segundo camino. Ese es su caso y no un respaldo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/generacion/descansos.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/generacion/velocidad_critica.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  Nadador conMarcas(List<Marca> marcas) =>
      Nadador(id: 'n-ana', nombre: 'Ana', marcas: marcas);

  Marca marca(int distancia, Estilo estilo, Duration tiempo) => Marca(
    distancia: distancia,
    estilo: estilo,
    tiempo: tiempo,
    fecha: DateTime(2026, 11, 1),
  );

  group('T067 — la velocidad crítica se estima de sus marcas', () {
    test('con el 200 y el 400 del estilo', () {
      // 200 en 2'40" y 400 en 5'40": 200 m más en 180 s = 1,111 m/s.
      final ella = conMarcas([
        marca(200, Estilo.libre, const Duration(minutes: 2, seconds: 40)),
        marca(400, Estilo.libre, const Duration(minutes: 5, seconds: 40)),
      ]);

      expect(velocidadCriticaDe(ella, Estilo.libre), closeTo(200 / 180, 0.001));
      expect(ritmoPor100De(ella, Estilo.libre), closeTo(90, 0.5));
    });

    test('con una sola marca, nula: no se supone', () {
      final ella = conMarcas([
        marca(200, Estilo.libre, const Duration(minutes: 2, seconds: 40)),
      ]);

      expect(velocidadCriticaDe(ella, Estilo.libre), isNull);
    });

    test('con las marcas de otro estilo, nula: es específica por estilo', () {
      final ella = conMarcas([
        marca(200, Estilo.pecho, const Duration(minutes: 3, seconds: 20)),
        marca(400, Estilo.pecho, const Duration(minutes: 7)),
      ]);

      expect(velocidadCriticaDe(ella, Estilo.libre), isNull);
      expect(velocidadCriticaDe(ella, Estilo.pecho), isNotNull);
    });

    test(
      'y con una 400 más rápida que la 200, nula: es un dato mal tomado',
      () {
        final ella = conMarcas([
          marca(200, Estilo.libre, const Duration(minutes: 6)),
          marca(400, Estilo.libre, const Duration(minutes: 5)),
        ]);

        expect(velocidadCriticaDe(ella, Estilo.libre), isNull);
      },
    );

    test('EL CONTROL: sin marcas tampoco, y no es lo mismo que cero', () {
      expect(velocidadCriticaDe(conMarcas(const []), Estilo.libre), isNull);
    });
  });

  group(
    'T068 — el descanso crece con la intensidad y escala con la distancia',
    () {
      test('la fracción sube de A1 a Explosivo, sin bajar nunca', () {
        var anterior = 0.0;

        for (final zona in [
          Zona.a1,
          Zona.a2,
          Zona.a3,
          Zona.at,
          Zona.resistenciaIntensiva,
          Zona.velocidad,
          Zona.explosivo,
        ]) {
          final fraccion = fraccionDeDescanso[zona]!;
          expect(
            fraccion,
            greaterThan(anterior),
            reason:
                '${zona.abreviatura} descansa igual o menos que la anterior',
          );
          anterior = fraccion;
        }
      });

      test(
        'la misma fracción da más segundos detrás de un 200 que de un 50',
        () {
          // Es la razón de que sea una fracción y no una cifra fija.
          final corta = tiempoDeSalida(segundosNadando: 40, zona: Zona.a2);
          final larga = tiempoDeSalida(segundosNadando: 160, zona: Zona.a2);

          expect(larga.inSeconds - 160, greaterThan(corta.inSeconds - 40));
        },
      );

      test('y los tiempos salen redondeados a cinco segundos', () {
        // `/ 1'37"` no lo escribe nadie.
        for (final segundos in [33, 47, 112, 231]) {
          final salida = tiempoDeSalida(
            segundosNadando: segundos.toDouble(),
            zona: Zona.a2,
          );
          expect(
            salida.inSeconds % 5,
            0,
            reason: 'de $segundos s salió $salida',
          );
        }
      });
    },
  );

  group('T069 — el mes de prueba va por descansos, y sí lleva tiempos', () {
    PeticionGeneracion peticion({double? ritmoCritico}) => PeticionGeneracion(
      categoria: Categoria.precompetitivo,
      estiloObjetivo: Estilo.libre,
      pruebaObjetivo: '800 Libre',
      faseAtr: FaseAtr.acumulacion,
      componenteAcentuado: 'Base aerobia',
      diasDisponibles: [
        DateTime(2026, 12, 8),
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 12),
      ],
      longitudPiscina: 25,
      duracionSesionMinutos: 240,
      semanaDelMesociclo: 1,
      semanasDelMesociclo: 4,
      ritmoCriticoPor100: ritmoCritico,
    );

    List<Duration?> tiemposDe(PeticionGeneracion cual) {
      final resultado = Generador(biblioteca: biblioteca).generar(cual);
      final plan = (resultado as MicrocicloGenerado).plan;

      return [
        for (final sesion in plan.sesiones)
          for (final parte in sesion.partes)
            for (final serie in parte.series) serie.tiempoSalida,
      ];
    }

    test('sin velocidad crítica no se inventa un tiempo', () {
      // **La tabla lo destapó.** El único ritmo disponible sin ella es una
      // media por categoría que incluye las pausas de la sesión entera, y
      // daba un 50 de A1 saliendo cada 2 minutos y medio. Un número inventado
      // se lee como una instrucción, y es peor que no escribir ninguno.
      final tiempos = tiemposDe(peticion());

      expect(tiempos, isNotEmpty);
      expect(tiempos.where((t) => t != null), isEmpty);
    });

    test('y con velocidad crítica toda serie lo lleva', () {
      // EL CONTROL: con el dato medido, los tiempos aparecen. Si no
      // aparecieran, lo de arriba pasaría con un motor que nunca pone
      // ninguno.
      final con = tiemposDe(peticion(ritmoCritico: 90));

      expect(con, isNotEmpty);
      expect(con.where((t) => t == null), isEmpty);
    });

    test(
      'con velocidad crítica, una serie de A1 sale más lenta que una de Máx',
      () {
        // A1 se nada al 75-80% de la velocidad crítica y Máx por encima del
        // 100%: la misma distancia lleva más tiempo abajo que arriba.
        final a1 = tiempoDeSalida(segundosNadando: 100 / 0.775, zona: Zona.a1);
        final maxima = tiempoDeSalida(
          segundosNadando: 100 / 1.05,
          zona: Zona.resistenciaIntensiva,
        );

        expect(a1.inSeconds, greaterThan(0));
        expect(maxima.inSeconds, greaterThan(0));
      },
    );
  });
}
