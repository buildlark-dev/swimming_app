/// **La compuerta no le echa en cara un dato que ella misma iba a llenar.**
///
/// Hallazgo 5 de la tanda de correcciones. `_fichaCompleta` exigía categoría y
/// **prueba objetivo**, y las dos primeras preguntas de la pantalla que
/// bloqueaba son `pregunta-estilo` y `pregunta-prueba`: lo que la compuerta
/// pedía era exactamente lo que había detrás de la compuerta. Circular.
///
/// Y el texto del rechazo decía «tu entrenador tiene que completar tu
/// categoría y tu prueba objetivo» aunque solo faltara una. Nombrar un campo
/// que sí está hace que el rechazo parezca un error de la app, y para quien lo
/// lee no hay forma de distinguir.
///
/// La regla que decidió el entrenador el 2026-12-09 es **nombre y categoría**,
/// y no vive aquí: vive en `Nadador.faltas`, una sola vez.
///
/// ## Los controles negativos, medidos (T032)
///
/// Dos retiradas por separado, porque había **dos** definiciones:
///
/// 1. Devuelto `estiloObjetivo` a `Nadador.faltas`: fallan las dos de T029.
/// 2. Devuelta a esta pantalla su propia definición —`categoria == null ||
///    pruebaObjetivo vacía`—: fallan las dos de T029 **y además** el candado
///    de T035 la nombra, «la decisión de completitud vive en un solo
///    archivo», sin que ninguna prueba de comportamiento tuviera que
///    encontrarla.
///
/// Que el segundo lo atrape el candado es el punto: la prueba de
/// comportamiento se entera de que algo discrepa, el candado se entera de que
/// alguien **volvió a escribir la regla**, que es la causa y no el síntoma.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import 'ayuda_peticion.dart';

void main() {
  group('T029 — con nombre y categoría llega a las preguntas', () {
    testWidgets('sin estilo ni prueba objetivo, pasa', (tester) async {
      await montarPeticion(
        tester,
        ficha: const Nadador(
          id: 'n-ana',
          comunidadId: 'c-entrenador',
          nombre: 'Ana María Restrepo',
          categoria: Categoria.precompetitivo,
        ),
      );

      expect(
        find.byKey(const Key('lista-de-preguntas')),
        findsOneWidget,
        reason:
            'la compuerta pedía la prueba objetivo, y la pregunta que la '
            'llena está detrás de la compuerta',
      );
      expect(find.byKey(const Key('peticion-ficha-incompleta')), findsNothing);
    });

    testWidgets('y las dos preguntas que llenan lo que falta están ahí', (
      tester,
    ) async {
      // Esto es lo que vuelve circular al defecto, y por eso se mide: si estas
      // dos no estuvieran, exigirlas antes sería razonable.
      await montarPeticion(
        tester,
        ficha: const Nadador(
          id: 'n-ana',
          comunidadId: 'c-entrenador',
          nombre: 'Ana María Restrepo',
          categoria: Categoria.precompetitivo,
        ),
      );

      expect(find.byKey(const Key('pregunta-estilo')), findsOneWidget);
      expect(find.byKey(const Key('pregunta-prueba')), findsOneWidget);
    });
  });

  group('T030 — sin categoría se la rechaza, y se nombra solo eso', () {
    testWidgets('el rechazo está', (tester) async {
      await montarPeticion(
        tester,
        ficha: const Nadador(
          id: 'n-ana',
          comunidadId: 'c-entrenador',
          nombre: 'Ana María Restrepo',
        ),
      );

      expect(
        find.byKey(const Key('peticion-ficha-incompleta')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('lista-de-preguntas')), findsNothing);
    });

    testWidgets('nombra la categoría y NO nombra la prueba objetivo', (
      tester,
    ) async {
      await montarPeticion(
        tester,
        ficha: const Nadador(
          id: 'n-ana',
          comunidadId: 'c-entrenador',
          nombre: 'Ana María Restrepo',
        ),
      );

      final texto = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' ')
          .toLowerCase();

      expect(texto, contains('categoría'));
      expect(
        texto,
        isNot(contains('prueba objetivo')),
        reason:
            'su prueba objetivo no es asunto de este rechazo, y nombrarla '
            'hace que el aviso parezca un fallo de la app',
      );
    });

    testWidgets('y dice a quién le toca arreglarlo', (tester) async {
      await montarPeticion(
        tester,
        ficha: const Nadador(
          id: 'n-ana',
          comunidadId: 'c-entrenador',
          nombre: 'Ana María Restrepo',
        ),
      );

      final texto = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' ')
          .toLowerCase();

      expect(texto, contains('entrenador'));
    });

    testWidgets('EL CONTROL: con la ficha completa no hay rechazo ninguno', (
      tester,
    ) async {
      // Sin esto, una compuerta que nunca rechaza pasaría T029 siempre.
      await montarPeticion(
        tester,
        ficha: const Nadador(
          id: 'n-ana',
          comunidadId: 'c-entrenador',
          nombre: 'Ana María Restrepo',
          categoria: Categoria.competitivo,
          estiloObjetivo: Estilo.libre,
          pruebaObjetivo: '200 Libre',
        ),
      );

      expect(find.byKey(const Key('peticion-ficha-incompleta')), findsNothing);
      expect(find.byKey(const Key('lista-de-preguntas')), findsOneWidget);
    });
  });
}
