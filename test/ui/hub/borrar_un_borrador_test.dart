/// El entrenador puede quitar de «Ver Plan» un borrador que no va a firmar.
///
/// **Hallazgo 2 del recorrido de la PWA**, con sus palabras: «en Ver Plan para
/// el perfil de entrenador debe haber la opción de eliminar el plan, para los
/// planes generados que están esperando aprobación y ser publicados».
///
/// El generador deja borradores en la lista y no había por dónde quitarlos, así
/// que crecía con planes que él no iba a firmar nunca y encontrar el que
/// buscaba se volvía trabajo.
///
/// Lo que estas pruebas vigilan:
///
/// 1. **Que el control esté donde se puede y no esté donde no.** Lo decide
///    `Plan.sePuedeBorrar`, y esta pantalla no vuelve a opinar.
/// 2. **Que pregunte antes.** Es la única acción de esta pantalla que destruye
///    algo, y se lleva las sesiones del plan: un toque mal dado en una lista de
///    veinte filas no se deshace.
/// 3. **Que el plan desaparezca de verdad**, y no solo de la lista pintada.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/hub/destino.dart';

import 'ayuda_hub.dart';

void main() {
  /// Abre el HUB del entrenador en `Ver Plan`, con los planes sembrados.
  Future<void> enVerPlan(WidgetTester tester, List<Plan> planes) async {
    await abrirHub(
      tester,
      await montarHub(rol: Rol.entrenador, planes: planes),
    );

    await tester.tap(find.text(Destino.verPlan.etiqueta).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ver-plan-del-entrenador')), findsOneWidget);
  }

  group('el control está donde se puede borrar', () {
    testWidgets('en un borrador suelto', (tester) async {
      await enVerPlan(tester, [
        planDePrueba(id: 'p-borrador', estado: EstadoPlan.borrador),
      ]);

      expect(find.byKey(const Key('borrar-plan-p-borrador')), findsOneWidget);
    });

    testWidgets('y no en uno firmado ni en uno entregado', (tester) async {
      // EL CONTROL de la de arriba: un icono puesto en todas las filas la
      // pasaría igual.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-aprobado', estado: EstadoPlan.aprobado),
        planDePrueba(id: 'p-publicado', estado: EstadoPlan.publicado),
      ]);

      expect(find.byKey(const Key('borrar-plan-p-aprobado')), findsNothing);
      expect(find.byKey(const Key('borrar-plan-p-publicado')), findsNothing);
    });
  });

  group('pregunta antes de borrar', () {
    testWidgets('y «Dejarlo» no borra nada', (tester) async {
      await enVerPlan(tester, [
        planDePrueba(id: 'p-borrador', estado: EstadoPlan.borrador),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-borrador')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmar-borrar-plan')), findsOneWidget);
      expect(find.textContaining('No se puede deshacer'), findsOneWidget);

      await tester.tap(find.byKey(const Key('no-borrar-el-plan')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('borrar-plan-p-borrador')), findsOneWidget);
    });

    testWidgets('y «Borrarlo» lo quita de la lista', (tester) async {
      await enVerPlan(tester, [
        planDePrueba(id: 'p-borrador', estado: EstadoPlan.borrador),
        planDePrueba(id: 'p-otro', estado: EstadoPlan.borrador),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-borrador')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('si-borrar-el-plan')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('borrar-plan-p-borrador')), findsNothing);
      // El otro sigue: se borró uno, no la lista.
      expect(find.byKey(const Key('borrar-plan-p-otro')), findsOneWidget);
      expect(find.textContaining('Se borró'), findsOneWidget);
    });

    testWidgets('y la lista vacía lo dice como lo que es', (tester) async {
      await enVerPlan(tester, [
        planDePrueba(id: 'p-borrador', estado: EstadoPlan.borrador),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-borrador')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('si-borrar-el-plan')));
      await tester.pumpAndSettle();

      expect(
        find.text('Todavía no has generado ningún plan'),
        findsOneWidget,
        reason:
            'borrar el último deja la lista vacía, no un filtro sin '
            'coincidencias',
      );
    });
  });
}
