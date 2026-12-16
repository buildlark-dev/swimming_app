/// A7 de la 023 — **a una adulta se le puede entregar** (su hallazgo 9).
///
/// Sus palabras, del recorrido del 2026-12-16 contra producción:
///
/// > El consentimiento sigue impidiendo entregar a un nadador mayor de edad.
///
/// ## Lo medido no fue lo que la tarea esperaba
///
/// La tarea decía medir antes de tocar nada, con dos hipótesis: o su ficha no
/// tiene fecha de nacimiento —dato, no código— o la tiene y la puerta no la
/// mira. Resultó una tercera, y apareció mientras se medía A5:
///
/// **Nadie le pasaba `conConsentimiento` a `PantallaPlan`.** Ni el HUB por
/// «Revisar y entregar», ni la lista de «Ver Plan». Su valor por omisión es el
/// conjunto vacío, elegido así a propósito para fallar cerrado, con su razón
/// escrita al lado: «no se publica a nadie mientras no conste que puede». Con
/// nadie contestando la pregunta, eso cerró la entrega a **todo el mundo**,
/// adulta o menor, antes de que el servidor llegara a opinar.
///
/// Es el defecto del proyecto en su forma más callada: un hecho con una casa a
/// la que nadie escribe. La fecha de nacimiento de esa nadadora no tenía nada
/// que ver.
///
/// La regla de edad **no se tocó**. Lo que faltaba era alguien que contestara.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import 'ayuda_hub.dart';

void main() {
  /// Una adulta con su fecha de nacimiento puesta: 30 años cumplidos.
  final adulta = Nadador(
    id: 'n-adulta',
    nombre: 'Carolina Agudelo',
    fechaNacimiento: DateTime(hoy.year - 30, 5, 20),
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
  );

  /// Una menor, sin constancia de consentimiento.
  final menor = Nadador(
    id: 'n-menor',
    nombre: 'Lucía Mesa',
    fechaNacimiento: DateTime(hoy.year - 11, 3, 1),
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '100 Libre',
  );

  /// Abre «Ver Plan», entra al plan aprobado y pide entregarlo.
  Future<void> abrirLaEntrega(WidgetTester tester, List<Nadador> quienes) async {
    tester.view.physicalSize = const Size(900, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await abrirHub(
      tester,
      await montarHub(
        rol: Rol.entrenador,
        planes: [planDePrueba(estado: EstadoPlan.aprobado)],
        nadadores: quienes,
      ),
    );

    await tester.tap(find.text(Destino.verPlan.etiqueta).last);
    await tester.pumpAndSettle();

    // **Primero, que haya plan que abrir.** Sin esto, una lista vacía pasaría
    // estas pruebas igual: es la regla de la 017.
    final fila = find.byKey(const Key('plan-p1'));
    expect(fila, findsOneWidget, reason: 'no hay plan en la lista');
    await tester.tap(fila);
    await tester.pumpAndSettle();

    final entregar = find.widgetWithText(
      FloatingActionButton,
      'Entregar al nadador',
    );
    expect(entregar, findsOneWidget, reason: 'el plan no está aprobado');
    await tester.tap(entregar);
    await tester.pumpAndSettle();

    expect(
      find.byType(Dialog),
      findsOneWidget,
      reason: 'no se abrió el diálogo de entrega',
    );
  }

  CheckboxListTile casillaDe(WidgetTester tester, String nombre) =>
      tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, nombre),
      );

  group('A7 — la puerta contesta, y contesta bien', () {
    testWidgets('a una adulta se le puede entregar', (tester) async {
      await abrirLaEntrega(tester, [adulta]);

      expect(
        casillaDe(tester, 'Carolina Agudelo').enabled,
        isTrue,
        reason:
            'retiene a una adulta por un consentimiento que no hace falta: '
            'sin acudiente al que pedírselo eso no es una puerta, es un muro',
      );
      expect(
        find.textContaining('Sin consentimiento del acudiente'),
        findsNothing,
      );
    });

    testWidgets('EL CONTROL: a una menor sin constancia, no', (tester) async {
      // **Sin esta, abrir la puerta a todo el mundo pasaría la de arriba.** Es
      // la lección de US2 de esta misma feature: la puerta se mide por sus dos
      // mitades. Y equivocarse de este lado no es un fallo de interfaz: es
      // mandar los datos de una niña de once años sin permiso de su familia.
      //
      // Aquí no hay lector de constancias —el HUB de prueba va sin servidor—,
      // así que una menor no tiene con qué pasar. Que **sí** pase con
      // constancia vigente está medido en
      // `test/dominio/consentimiento/quien_puede_recibir_test.dart`.
      await abrirLaEntrega(tester, [menor]);

      expect(casillaDe(tester, 'Lucía Mesa').enabled, isFalse);
      expect(
        find.textContaining('Sin consentimiento del acudiente'),
        findsOneWidget,
      );
    });

    testWidgets('y las dos a la vez se distinguen', (tester) async {
      // Lo que ninguna de las dos de arriba mide por separado: que la puerta
      // decide **por persona** y no por tanda.
      await abrirLaEntrega(tester, [adulta, menor]);

      expect(casillaDe(tester, 'Carolina Agudelo').enabled, isTrue);
      expect(casillaDe(tester, 'Lucía Mesa').enabled, isFalse);
    });
  });
}
