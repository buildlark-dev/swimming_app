/// Se le avisa antes de que se acabe, y se le dice cuando ya se acabó.
///
/// **FR-032, y es la mitad del principio VI que es cara de hacer mal.** Un mes
/// gratuito que se apaga sin avisar es la escasez inventada que ese principio
/// prohíbe por su nombre: ella se queda un lunes sin sesión y sin saber por
/// qué, y lo que aprende es que la app se rompió.
///
/// Las tres cosas que esta prueba fija:
///
/// 1. **Antes.** Con una semana por delante se le dice que se va a acabar, y
///    cuántos días quedan.
/// 2. **Después.** Ya acabado se le dice en una frase, y se le dice **qué
///    puede hacer**: lo suyo sigue siendo suyo y puede pedir entrar en la
///    comunidad de un entrenador. Un cartel que solo diga «se acabó» la deja
///    exactamente donde esta feature la encontró.
/// 3. **El control**: a mitad del mes no se le dice ninguna de las dos. Sin
///    esto, un aviso pegado para siempre pasaría las dos pruebas de arriba.
///
/// Y todo sale de `haTerminado(hoy)`, que es una comparación de fechas. **No
/// hay bandera** que alguien tenga que poner: eso es FR-029, y se comprueba
/// aquí también, por el lado de que no hace falta escribir nada para que la
/// pantalla cambie.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/demostracion/con_plazo.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/ui/nadador/aviso_del_mes.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  final empieza = DateTime(2026, 12, 7);
  final termina = empieza.add(const Duration(days: diasDeUnMesDeDemostracion));

  /// Su estado con un mes ya elegido, mirado desde el día [hoy].
  ///
  /// El mes se elige con el reloj puesto en `empieza` —es el día que eligió— y
  /// después se mueve el reloj: así el mes es el mismo objeto en todos los
  /// casos y lo único que cambia es qué día es hoy.
  Future<EstadoNadador> suMesVistoDesde(
    WidgetTester tester,
    DateTime hoy,
  ) async {
    var ahora = empieza;
    final estado = EstadoNadador(
      sincronizador: sincronizadorQuieto(),
      reloj: () => ahora,
      demostracion: DemostracionConPlazo(
        RepositorioDemostracionMemoria(estructuras: lasTres()),
      ),
      biblioteca: bibliotecaDePruebas,
      versionMetodologia: '3.6.0',
    );
    estado.abrirComo(ella);

    expect(await estado.elegirElMes(lasTres()[0]), isA<YaEsTuyo>());
    ahora = hoy;

    return estado;
  }

  Future<void> montarElAviso(WidgetTester tester, EstadoNadador estado) =>
      montar(tester, estado, const AvisoDelMesDePrueba());

  group('antes de que se acabe', () {
    testWidgets('con una semana por delante se le avisa', (tester) async {
      final estado = await suMesVistoDesde(
        tester,
        termina.subtract(const Duration(days: diasDeAvisoAntesDeVencer)),
      );
      await montarElAviso(tester, estado);

      expect(find.byKey(const Key('se-acaba-tu-mes')), findsOneWidget);
      expect(find.byKey(const Key('tu-mes-se-acabo')), findsNothing);
    });

    testWidgets('y se le dice cuántos días quedan', (tester) async {
      // Con su número: «se acaba pronto» no le sirve para organizarse.
      final estado = await suMesVistoDesde(
        tester,
        termina.subtract(const Duration(days: 3)),
      );
      await montarElAviso(tester, estado);

      expect(find.textContaining('3 días'), findsOneWidget);
    });

    testWidgets('el último día se le dice que es el último', (tester) async {
      // La frontera. El día de `termina` todavía cuenta: se acaba *después*.
      final estado = await suMesVistoDesde(tester, termina);
      await montarElAviso(tester, estado);

      expect(find.byKey(const Key('se-acaba-tu-mes')), findsOneWidget);
      expect(find.byKey(const Key('tu-mes-se-acabo')), findsNothing);
      expect(find.textContaining('hoy es el último'), findsOneWidget);
    });
  });

  group('cuando ya se acabó', () {
    testWidgets('se le dice en una frase', (tester) async {
      final estado = await suMesVistoDesde(
        tester,
        termina.add(const Duration(days: 1)),
      );
      await montarElAviso(tester, estado);

      expect(find.byKey(const Key('tu-mes-se-acabo')), findsOneWidget);
      expect(find.byKey(const Key('se-acaba-tu-mes')), findsNothing);
    });

    testWidgets('y se le dice qué puede hacer', (tester) async {
      // **La parte que no es un cartel.** Sin esto, «se acabó» la deja donde
      // esta feature la encontró: en un callejón, pero ahora con un plan que
      // ya conoce.
      final estado = await suMesVistoDesde(
        tester,
        termina.add(const Duration(days: 2)),
      );
      await montarElAviso(tester, estado);

      final texto = tester
          .widget<Text>(find.byKey(const Key('que-puedes-hacer-ahora')))
          .data!
          .toLowerCase();

      expect(
        texto,
        contains('sigue siendo tuyo'),
        reason: 'FR-030: lo que hizo y lo que anotó no se borra',
      );
      expect(
        texto,
        contains('entrenador'),
        reason: 'el siguiente paso de verdad: pedir entrar en una comunidad',
      );
    });

    testWidgets('y no se le vuelve a ofrecer otro mes', (tester) async {
      // FR-033 al final del recorrido. Se acabó, y uno por cuenta sigue
      // siendo uno por cuenta.
      final estado = await suMesVistoDesde(
        tester,
        termina.add(const Duration(days: 30)),
      );
      await montar(tester, estado, const ElegirElMes());

      expect(find.byKey(const Key('elige-tu-mes')), findsNothing);
      expect(find.byKey(const Key('elegir-e-1')), findsNothing);
    });
  });

  group('EL CONTROL: a mitad del mes no se le dice ninguna de las dos', () {
    testWidgets('ni el aviso ni el final', (tester) async {
      // Sin este control, un aviso pegado para siempre pasaría las cuatro
      // pruebas de arriba.
      final estado = await suMesVistoDesde(
        tester,
        empieza.add(const Duration(days: 10)),
      );
      await montarElAviso(tester, estado);

      expect(find.byKey(const Key('se-acaba-tu-mes')), findsNothing);
      expect(find.byKey(const Key('tu-mes-se-acabo')), findsNothing);
    });

    testWidgets('y el día que lo elige, tampoco', (tester) async {
      final estado = await suMesVistoDesde(tester, empieza);
      await montarElAviso(tester, estado);

      expect(find.byKey(const Key('se-acaba-tu-mes')), findsNothing);
      expect(find.byKey(const Key('tu-mes-se-acabo')), findsNothing);
    });

    testWidgets('y quien no tiene mes de prueba no ve nada', (tester) async {
      // La nadadora de un entrenador. El aviso es de este mes, no de su plan.
      final estado = estadoDeElla(
        demostracion: RepositorioDemostracionMemoria(estructuras: lasTres()),
      );
      await montarElAviso(tester, estado);

      expect(find.byKey(const Key('se-acaba-tu-mes')), findsNothing);
      expect(find.byKey(const Key('tu-mes-se-acabo')), findsNothing);
    });
  });

  group('sin bandera, y se comprueba', () {
    testWidgets('mover el reloj cambia la pantalla sin escribir nada', (
      tester,
    ) async {
      // **FR-029 por el lado de la pantalla.** El mes que se guardó es el
      // mismo objeto en los tres momentos; lo único que cambió es qué día es
      // hoy. Si «venció» fuera una bandera, esto no funcionaría sin que
      // alguien la pusiera.
      var ahora = empieza;
      final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
      final estado = EstadoNadador(
        sincronizador: sincronizadorQuieto(),
        reloj: () => ahora,
        demostracion: DemostracionConPlazo(repo),
        biblioteca: bibliotecaDePruebas,
        versionMetodologia: '3.6.0',
      );
      estado.abrirComo(ella);
      await estado.elegirElMes(lasTres()[0]);

      final comoSeGuardo = '${repo.guardados['n-ana']!.empieza}';

      await montarElAviso(tester, estado);
      expect(find.byKey(const Key('tu-mes-se-acabo')), findsNothing);

      ahora = termina.add(const Duration(days: 1));
      await volverAEntrar(tester, estado, const AvisoDelMesDePrueba());

      expect(find.byKey(const Key('tu-mes-se-acabo')), findsOneWidget);
      expect(
        '${repo.guardados['n-ana']!.empieza}',
        comoSeGuardo,
        reason: 'al vencer no se escribe nada (FR-029, garantía R5)',
      );
    });
  });
}
