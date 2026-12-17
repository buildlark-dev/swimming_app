/// La lista de palabras que esperan significado.
///
/// **Y el caso de que no falte ninguna, que no es decoración.** Una lista
/// vacía y una lectura fallida se ven igual; el FR-008 de la 024 existe porque
/// este proyecto ya pagó por esa confusión.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/ui/nadador/terminos_sin_significado.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  // **Un ejercicio de la Biblioteca de verdad, no uno inventado.** Los
  // nombres de ejercicio de un plan salen de la Biblioteca —el FR-004 de
  // la 002 los exige carácter por carácter—, así que uno que no estuviera
  // ahí no es un caso que pueda darse. Inventarlo haría que la búsqueda lo
  // devolviera como «no es vocabulario», que es correcto y no es esto.
  final deLaBiblioteca = biblioteca.todos.firstWhere(
    (e) => !e.requiereDesambiguacion,
  );

  Sesion sesionCon(List<Implemento> implementos) => Sesion(
    fecha: DateTime(2026, 12, 17),
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(
            repeticiones: 2,
            distancia: 25,
            estilo: Estilo.libre,
            zona: Zona.a1,
            implementos: implementos,
            ejercicio: deLaBiblioteca,
          ),
        ],
      ),
      const Parte(tipo: TipoParte.central),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  Future<void> montar(
    WidgetTester tester, {
    required List<Sesion> sesiones,
    Glosario? glosario,
  }) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: TerminosSinSignificado(
              sesiones: sesiones,
              vocabulario: Vocabulario(
                glosario: glosario ?? Glosario(),
                biblioteca: biblioteca,
                child: const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('salen exactamente las que esperan, y ninguna más', (
    tester,
  ) async {
    await montar(
      tester,
      sesiones: [
        sesionCon(const [Implemento.caucho]),
      ],
    );

    // Primero que existe lo que vamos a mirar (la regla de la 017).
    expect(find.byKey(const Key('terminos-sin-significado')), findsOneWidget);

    expect(
      find.byKey(Key('termino-sin-significado-${deLaBiblioteca.nombreBase}')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('termino-sin-significado-CAUCHO')),
      findsOneWidget,
    );

    // **A1 NO está**, porque las intensidades ya vienen contestadas (T016).
    // Listarla le daría trabajo que no tiene que hacer.
    expect(find.byKey(const Key('termino-sin-significado-A1')), findsNothing);
  });

  testWidgets('lo que él aclara desaparece de la lista', (tester) async {
    // Fixture de prueba, no metodología.
    await montar(
      tester,
      sesiones: [
        sesionCon(const [Implemento.caucho]),
      ],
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

    expect(
      find.byKey(const Key('termino-sin-significado-CAUCHO')),
      findsNothing,
    );
    expect(
      find.byKey(Key('termino-sin-significado-${deLaBiblioteca.nombreBase}')),
      findsOneWidget,
    );
  });

  testWidgets('no se repite una palabra que sale en varias sesiones', (
    tester,
  ) async {
    await montar(
      tester,
      sesiones: [
        sesionCon(const [Implemento.caucho]),
        sesionCon(const [Implemento.caucho]),
      ],
    );

    expect(
      find.byKey(const Key('termino-sin-significado-CAUCHO')),
      findsOneWidget,
    );
  });

  testWidgets('cuando no falta ninguna, lo dice', (tester) async {
    // **Sin esto, cero palabras pendientes y una lectura fallida se leen
    // igual.** El FR-008 de la 024 existe por haber confundido eso.
    final sesionSoloConIntensidad = Sesion(
      fecha: DateTime(2026, 12, 17),
      partes: [
        Parte(
          tipo: TipoParte.inicial,
          series: [Serie(repeticiones: 2, distancia: 25, zona: Zona.a1)],
        ),
        const Parte(tipo: TipoParte.central),
        const Parte(tipo: TipoParte.cierre),
      ],
    );

    await montar(tester, sesiones: [sesionSoloConIntensidad]);

    expect(
      find.byKey(const Key('todos-los-terminos-explicados')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('terminos-sin-significado')), findsNothing);
  });
}
