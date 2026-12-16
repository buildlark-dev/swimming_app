/// US6 de la 023 — la nadadora dice cuándo compite (su hallazgo 2).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > Como nadador: La pantalla de generar debe tener la opción de escribir
/// > texto también, no solo seleccionar. Si la fecha de competencia no está en
/// > ninguna de esas opciones que ofrece la app entonces deja al nadador sin
/// > opciones.
///
/// Cuatro plazos —2, 4, 8 y 12 semanas— más «No lo sé». Una competencia dentro
/// de seis semanas, o el 14 de marzo, no tenía por dónde entrar. Él sí tiene
/// selector de día en la pantalla de estructura; ella no lo tenía.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_peticion.dart';

void main() {
  group('T068 — hay por dónde poner un día cualquiera', () {
    testWidgets('el control está, junto a los atajos', (tester) async {
      await montarPeticion(tester);

      // **Primero, que la pregunta exista.** Una pantalla que no pintara nada
      // pasaría cualquier aserción sobre lo que no contiene.
      expect(find.byKey(const Key('pregunta-competencia')), findsOneWidget);

      expect(
        find.byKey(const Key('competencia-otro-dia')),
        findsOneWidget,
        reason: 'sin esto, una fecha que no sea 2, 4, 8 o 12 semanas no entra',
      );
    });

    testWidgets('y los cuatro atajos siguen estando', (tester) async {
      // **Añadir no es sustituir.** Los plazos son lo que sirve la mayoría de
      // las veces, y escribir una fecha es más trabajo.
      await montarPeticion(tester);

      for (final semanas in [2, 4, 8, 12]) {
        expect(find.byKey(Key('competencia-$semanas')), findsOneWidget);
      }
      expect(find.byKey(const Key('no-se-cuando-compito')), findsOneWidget);
    });
  });

  group('T070 — el día elegido queda puesto y se ve', () {
    testWidgets('el botón pasa a decir qué día compite', (tester) async {
      await montarPeticion(tester);

      await tester.tap(find.byKey(const Key('competencia-otro-dia')));
      await tester.pumpAndSettle();

      // Que haya calendario se comprueba antes de tocarlo.
      expect(find.byType(DatePickerDialog), findsOneWidget);

      await tester.tap(find.text('Es ese día'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Compito el'),
        findsOneWidget,
        reason: 'eligió un día y la pantalla no dio señal de haberlo recogido',
      );
    });

    testWidgets('y «Dejarlo» no pone ninguna fecha', (tester) async {
      // EL CONTROL de la de arriba: recoger la fecha antes de que ella
      // confirme pasaría igual.
      await montarPeticion(tester);

      await tester.tap(find.byKey(const Key('competencia-otro-dia')));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);

      await tester.tap(find.text('Dejarlo'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Compito el'), findsNothing);
      expect(find.text('Otro día'), findsOneWidget);
    });
  });

  group('T071 — y lo elegido viaja en la solicitud', () {
    testWidgets('la fecha llega al repositorio, no solo a la pantalla', (
      tester,
    ) async {
      final peticiones = await montarPeticion(tester);

      await tester.tap(find.byKey(const Key('competencia-otro-dia')));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('Es ese día'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('enviar-peticion')));
      await tester.pumpAndSettle();

      expect(peticiones.enviadas, hasLength(1));
      expect(
        peticiones.enviadas.single.fechaDeCompetencia,
        isNotNull,
        reason: 'se pintó el día y no viajó: la pantalla mintió',
      );
    });
  });
}
