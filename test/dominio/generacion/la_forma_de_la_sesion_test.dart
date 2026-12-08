/// La forma de la sesión: foco técnico propio y estilos que rotan.
///
/// **T032 — el hallazgo 7.** «La metodología de la sesión no concuerda con las
/// de la carpeta de Planificaciones.»
///
/// Lo que su macrociclo hace y el motor no hacía: la parte inicial rota los
/// cuatro estilos a lo largo de las sesiones —su hoja se llama literalmente
/// «Rotación de estilos en la parte inicial (39 sesiones)»— mientras la serie
/// central se queda en el estilo objetivo. Lo que rota es la técnica, no la
/// prueba.
///
/// **T031 y T033 —los intervalos— no están aquí**, y el motivo está escrito en
/// la spec: un tiempo de salida se calcula desde la velocidad crítica de quien
/// nada, y el motor no la conoce ni debe suponerla. Queda como entrada
/// pendiente del entrenador, igual que la progresión antes de que la dictara.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  PeticionGeneracion peticion({
    Categoria categoria = Categoria.precompetitivo,
    FaseAtr? fase = FaseAtr.acumulacion,
    List<String> diagnostico = const [],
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
      longitudPiscina: 25,
      duracionSesionMinutos: 240,
      diagnosticoTecnico: diagnostico,
      semanaDelMesociclo: semana,
      semanasDelMesociclo: deCuantas,
    );
  }

  Plan componer(PeticionGeneracion cual) =>
      (Generador(biblioteca: biblioteca).generar(cual) as MicrocicloGenerado)
          .plan;

  group('FR-020 — cada sesión tiene su propio foco técnico', () {
    test('las tres de la semana no trabajan lo mismo', () {
      final plan = componer(peticion());

      final focos = {for (final s in plan.sesiones) s.objetivoTecnico};

      expect(
        focos.length,
        plan.sesiones.length,
        reason: 'las sesiones de la semana comparten foco técnico: $focos',
      );
    });

    test('y la rotación sigue a lo largo del mesociclo', () {
      // Su hoja rota los cuatro estilos sobre las 39 sesiones del macrociclo,
      // no sobre cada semana: la semana 2 continúa donde acabó la 1.
      final primera = componer(peticion(semana: 1, deCuantas: 4));
      final segunda = componer(peticion(semana: 2, deCuantas: 4));

      expect(
        segunda.sesiones.first.objetivoTecnico,
        isNot(primera.sesiones.first.objetivoTecnico),
        reason: 'la segunda semana reinicia la rotación en vez de seguirla',
      );
    });

    test('EL CONTROL: con un diagnóstico el foco no se mueve', () {
      // La sección 15 manda: la selección técnica parte del error observado, y
      // un error visto en Libre se corrige con ejercicios de Libre. Rotar ahí
      // rompía el vínculo y hacía que el motor declarara vacíos de Biblioteca
      // que no existen.
      final plan = componer(peticion(diagnostico: const ['agarre del agua']));

      final focos = {for (final s in plan.sesiones) s.objetivoTecnico};
      expect(focos, hasLength(1));
      expect(focos.single, contains(Estilo.libre.nombre));
    });
  });

  group('FR-021 — los estilos rotan', () {
    test('los cuatro aparecen a lo largo de un mesociclo', () {
      final vistos = <String>{};

      for (var semana = 1; semana <= 4; semana++) {
        final plan = componer(peticion(semana: semana, deCuantas: 4));
        for (final sesion in plan.sesiones) {
          vistos.add(sesion.objetivoTecnico);
        }
      }

      // Los cuatro estilos de competencia, que son los que su hoja rota.
      for (final estilo in [
        Estilo.libre,
        Estilo.espalda,
        Estilo.pecho,
        Estilo.mariposa,
      ]) {
        expect(
          vistos.any((foco) => foco.contains(estilo.nombre)),
          isTrue,
          reason: '${estilo.nombre} no aparece en todo el mesociclo',
        );
      }
    });

    test('y la serie central se queda en el estilo objetivo', () {
      // Lo que rota es la técnica, no la prueba. Su serie central es
      // «Libre dominante» las cuatro semanas.
      final plan = componer(peticion());

      for (final sesion in plan.sesiones) {
        final central = sesion.parteDe(TipoParte.central);
        final estilos = {
          for (final serie in central.series)
            if (serie.estilo != null) serie.estilo!,
        };

        expect(
          estilos,
          contains(Estilo.libre),
          reason: 'la serie central dejó de trabajar la prueba objetivo',
        );
      }
    });
  });
}
