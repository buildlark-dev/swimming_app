/// La semana cuadra, y lo duro se concentra en lugar de untarse.
///
/// **T007 y T008 — el hallazgo 6, y la razón de ser de la feature 014.**
///
/// El entrenador abrió su mes de prueba de técnica y leyó una sesión que la
/// propia app describía como «Técnica y drills a muy baja intensidad;
/// recuperación · Fase Acumulación» con `25 Nado Libre (Máx)` dentro: series a
/// RPE 7-10 en una sesión de recuperación. Sus palabras: *«si una persona lee
/// lo que arroja de una deja la app»*.
///
/// La causa era de unidad. `Presupuesto.zonasDeSesion` aplicaba el reparto de
/// la fase **dentro de cada sesión**, y su comentario lo decía como si fuera
/// una intención: «para poder repartir cada sesión con la misma distribución».
/// De ahí salían las dos cosas a la vez — todas las sesiones de la semana
/// idénticas, y una de técnica con Máx dentro.
///
/// **Lo que se mide aquí es el contenido, no el texto.** Que la descripción
/// diga la verdad es la historia 2 y tiene su propio archivo; lo de aquí es
/// que lo duro esté donde tiene que estar y no en todas partes.
///
/// Las cuatro semanas de Acumulación de su propio macrociclo son A1-A2, A2, A2
/// y A2 con un toque de A3 en una sola sesión. Ni un metro de AT ni de Máx.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/papeles_de_la_semana.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  PeticionGeneracion peticion({
    required Categoria categoria,
    FaseAtr? fase,
    int piscina = 25,
    int? semana,
    int? deCuantas,
  }) {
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
      longitudPiscina: piscina,
      duracionSesionMinutos: 240,
      semanaDelMesociclo: semana,
      semanasDelMesociclo: deCuantas,
    );
  }

  Plan componer(PeticionGeneracion cual) {
    final resultado = Generador(biblioteca: biblioteca).generar(cual);
    expect(
      resultado,
      isA<MicrocicloGenerado>(),
      reason: resultado is GeneracionImposible
          ? resultado.impedimentos.map((i) => i.explicacion).join(' | ')
          : 'no se pudo componer',
    );
    return (resultado as MicrocicloGenerado).plan;
  }

  /// Todas las combinaciones que el motor admite.
  void porCadaCombinacion(void Function(Categoria, FaseAtr?, Plan) comprobar) {
    for (final categoria in Categoria.values) {
      final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
      for (final fase in fases) {
        comprobar(
          categoria,
          fase,
          componer(peticion(categoria: categoria, fase: fase)),
        );
      }
    }
  }

  group('SC-001 — lo duro se concentra, no se unta', () {
    test(
      'donde la fase prescribe AT o Máx, alguna sesión se queda sin ellos',
      () {
        // **Es el hallazgo 6 por el lado del contenido.** Si lo duro se reparte
        // por igual, todas las sesiones llevan algo de Máx y ninguna puede ser
        // una sesión de técnica. Con el reparto de la semana, alguna se queda
        // limpia — que es lo que hace que exista una sesión de técnica de
        // verdad.
        porCadaCombinacion((categoria, fase, plan) {
          if (plan.sesiones.length < 2) return;

          final deLaSemana = <Zona>{
            for (final sesion in plan.sesiones) ..._bandasDe(sesion),
          };
          if (deLaSemana.intersection(bandasQueNoVanEnBase).isEmpty) return;

          final limpias = plan.sesiones.where(
            (s) => _bandasDe(s).intersection(bandasQueNoVanEnBase).isEmpty,
          );

          expect(
            limpias,
            isNotEmpty,
            reason:
                '${categoria.nombre} · ${fase?.nombre}: las '
                '${plan.sesiones.length} sesiones llevan trabajo duro. No queda '
                'ninguna para la técnica',
          );
        });
      },
    );

    test('el caso exacto del hallazgo: su mes de prueba de técnica', () {
      // Precompetitivo, Acumulación, primera semana de cuatro: el mes de
      // prueba que él eligió. Ninguna sesión puede llevar Máx.
      final plan = componer(
        peticion(
          categoria: Categoria.precompetitivo,
          fase: FaseAtr.acumulacion,
          semana: 1,
          deCuantas: 4,
        ),
      );

      for (final (i, sesion) in plan.sesiones.indexed) {
        expect(
          _bandasDe(sesion).intersection(bandasQueNoVanEnBase),
          isEmpty,
          reason:
              'la sesión $i de la primera semana de su Acumulación lleva '
              'trabajo duro: sus cuatro semanas no tienen ni un metro de AT '
              'ni de Máx',
        );
      }
    });
  });

  group('SC-003 — la semana no es la misma sesión repetida', () {
    test('con más de una banda prescrita, al menos dos sesiones difieren', () {
      porCadaCombinacion((categoria, fase, plan) {
        if (plan.sesiones.length < 2) return;

        // Una fase con una sola banda no tiene nada que diferenciar: las
        // categorías sin ATR trabajan todo en A1 a propósito.
        final bandas = <Zona>{
          for (final sesion in plan.sesiones) ..._bandasDe(sesion),
        };
        if (bandas.length < 2) return;

        final repartos = <String>{
          for (final sesion in plan.sesiones) _huellaDeZonas(sesion),
        };

        expect(
          repartos.length,
          greaterThan(1),
          reason:
              '${categoria.nombre} · ${fase?.nombre}: las '
              '${plan.sesiones.length} sesiones son la misma repetida',
        );
      });
    });

    test('EL CONTROL: una fase de una sola banda sí puede repetirse', () {
      // Sin esto, la de arriba parecería exigir variedad donde no la hay.
      // Iniciación trabaja todo en A1 por decisión de la metodología, y dos
      // sesiones iguales ahí son correctas.
      final plan = componer(peticion(categoria: Categoria.iniciacion));

      final bandas = <Zona>{
        for (final sesion in plan.sesiones) ..._bandasDe(sesion),
      };
      expect(bandas, {Zona.a1});
    });
  });

  group('SC-002 — el volumen lo manda la categoría, y no cede', () {
    test('cada sesión cae dentro del rango de su categoría', () {
      porCadaCombinacion((categoria, fase, plan) {
        for (final (i, sesion) in plan.sesiones.indexed) {
          expect(
            categoria.volumenPorSesion.contiene(sesion.metros),
            isTrue,
            reason:
                '${categoria.nombre} · ${fase?.nombre}: la sesión $i tiene '
                '${sesion.metros} m',
          );
        }
      });
    });

    test('y la semana no se queda sin zonas', () {
      porCadaCombinacion((categoria, fase, plan) {
        final deLaSemana = <Zona>{
          for (final sesion in plan.sesiones) ..._bandasDe(sesion),
        };
        expect(
          deLaSemana,
          isNotEmpty,
          reason: '${categoria.nombre}: una semana sin zonas no prueba nada',
        );
      });
    });
  });
}

Set<Zona> _bandasDe(Sesion sesion) => {
  for (final parte in sesion.partes)
    for (final serie in parte.series)
      if (serie.zona != null) serie.zona!,
};

String _huellaDeZonas(Sesion sesion) {
  final metros = <Zona, int>{};
  for (final parte in sesion.partes) {
    for (final serie in parte.series) {
      final zona = serie.zona;
      if (zona == null) continue;
      metros[zona] = (metros[zona] ?? 0) + serie.metros;
    }
  }
  return [
    for (final zona in Zona.values) '${zona.name}:${metros[zona] ?? 0}',
  ].join('|');
}
