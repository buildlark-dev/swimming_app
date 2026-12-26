/// **Las devoluciones que él debe** (feature 029, T059, FR-015c).
///
/// La D2 metió a una persona en este camino a propósito: **no hay devolución
/// automática**. Así que lo único que una app puede garantizar aquí es que la
/// petición **le llegue y se le quede delante hasta que la cierre**, y la
/// SC-005b convierte quedarse sin resolver en fallo, no en un borde callado.
///
/// **Y nada de lo que la lista enseña es un dato bancario**, porque no existe
/// ninguno: la devolución va al mismo método que pagó, que la transacción ya
/// nombra (D5, FR-015e, FR-017a).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';
import 'package:natacion_app/ui/presencial/devoluciones_pendientes.dart';

final _pedidaEn = DateTime(2026, 12, 26, 12);

PeticionDeDevolucion _una({
  String id = 'p-uno',
  String ficha = 'ficha-ana',
  DateTime? resueltaEn,
}) =>
    PeticionDeDevolucion(
      id: id,
      nadadorId: ficha,
      referencia: '$ficha|cita|h-uno|1766750400000',
      horaQueNoAlcanzo: 'h-uno',
      pedidaEn: _pedidaEn,
      resueltaEn: resueltaEn,
    );

Future<void> _montar(
  WidgetTester tester, {
  required List<PeticionDeDevolucion> peticiones,
  void Function(String)? alMarcar,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: DevolucionesPendientes(
            peticiones: peticiones,
            alMarcarResuelta: alMarcar,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin ninguna lo DICE, en vez de quedarse en blanco',
      (tester) async {
    await _montar(tester, peticiones: const []);
    expect(find.byKey(const Key('sin-devoluciones-pendientes')), findsOneWidget);
    expect(find.byKey(const Key('devoluciones-pendientes')), findsNothing);
  });

  testWidgets('una petición aparece, y eso es lo primero que se afirma (017)',
      (tester) async {
    await _montar(tester, peticiones: [_una()]);
    expect(find.byKey(const Key('devoluciones-pendientes')), findsOneWidget);
    expect(find.byKey(const Key('devolucion-de-p-uno')), findsOneWidget);
    expect(find.byKey(const Key('sin-devoluciones-pendientes')), findsNothing);
  });

  testWidgets('y nombra QUÉ PAGO, que es lo que él necesita para encontrarlo',
      (tester) async {
    await _montar(tester, peticiones: [_una()]);
    expect(
      find.textContaining('ficha-ana|cita|h-uno|1766750400000'),
      findsOneWidget,
    );
  });

  testWidgets('SE LE QUEDA DELANTE hasta que la cierre', (tester) async {
    // **El mecanismo es la marca ausente**, no la buena voluntad. Esta prueba
    // es la que hace cierta la SC-005b.
    await _montar(tester, peticiones: [_una()]);
    expect(find.byKey(const Key('devolucion-de-p-uno')), findsOneWidget);

    // Vuelve a montarse, como si él hubiera entrado otra vez: sigue ahí.
    await _montar(tester, peticiones: [_una()]);
    expect(
      find.byKey(const Key('devolucion-de-p-uno')),
      findsOneWidget,
      reason: 'la petición desapareció sin que él la cerrara: una devolución '
          'que deja de verse es una devolución que deja de deberse',
    );
  });

  testWidgets('y la cierra él, con el botón que la nombra', (tester) async {
    String? cual;
    await _montar(
      tester,
      peticiones: [_una()],
      alMarcar: (id) => cual = id,
    );
    await tester.tap(find.byKey(const Key('marcar-devolucion-resuelta-p-uno')));
    await tester.pumpAndSettle();
    expect(cual, 'p-uno');
  });

  testWidgets('sin servidor, el botón no se ofrece: no podría terminar (H12)',
      (tester) async {
    await _montar(tester, peticiones: [_una()], alMarcar: null);
    final boton = tester.widget<OutlinedButton>(
      find.byKey(const Key('marcar-devolucion-resuelta-p-uno')),
    );
    expect(boton.onPressed, isNull);
  });

  testWidgets('dos peticiones no se pisan la clave', (tester) async {
    // Dos hijos con la misma clave tiran la pantalla entera con «Duplicate
    // keys found», y con una sola eso no se ve.
    await _montar(
      tester,
      peticiones: [_una(), _una(id: 'p-dos', ficha: 'ficha-camila')],
    );
    expect(find.byKey(const Key('devolucion-de-p-uno')), findsOneWidget);
    expect(find.byKey(const Key('devolucion-de-p-dos')), findsOneWidget);
  });

  testWidgets('NADA de lo que enseña es un dato bancario', (tester) async {
    // **No es que estén escondidos: es que no existen.** La app nunca le
    // pregunta a una familia a dónde mandar el dinero y nunca sostiene un
    // destino (D5, FR-015e, FR-017a).
    await _montar(tester, peticiones: [_una()]);

    const prohibidos = [
      'cuenta',
      'banco',
      'tarjeta',
      'IBAN',
      'CLABE',
      'ahorros',
      'corriente',
      'Nequi',
      'titular',
      'cédula',
    ];
    final textos = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ')
        .toLowerCase();
    for (final prohibido in prohibidos) {
      expect(
        textos.contains(prohibido.toLowerCase()),
        isFalse,
        reason: 'la lista menciona «$prohibido»: la app no pide ni guarda '
            'ningún destino de pago, así que no tiene ninguno que enseñar',
      );
    }
  });
}
