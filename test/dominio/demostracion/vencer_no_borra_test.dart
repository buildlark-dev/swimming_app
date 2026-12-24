/// Vencer **no es escribir nada** (FR-029, garantía R5).
///
/// La forma fácil de hacer esto mal es una bandera: un `terminado: true` que
/// alguien ponga el día 29. Esa versión tiene tres problemas, y los tres se
/// pagan:
///
/// 1. **Hace falta que alguien lo haga.** Un trabajo programado, o la propia
///    app al abrir. Si no corre, el mes sigue vivo para siempre.
/// 2. **Son dos fuentes de verdad** sobre lo mismo: la bandera y la fecha. El
///    día que discrepen, nadie sabe cuál creer.
/// 3. **Obliga a abrir una puerta de escritura** sobre el documento. Y esa
///    puerta sirve para cualquier otra cosa: la regla dice `allow update: if
///    false` desde el primer segundo justo para no tenerla.
///
/// Así que «venció» es una comparación de fechas, y lo único que se guarda es
/// `empieza`. Esta prueba lo comprueba por el lado que importa: **el mes no
/// tiene con qué cambiar**.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  MesDeDemostracion armar() =>
      (armarElMes(
                estructura: estructuraDePrueba(),
                nadadorId: 'n-ana',
                longitudPiscina: 25,
                empieza: empieza,
                diasQueEntrena: diasDePrueba(),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  group('cuándo se acaba, y el último día cuenta', () {
    test('el día de `termina` todavía no ha terminado', () {
      final mes = armar();

      expect(mes.termina, empieza.add(const Duration(days: 28)));
      expect(mes.haTerminado(mes.termina), isFalse);
      expect(mes.haTerminado(mes.termina.add(const Duration(days: 1))), isTrue);
    });

    test('y no quedan días negativos', () {
      // Un «quedan -9 días» en una pantalla es un defecto que se ve.
      final mes = armar();

      expect(mes.diasQueQuedan(empieza), diasDeUnMesDeDemostracion);
      expect(mes.diasQueQuedan(mes.termina.add(const Duration(days: 40))), 0);
    });

    test('se avisa antes, y después ya no', () {
      // FR-032. Una vez vencido, lo que toca es la otra frase.
      final mes = armar();

      expect(mes.convieneAvisar(empieza), isFalse);
      expect(
        mes.convieneAvisar(
          mes.termina.subtract(const Duration(days: diasDeAvisoAntesDeVencer)),
        ),
        isTrue,
      );
      expect(
        mes.convieneAvisar(mes.termina.add(const Duration(days: 1))),
        isFalse,
      );
    });
  });

  group('al vencer no se escribe nada', () {
    test('el plan es el mismo, sesión por sesión', () {
      // Nada de lo que `haTerminado` contesta cambia el mes: es una pregunta,
      // no un paso.
      final mes = armar();
      final antes = _todoElMes(mes);

      // Se le pregunta por un día muy posterior, varias veces.
      for (final dia in [1, 30, 400]) {
        mes.haTerminado(mes.termina.add(Duration(days: dia)));
        mes.diasQueQuedan(mes.termina.add(Duration(days: dia)));
        mes.convieneAvisar(mes.termina.add(Duration(days: dia)));
      }

      expect(_todoElMes(mes), antes);
      expect(mes.plan.estado, isNotNull);
    });

    test('no hay dónde guardar que terminó', () {
      // **El cerrojo de verdad.** Si algún día apareciera un campo
      // `terminado`, esta prueba se pone roja antes de que nadie escriba la
      // bandera: no se puede guardar lo que no se puede nombrar.
      for (final campo in ['terminado', 'vencido', 'finalizado', 'cerrado']) {
        expect(
          MesDeDemostracion.camposDeclarados,
          isNot(contains(campo)),
          reason:
              '`$campo` sería una segunda fuente de verdad sobre cuándo se '
              'acaba, y una puerta de escritura sobre un documento que la '
              'regla tiene cerrada',
        );
      }
    });

    test('y la lista de campos no pasa por vacía', () {
      expect(
        MesDeDemostracion.camposDeclarados,
        containsAll(<String>['empieza', 'plan', 'auditoria']),
      );
      // `termina` tampoco se declara: se deriva de `empieza`.
      expect(MesDeDemostracion.camposDeclarados, isNot(contains('termina')));
    });
  });

  group('el plan nació inmutable, así que no hay nada que cerrar', () {
    test('publicado desde el primer segundo', () {
      // Es lo que hace que «solo lectura al vencer» no sea un estado al que
      // haya que llegar: es el único que tuvo.
      final mes = armar();

      expect(mes.plan.estado.esInmutable, isTrue);
    });
  });
}

/// Todo lo que el mes manda nadar, en texto comparable.
String _todoElMes(MesDeDemostracion mes) => [
  mes.empieza.toIso8601String(),
  mes.estructuraId,
  '${mes.estructuraVersion}',
  mes.confirmadaPor,
  mes.componenteAcentuado,
  '${mes.longitudPiscina}',
  mes.versionMetodologia,
  '${mes.auditoria}',
  mes.plan.estado.name,
  mes.plan.origen.name,
  for (final sesion in mes.plan.sesiones)
    '${sesion.id} ${sesion.microcicloId} ${sesion.fecha} '
        '${sesion.objetivoTecnico} ${sesion.metros}',
].join(' // ');
