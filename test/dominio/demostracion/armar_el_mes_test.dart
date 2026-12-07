/// Armar el mes: cuatro microciclos, 28 días, y ni un reloj.
///
/// **`armarElMes` es pura y total, y eso es una decisión de arquitectura, no de
/// estilo** (decisión D1). Este mes se compone en el teléfono de ella porque es
/// la única forma de cumplir SC-007: una menor sin autorización de su acudiente
/// entrena sin que ni un campo suyo salga del dispositivo, y un mes generado en
/// el servidor sería un mes escrito en el servidor.
///
/// De ahí que `empieza` llegue como argumento. Una función que preguntara la
/// fecha al reloj no se podría probar dos veces con el mismo resultado, y sin
/// eso no se puede prometer que su mes no cambió solo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  MesArmado armar({
    Categoria categoria = Categoria.precompetitivo,
    int longitudPiscina = 25,
    DateTime? desde,
  }) {
    final resultado = armarElMes(
      estructura: estructuraDePrueba(categoria: categoria),
      nadadorId: 'n-ana',
      longitudPiscina: longitudPiscina,
      empieza: desde ?? empieza,
      biblioteca: biblioteca,
      versionMetodologia: '3.6.0',
    );

    expect(
      resultado,
      isA<MesArmado>(),
      reason:
          'una estructura confirmada tiene que poder componerse: el servidor '
          'comprueba la fase, la frecuencia y la duración antes de guardarla',
    );
    return resultado as MesArmado;
  }

  group('cuatro microciclos y veintiocho días', () {
    test('el mes lleva cuatro microciclos, numerados', () {
      // FR-017. La metodología cuenta en microciclos y un mes del calendario
      // no se divide en ellos: cuatro semanas es la decisión de la spec.
      final mes = armar().mes;

      expect(mes.plan.microciclos.length, microciclosDeUnMes);
      expect(mes.plan.microciclos.length, 4);
      expect(mes.plan.microciclos.map((m) => m.orden).toList(), [1, 2, 3, 4]);
      expect(
        mes.plan.microciclos.map((m) => m.id).toSet().length,
        4,
        reason: 'cuatro identificadores distintos, o las sesiones se mezclan',
      );
    });

    test('dura 28 días contados desde el día que eligió', () {
      final mes = armar().mes;

      expect(mes.empieza, empieza);
      expect(mes.termina.difference(mes.empieza).inDays, 28);
      expect(mes.semanas, 4);
    });

    test('cada microciclo nombra lo que se acentúa, no su posición', () {
      // La metodología lo exige: «técnica de eficiencia», no «Acumulación 1».
      // `Microciclo.nombraElObjetivoReal` ya es la regla; esto comprueba que
      // los cuatro la cumplen.
      for (final microciclo in armar().mes.plan.microciclos) {
        expect(
          microciclo.nombraElObjetivoReal,
          isTrue,
          reason: '«${microciclo.nombre}» no dice qué se acentúa',
        );
      }
    });

    test('todas las sesiones caen dentro del mes, y ninguna sin fecha', () {
      // Sin fecha, la sesión no se puede hacer «hoy» y la regla que vigila que
      // no se registre una sesión futura no tiene qué leer (garantía R8).
      final mes = armar().mes;

      for (final sesion in mes.plan.sesiones) {
        expect(sesion.fecha, isNotNull, reason: 'una sesión sin fecha');
        expect(
          sesion.fecha!.isBefore(mes.empieza),
          isFalse,
          reason: 'una sesión antes de empezar',
        );
        expect(
          sesion.fecha!.isAfter(mes.termina),
          isFalse,
          reason: 'una sesión después de terminar',
        );
      }
    });

    test('cada sesión pertenece a uno de los cuatro microciclos', () {
      final mes = armar().mes;
      final ids = mes.plan.microciclos.map((m) => m.id).toSet();

      for (final sesion in mes.plan.sesiones) {
        expect(ids, contains(sesion.microcicloId));
      }
    });

    test('la primera semana empieza el día que eligió', () {
      // FR-018: el mes empieza el día que ella dijo, no el lunes siguiente.
      final mes = armar(desde: DateTime(2026, 12, 9)).mes;
      final primeras = mes.plan.sesiones
          .where((s) => s.microcicloId == 'mc-1')
          .toList();

      expect(primeras.first.fecha, DateTime(2026, 12, 9));
    });
  });

  group('el plan que lleva', () {
    test('nace publicado e inmutable, y generado', () {
      // FR-029 y decisión D6: «solo lectura al vencer» no es un estado al que
      // haya que llegar, es el único que tuvo. Y `OrigenPlan` no se amplía.
      final mes = armar().mes;

      expect(mes.plan.estado, EstadoPlan.publicado);
      expect(mes.plan.estado.esInmutable, isTrue);
      expect(mes.plan.origen, OrigenPlan.automatico);
    });

    test('lleva la versión de la metodología con que se compuso', () {
      expect(armar().mes.plan.versionMetodologia, '3.6.0');
      expect(armar().mes.versionMetodologia, '3.6.0');
    });

    test('lleva la instantánea de auditoría, en el formato de siempre', () {
      // El mismo que guarda un plan firmado desde la feature 001.
      final auditoria = armar().mes.auditoria;

      expect(auditoria['cumpleTodo'], isA<bool>());
      expect(auditoria['criterios'], isA<Map<String, dynamic>>());
      expect(
        (auditoria['criterios'] as Map).length,
        11,
        reason: 'los once criterios, cumplan o no',
      );
    });

    test('lleva su piscina, que es el único dato de ella que entra', () {
      expect(armar(longitudPiscina: 50).mes.longitudPiscina, 50);
      expect(armar(longitudPiscina: 50).mes.plan.longitudPiscina, 50);
    });

    test('y de quién salió: la versión exacta y su nombre', () {
      // FR-006 y FR-009a.
      final mes = armar().mes;

      expect(mes.estructuraId, 'e-1');
      expect(mes.estructuraVersion, 1);
      expect(mes.confirmadaPor, 'Sebastián Gallón');
    });
  });

  group('los días de una semana', () {
    test('tres sesiones son tres días consecutivos', () {
      expect(diasDeLaSemana(empieza: empieza, sesiones: 3), [
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 8),
        DateTime(2026, 12, 9),
      ]);
    });

    test('diez sesiones son cinco días, dos y dos', () {
      // Alto Rendimiento hace dobles sesiones, y `ValidacionPeticion` lo dice
      // con esas palabras: «no necesita un día por sesión».
      final dias = diasDeLaSemana(empieza: empieza, sesiones: 10);

      expect(dias.length, 10);
      expect(dias.toSet().length, 5);
      expect(dias.first, dias[1], reason: 'dos sesiones el primer día');
    });

    test('nunca pasa de siete días', () {
      for (final categoria in Categoria.values) {
        final dias = diasDeLaSemana(
          empieza: empieza,
          sesiones: categoria.sesionesPorSemana,
        );
        expect(
          dias.toSet().length,
          lessThanOrEqualTo(7),
          reason:
              '${categoria.nombre} se saldría de la semana, y el microciclo '
              'siguiente empieza el día 8',
        );
      }
    });
  });
}
