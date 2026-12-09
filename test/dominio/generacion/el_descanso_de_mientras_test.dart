/// Lo de mientras: descanso sin salida, y la invitación al test.
///
/// **T070 a T072.** La regla la cerró el entrenador el 2026-12-08:
///
/// > El A2 de la hoja es específico para unos cuantos, pero cada deportista
/// > debe tener su propio A2 […] acá estamos hablando de una persona.
///
/// y con ella la salida: proponer el test, y mientras tanto sugerir solo
/// tiempos de descanso entre repeticiones según la intensidad del ejercicio.
///
/// Lo que estas pruebas cierran es que **los dos caminos no se mezclan**. Una
/// serie con salida calculada ya lleva el descanso dentro, así que sugerirlo
/// aparte lo contaría dos veces; una serie sin salida lo lleva aparte o no lo
/// lleva. Y que el supuesto **caduca**: lo que se le dice al entrenador y lo
/// que ella lee nombran las dos marcas que lo hacen desaparecer.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/generacion/descansos.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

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

  MicrocicloGenerado generar({double? ritmoCritico}) =>
      Generador(
            biblioteca: biblioteca,
          ).generar(peticion(ritmoCritico: ritmoCritico))
          as MicrocicloGenerado;

  group('T070 — sin salida, la serie sí lleva descanso', () {
    test('toda serie con zona lo lleva', () {
      final plan = generar().plan;

      final conZona = [
        for (final sesion in plan.sesiones)
          for (final parte in sesion.partes)
            for (final serie in parte.series)
              if (serie.zona != null) serie,
      ];

      expect(conZona, isNotEmpty);
      expect(
        conZona.where((s) => descansoSugeridoDe(s) == null),
        isEmpty,
        reason: 'una serie sin salida y sin descanso no dice nada',
      );
    });

    test('y crece con la intensidad, que es la regla que él dio', () {
      Duration de(Zona zona) =>
          descansoSugeridoDe(Serie(distancia: 100, zona: zona))!;

      var anterior = Duration.zero;
      for (final zona in [
        Zona.a1,
        Zona.a2,
        Zona.a3,
        Zona.at,
        Zona.resistenciaIntensiva,
        Zona.velocidad,
        Zona.explosivo,
      ]) {
        final descanso = de(zona);
        expect(
          descanso,
          greaterThan(anterior),
          reason: '${zona.abreviatura} descansa igual o menos que la anterior',
        );
        anterior = descanso;
      }
    });

    test('su 20" de A2 sigue siendo su 20"', () {
      // Es el único ancla escrita que hay: el `/ 20"` de sus series técnicas.
      expect(
        descansoSugeridoDe(Serie(distancia: 50, zona: Zona.a2)),
        const Duration(seconds: 20),
      );
    });
  });

  group('T071 — los dos caminos no se mezclan', () {
    test('con salida calculada, no hay descanso suelto', () {
      // El descanso ya está dentro del tiempo de salida. Sugerirlo aparte
      // sería mandarla a descansar dos veces.
      final plan = generar(ritmoCritico: 90).plan;

      final series = [
        for (final sesion in plan.sesiones)
          for (final parte in sesion.partes) ...parte.series,
      ];

      expect(series.where((s) => s.tiempoSalida != null), isNotEmpty);
      expect(
        series.where(
          (s) => s.tiempoSalida != null && descansoSugeridoDe(s) != null,
        ),
        isEmpty,
      );
    });

    test('sin zona no hay descanso, porque la regla es por intensidad', () {
      expect(descansoSugeridoDe(const Serie(distancia: 100)), isNull);
    });

    test('EL CONTROL: el descanso no está en la notación', () {
      // Es derivado, como la explicación de la parte: la notación es la del
      // entrenador y añadirle un campo que él no escribe la cambiaría. Si el
      // descanso se colara ahí, el viaje redondo de 002 lo delataría.
      const renderizado = Renderizador();
      final serie = Serie(distancia: 100, repeticiones: 4, zona: Zona.a2);

      expect(descansoSugeridoDe(serie), isNotNull);
      expect(renderizado.serie(serie), isNot(contains('20')));
    });
  });

  group('T072 — el supuesto caduca, y dice cómo', () {
    test('lo que él lee nombra las dos marcas', () {
      expect(descripcionDelSupuestoDeDescanso, contains('200'));
      expect(descripcionDelSupuestoDeDescanso, contains('400'));
      expect(descripcionDelSupuestoDeDescanso, contains('velocidad crítica'));
    });

    test('lo que ella lee también, y en su idioma', () {
      expect(invitacionAlTest, contains('200'));
      expect(invitacionAlTest, contains('400'));
      expect(invitacionAlTest, contains('descanso'));
    });

    test('y el plan lo declara solo cuando lo usa', () {
      final sin = generar();
      final con = generar(ritmoCritico: 90);

      bool loDeclara(List<Supuesto> supuestos) =>
          supuestos.any((s) => s.motivo == descripcionDelSupuestoDeDescanso);

      expect(loDeclara(sin.supuestos), isTrue);
      expect(
        loDeclara(con.supuestos),
        isFalse,
        reason: 'con velocidad crítica no hay nada que suponer',
      );
    });
  });
}
