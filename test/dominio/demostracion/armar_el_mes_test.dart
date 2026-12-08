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
      diasQueEntrena: diasDePrueba(categoria),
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

  group('los días de una semana son los que ella dijo (hallazgo 10)', () {
    test('tres sesiones caen en sus tres días, no en tres seguidos', () {
      // Lunes 7. Ella entrena martes, jueves y sábado.
      expect(
        diasDeLaSemana(
          empieza: empieza,
          sesiones: 3,
          diasQueEntrena: const [2, 4, 6],
        ),
        [DateTime(2026, 12, 8), DateTime(2026, 12, 10), DateTime(2026, 12, 12)],
      );
    });

    test('EL CONTROL: con otros días, otras fechas', () {
      // Sin esto, la de arriba pasaría con una función que siguiera repartiendo
      // en días consecutivos y diera la casualidad de empezar un martes.
      expect(
        diasDeLaSemana(
          empieza: empieza,
          sesiones: 3,
          diasQueEntrena: const [1, 3, 5],
        ),
        [DateTime(2026, 12, 7), DateTime(2026, 12, 9), DateTime(2026, 12, 11)],
      );
    });

    test('la semana se cuenta desde el día que eligió, no desde el lunes', () {
      // FR-018. Elige un sábado y entrena lunes: su sesión es el lunes que
      // viene, dentro de los siete días siguientes, y no el lunes anterior.
      expect(
        diasDeLaSemana(
          empieza: DateTime(2026, 12, 12),
          sesiones: 1,
          diasQueEntrena: const [1],
        ),
        [DateTime(2026, 12, 14)],
      );
    });

    test('cada día de la semana sale una vez y solo una', () {
      // La ventana es de siete días: si saliera dos veces, un microciclo
      // pisaría al siguiente.
      for (var dia = 1; dia <= 7; dia++) {
        expect(
          diasDeLaSemana(
            empieza: empieza,
            sesiones: 1,
            diasQueEntrena: [dia],
          ).single.weekday,
          dia,
        );
      }
    });

    test('diez sesiones en cinco días son dos y dos', () {
      // Alto Rendimiento hace dobles sesiones, y `ValidacionPeticion` lo dice
      // con esas palabras: «no necesita un día por sesión».
      final dias = diasDeLaSemana(
        empieza: empieza,
        sesiones: 10,
        diasQueEntrena: const [1, 2, 3, 4, 5],
      );

      expect(dias.length, 10);
      expect(dias.toSet().length, 5);
      expect(dias.first, dias[1], reason: 'dos sesiones el primer día');
      expect(
        dias,
        orderedEquals(<DateTime>[...dias]..sort()),
        reason: 'el motor pone la sesión i en el día i: van en calendario',
      );
    });

    test('lo que sobra se reparte, y cae en sus primeros días', () {
      // Diez sesiones en seis días: cuatro dobles y dos sencillos.
      final dias = diasDeLaSemana(
        empieza: empieza,
        sesiones: 10,
        diasQueEntrena: const [1, 2, 3, 4, 5, 6],
      );

      expect(dias.length, 10);
      expect(dias.toSet().length, 6);
      final cuantas = <DateTime, int>{};
      for (final dia in dias) {
        cuantas[dia] = (cuantas[dia] ?? 0) + 1;
      }
      expect(cuantas.values.toList(), [2, 2, 2, 2, 1, 1]);
    });

    test('sin ningún día marcado no hay fechas que inventar', () {
      expect(
        diasDeLaSemana(empieza: empieza, sesiones: 3, diasQueEntrena: const []),
        isEmpty,
      );
    });

    test('nunca pasa de siete días', () {
      for (final categoria in Categoria.values) {
        final dias = diasDeLaSemana(
          empieza: empieza,
          sesiones: categoria.sesionesPorSemana,
          diasQueEntrena: diasDePrueba(categoria),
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

  group('cuántos días hacen falta', () {
    test('uno por sesión hasta siete', () {
      for (var sesiones = 1; sesiones <= 7; sesiones++) {
        expect(diasQueHacenFalta(sesiones), sesiones);
      }
    });

    test('de ahí en adelante, dobles', () {
      expect(diasQueHacenFalta(8), 4);
      expect(diasQueHacenFalta(9), 5);
      expect(diasQueHacenFalta(10), 5);
    });

    test('y las cinco categorías caben en la semana', () {
      for (final categoria in Categoria.values) {
        expect(
          diasQueHacenFalta(categoria.sesionesPorSemana),
          inInclusiveRange(1, 7),
          reason: '${categoria.nombre} no cabría en siete días',
        );
      }
    });
  });

  group('el mes se niega si los días no son los que su categoría pide', () {
    ResultadoDelMes conDias(List<int> dias, {Categoria? categoria}) =>
        armarElMes(
          estructura: estructuraDePrueba(
            categoria: categoria ?? Categoria.precompetitivo,
          ),
          nadadorId: 'n-ana',
          longitudPiscina: 25,
          empieza: empieza,
          diasQueEntrena: dias,
          biblioteca: biblioteca,
          versionMetodologia: '3.6.0',
        );

    test('con menos días de los que hacen falta', () {
      // Precompetitivo entrena tres veces: dos días serían dobles que la
      // metodología reserva a Alto Rendimiento, y nadie lo habría dicho.
      final resultado = conDias(const [2, 4]);

      expect(resultado, isA<NoSePudoArmar>());
      expect(
        (resultado as NoSePudoArmar).impedimentos.single.campo,
        'diasQueEntrena',
      );
    });

    test('con más días de los que hacen falta', () {
      // Cinco días marcados dejarían dos vacíos sin decírselo.
      expect(conDias(const [1, 2, 3, 4, 5]), isA<NoSePudoArmar>());
    });

    test('sin ninguno', () {
      expect(conDias(const []), isA<NoSePudoArmar>());
    });

    test('con un día que no existe', () {
      expect(conDias(const [1, 3, 9]), isA<NoSePudoArmar>());
    });

    test('EL CONTROL: con los días justos sí se arma', () {
      // Sin esto, los cuatro de arriba pasarían con una función que se negara
      // siempre.
      expect(conDias(const [1, 3, 5]), isA<MesArmado>());
    });
  });
}
