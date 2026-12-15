/// US3 de la 023 — la adulta que él inscribe no es menor (su hallazgo 4).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > El consentimiento de acudiente está bloqueando entregar un plan a un
/// > nadador que es mayor de edad.
///
/// **La regla de edad no se toca.** `necesitaAcudiente` prefiere la fecha de
/// nacimiento, acepta la declaración como respaldo, y sin ninguna de las dos
/// dice «menor». Su tercer caso lleva su motivo escrito y es bueno: «el error
/// de pedir un consentimiento que no hacía falta se arregla; el de no pedirlo,
/// no».
///
/// Lo que faltaba era el campo que la alimenta. La ficha que él llena no tenía
/// dónde poner la fecha de nacimiento, así que **toda persona que él inscribe
/// llegaba a la puerta sin ninguna de las dos** y quedaba retenida — una mujer
/// de treinta años incluida.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/cuentas/edad.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/ui/nadadores/pantalla_perfiles.dart';

void main() {
  Future<RepositorioNadadoresMemoria> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioNadadoresMemoria();
    await tester.pumpWidget(
      MaterialApp(home: PantallaPerfiles(repositorio: repositorio)),
    );
    await tester.pumpAndSettle();
    return repositorio;
  }

  group('T031 — la ficha que él llena tiene dónde poner la fecha', () {
    testWidgets('el campo está en el diálogo de perfil', (tester) async {
      await montar(tester);

      await tester.tap(find.byKey(const Key('nuevo-perfil')));
      await tester.pumpAndSettle();

      // **Primero se comprueba que hay diálogo.** Sin esto, un diálogo que no
      // se abriera dejaría pasar la prueba por no encontrar nada.
      expect(find.byType(AlertDialog), findsOneWidget);

      expect(
        find.byKey(const Key('perfil-fecha-nacimiento')),
        findsOneWidget,
        reason: 'sin el campo, toda persona que él inscribe llega sin fecha',
      );
    });

    testWidgets('y lo que se escribe en él llega a la ficha guardada', (
      tester,
    ) async {
      final repositorio = await montar(tester);

      await tester.tap(find.byKey(const Key('nuevo-perfil')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('perfil-nombre')),
        'Carolina Agudelo',
      );
      await tester.enterText(
        find.byKey(const Key('perfil-fecha-nacimiento')),
        '1996-04-12',
      );
      await tester.pumpAndSettle();

      // La categoría y el estilo siguen siendo obligatorios: el botón no se
      // habilita sin ellos y esta prueba no los quita de en medio.
      await tester.tap(find.byKey(const Key('perfil-categoria')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Precompetitivo').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('perfil-estilo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Libre').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('perfil-prueba')),
        '100 Libre',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      final guardados = await repositorio.listar();
      expect(guardados, hasLength(1));
      expect(guardados.single.fechaNacimiento, DateTime(1996, 4, 12));
    });
  });

  group('T032 — y con la fecha puesta, la puerta la deja pasar', () {
    test('una adulta inscrita por él ya no necesita acudiente', () {
      // La regla es la de siempre; lo que cambia es que ahora recibe el dato.
      const carolina = Nadador(
        id: 'n-caro',
        nombre: 'Carolina Agudelo',
        comunidadId: 'c-entrenador',
      );
      final conFecha = carolina.copiarCon(
        fechaNacimiento: DateTime(1996, 4, 12),
      );

      expect(
        necesitaAcudiente(
          nacimiento: conFecha.fechaNacimiento,
          declaraSerMayorDeEdad: conFecha.declaraSerMayorDeEdad,
          referencia: DateTime(2026, 12, 15),
        ),
        isFalse,
      );
    });

    test('y una menor inscrita por él sigue necesitándolo', () {
      // **La otra mitad.** Sin ella, quitar la comprobación entera pasaría:
      // es la misma lección que la puerta de US2.
      const lucia = Nadador(id: 'n-lucia', nombre: 'Lucía Mesa');
      final conFecha = lucia.copiarCon(fechaNacimiento: DateTime(2018, 9, 2));

      expect(
        necesitaAcudiente(
          nacimiento: conFecha.fechaNacimiento,
          declaraSerMayorDeEdad: conFecha.declaraSerMayorDeEdad,
          referencia: DateTime(2026, 12, 15),
        ),
        isTrue,
      );
    });

    test('y sin fecha sigue siendo menor, que es lo que la regla ya decía', () {
      expect(
        necesitaAcudiente(
          nacimiento: null,
          declaraSerMayorDeEdad: null,
          referencia: DateTime(2026, 12, 15),
        ),
        isTrue,
      );
    });
  });
}
