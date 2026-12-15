/// US2 de la 023 — la puerta pregunta por el entrenador (su hallazgo 1-a).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > Con cuenta de prueba que no pertenece a ninguna comunidad pude solicitar
/// > un entrenamiento y la app dio el aviso de "Esperando a tu entrenador",
/// > cuando se supone que esta cuenta no está vinculada a ningún entrenador.
///
/// La puerta preguntaba `ficha == null`. Pero el alta le crea ficha a
/// cualquiera que se registre, con comunidad o sin ella, así que quien no
/// tiene entrenador la pasaba, mandaba la solicitud, y la app le contestaba
/// que esperase a alguien que no existe.
///
/// `ficha != null` estuvo haciendo de «tiene entrenador» hasta que el mes de
/// demostración de la 013 empezó a crear fichas a desconocidos, y las dos
/// cosas dejaron de ser la misma. Es la forma de defecto que este proyecto
/// lleva once veces encontrando.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';

import 'ayuda_peticion.dart';

void main() {
  const sinEntrenador = Nadador(
    id: 'n-sola',
    nombre: 'Quien se registró sola',
    categoria: Categoria.precompetitivo,
    // Sin `comunidadId`: se registró, tiene ficha, y no la ve nadie.
  );

  group('T023 — sin comunidad no se puede pedir', () {
    testWidgets('se le dice que todavía no hay quien lo lea', (tester) async {
      await montarPeticion(tester, ficha: sinEntrenador, nadadorId: 'n-sola');

      expect(
        find.byKey(const Key('peticion-sin-entrenador')),
        findsOneWidget,
        reason: 'la dejó pedir sin tener a quién',
      );
    });

    testWidgets('y no hay con qué mandar nada', (tester) async {
      // **Se comprueba que no hay formulario, no solo que hay un aviso.** Un
      // aviso encima de un formulario que sigue funcionando no es una puerta.
      await montarPeticion(tester, ficha: sinEntrenador, nadadorId: 'n-sola');

      expect(find.byKey(const Key('lista-de-preguntas')), findsNothing);
    });
  });

  group('T024 — y con comunidad sí', () {
    testWidgets('quien tiene entrenador ve sus preguntas', (tester) async {
      // **Sin esta mitad, cerrar la puerta a todo el mundo pasaría.** Es la
      // misma lección que la 017: una prueba que solo comprueba la negativa
      // aprueba un sistema que no deja hacer nada.
      await montarPeticion(tester);

      expect(find.byKey(const Key('lista-de-preguntas')), findsOneWidget);
      expect(find.byKey(const Key('peticion-sin-entrenador')), findsNothing);
    });
  });

  group('T026 — pertenecer no es pagar (principio VI)', () {
    testWidgets('a quien se le venció la suscripción sigue pudiendo pedir', (
      tester,
    ) async {
      // La constitución lo dice desde la v2.1.0: vencer una suscripción **no**
      // termina una pertenencia. Sacarla de la comunidad cortaría la lectura
      // del entrenador y le diría a ella que ya no está, con fecha, sin que
      // nadie la haya sacado.
      //
      // Así que la puerta pregunta por `comunidadId`, nunca por el cobro, y
      // esto lo fija antes de que exista la feature del cobro y pueda
      // olvidarse.
      await montarPeticion(tester, ficha: anaDePrueba);

      expect(find.byKey(const Key('lista-de-preguntas')), findsOneWidget);
    });
  });
}
