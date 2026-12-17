/// Se puede preguntar qué quiere decir una palabra de la sesión.
///
/// **Y se puede con el glosario VACÍO**, que es como esta feature se entrega.
/// Escribir los significados es metodología suya y el principio IV la reserva
/// para él; la feature 018 se quedó bloqueada esperando que clasificara setenta
/// ejercicios de la Biblioteca. Si preguntar sin nada escrito no sirviera, esto
/// no se podría entregar hasta que él escribiera setenta definiciones.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  final sesion = Sesion(
    fecha: DateTime(2026, 12, 17),
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(
            repeticiones: 4,
            distancia: 25,
            estilo: Estilo.libre,
            zona: Zona.a1,
            implementos: const [Implemento.caucho],
            ejercicio: Ejercicio(
              nombre: 'EJERCICIO DE PRUEBA',
              nombreBase: 'EJERCICIO DE PRUEBA',
              estilo: Estilo.libre,
              descripcion: 'de prueba',
              errorQueCorrige: 'de prueba',
              requiereDesambiguacion: false,
            ),
          ),
        ],
      ),
      const Parte(tipo: TipoParte.central),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  Future<void> montar(
    WidgetTester tester, {
    bool paraElEntrenador = false,
    Glosario? glosario,
  }) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Vocabulario(
        glosario: glosario ?? Glosario(),
        biblioteca: biblioteca,
        child: MaterialApp(
          theme: Tema.claro(),
          home: SesionEnLectura(
            sesion: sesion,
            paraElEntrenador: paraElEntrenador,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('se puede preguntar entrando por donde entra la app', (
    tester,
  ) async {
    // **La prueba que faltaba, y el recorrido a mano fue quien lo vio.**
    //
    // Todas las demás construyen `SesionEnLectura` directamente. Eso dejó
    // pasar que `abrir` y `abrirSuperpuesta` —por donde entra la app de
    // verdad— no llevaran el vocabulario: la suite en verde y la app sin
    // poder preguntar nada. Es el defecto de esta feature repetido un
    // piso más arriba: la puerta construida y nadie abriéndola.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      Vocabulario(
        glosario: Glosario(),
        biblioteca: biblioteca,
        child: MaterialApp(
          theme: Tema.claro(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => SesionEnLectura.abrir(context, sesion: sesion),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('que-significa-A1')), findsOneWidget);
  });

  testWidgets('y entrando como él, superpuesta', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      Vocabulario(
        glosario: Glosario(),
        biblioteca: biblioteca,
        child: MaterialApp(
          theme: Tema.claro(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    SesionEnLectura.abrirSuperpuesta(context, sesion: sesion),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('que-significa-A1')), findsOneWidget);
  });

  testWidgets('con el vocabulario DEBAJO del Navigator, como en la app', (
    tester,
  ) async {
    // **El segundo fallo que el recorrido encontró, y que las otras pruebas
    // no podían ver.**
    //
    // Ellas instalan el vocabulario envolviendo al MaterialApp entero, o sea
    // ARRIBA del Navigator. La app no puede hacer eso: el vocabulario
    // necesita la Biblioteca ya cargada, y eso ocurre dentro del `home`, o
    // sea DEBAJO. Una ruta empujada cuelga del Navigator y mira hacia
    // arriba, así que no lo encontraba. Esta prueba monta ese árbol y no el
    // cómodo.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: Vocabulario(
          glosario: Glosario(),
          biblioteca: biblioteca,
          child: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => SesionEnLectura.abrir(context, sesion: sesion),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('que-significa-A1')), findsOneWidget);
  });

  testWidgets('y superpuesta, con el vocabulario igual de abajo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: Vocabulario(
          glosario: Glosario(),
          biblioteca: biblioteca,
          child: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    SesionEnLectura.abrirSuperpuesta(context, sesion: sesion),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('que-significa-A1')), findsOneWidget);
  });

  testWidgets('cada palabra de la parte se puede preguntar', (tester) async {
    await montar(tester);

    // Primero que existe lo que vamos a mirar (la regla de la 017).
    for (final termino in const ['EJERCICIO DE PRUEBA', 'A1', 'CAUCHO']) {
      expect(
        find.byKey(Key('que-significa-$termino')),
        findsOneWidget,
        reason: 'no se puede preguntar por «$termino»',
      );
    }
  });

  testWidgets('una intensidad contesta, porque ya venía contestada', (
    tester,
  ) async {
    await montar(tester);

    await tester.tap(find.byKey(const Key('que-significa-A1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('significado-de-A1')), findsOneWidget);
    expect(find.byKey(const Key('sin-significado-A1')), findsNothing);
  });

  testWidgets('una palabra sin significado lo dice por su nombre', (
    tester,
  ) async {
    await montar(tester);

    await tester.tap(find.byKey(const Key('que-significa-CAUCHO')));
    await tester.pumpAndSettle();

    // **FR-006**: se nombra, no se inventa.
    expect(find.byKey(const Key('sin-significado-CAUCHO')), findsOneWidget);
    expect(find.byKey(const Key('significado-de-CAUCHO')), findsNothing);
    expect(find.textContaining('CAUCHO'), findsWidgets);
  });

  testWidgets('y al cerrarla se vuelve a la sesión, donde estaba', (
    tester,
  ) async {
    await montar(tester);

    await tester.tap(find.byKey(const Key('que-significa-A1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    // FR-010.
    expect(find.byKey(const Key('significado-de-A1')), findsNothing);
    expect(find.byKey(const Key('que-significa-A1')), findsOneWidget);
    expect(find.byKey(const Key('linea-de-parte-inicial-0')), findsOneWidget);
  });

  testWidgets('el entrenador puede preguntar igual que ella', (tester) async {
    // **Sin esta prueba, «para los dos lectores» solo sería verdad leyendo el
    // código.** Él lo decidió el 2026-12-16. Una basta: los cuatro sitios
    // desde donde se abre una sesión pintan este mismo widget.
    await montar(tester, paraElEntrenador: true);

    expect(find.byKey(const Key('que-significa-A1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('que-significa-A1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('significado-de-A1')), findsOneWidget);
  });

  testWidgets('con el glosario vacío preguntar ya sirve', (tester) async {
    // **La prueba de que esto se puede entregar.** Sin un solo significado
    // escrito por él, las tres palabras contestan: una con su significado y
    // dos diciendo que todavía no lo tienen. Hoy preguntar no se puede.
    await montar(tester);

    for (final termino in const ['EJERCICIO DE PRUEBA', 'A1', 'CAUCHO']) {
      await tester.tap(find.byKey(Key('que-significa-$termino')));
      await tester.pumpAndSettle();

      final contesta =
          find.byKey(Key('significado-de-$termino')).evaluate().isNotEmpty ||
          find.byKey(Key('sin-significado-$termino')).evaluate().isNotEmpty;
      expect(contesta, isTrue, reason: '«$termino» no contestó nada');

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('lo que él aclara se lee en la sesión', (tester) async {
    // Fixture de prueba, no metodología: esta definición vive solo aquí.
    await montar(
      tester,
      glosario: Glosario(
        incorporados: [
          TerminoGlosario(
            termino: 'CAUCHO',
            definicion: 'definición de prueba',
            fechaIncorporacion: DateTime(2026, 12, 17),
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('que-significa-CAUCHO')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('significado-de-CAUCHO')), findsOneWidget);
    expect(find.text('definición de prueba'), findsOneWidget);
    expect(find.byKey(const Key('sin-significado-CAUCHO')), findsNothing);
  });
}
