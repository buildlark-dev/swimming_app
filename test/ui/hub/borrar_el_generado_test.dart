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
    'EL CONTROL, puesto al día: lo que sigue sin botón es un mesociclo',
    (tester) async {
      // **Esta prueba decía otra cosa hasta el 2026-12-15.** Se llamaba «la
      // regla no se aflojó: un firmado sigue sin botón» y estaba para que un
      // botón puesto en todas las filas no pasara la de arriba. La regla sí se
      // aflojó, y a propósito: su hallazgo 5, decidido por él tras advertirle
      // que puede dejar a una nadadora sin el plan que seguía.
      //
      // El control sigue haciendo falta, porque un botón en todas las filas
      // seguiría siendo un defecto: quitar un mesociclo desde aquí dejaría al
      // macrociclo apuntando a un plan que no existe. Su decisión fue sobre el
      // estado, no sobre la estructura.
      await abrirHub(
        tester,
        await montarHub(
          rol: Rol.entrenador,
          planes: [
            planDePrueba(
              id: 'p-firmado',
              estado: EstadoPlan.aprobado,
            ),
            planDePrueba(
              id: 'p-meso',
              estado: EstadoPlan.borrador,
            ).copiarCon(macrocicloId: 'macro-1'),
          ],
        ),
      );

      await tester.tap(find.text(Destino.verPlan.etiqueta).last);
      await tester.pumpAndSettle();

      // Lo firmado ahora sí lleva botón, que es lo que él pidió.
      expect(find.byKey(const Key('borrar-plan-p-firmado')), findsOneWidget);

      // Y el mesociclo sigue sin llevarlo, que es lo que protege al macrociclo.
      expect(find.byKey(const Key('borrar-plan-p-meso')), findsNothing);
    },
  );
}
