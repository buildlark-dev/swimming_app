/// **El tercer síntoma del hallazgo 1**: un plan generado no tenía botón de
/// borrar.
///
/// No era que la pantalla se lo negara. El control solo se le ofrece a un plan
/// que está en la lista, y un generado nunca llegaba a la lista porque nada lo
/// guardaba. Así que arreglar el guardado trae el botón consigo, y esta prueba
/// existe para comprobar que lo trae **sin aflojar la regla**: lo que se puede
/// borrar lo decide `Plan.sePuedeBorrar` y no la pantalla, desde la feature 001.
///
/// La prueba hermana es `borrar_un_borrador_test.dart`, que cubre un borrador
/// sembrado. Esta cubre el que acaba de salir del generador, que es el camino
/// que estaba roto.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';

import 'ayuda_hub.dart';

void main() {
  Plan recienGenerado() => Plan(
    nombre: 'Semana generada',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.borrador,
    origen: OrigenPlan.automatico,
    versionMetodologia: '3.6.0',
    microciclos: const [Microciclo(id: 'm1', nombre: 'Semana 1', orden: 1)],
    sesiones: [sesionDePrueba('g0', hoy)],
  );

  /// Genera una semana y vuelve a `Ver Plan`, que es el recorrido de verdad.
  Future<String> generarYVolver(WidgetTester tester) async {
    await abrirHub(tester, await montarHub(rol: Rol.entrenador));

    await tester.tap(find.text(Destino.generar.etiqueta).last);
    await tester.pumpAndSettle();

    tester
        .widget<PantallaPeticion>(find.byType(PantallaPeticion))
        .alGenerar(MicrocicloGenerado(plan: recienGenerado()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Destino.verPlan.etiqueta).last);
    await tester.pumpAndSettle();

    final guardados = await ultimoRepoDePlanes!.listar();
    expect(
      guardados,
      hasLength(1),
      reason:
          'si esto falla, el arreglo del guardado se rompió y no el borrado',
    );
    return guardados.single.id!;
  }

  testWidgets('T008 — el generado guardado se puede borrar', (tester) async {
    final id = await generarYVolver(tester);

    expect(
      find.byKey(Key('borrar-plan-$id')),
      findsOneWidget,
      reason:
          'el control aparece porque ahora está en la lista; antes no aparecía '
          'porque el plan no existía en ninguna parte',
    );

    await tester.tap(find.byKey(Key('borrar-plan-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrarlo'));
    await tester.pumpAndSettle();

    expect(
      await ultimoRepoDePlanes!.listar(),
      isEmpty,
      reason: 'y desaparece de verdad, no solo de la lista pintada',
    );
  });

  testWidgets(
    'EL CONTROL — la regla no se aflojó: un firmado sigue sin botón',
    (tester) async {
      // Sin esto, un botón puesto en todas las filas pasaría la de arriba y
      // habríamos abierto la puerta a borrar lo firmado, que el principio IV y
      // la regla de Firestore prohíben desde la feature 001.
      await abrirHub(
        tester,
        await montarHub(
          rol: Rol.entrenador,
          planes: [planDePrueba(id: 'p-firmado', estado: EstadoPlan.aprobado)],
        ),
      );

      await tester.tap(find.text(Destino.verPlan.etiqueta).last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('borrar-plan-p-firmado')), findsNothing);
    },
  );
}
