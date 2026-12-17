/// Las sesiones del macrociclo se pueden abrir y leer.
///
/// **Hallazgo 11 del recorrido del 2026-12-16.** Sus palabras: siguió Generar >
/// El Macrociclo > Pedir el Macrociclo > Aprobar y «se dejó firmar y entregar a
/// la nadadora de prueba», pero «no se observaron las sesiones que el generador
/// creó, así que se firmó sin verlas».
///
/// La pantalla ya contaba bien —«N microciclos · N sesiones · N m»— desde que la
/// 023 arregló la lectura por identificador. Lo que no había era un paso más
/// abajo: la cuenta es una promesa que la pantalla no le dejaba comprobar.
///
/// **Qué vigilan estas pruebas, y qué NO afirman.** «N sesiones» ya está escrito
/// en `resumen-mesociclo-$i`, así que buscar ese texto no prueba nada de la
/// jerarquía: pasaría igual con la jerarquía quitada. Por eso lo que se afirma
/// del contenido de una sesión va con `find.descendant` dentro de la clave
/// `sesion-en-lectura`, y la cuenta se compara con lo que la expansión lista en
/// lugar de darla por buena.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/guardar_macrociclo.dart';
import 'package:natacion_app/ui/macrociclo/revisar_macrociclo.dart';

import 'ayuda_macrociclo.dart';

