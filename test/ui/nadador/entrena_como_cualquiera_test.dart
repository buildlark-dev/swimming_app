/// Con su mes de prueba entrena **igual que cualquiera** (FR-023).
///
/// **Es la prueba que dice si la feature sirve.** Todo lo demás —el catálogo,
/// las tres estructuras, el mes compuesto, las reglas— no vale nada si al
/// acabar de elegir sus pantallas siguen diciéndole que no tiene plan.
///
/// Y era un defecto a un paso de distancia: `EstadoNadador.plan` devolvía el
/// plan que le asignó su entrenador, y ella no tiene entrenador. Su mes habría
/// quedado guardado en Firestore, con sus cuarenta sesiones, **invisible en las
/// cuatro pantallas que lo tenían que mostrar**.
///
/// Lo que se comprueba, y es el camino que ya existe y no uno nuevo:
///
/// - su mes es su plan, con identificador —el suyo— para que sus registros
///   apunten a algo que se puede encontrar;
/// - le toca su sesión de hoy;
/// - marca, pone RPE y escribe observaciones por el mismo `responder`;
/// - una molestia se registra **aparte**, como en la feature 005;
/// - y el cerrojo del día sigue puesto: una sesión que no ha llegado no se
///   marca, ni siquiera siendo su mes de prueba.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/lectura/lectura.dart';
import 'package:natacion_app/dominio/macrociclo/puede_marcarse.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/pantalla_mi_progreso.dart';
import 'package:provider/provider.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  final hoy = DateTime(2026, 12, 7);

  Future<EstadoNadador> conSuMes(WidgetTester tester) async {
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(estructuras: lasTres()),
      hoy: hoy,
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();
    expect(await estado.elegirElMes(lasTres()[0]), isA<YaEsTuyo>());
    await tester.pumpAndSettle();
    return estado;
  }

  testWidgets('su mes es su plan, y el plan tiene identificador', (
    tester,
  ) async {
    final estado = await conSuMes(tester);

    expect(estado.plan, isNotNull);
    expect(
      estado.plan!.id,
      'n-ana',
      reason:
          'sin identificador, el primer registro que escriba saldría con '
          '`planId` vacío y no apuntaría a nada',
    );
    expect(estado.plan!.estado, EstadoPlan.publicado);
    expect(estado.plan!.origen, OrigenPlan.automatico);
    expect(estado.plan!.sesiones, isNotEmpty);
  });

  testWidgets('y sus pantallas dejan de decirle que no tiene plan', (
    tester,
  ) async {
    final estado = await conSuMes(tester);

    expect(estado.progreso, isA<Hay<Object?>>());

    // Sin el envoltorio de lista de `montar`: esta pantalla trae su propia
    // lista dentro, y una lista dentro de otra no tiene altura que repartir.
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<EstadoNadador>.value(
          value: estado,
          child: const PantallaMiProgreso(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('todavia-no-pediste')), findsNothing);
    expect(find.byKey(const Key('sin-plan-asignado')), findsNothing);
    expect(
      find.byKey(const Key('elige-tu-mes')),
      findsNothing,
      reason: 'ya eligió: lo que le toca ver es su plan, no la oferta',
    );
  });

  testWidgets('le toca su sesión de hoy', (tester) async {
    final estado = await conSuMes(tester);

    // La primera semana arranca el día que eligió, así que hoy entrena.
    expect(estado.hoy, isA<SesionDeHoy>());
  });

  testWidgets('marca, pone RPE y escribe, por el camino de siempre', (
    tester,
  ) async {
    final estado = await conSuMes(tester);
    final suya = (estado.hoy as SesionDeHoy).sesion;

    final pudo = await estado.responder(
      sesion: suya,
      realizada: true,
      rpePercibido: 6,
      observaciones: 'Me costó el último bloque.',
    );

    expect(pudo, isA<Si>());

    final anotado = estado.registroDe(suya.id);
    expect(anotado, isNotNull);
    expect(anotado!.planId, 'n-ana', reason: 'el identificador de su mes');
    expect(anotado.nadadorId, 'n-ana');
    expect(anotado.realizada, isTrue);
    expect(anotado.rpePercibido, 6);
    expect(anotado.observaciones, 'Me costó el último bloque.');
    // El envío de la bandeja tiene su propio plazo (feature 003), y sin
    // dejarlo vencer la prueba acabaría con un temporizador suyo pendiente.
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('y una molestia se registra aparte', (tester) async {
    // Feature 005: la molestia no es una observación más. Va en su propio
    // campo, y aquí tiene que seguir yendo.
    final estado = await conSuMes(tester);
    final suya = (estado.hoy as SesionDeHoy).sesion;

    await estado.responder(
      sesion: suya,
      realizada: true,
      molestia: const ReporteDeMolestia(
        descripcion: 'Me molestó el hombro al final',
        zonaDelCuerpo: 'Hombro derecho',
      ),
    );

    final anotado = estado.registroDe(suya.id)!;
    expect(anotado.molestia, isNotNull);
    expect(anotado.molestia!.zonaDelCuerpo, 'Hombro derecho');
    // El envío de la bandeja tiene su propio plazo (feature 003), y sin
    // dejarlo vencer la prueba acabaría con un temporizador suyo pendiente.
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('EL CERROJO: una sesión que no ha llegado no se marca', (
    tester,
  ) async {
    // M24, y **sin excepción por ser una demostración**. El cerrojo vive donde
    // se construye el registro, así que lo hereda gratis: lo que esta prueba
    // comprueba es que de verdad lo hereda, y no que alguien le abrió una
    // puerta al mes de prueba.
    final estado = await conSuMes(tester);

    final porDelante = estado.plan!.sesiones.firstWhere(
      (s) => s.fecha!.isAfter(hoy),
    );

    final pudo = await estado.responder(sesion: porDelante, realizada: true);

    expect(pudo, isNot(isA<Si>()));
    expect(estado.registroDe(porDelante.id), isNull);
  });
}
