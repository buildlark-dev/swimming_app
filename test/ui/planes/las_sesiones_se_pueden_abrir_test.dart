/// Las sesiones de un plan se pueden abrir desde su pantalla.
///
/// **Hallazgo 11 del recorrido del 2026-12-16, en su otra mitad.** La pantalla
/// del plan ya enseñaba los microciclos con «N sesiones» cada uno, y ahí se
/// acababa: la cuenta era una promesa que no se podía comprobar.
///
/// Y el aviso del FR-009, que es lo que él no tenía: **firmar sin haber abierto
/// ninguna sesión sigue siendo posible** —la decisión es suya y el principio IV
/// se la reserva— pero la pantalla se lo dice. Lo que no puede pasar es que se
/// lo calle.
///
/// **El control de firma se busca por tipo y nunca por su texto.** Mientras
/// firma, la etiqueta dice «Firmando…» en vez de «Aprobar»: una prueba que
/// buscara el texto pasaría con el cerrojo quitado, y en la fase 10 de la 023
/// una lo hizo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/planes/pantalla_plan.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

/// Una superficie alta, para que el `ListView` construya la página entera.
///
/// **No es trampa, y es la misma razón que en las pruebas del macrociclo.**
/// Estas pruebas miden comportamiento: que la sesión se liste, que se abra,
/// que el aviso esté. En la ventana de 800×600 que `flutter_test` da por
/// omisión, el `ListView` no construye lo que queda debajo del pliegue y la
/// prueba fallaría por maquetación en vez de por la regla que vigila. Que la
/// pantalla quepa en un teléfono es otra pregunta, y tiene su propio banco.
void conPantallaAlta(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 5000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  final generador = Generador(biblioteca: cargarBibliotecaReal());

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

  Widget montar(Plan plan) => MaterialApp(
    home: PantallaPlan(
      plan: plan,
      versionMetodologia: '3.6.0',
      alAprobar: (firmado, auditoria) async {},
    ),
  );

  testWidgets('cada microciclo lista sus sesiones', (tester) async {
    final plan = borrador();
    conPantallaAlta(tester);
    await tester.pumpWidget(montar(plan));
    await tester.pumpAndSettle();

    // Primero que existe lo que vamos a mirar (la regla de la 017).
    expect(plan.microciclos, isNotEmpty);
    final primero = plan.microciclos.first.id;
    expect(plan.sesionesDe(primero), isNotEmpty);

    expect(find.byKey(Key('sesion-de-microciclo-$primero-0')), findsOneWidget);
  });

  testWidgets('y al tocar una se lee su contenido', (tester) async {
    final plan = borrador();
    conPantallaAlta(tester);
    await tester.pumpWidget(montar(plan));
    await tester.pumpAndSettle();

    final primero = plan.microciclos.first.id;
    final laSesion = find.byKey(Key('sesion-de-microciclo-$primero-0'));
    expect(laSesion, findsOneWidget);

    await tester.tap(laSesion);
    await tester.pumpAndSettle();

    // **Dentro de la sesión.** La cabecera del plan ya dice cuántas sesiones
    // tiene, así que afirmar esa cifra no probaría nada de esto.
    final dentro = find.byKey(const Key('sesion-en-lectura'));
    expect(dentro, findsOneWidget);
    expect(
      find.descendant(of: dentro, matching: find.text('Inicial')),
      findsOneWidget,
    );
  });

  testWidgets('un microciclo sin sesiones lo dice', (tester) async {
    final plan = borrador();
    final vacio = plan.copiarCon(sesiones: const []);
    conPantallaAlta(tester);
    await tester.pumpWidget(montar(vacio));
    await tester.pumpAndSettle();

    expect(vacio.microciclos, isNotEmpty);
    final primero = vacio.microciclos.first.id;
    expect(find.byKey(Key('microciclo-sin-sesiones-$primero')), findsOneWidget);
  });

  group(
    'FR-009 — se le dice que no las ha mirado, y se le deja firmar igual',
    () {
      testWidgets('sin haber abierto ninguna, el aviso está', (tester) async {
        conPantallaAlta(tester);
        await tester.pumpWidget(montar(borrador()));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('no-ha-visto-las-sesiones')),
          findsOneWidget,
        );
      });

      testWidgets('y firmar sigue siendo posible', (tester) async {
        conPantallaAlta(tester);
        await tester.pumpWidget(montar(borrador()));
        await tester.pumpAndSettle();

        // **Por tipo, no por la etiqueta.** Mientras firma dice «Firmando…».
        final boton = find.byType(FloatingActionButton);
        expect(boton, findsOneWidget);
        final fab = tester.widget<FloatingActionButton>(boton);
        expect(
          fab.onPressed,
          isNotNull,
          reason: 'el aviso informa; no apaga la firma (FR-009)',
        );
      });

      testWidgets('y en cuanto abre una, el aviso se va', (tester) async {
        final plan = borrador();
        conPantallaAlta(tester);
        await tester.pumpWidget(montar(plan));
        await tester.pumpAndSettle();

        final primero = plan.microciclos.first.id;
        await tester.tap(find.byKey(Key('sesion-de-microciclo-$primero-0')));
        await tester.pumpAndSettle();

        // Se cierra la superposición y se vuelve a la pantalla del plan.
        Navigator.of(tester.element(find.byType(PantallaPlan))).pop();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('no-ha-visto-las-sesiones')), findsNothing);
      });
    },
  );
}
