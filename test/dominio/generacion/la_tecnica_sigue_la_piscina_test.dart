/// La técnica mide lo que mide la piscina.
///
/// **La regla es física antes que metodológica**, y eso fue lo que la hizo
/// obvia: en una piscina de 50 m no hay pared a los 25, así que un drill de
/// 25 m ahí no se puede terminar. Solo existe como `25 drill + 25 N`, que es
/// por lo que el entrenador ató las dos cosas en una sola frase el 2026-12-09:
/// desbloquear la técnica según la longitud de piscina **y** la repetición
/// compuesta.
///
/// Así que esta prueba no comprueba una preferencia: comprueba que el motor no
/// escriba una distancia que la piscina no permite nadar.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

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

  group('la técnica sigue la longitud de la piscina', () {
    for (final categoria in Categoria.values) {
      for (final fase in FaseAtr.values) {
        test('${categoria.nombre} · ${fase.nombre}: en piscina de 50 ningún '
            'tramo técnico mide algo que no se pueda nadar', () {
          final sesiones = sesionesDe(
            categoria: categoria,
            fase: fase,
            longitudPiscina: 50,
          );
          if (sesiones.isEmpty) return;

          for (final sesion in sesiones) {
            for (final serie in sesion.todasLasSeries) {
              if (!serie.esTecnica) continue;

              if (serie.tramos.isEmpty) {
                // Una serie técnica simple se nada entera: su distancia tiene
                // que ser múltiplo del largo.
                expect(
                  serie.distancia % 50,
                  0,
                  reason:
                      '${categoria.nombre} · ${fase.nombre}: '
                      '${serie.repeticiones}×${serie.distancia} técnico en '
                      'piscina de 50 m',
                );
                continue;
              }

              // Una compuesta sí puede llevar tramos de 25: el tramo técnico
              // acaba en mitad de piscina y el siguiente la termina nadando.
              // Lo que no puede es dejar un tramo colgando sin pared donde
              // acabar, así que **la suma del ciclo** es lo que debe caber.
              final suma = serie.tramos.fold(
                0,
                (total, tramo) => total + tramo.distancia,
              );
              expect(
                suma % 50,
                0,
                reason:
                    '${categoria.nombre} · ${fase.nombre}: los tramos suman '
                    '$suma m, que no cierra en la pared de una piscina de 50',
              );
            }
          }
        });
      }
    }

    // **Aquí está la regla que de verdad decide**, y el control de la T055 la
    // midió: en piscina de 50 el filtro general de
    // `como_se_escribe_una_serie.dart` ya descarta toda distancia que no sea
    // múltiplo del largo, así que pedir «en piscina de 50 no hay drills de 25»
    // no puede fallar nunca. Lo que `distanciasTecnicas` cambia es la piscina
    // corta: antes de la 015 pedía `[50, 25]` y el motor elegía la más larga,
    // así que un drill ocupaba dos largos. Un drill es un largo.
    test('en piscina de 25 un drill simple mide un largo, no dos', () {
      final sesiones = sesionesDe(
        categoria: Categoria.precompetitivo,
        fase: FaseAtr.acumulacion,
        longitudPiscina: 25,
      );
      final simples = sesiones
          .expand((s) => s.todasLasSeries)
          .where((x) => x.esTecnica && x.tramos.isEmpty);

      expect(simples, isNotEmpty, reason: 'sin técnica no hay nada que medir');
      expect(
        simples.map((x) => x.distancia).toSet(),
        {25},
        reason:
            'un drill en piscina de 25 se hace en un largo: elegir 50 era '
            'elegir la distancia más larga que cabía, no la que corresponde',
      );
    });
  });
}
