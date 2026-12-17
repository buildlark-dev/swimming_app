/// La negativa a empezar un macrociclo lleva a alguna parte.
///
/// **Hallazgo 10 de su recorrido del 2026-12-16.** Sus palabras: siguiendo Ver
/// Plan > Nadadores > Empezar un macrociclo con un nadador agregado, «aparece el
/// aviso de completar ficha (Prueba y Estilo Objetivo). Se supone que empezar un
/// macrociclo debe dirigir a generarle un macrociclo a este deportista y ahí se
/// define la prueba y el estilo objetivo, pero el aviso no deja avanzar».
///
/// **La compuerta no se toca, y eso se midió antes de escribir nada.** El
/// criterio se fijó en la 023: si su ficha tenía las dos cosas y la puerta se
/// negaba igual, era un defecto de lectura; si no las tenía, la puerta dice la
/// verdad. No las tenía —el alta escribe nombre, fecha de nacimiento y
/// categoría, y nunca esas dos—, así que pedirlas es correcto. Lo que faltaba es
/// que la negativa llevara a ponerlas.
///
/// Es la misma forma que el hallazgo 4 que la 023 cerró como A6: una puerta que
/// nombra un camino le debe una respuesta al camino.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/macrociclo/estructura.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import 'ayuda_macrociclo.dart';

void main() {
  late RepositoriosDelMacrociclo repos;
  late RepositorioNadadoresMemoria nadadores;

  /// Una ficha como la deja el alta: con nombre y categoría, **sin prueba ni
  /// estilo objetivo**, porque el servidor nunca los escribe.
  const comoLaDejaElAlta = Nadador(
    id: 'n-ana',
    nombre: 'Ana María Restrepo',
    categoria: Categoria.precompetitivo,
  );

  setUp(() async {
    repos = RepositoriosDelMacrociclo();
    nadadores = RepositorioNadadoresMemoria();
    await nadadores.guardar(comoLaDejaElAlta);
  });

  Widget montar({Nadador ficha = comoLaDejaElAlta}) => MaterialApp(
    theme: Tema.claro(),
    home: PantallaEstructura(
      ficha: ficha,
      biblioteca: bibliotecaReal(),
      versionMetodologia: '3.6.0',
      hoy: hoyDePrueba,
      planes: repos.planes,
      macrociclos: repos.macrociclos,
      nadadores: nadadores,
      alConfirmar: (_) {},
    ),
  );

  testWidgets('el aviso dice qué falta Y ofrece ponerlo', (tester) async {
    await tester.pumpWidget(montar());
    await tester.pumpAndSettle();

    // Primero que existe lo que vamos a mirar (la regla de la 017).
    expect(find.byKey(const Key('estructura-faltas')), findsOneWidget);

    // **Esto es lo que faltaba.** El aviso estaba; la salida no.
    expect(find.byKey(const Key('completar-la-ficha')), findsOneWidget);
  });

  testWidgets('al ponerlo, se sigue con el macrociclo que estaba empezando', (
    tester,
  ) async {
    await tester.pumpWidget(montar());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('completar-la-ficha')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('perfil-estilo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Libre').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('perfil-prueba')), '200 Libre');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('guardar-y-seguir')));
    await tester.pumpAndSettle();

    // **No se vuelve a la lista: se sigue.** Son sus palabras: «empezar un
    // macrociclo debe dirigir a generarle un macrociclo a este deportista y
    // ahí se define la prueba y el estilo objetivo».
    expect(find.byKey(const Key('estructura-faltas')), findsNothing);
    expect(find.byKey(const Key('completar-la-ficha')), findsNothing);
  });

  testWidgets('y queda guardado en su ficha, no solo en la pantalla', (
    tester,
  ) async {
    await tester.pumpWidget(montar());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('completar-la-ficha')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('perfil-estilo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Libre').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('perfil-prueba')), '200 Libre');
    await tester.tap(find.byKey(const Key('guardar-y-seguir')));
    await tester.pumpAndSettle();

    // **Se lee la ficha de vuelta.** Mirar la pantalla no distingue entre
    // guardado y recordado hasta que se cierre.
    final guardada = await nadadores.obtener('n-ana');
    expect(guardada?.estiloObjetivo, Estilo.libre);
    expect(guardada?.pruebaObjetivo, '200 Libre');
  });

  testWidgets('si lo deja, su ficha no cambia y no se empieza nada', (
    tester,
  ) async {
    await tester.pumpWidget(montar());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('completar-la-ficha')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('perfil-prueba')), '200 Libre');

    // Lo deja.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    final guardada = await nadadores.obtener('n-ana');
    expect(guardada?.pruebaObjetivo, '');
    expect(guardada?.estiloObjetivo, isNull);
    expect(find.byKey(const Key('estructura-faltas')), findsOneWidget);
  });

  testWidgets('una ficha completa no pide nada', (tester) async {
    await tester.pumpWidget(montar(ficha: fichaCompleta));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('estructura-faltas')), findsNothing);
    expect(find.byKey(const Key('completar-la-ficha')), findsNothing);
  });

  testWidgets('lo que falta sale de la regla, no de una lista de esta pantalla', (
    tester,
  ) async {
    // **FR-013.** Solo le falta el estilo: la prueba ya está. Si la pantalla
    // tuviera su propia lista, diría las dos cosas igual.
    await tester.pumpWidget(
      montar(
        ficha: const Nadador(
          id: 'n-ana',
          nombre: 'Ana María Restrepo',
          categoria: Categoria.precompetitivo,
          pruebaObjetivo: '200 Libre',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('estructura-faltas')), findsOneWidget);
    expect(find.textContaining('estilo objetivo'), findsWidgets);
    expect(
      find.textContaining('prueba objetivo'),
      findsNothing,
      reason: 'la prueba ya está: decirla sería una segunda lista',
    );
  });
}
