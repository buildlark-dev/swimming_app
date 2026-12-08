/// Qué días entrena lo dice ella, y el mes se fecha con eso.
///
/// **Hallazgo 10 del recorrido de la PWA.** El mes de prueba repartía las
/// sesiones en días *consecutivos* desde el día en que ella elegía: una
/// Precompetitivo que elegía un lunes entrenaba lunes, martes y miércoles, y
/// después cuatro días de nada, cuatro semanas seguidas. Nadie le preguntó
/// nunca qué días tiene piscina.
///
/// Y el fallo no era solo que no preguntara. La pantalla de estructura del
/// entrenador le dice a él, por escrito, «qué días tiene piscina lo sabe
/// usted»; a ella se le repartía solo, y lo que salía no es entrenable.
///
/// ## Lo que estas pruebas vigilan
///
/// 1. **Que se pregunte**, y que al llegar no haya nada marcado: una propuesta
///    puesta de antemano arreglaría las fechas y no el fallo, porque seguiría
///    siendo la app decidiendo y ella podría no notarlo.
/// 2. **Que no se pueda elegir sin contestar**, y que el botón apagado diga
///    exactamente qué falta.
/// 3. **Que el mes caiga en sus días**, con control: con otros días, otras
///    fechas. Sin el control, la primera pasaría contra la función vieja si
///    diera la casualidad de empezar en su primer día.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  RepositorioDemostracionMemoria conLasTres({
    Categoria categoria = Categoria.precompetitivo,
  }) => RepositorioDemostracionMemoria(
    estructuras: lasTres(categoria: categoria),
  );

  /// La pantalla con las tres a la vista y **sin días marcados**, como la ve
  /// ella al llegar.
  Future<EstadoNadador> comoLlega(
    WidgetTester tester, {
    RepositorioDemostracionMemoria? repo,
    Nadador quien = ella,
  }) async {
    final estado = estadoDeElla(
      demostracion: repo ?? conLasTres(),
      quien: quien,
      diasMarcados: false,
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();
    return estado;
  }

  /// La frase de la pregunta, por su clave.
  String laPregunta(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('cuantos-dias-marcar'))).data!;

  group('se le pregunta, y nadie contesta por ella', () {
    testWidgets('la pregunta está, con los siete días', (tester) async {
      await comoLlega(tester);

      expect(find.text('¿Qué días entrenas?'), findsOneWidget);
      for (var dia = 1; dia <= 7; dia++) {
        expect(
          find.byKey(Key('dia-$dia')),
          findsOneWidget,
          reason: 'sin el día $dia no puede decir que entrena ese día',
        );
      }
    });

    testWidgets('al llegar no hay ninguno marcado', (tester) async {
      final estado = await comoLlega(tester);

      expect(estado.susDias, isEmpty);
      for (var dia = 1; dia <= 7; dia++) {
        expect(
          tester.widget<FilterChip>(find.byKey(Key('dia-$dia'))).selected,
          isFalse,
          reason: 'marcar días por ella es el fallo, no el arreglo',
        );
      }
    });

    testWidgets('se le dice cuántos tiene que marcar, con su número', (
      tester,
    ) async {
      // Precompetitivo entrena tres veces por semana, y eso no lo decide ella:
      // lo lleva la estructura que él firmó.
      await comoLlega(tester);

      // Por su clave: las tres tarjetas también dicen «3 veces por semana», y
      // lo que se comprueba aquí es la frase de la pregunta.
      expect(
        laPregunta(tester),
        contains('3 veces por semana'),
        reason: 'sin el número, «marca tus días» no dice cuántos',
      );
      expect(laPregunta(tester), contains('Marca 3 días'));
    });

    testWidgets('y para otra categoría, otro número', (tester) async {
      // EL CONTROL del de arriba: con un texto fijo pasaría igual.
      await comoLlega(
        tester,
        repo: conLasTres(categoria: Categoria.competitivo),
        quien: const Nadador(
          id: 'n-ana',
          nombre: 'Ana María Restrepo',
          categoria: Categoria.competitivo,
        ),
      );

      expect(laPregunta(tester), contains('5 veces por semana'));
      expect(laPregunta(tester), contains('Marca 5 días'));
    });

    testWidgets('marcarlos en una instancia los marca en las tres', (
      tester,
    ) async {
      // Lo mismo que la piscina: el HUB mantiene los destinos vivos en un
      // `IndexedStack` y hay tres pantallas montadas a la vez.
      final estado = await comoLlega(tester);

      await pulsar(tester, find.byKey(const Key('dia-2')));
      expect(estado.susDias, [2]);

      await volverAEntrar(tester, estado, const ElegirElMes());
      expect(
        tester.widget<FilterChip>(find.byKey(const Key('dia-2'))).selected,
        isTrue,
      );
    });

    testWidgets('y se pueden desmarcar', (tester) async {
      final estado = await comoLlega(tester);

      await pulsar(tester, find.byKey(const Key('dia-2')));
      await pulsar(tester, find.byKey(const Key('dia-2')));

      expect(estado.susDias, isEmpty);
    });
  });

  group('no se puede elegir sin contestar, y se dice por qué', () {
    FilledButton elBoton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byKey(const Key('elegir-e-1')));

    testWidgets('sin ningún día, apagado y con el motivo', (tester) async {
      await comoLlega(tester);

      expect(elBoton(tester).onPressed, isNull);
      expect(find.byKey(const Key('faltan-dias-e-1')), findsOneWidget);
      expect(find.textContaining('Marca 3 días más arriba'), findsWidgets);
    });

    testWidgets('con dos de tres, sigue apagado y lo dice en singular', (
      tester,
    ) async {
      await comoLlega(tester);

      await pulsar(tester, find.byKey(const Key('dia-2')));
      await pulsar(tester, find.byKey(const Key('dia-4')));

      expect(elBoton(tester).onPressed, isNull);
      expect(find.textContaining('Marca 1 día más arriba'), findsWidgets);
    });

    testWidgets('con los tres, se enciende y el motivo desaparece', (
      tester,
    ) async {
      // EL CONTROL: sin esto, un botón apagado para siempre pasaría las dos
      // de arriba, y es justo el botón gris que este proyecto prohíbe.
      await comoLlega(tester);

      for (final dia in [2, 4, 6]) {
        await pulsar(tester, find.byKey(Key('dia-$dia')));
      }

      expect(elBoton(tester).onPressed, isNotNull);
      expect(find.byKey(const Key('faltan-dias-e-1')), findsNothing);
    });

    testWidgets('con cuatro, se apaga otra vez y dice que sobra uno', (
      tester,
    ) async {
      // Cuatro días marcados para tres sesiones dejaría un día marcado vacío
      // sin decírselo.
      await comoLlega(tester);

      for (final dia in [2, 3, 4, 6]) {
        await pulsar(tester, find.byKey(Key('dia-$dia')));
      }

      expect(elBoton(tester).onPressed, isNull);
      expect(find.textContaining('1 día de más'), findsWidgets);
    });
  });

  group('el mes se fecha con sus días', () {
    /// Elige su mes marcando [dias], y devuelve las fechas de sus sesiones.
    Future<List<DateTime>> suMesCon(WidgetTester tester, List<int> dias) async {
      final repo = conLasTres();
      await comoLlega(tester, repo: repo);

      for (final dia in dias) {
        await pulsar(tester, find.byKey(Key('dia-$dia')));
      }
      await pulsar(tester, find.byKey(const Key('elegir-e-1')));

      return [
        for (final sesion in repo.guardados['n-ana']!.plan.sesiones)
          sesion.fecha!,
      ];
    }

    testWidgets('martes, jueves y sábado: y en ningún otro día', (
      tester,
    ) async {
      // Hoy es lunes 7 de diciembre de 2026.
      final fechas = await suMesCon(tester, [2, 4, 6]);

      expect(fechas.length, 12, reason: 'tres por semana, cuatro semanas');
      expect(
        fechas.map((f) => f.weekday).toSet(),
        {2, 4, 6},
        reason: 'una sesión fuera de sus días es una sesión que no va a nadar',
      );
      // La primera es el martes 8, y no el lunes 7 en que eligió: el mes
      // empieza hoy, su primera sesión cae en su primer día (FR-018).
      expect(fechas.first, DateTime(2026, 12, 8));
    });

    testWidgets('EL CONTROL: lunes, miércoles y viernes dan otras fechas', (
      tester,
    ) async {
      // Sin esto, la de arriba pasaría contra la función vieja el día en que
      // los días consecutivos coincidieran con los marcados.
      final fechas = await suMesCon(tester, [1, 3, 5]);

      expect(fechas.map((f) => f.weekday).toSet(), {1, 3, 5});
      expect(fechas.first, DateTime(2026, 12, 7));
      expect(fechas[1], DateTime(2026, 12, 9), reason: 'no el 8: no entrena');
    });

    testWidgets('las cuatro semanas van seguidas, sin pisarse', (tester) async {
      final fechas = await suMesCon(tester, [2, 4, 6]);

      expect(
        fechas,
        orderedEquals(<DateTime>[...fechas]..sort()),
        reason: 'el motor pone la sesión i en el día i de la lista',
      );
      expect(fechas.toSet().length, 12, reason: 'ninguna fecha repetida');
      expect(
        fechas.last.difference(fechas.first).inDays,
        lessThan(28),
        reason: 'el mes son 28 días y la última sesión cae dentro',
      );
    });
  });
}
