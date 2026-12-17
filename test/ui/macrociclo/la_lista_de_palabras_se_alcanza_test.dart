/// A la lista de palabras sin significado se llega desde donde él lee.
///
/// **Esta prueba existe porque el recorrido a mano encontró que no se llegaba.**
/// El widget estaba escrito, probado y en verde, y no estaba puesto en ninguna
/// pantalla: la US3 no existía para nadie. Es el defecto que esta misma feature
/// vino a corregir —una casa a la que nadie escribe— repetido en la capa de
/// arriba, y van tres veces en esta feature. Afirmar que el widget funciona no
/// es afirmar que se puede llegar a él.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';
import 'ayuda_macrociclo.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  testWidgets('la revisión del macrociclo la enseña', (tester) async {
    conPantallaAlta(tester);
    final repos = RepositoriosDelMacrociclo();
    final guardado = await macrocicloGuardado(repos);

    await tester.pumpWidget(
      montarRevision(
        repos: repos,
        guardado: guardado,
        vocabulario: Vocabulario(
          glosario: Glosario(),
          biblioteca: biblioteca,
          child: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Una de las dos tiene que estar: o quedan palabras, o no queda ninguna.
    // **Las dos son respuestas**; lo que no vale es que no haya nada.
    final hayLista = find
        .byKey(const Key('terminos-sin-significado'))
        .evaluate()
        .isNotEmpty;
    final todasExplicadas = find
        .byKey(const Key('todos-los-terminos-explicados'))
        .evaluate()
        .isNotEmpty;

    expect(
      hayLista || todasExplicadas,
      isTrue,
      reason:
          'la revisión no dice nada sobre las palabras del macrociclo. '
          'El widget puede estar perfecto y no servirle a nadie si no se '
          'llega a él desde ninguna pantalla.',
    );
  });

  testWidgets('y sin vocabulario no la enseña, en vez de enseñarla vacía', (
    tester,
  ) async {
    conPantallaAlta(tester);
    final repos = RepositoriosDelMacrociclo();
    final guardado = await macrocicloGuardado(repos);

    await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('terminos-sin-significado')), findsNothing);
    expect(
      find.byKey(const Key('todos-los-terminos-explicados')),
      findsNothing,
    );
  });
}
