/// El mes que ella tiene, y lo que pasa cuando se acaba.
///
/// **La decisión que estas pruebas fijan**: al vencer el mes **no se escribe
/// nada**. `termina` se guarda al nacer y «venció» es una comparación con hoy.
/// Eso hace que «solo lectura» sea la ausencia de una regla de escritura desde
/// el primer segundo —`allow update: if false`— en lugar de una bandera que
/// alguien tenga que acordarse de poner, y que no haga falta ningún trabajo
/// programado (FR-029, decisión D2).
///
/// Por eso aquí se comprueba también que **no exista** un campo `terminado`: si
/// existiera, habría dos fuentes de verdad sobre lo mismo y una de ellas se
/// podría quedar atrás.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

void main() {
  final empieza = DateTime(2026, 12, 6);

  MesDeDemostracion mes({DateTime? desde}) => MesDeDemostracion(
    nadadorId: 'n-ana',
    estructuraId: 'e-1',
    estructuraVersion: 1,
    confirmadaPor: 'Sebastián Gallón',
    componenteAcentuado: 'Base aerobia',
    empieza: desde ?? empieza,
    plan: Plan(
      nombre: 'Mes de demostración',
      categoria: Categoria.precompetitivo,
      estiloObjetivo: Estilo.libre,
      pruebaObjetivo: '200 Libre',
      estado: EstadoPlan.publicado,
      origen: OrigenPlan.automatico,
    ),
    longitudPiscina: 25,
    versionMetodologia: '3.6.0',
    auditoria: const <String, dynamic>{'cumple': true},
  );

  group('cuatro semanas, contadas desde el día que eligió', () {
    test('termina 28 días después de empezar', () {
      // FR-017 y la suposición de la spec: un mes son cuatro semanas, porque
      // la metodología cuenta en microciclos y un mes del calendario no se
      // divide en ellos.
      expect(mes().termina, DateTime(2027, 1, 3));
      expect(mes().termina.difference(mes().empieza).inDays, 28);
    });

    test('dura cuatro microciclos', () {
      expect(mes().semanas, 4);
    });
  });

  group('venció o no venció: una comparación, no un campo', () {
    test('el día que empieza, no ha terminado', () {
      expect(mes().haTerminado(empieza), isFalse);
    });

    test('el último día, todavía no ha terminado', () {
      expect(mes().haTerminado(DateTime(2027, 1, 3)), isFalse);
    });

    test('el día siguiente, sí', () {
      expect(mes().haTerminado(DateTime(2027, 1, 4)), isTrue);
    });

    test('a mitad de camino quedan los días que quedan', () {
      expect(mes().diasQueQuedan(DateTime(2026, 12, 20)), 14);
    });

    test('vencido, no quedan días negativos', () {
      // Un «quedan -9 días» en una pantalla es un defecto visible.
      expect(mes().diasQueQuedan(DateTime(2027, 1, 12)), 0);
    });

    test('el aviso sale antes de que termine, no después', () {
      // FR-032: se le avisa **antes** de que acabe, y se le dice claramente
      // una vez acabó.
      expect(mes().convieneAvisar(DateTime(2026, 12, 30)), isTrue);
      expect(mes().convieneAvisar(DateTime(2026, 12, 10)), isFalse);
      expect(mes().convieneAvisar(DateTime(2027, 1, 4)), isFalse);
    });
  });

  group('lo que NO lleva, y es deliberado', () {
    test('no hay campo `terminado`', () {
      // Dos fuentes de verdad sobre lo mismo, y una se queda atrás. Al vencer
      // no se escribe nada: esa es la decisión.
      expect(MesDeDemostracion.camposDeclarados, isNot(contains('terminado')));
    });

    test('no hay `comunidadId` ni nada de su pertenencia', () {
      // FR-031 y SC-009: esta feature no lee ni escribe su pertenencia. Que no
      // haya dónde ponerla es más firme que acordarse de no ponerla.
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('comunidadId')),
      );
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('miembroDesde')),
      );
    });

    test('no hay modelo de la nadadora', () {
      // FR-013, SC-006. El plan es **para su categoría**, y no se puede
      // afirmar lo contrario porque no hay campo con que afirmarlo.
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('modeloDelNadador')),
      );
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('modeloDeLaPrueba')),
      );
    });

    test('no hay contador de meses', () {
      // FR-034: «uno y solo uno, por cuenta» es el identificador del
      // documento, no un número que se pueda incrementar o tocar.
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('cuantosMeses')),
      );
      expect(MesDeDemostracion.camposDeclarados, isNot(contains('contador')));
    });

    test('y la lista de campos no pasa por vacía', () {
      // Sin esto, las cuatro de arriba pasarían sobre una lista vacía: el
      // mismo control que lleva `estructura_test.dart`.
      expect(
        MesDeDemostracion.camposDeclarados,
        containsAll(<String>['nadadorId', 'estructuraId', 'empieza', 'plan']),
      );
    });
  });

  group('de dónde vino, para poder decírselo', () {
    test('lleva la versión exacta de la estructura que recibió', () {
      // FR-006: editar la estructura crea una versión nueva, y este mes sigue
      // apuntando a la que él firmó cuando ella eligió.
      expect(mes().estructuraId, 'e-1');
      expect(mes().estructuraVersion, 1);
    });

    test('lleva su nombre, no su identificador', () {
      // FR-009a, principio V.
      expect(mes().confirmadaPor, 'Sebastián Gallón');
    });

    test('el plan dice que se generó, y nació publicado e inmutable', () {
      // FR-012 y decisión D6: `OrigenPlan` no se amplía. Lo que hace de esto
      // una demostración vive en el envoltorio, no en cómo se compuso.
      expect(mes().plan.origen, OrigenPlan.automatico);
      expect(mes().plan.estado, EstadoPlan.publicado);
      expect(mes().plan.estado.esInmutable, isTrue);
    });
  });
}
