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

    testWidgets('y en uno firmado y en uno entregado también', (tester) async {
      // **Lo contrario de lo que esta prueba decía hasta el 2026-12-15.** Era
      // el control de la de arriba, con el argumento de que un icono puesto en
      // todas las filas la pasaría igual. Desde su hallazgo 5 va en todas: lo
      // que lo distingue ahora es lo que dice la confirmación, y eso se mide en
      // el grupo de abajo.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-aprobado', estado: EstadoPlan.aprobado),
        planDePrueba(id: 'p-publicado', estado: EstadoPlan.publicado),
      ]);

      expect(find.byKey(const Key('borrar-plan-p-aprobado')), findsOneWidget);
      expect(find.byKey(const Key('borrar-plan-p-publicado')), findsOneWidget);
    });

    testWidgets('pero no en un mesociclo de un macrociclo', (tester) async {
      // EL CONTROL que queda: su decisión fue sobre el estado, no sobre la
      // estructura. El macrociclo guarda los identificadores de sus
      // mesociclos, así que quitar uno desde aquí lo dejaría apuntando a un
      // plan que no existe.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-meso', estado: EstadoPlan.borrador)
            .copiarCon(macrocicloId: 'macro-1'),
      ]);

      expect(find.byKey(const Key('borrar-plan-p-meso')), findsNothing);
    });
  });

  group('T049 — y la confirmación dice qué se pierde', () {
    testWidgets('cuántas sesiones', (tester) async {
      await enVerPlan(tester, [
        planDePrueba(id: 'p-borrador', estado: EstadoPlan.borrador),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-borrador')));
      await tester.pumpAndSettle();

      // **Primero se comprueba que hay diálogo.** Sin esto, un diálogo que no
      // se abriera dejaría pasar la prueba por no encontrar nada.
      expect(find.byKey(const Key('confirmar-borrar-plan')), findsOneWidget);
      expect(find.textContaining('sesion'), findsOneWidget);
    });

    testWidgets('y que está entregado, cuando lo está', (tester) async {
      await enVerPlan(tester, [
        planDePrueba(id: 'p-publicado', estado: EstadoPlan.publicado),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-publicado')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmar-borrar-plan')), findsOneWidget);
      expect(
        find.textContaining('Está entregado'),
        findsOneWidget,
        reason: 'borrar lo entregado se pregunta igual que borrar un borrador',
      );
    });

    testWidgets('y no inventa un número de sesiones que no tiene', (
      tester,
    ) async {
      // **Lo encontró el recorrido, no una prueba.** La primera versión de
      // esta frase decía «y sus 0 sesiones» de un plan entregado que tenía
      // doce, porque la lista lee el documento del plan y no su subcolección
      // de sesiones.
      //
      // Desde A3 el plan se lee entero antes de preguntar, así que el caso que
      // esta prueba cubre ya no es el normal: es el de un plan que de verdad
      // **no tiene** ninguna sesión. La frase tiene que seguir callando el
      // número ahí, porque un cero tranquiliza.
      await enVerPlan(tester, [
        planDePrueba(
          id: 'p-publicado',
          estado: EstadoPlan.publicado,
          sesiones: 0,
        ),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-publicado')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmar-borrar-plan')), findsOneWidget);
      expect(
        find.textContaining('0 sesiones'),
        findsNothing,
        reason: 'un cero tranquiliza, y es peor que no decir nada',
      );
      expect(find.textContaining('con sus sesiones'), findsOneWidget);
    });

    testWidgets('A3 — y cuando sí lo sabe, lo dice', (tester) async {
      // **La otra mitad de aquel arreglo** (A3). Callar el número era honesto
      // y seguía siendo poco: borrar tres sesiones y borrar doce no son la
      // misma pregunta, que es para lo que esta frase existe.
      //
      // `planDePrueba` siembra tres sesiones, y el HUB las guarda en el
      // repositorio de sesiones igual que Firestore. La fila las pide por el
      // identificador antes de preguntar.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-publicado', estado: EstadoPlan.publicado),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-publicado')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('confirmar-borrar-plan')),
        findsOneWidget,
        reason: 'no se abrió la confirmación: esto no mide nada',
      );
      expect(
        find.textContaining('con sus 3 sesiones'),
        findsOneWidget,
        reason:
            'sigue callando un número que ya puede saber: desde A1 el plan se '
            'lee entero por su identificador',
      );
      expect(find.textContaining('con sus sesiones'), findsNothing);
    });

    testWidgets('y no deja asteriscos de Markdown en pantalla', (tester) async {
      // También del recorrido: `Text` no interpreta Markdown y los asteriscos
      // salían literales.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-publicado', estado: EstadoPlan.publicado),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-publicado')));
      await tester.pumpAndSettle();

      expect(find.textContaining('**'), findsNothing);
    });

    testWidgets('y de un borrador no dice que esté entregado', (tester) async {
      // EL CONTROL de la de arriba: una frase fija pasaría las dos.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-borrador', estado: EstadoPlan.borrador),
      ]);

      await tester.tap(find.byKey(const Key('borrar-plan-p-borrador')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmar-borrar-plan')), findsOneWidget);
      expect(find.textContaining('Está entregado'), findsNothing);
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

  group('A1 — el plan se abre con sus sesiones', () {
    testWidgets('el detalle no dice cero de un plan que tiene sesiones', (
      tester,
    ) async {
      // **Su hallazgo 8 del recorrido del 2026-12-16**, con sus palabras: «al
      // ir al plan aprobado tampoco muestra distribución de plan, de hecho,
      // dice 0m 0 sesiones».
      //
      // La causa, medida: `listar()` construye cada plan desde su documento y
      // no lee la subcolección `sesiones`; `obtener(id)` sí. Esta pantalla se
      // abría con la copia de la lista, así que decía cero de un plan que
      // tiene doce.
      //
      // Y por qué ninguna prueba lo vio: **el doble en memoria mentía**. Su
      // `listar()` devolvía los planes enteros, así que la pantalla parecía
      // correcta en todas las pruebas y fallaba solo contra Firestore. El
      // doble se corrigió el 2026-12-16 y esta prueba es la primera que puede
      // medir la diferencia.
      await enVerPlan(tester, [
        planDePrueba(id: 'p-con-sesiones', estado: EstadoPlan.aprobado),
      ]);

      // La regla de la 017: afirmar primero que existe lo que se va a mirar.
      expect(find.byKey(const Key('plan-p-con-sesiones')), findsOneWidget);

      await tester.tap(find.byKey(const Key('plan-p-con-sesiones')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('pantalla-plan')),
        findsOneWidget,
        reason: 'sin la pantalla abierta esta prueba no comprueba nada',
      );

      // `planDePrueba` siembra tres sesiones.
      expect(
        find.text('0'),
        findsNothing,
        reason: 'un cero aquí es el plan leído sin su subcolección',
      );
      expect(find.text('3'), findsOneWidget);
    });
  });

}