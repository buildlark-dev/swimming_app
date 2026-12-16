/// US1 de la 023 — lo que él firma queda firmado (su hallazgo 6).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > Los planes aprobados actualmente no están cambiando el estado, siguen en
/// > "borrador"
///
/// Aprobó desde «Ver Planes» y desde el «Generador». Las dos rutas construyen
/// **esta misma pantalla**, que aprobaba en memoria, le decía que el plan
/// quedaba «bloqueado contra edición», y no escribía nada.
///
/// ## Por qué estas pruebas miran el repositorio y no la pantalla
///
/// Porque mirar la pantalla es exactamente lo que dejó esto escondido. La
/// pantalla decía la verdad sobre su propio estado y una mentira sobre el
/// mundo. Una prueba de widget que leyera la etiqueta «Aprobado» habría
/// pasado durante semanas.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/planes/pantalla_plan.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

void main() {
  final generador = Generador(biblioteca: cargarBibliotecaReal());

  /// Un borrador **generado**, que es el que la auditoría deja firmar.
  ///
  /// Construirlo a mano no sirve: un plan de 400 m no cumple el volumen de
  /// Precompetitivo, el diálogo de aprobación deja su botón deshabilitado y la
  /// prueba mediría el diálogo en vez de la firma. Que el generado aprueba
  /// limpio está medido en la fase 0 de esta feature.
  Plan borrador() =>
      (generador.generar(
            PeticionGeneracion(
              categoria: Categoria.precompetitivo,
              estiloObjetivo: Estilo.libre,
              pruebaObjetivo: '200 Libre',
              faseAtr: FaseAtr.acumulacion,
              componenteAcentuado: 'Técnica de eficiencia',
              diasDisponibles: [
                DateTime(2026, 3, 2),
                DateTime(2026, 3, 4),
                DateTime(2026, 3, 6),
              ],
              longitudPiscina: 25,
              duracionSesionMinutos: 90,
            ),
          )
          as MicrocicloGenerado)
          .plan
          .copiarCon(id: 'p-uno');

  /// El mismo, **sin identificador**: tal cual sale del generador.
  ///
  /// `copiarCon(id: null)` no sirve para esto: conserva el que había, porque
  /// usa `id ?? this.id`. Hay que no ponérselo nunca.
  Plan borradorSinGuardar() =>
      (generador.generar(
            PeticionGeneracion(
              categoria: Categoria.precompetitivo,
              estiloObjetivo: Estilo.libre,
              pruebaObjetivo: '200 Libre',
              faseAtr: FaseAtr.acumulacion,
              componenteAcentuado: 'Técnica de eficiencia',
              diasDisponibles: [
                DateTime(2026, 3, 2),
                DateTime(2026, 3, 4),
                DateTime(2026, 3, 6),
              ],
              longitudPiscina: 25,
              duracionSesionMinutos: 90,
            ),
          )
          as MicrocicloGenerado)
          .plan;

  /// El almacén más pequeño que sirve: lo que la pantalla le mande, queda.
  /// Si la pantalla no le manda nada, queda vacío, que es el defecto.
  late Map<String, Plan> guardados;
  late List<Map<String, dynamic>> auditorias;

  setUp(() {
    guardados = <String, Plan>{};
    auditorias = <Map<String, dynamic>>[];
  });

  Widget montar({bool conCallback = true}) => MaterialApp(
    home: PantallaPlan(
      plan: borrador(),
      versionMetodologia: '3.6.0',
      alAprobar: conCallback
          ? (firmado, auditoria) async {
              guardados[firmado.id!] = firmado;
              auditorias.add(auditoria);
            }
          : null,
    ),
  );

  Future<void> firmar(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Aprobar'));
    await tester.pumpAndSettle();

    // El diálogo de aprobación. Sin justificaciones pendientes, su botón
    // principal confirma y devuelve la lista.
    final confirmar = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(FilledButton),
    );
    expect(
      confirmar,
      findsOneWidget,
      reason: 'no apareció el diálogo de aprobación: esto no mide nada',
    );
    await tester.tap(confirmar);
    await tester.pumpAndSettle();
  }

  group('T007 — la firma aterriza en el almacenamiento', () {
    testWidgets('aprobar guarda el plan firmado, no solo lo pinta', (
      tester,
    ) async {
      await tester.pumpWidget(montar());
      await tester.pumpAndSettle();

      await firmar(tester);

      // **Aquí se mira el almacén, no la pantalla.**
      expect(
        guardados['p-uno'],
        isNotNull,
        reason:
            'la pantalla dijo que el plan quedaba firmado y no guardó nada: '
            'es el hallazgo 6, tal cual',
      );
      expect(guardados['p-uno']!.estado, EstadoPlan.aprobado);
    });

    testWidgets('y guarda con él la instantánea de auditoría', (tester) async {
      // La feature 001 guarda, junto a la firma, qué criterios cumplía el plan
      // el día que se firmó. `cola_del_entrenador` ya lo hace; esta pantalla
      // tiene que hacerlo igual o las dos puertas guardarían cosas distintas.
      await tester.pumpWidget(montar());
      await tester.pumpAndSettle();

      await firmar(tester);

      expect(auditorias, hasLength(1));
      expect(auditorias.first.keys, containsAll(<String>['cumpleTodo', 'criterios']));
    });

    testWidgets('la versión y la fecha quedan estampadas', (tester) async {
      await tester.pumpWidget(montar());
      await tester.pumpAndSettle();

      await firmar(tester);

      final firmado = guardados['p-uno']!;
      expect(firmado.versionMetodologia, '3.6.0');
      expect(firmado.fechaAprobacion, isNotNull);
    });
  });

  group('T012 — una firma rechazada se dice, y no se guarda', () {
    testWidgets('el plan que la auditoría frena no se guarda ni se pinta', (
      tester,
    ) async {
      // Un plan de 400 m para Precompetitivo: no llega al volumen mínimo, que
      // es criterio bloqueante. El diálogo lo dice y no deja firmar.
      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: borrador().copiarCon(sesiones: const []),
            versionMetodologia: '3.6.0',
            alAprobar: (firmado, auditoria) async {
              guardados[firmado.id!] = firmado;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FloatingActionButton, 'Aprobar'));
      await tester.pumpAndSettle();

      // **Primero se comprueba que hay diálogo que leer.** Sin esto, una
      // pantalla que no pintara nada pasaría esta prueba igual. Es la regla
      // que la 017 dejó: afirmar que existe lo que se va a mirar.
      expect(find.byType(Dialog), findsOneWidget);

      // Y lo que dice es qué lo frena.
      expect(
        find.text('Estos incumplimientos no admiten justificación:'),
        findsOneWidget,
      );

      // El botón de firmar está, y está deshabilitado.
      final confirmar = tester.widget<FilledButton>(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.widgetWithText(FilledButton, 'Aprobar'),
        ),
      );
      expect(
        confirmar.onPressed,
        isNull,
        reason: 'dejó firmar un plan que la auditoría frena',
      );

      expect(guardados, isEmpty);
    });
  });

  group('T014 — el mensaje viene después de la escritura, no antes', () {
    testWidgets('si guardar falla, no dice que quedó firmado', (tester) async {
      // **El hallazgo 6 no era que fallara: era que decía lo contrario.** La
      // pantalla afirmaba «Queda bloqueado contra edición» sobre algo que no
      // se había escrito. Un fallo silencioso se descubre; un mensaje que
      // afirma lo que no pasó se cree.
      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: borrador(),
            versionMetodologia: '3.6.0',
            alAprobar: (_, _) async => throw Exception('sin red'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await firmar(tester);

      expect(
        find.textContaining('Queda bloqueado contra edición'),
        findsNothing,
        reason: 'dijo que quedó firmado sobre una escritura que falló',
      );
      expect(find.textContaining('No se pudo guardar'), findsOneWidget);
    });

    testWidgets('y la etiqueta sigue diciendo Borrador', (tester) async {
      // La etiqueta de la barra es lo que él mira para saber en qué punto
      // está. Si la escritura falló, tiene que seguir diciendo la verdad.
      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: borrador(),
            versionMetodologia: '3.6.0',
            alAprobar: (_, _) async => throw Exception('sin red'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await firmar(tester);

      expect(find.text('Borrador'), findsOneWidget);
    });
  });

  group('T016b — un plan del generador nace antes de firmarse', () {
    testWidgets('sin identificador, primero se guarda y después se firma', (
      tester,
    ) async {
      // **Lo encontró el recorrido, no una prueba.** Lo que llega desde
      // «Revisar y entregar» es el plan que el editor tiene en memoria: se
      // generó, se revisó y nunca se guardó, así que no tiene identificador.
      // Firmarlo fallaba —correctamente y diciéndolo— con «Un plan aprobado
      // debe tener identificador», que es un detalle de almacenamiento y no
      // algo que él tenga que entender para firmar su propio plan.
      //
      // La cola del entrenador resolvió esto mismo en la 018 y su prueba se
      // llama «el borrador se guarda antes de firmarlo».
      final borradores = <Plan>[];
      final aprobados = <Plan>[];

      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: borradorSinGuardar(),
            versionMetodologia: '3.6.0',
            alAprobar: (firmado, _) async {
              // Esto es lo que hace el HUB: si no tiene identificador, nace
              // como borrador y luego se firma.
              var plan = firmado;
              if (plan.id == null) {
                borradores.add(plan);
                plan = plan.copiarCon(id: 'p-nacido');
              }
              aprobados.add(plan);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await firmar(tester);

      expect(
        borradores,
        hasLength(1),
        reason: 'se intentó firmar un plan que no existía en ninguna parte',
      );
      expect(aprobados.single.id, 'p-nacido');
    });

    testWidgets('y uno que ya existe no se duplica', (tester) async {
      // EL CONTROL de la de arriba: guardar siempre un borrador crearía un
      // plan nuevo cada vez que él firma uno que ya estaba en su lista.
      final borradores = <Plan>[];

      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: borrador(),
            versionMetodologia: '3.6.0',
            alAprobar: (firmado, _) async {
              if (firmado.id == null) borradores.add(firmado);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await firmar(tester);

      expect(borradores, isEmpty);
    });
  });
}
