/// Cada parte se explica, y ninguna explicación habla de ella.
///
/// **T023, T024 y T025 — el hallazgo 5.** Una sesión se entrega como notación
/// y nada más: perfecta para quien sabe leerla, ruido para una desconocida que
/// instaló la app ayer.
///
/// El cerrojo de verdad es T024. Una explicación puede decir muchas cosas
/// ciertas sobre una serie; lo que no puede decir es **nada sobre quien la
/// lee**. El motor no la ha visto nadar, y la feature 013 construyó un mes
/// entero sobre decirlo en voz alta. Una plantilla que le dijera «te falta
/// agarre» sería criterio del entrenador delegado en un texto.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/generacion/explicacion_de_parte.dart';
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

  PeticionGeneracion peticion({required Categoria categoria, FaseAtr? fase}) {
    final dias = categoria.sesionesPorSemana > 7
        ? (categoria.sesionesPorSemana / 2).ceil()
        : categoria.sesionesPorSemana;

    return PeticionGeneracion(
      categoria: categoria,
      estiloObjetivo: Estilo.libre,
      pruebaObjetivo: '200 Libre',
      faseAtr: fase,
      componenteAcentuado: 'Base aerobia',
      diasDisponibles: [
        for (var i = 0; i < dias; i++) DateTime(2026, 12, 7 + i),
      ],
      longitudPiscina: 25,
      duracionSesionMinutos: 240,
    );
  }

  /// Todas las partes que el motor puede componer, en toda la matriz.
  List<(Categoria, FaseAtr?, Parte)> todasLasPartes() {
    final todas = <(Categoria, FaseAtr?, Parte)>[];
    for (final categoria in Categoria.values) {
      final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
      for (final fase in fases) {
        final resultado = Generador(
          biblioteca: biblioteca,
        ).generar(peticion(categoria: categoria, fase: fase));
        if (resultado is! MicrocicloGenerado) continue;

        for (final sesion in resultado.plan.sesiones) {
          for (final parte in sesion.partes) {
            todas.add((categoria, fase, parte));
          }
        }
      }
    }
    return todas;
  }

  group('SC-005 — ninguna parte se queda en blanco', () {
    test('o se explica, o dice por qué no', () {
      final partes = todasLasPartes();
      expect(partes, isNotEmpty, reason: 'sin partes no se prueba nada');

      for (final (categoria, fase, parte) in partes) {
        final explicacion = explicarLaParte(
          parte: parte,
          fase: fase,
          componenteAcentuado: 'Base aerobia',
        );

        if (explicacion.seExplica) {
          expect(
            explicacion.paraQueEs,
            isNotEmpty,
            reason: '${categoria.nombre} · ${parte.tipo.nombre}',
          );
        } else {
          expect(
            explicacion.noSePudoExplicar,
            isNotEmpty,
            reason: 'una parte sin explicar y sin motivo es un hueco mudo',
          );
          expect(explicacion.porQueEstaEsaSerie, isEmpty);
        }
      }
    });

    test('una parte vacía dice que está vacía, no un párrafo genérico', () {
      final explicacion = explicarLaParte(
        parte: const Parte(tipo: TipoParte.cierre),
      );

      expect(explicacion.seExplica, isFalse);
      expect(explicacion.noSePudoExplicar, contains('no tiene series'));
      expect(explicacion.paraQueEs, isEmpty);
      expect(explicacion.comoSeSiente, isNull);
    });
  });

  group('SC-006 — EL CERROJO: nada que se afirme sobre quien lee', () {
    /// Lo que una explicación nunca puede decir de ella.
    const sobreElla = [
      ' tu técnica',
      ' tu nivel',
      ' tu condición',
      'te falta',
      'tu error',
      'tus errores',
      'estás flojo',
      'estás floja',
      'deberías mejorar',
      'tu punto débil',
    ];

    test('en toda la matriz del motor, ni una vez', () {
      for (final (categoria, fase, parte) in todasLasPartes()) {
        final explicacion = explicarLaParte(
          parte: parte,
          fase: fase,
          componenteAcentuado: 'Base aerobia',
        );

        final texto = [
          explicacion.paraQueEs,
          ...explicacion.porQueEstaEsaSerie,
          explicacion.comoSeSiente ?? '',
          explicacion.noSePudoExplicar ?? '',
        ].join(' ').toLowerCase();

        for (final frase in sobreElla) {
          expect(
            texto,
            isNot(contains(frase)),
            reason:
                '${categoria.nombre} · ${fase?.nombre} · ${parte.tipo.nombre}: '
                'el motor no la ha visto nadar y afirma «$frase»',
          );
        }
      }
    });

    test('EL CONTROL: la lista de frases prohibidas sí caza algo', () {
      // Sin esto, la de arriba pasaría con una lista que no apareciera nunca
      // en ningún texto posible.
      const inventada = 'Esta parte corrige tu técnica porque te falta agarre.';

      expect(
        sobreElla.any((f) => inventada.toLowerCase().contains(f)),
        isTrue,
        reason: 'la lista no detecta ni una frase escrita para que la detecte',
      );
    });
  });

  group('FR-018 — el nombre del ejercicio, exacto', () {
    test('tal como la Biblioteca lo escribe', () {
      final conEjercicios = todasLasPartes()
          .map((t) => t.$3)
          .where((p) => p.series.any((s) => s.ejercicio != null));

      expect(
        conEjercicios,
        isNotEmpty,
        reason: 'sin ejercicios no se prueba el nombre de ninguno',
      );

      for (final parte in conEjercicios) {
        final explicacion = explicarLaParte(parte: parte);
        final texto = explicacion.porQueEstaEsaSerie.join(' ');

        for (final serie in parte.series) {
          final ejercicio = serie.ejercicio;
          if (ejercicio == null) continue;

          expect(
            texto,
            contains(ejercicio.nombre),
            reason:
                'el ejercicio «${ejercicio.nombre}» se reescribió o se abrevió',
          );
        }
      }
    });
  });

  group('lo que sí dice, lo dice de la sesión', () {
    test('cómo se siente sale de la banda más dura de la parte', () {
      final explicacion = explicarLaParte(
        parte: Parte(
          tipo: TipoParte.central,
          series: const [
            Serie(
              repeticiones: 4,
              distancia: 100,
              zona: Zona.a1,
              estilo: Estilo.libre,
            ),
            Serie(
              repeticiones: 2,
              distancia: 50,
              zona: Zona.at,
              estilo: Estilo.libre,
            ),
          ],
        ),
      );

      expect(
        explicacion.comoSeSiente,
        contains('${Zona.at.rpeMinimo} a ${Zona.at.rpeMaximo}'),
        reason: 'la parte llega a AT y promete el esfuerzo de A1',
      );
    });

    test('y la semana y la fase entran donde se dijo que entrarían', () {
      final explicacion = explicarLaParte(
        parte: Parte(
          tipo: TipoParte.inicial,
          series: const [
            Serie(
              repeticiones: 4,
              distancia: 100,
              zona: Zona.a1,
              estilo: Estilo.libre,
            ),
          ],
        ),
        fase: FaseAtr.acumulacion,
        componenteAcentuado: 'Técnica de eficiencia',
      );

      expect(explicacion.paraQueEs, contains('Técnica de eficiencia'));
      expect(explicacion.paraQueEs, contains('Acumulación'));
    });
  });
}
