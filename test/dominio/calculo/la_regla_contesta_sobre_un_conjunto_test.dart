/// La regla de «qué toca hoy», ensanchada a un conjunto de sesiones (FR-003).
///
/// **Una regla, dos puertas.** `queTocaHoy` contesta sobre un plan y
/// `queTocaDeEstas` sobre la lista de sesiones que sea; la segunda tiene el
/// cuerpo y la primera delega. Lo que se prueba aquí es que las dos contestan
/// lo mismo y que ninguna de las reglas viejas cambió al moverse.
///
/// Por qué hacía falta: el `Análisis` del entrenador lee un macrociclo entero
/// con sus mesociclos aplanados en una sola lista, y necesitaba esta misma
/// decisión sobre esa lista. Escribir una segunda para aquella pantalla sería el
/// defecto de la feature 009, que hacía que el Home dijera «Hoy no hay sesión»
/// un día que sí tenía.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';

import '../analisis/dobles_de_analisis.dart';

void main() {
  final hoy = DateTime(2026, 12, 17);

  Sesion sesion(String id, DateTime? fecha) => sesionDe(id: id, fecha: fecha);

  group('contesta sobre un conjunto suelto', () {
    test('hay sesión hoy: la devuelve', () {
      final sesiones = [
        sesion('ayer', DateTime(2026, 12, 16)),
        sesion('hoy', hoy),
        sesion('mañana', DateTime(2026, 12, 18)),
      ];

      final respuesta = queTocaDeEstas(sesiones, hoy);

      expect(respuesta, isA<SesionDeHoy>());
      expect((respuesta as SesionDeHoy).sesion.id, 'hoy');
    });

    test('no hay hoy: la siguiente, y la más cercana', () {
      final sesiones = [
        sesion('dentro-de-un-mes', DateTime(2027, 1, 17)),
        sesion('pasado-mañana', DateTime(2026, 12, 19)),
        sesion('ayer', DateTime(2026, 12, 16)),
      ];

      final respuesta = queTocaDeEstas(sesiones, hoy);

      expect(respuesta, isA<SinSesionHoy>());
      final sin = respuesta as SinSesionHoy;
      expect(
        sin.siguiente.id,
        'pasado-mañana',
        reason: 'la más cercana por delante, no la más lejana',
      );
      expect(sin.cuando, DateTime(2026, 12, 19));
      expect(sin.diasDesde(hoy), 2);
    });

    test('nada por delante: lo dice', () {
      final sesiones = [
        sesion('la-semana-pasada', DateTime(2026, 12, 10)),
        sesion('ayer', DateTime(2026, 12, 16)),
      ];

      expect(queTocaDeEstas(sesiones, hoy), isA<SinSesionesPorDelante>());
    });

    test('un conjunto vacío no revienta: no queda ninguna', () {
      expect(queTocaDeEstas(const [], hoy), isA<SinSesionesPorDelante>());
    });
  });

  group('lo que la regla arrastra sin cambiar', () {
    test('una sesión sin fecha no es la de hoy ni la próxima', () {
      final sesiones = [sesion('sin-fecha', null)];

      expect(
        queTocaDeEstas(sesiones, hoy),
        isA<SinSesionesPorDelante>(),
        reason:
            'suponerle un día a una sesión sin fecha sería inventar (regla R3)',
      );
      expect(laQueVieneDeEstas(sesiones, hoy), isNull);
    });

    test('la hora no cuenta: la de hoy a las 18:00 sigue siendo la de hoy', () {
      final sesiones = [sesion('hoy-por-la-tarde', DateTime(2026, 12, 17, 18))];

      final respuesta = queTocaDeEstas(
        sesiones,
        DateTime(2026, 12, 17, 6),
      );

      expect(
        respuesta,
        isA<SesionDeHoy>(),
        reason:
            'con instantes en vez de fechas, quien abre la app por la mañana '
            'vería que su sesión «todavía no ha empezado»',
      );
    });

    test('la que viene es posterior a hoy aunque hoy haya sesión', () {
      final sesiones = [
        sesion('hoy', hoy),
        sesion('el-sábado', DateTime(2026, 12, 19)),
      ];

      expect(queTocaDeEstas(sesiones, hoy), isA<SesionDeHoy>());
      expect(
        laQueVieneDeEstas(sesiones, hoy)?.id,
        'el-sábado',
        reason:
            'es la distinción que el hallazgo 8 del recorrido de la PWA pidió: '
            'qué toca hoy no dice nada de lo que viene',
      );
    });
  });

  group('las dos puertas dan la misma respuesta', () {
    test('sobre el mismo plan, para cada uno de los tres casos', () {
      final casos = <String, List<Sesion>>{
        'con sesión hoy': [sesion('hoy', hoy)],
        'sin sesión hoy': [sesion('mañana', DateTime(2026, 12, 18))],
        'nada por delante': [sesion('ayer', DateTime(2026, 12, 16))],
      };

      // Regla de la 017: afirmar primero que los tres casos están.
      expect(casos, hasLength(3));

      for (final entrada in casos.entries) {
        final plan = mesociclo(id: 'plan-1', sesiones: entrada.value);

        final porElPlan = queTocaHoy(plan, hoy);
        final porElConjunto = queTocaDeEstas(plan.sesiones, hoy);

        expect(
          porElPlan.runtimeType,
          porElConjunto.runtimeType,
          reason:
              '«dos puertas, una regla» quiere decir esto y nada más, '
              'en el caso «${entrada.key}»',
        );
      }
    });

    test('y lo mismo para la que viene', () {
      final plan = mesociclo(
        id: 'plan-1',
        sesiones: [sesion('hoy', hoy), sesion('el-sábado', DateTime(2026, 12, 19))],
      );

      expect(
        laSesionQueViene(plan, hoy)?.id,
        laQueVieneDeEstas(plan.sesiones, hoy)?.id,
      );
    });
  });
}