void main() {
  late RepositoriosDelMacrociclo repos;

  setUp(() => repos = RepositoriosDelMacrociclo());

  testWidgets('cada mesociclo ofrece ver sus sesiones, y empieza cerrado', (
    tester,
  ) async {
    conPantallaAlta(tester);
    final guardado = await macrocicloGuardado(repos);
    await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
    await tester.pumpAndSettle();

    // Primero, que existe lo que vamos a mirar (la regla de la 017).
    expect(find.byKey(const Key('resumen-mesociclo-0')), findsOneWidget);
    expect(find.byKey(const Key('sesiones-mesociclo-0')), findsOneWidget);

    // Cerrado: la sesión no está en pantalla hasta que él la pide.
    expect(find.byKey(const Key('sesion-0-0-0')), findsNothing);
  });

  testWidgets('al abrirlo salen sus microciclos y debajo sus sesiones', (
    tester,
  ) async {
    conPantallaAlta(tester);
    final guardado = await macrocicloGuardado(repos);
    await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sesiones-mesociclo-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sesiones-mesociclo-0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('microciclo-0-0')), findsOneWidget);
    expect(find.byKey(const Key('sesion-0-0-0')), findsOneWidget);
  });

  testWidgets('y al tocar una sesión se lee lo que el generador escribió', (
    tester,
  ) async {
    conPantallaAlta(tester);
    final guardado = await macrocicloGuardado(repos);
    await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sesiones-mesociclo-0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sesion-0-0-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sesion-0-0-0')));
    await tester.pumpAndSettle();

    // **Dentro de la sesión, no por toda la pantalla.** La tarjeta del
    // mesociclo ya dice metros y sesiones; afirmar eso no probaría nada.
    final dentro = find.byKey(const Key('sesion-en-lectura'));
    expect(dentro, findsOneWidget);
    expect(
      find.descendant(of: dentro, matching: find.text('Inicial')),
      findsOneWidget,
    );

    // Y no se le llama «tuya» al entrenador.
    expect(find.textContaining('Tu sesión'), findsNothing);
  });

  testWidgets('las sesiones que lista son las mismas que la cuenta promete', (
    tester,
  ) async {
    conPantallaAlta(tester);
    final guardado = await macrocicloGuardado(repos);
    final primero = await repos.planes.obtener(
      guardado.macrociclo.mesociclos[0],
    );
    expect(primero, isNotNull);

    await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sesiones-mesociclo-0')));
    await tester.pumpAndSettle();

    // **Se compara, no se confía.** La cuenta del resumen y lo que la
    // expansión enseña salen del mismo plan, y si alguna vez dejaran de
    // salir del mismo sitio, esto es lo que lo dice.
    var listadas = 0;
    for (var j = 0; j < primero!.microciclos.length; j++) {
      for (
        var k = 0;
        k < primero.sesionesDe(primero.microciclos[j].id).length;
        k++
      ) {
        expect(
          find.byKey(Key('sesion-0-$j-$k')),
          findsOneWidget,
          reason: 'falta la sesión $k del microciclo $j',
        );
        listadas++;
      }
    }
    expect(listadas, primero.sesiones.length);
  });

  testWidgets('un mesociclo sin sesiones lo dice, y no deja el hueco', (
    tester,
  ) async {
    conPantallaAlta(tester);
    final guardado = await macrocicloGuardado(repos);

    // **Se le quitan las sesiones al primer mesociclo en lo que la pantalla
    // recibe, no en el repositorio.** La pantalla lee los mesociclos de
    // `guardado`, así que escribir en el repositorio no habría cambiado
    // nada y la prueba habría fallado por el motivo equivocado.
    final sinSesiones = MacrocicloGuardado(
      macrociclo: guardado.macrociclo,
      mesociclos: [
        guardado.mesociclos[0].copiarCon(
          sesiones: const <Sesion>[],
          microciclos: const [],
        ),
        ...guardado.mesociclos.skip(1),
      ],
    );

    await tester.pumpWidget(
      montarRevision(repos: repos, guardado: sinSesiones),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sesiones-mesociclo-0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sin-sesiones-mesociclo-0')), findsOneWidget);
  });
  group('lo que no se pudo leer se dice, y no se hace pasar por «no hay»', () {
    // **FR-008.** El defecto que esto vigila daba una respuesta verosímil y
    // falsa: un mesociclo que fallaba al leerse desaparecía, y cuatro se
    // enseñaban como tres numerados del uno al tres, sin que faltara nada en
    // pantalla. Un hueco se nota; una respuesta completa y equivocada, no.
    testWidgets('el que falló queda nombrado por su sitio', (tester) async {
      conPantallaAlta(tester);
      final guardado = await macrocicloGuardado(repos);

      // Llega uno menos, y se dice cuál falta.
      final conUnoMenos = MacrocicloGuardado(
        macrociclo: guardado.macrociclo,
        mesociclos: [guardado.mesociclos[0], ...guardado.mesociclos.skip(2)],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PantallaRevisarMacrociclo(
            guardado: conUnoMenos,
            noSeLeyeron: const {1},
            hoy: hoyDePrueba,
            planes: repos.planes,
            asignaciones: repos.asignaciones,
            macrociclos: repos.macrociclos,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('no-se-pudo-leer-mesociclo-1')),
        findsOneWidget,
      );

      // **Y no se confunde con el que de verdad no tiene sesiones.** Son dos
      // afirmaciones distintas y el proyecto ya pagó por mezclarlas.
      expect(find.byKey(const Key('sin-sesiones-mesociclo-1')), findsNothing);
    });

    testWidgets('y cuando se leen todos, no se inventa ningún fallo', (
      tester,
    ) async {
      conPantallaAlta(tester);
      final guardado = await macrocicloGuardado(repos);
      await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('resumen-mesociclo-0')), findsOneWidget);
      expect(find.textContaining('no se pudo leer'), findsNothing);
    });
  });
  testWidgets('la sesión abierta es lectura y nada más (FR-007)', (
    tester,
  ) async {
    // **Lo firmado es inmutable** —FR-025 de la 001— y la regla de Firestore
    // lo hace cumplir. Ofrecer aquí una edición sería ofrecer algo que el
    // servidor va a negar, que es peor que no ofrecer nada.
    //
    // Esta prueba existe porque la medición T040 la echó en falta: la
    // afirmación vivía en un archivo que hubo que borrar, y sin ella se podía
    // meter un campo de texto dentro de la sesión sin que nada avisara.
    conPantallaAlta(tester);
    final guardado = await macrocicloGuardado(repos);
    await tester.pumpWidget(montarRevision(repos: repos, guardado: guardado));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sesiones-mesociclo-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sesion-0-0-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sesion-0-0-0')));
    await tester.pumpAndSettle();

    final dentro = find.byKey(const Key('sesion-en-lectura'));
    expect(dentro, findsOneWidget);
    expect(
      find.descendant(of: dentro, matching: find.byType(TextField)),
      findsNothing,
    );
    expect(
      find.descendant(of: dentro, matching: find.byType(Checkbox)),
      findsNothing,
    );
    expect(
      find.descendant(of: dentro, matching: find.byType(Switch)),
      findsNothing,
    );
  });
}
