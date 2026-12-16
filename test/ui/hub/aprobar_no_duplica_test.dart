/// A4 de la 023 — **firmar dos veces no crea dos planes** (su hallazgo 6).
///
/// Sus palabras, del recorrido del 2026-12-16 contra producción:
///
/// > Si le doy varias veces en aprobar se siguen aprobando y crea varios
/// > planes.
///
/// ## La causa, medida antes de tocar nada
///
/// No está en el botón. Está en que **el identificador del plan tenía dos
/// casas**, que es el defecto que este proyecto lleva doce apariciones
/// persiguiendo: un hecho con dos escrituras, y quien escribe y quien lee
/// conocen cada uno la suya.
///
/// Al generar una semana, el HUB la guarda como borrador y le dice al editor
/// el identificador que le tocó —`leAsignaronId`, de la 018—. Eso escribía en
/// `_planId`. Pero `planRevisado`, que es lo que viaja a la pantalla del plan
/// para firmarlo, se construye desde `_planGenerado`, **que sigue sin
/// identificador**. Medido:
///
/// ```text
/// planId=plan-1  planRevisado.id=null
/// ```
///
/// Y con un plan sin identificador, `_firmar` hace lo que la 023 le enseñó a
/// hacer: lo guarda primero como borrador —uno nuevo— y después lo firma. Así
/// que cada firma dejaba **un plan de más**: el borrador que ya existía desde
/// que se generó, más el que nacía al firmar. Dos, tres, los que firmara.
///
/// El arreglo es una sola casa, no un candado en el botón: el identificador
/// que le dan al editor queda en el plan.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/editor/estado_editor.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';
import 'package:natacion_app/ui/planes/pantalla_plan.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';
import 'ayuda_hub.dart';

void main() {
  /// Una semana **de verdad del generador**, no hecha a mano.
  ///
  /// Hace falta que sea del generador porque esta prueba firma: un plan
  /// armado a mano no llega al volumen de Precompetitivo, el diálogo de
  /// aprobación deja su botón apagado, y la prueba mediría el diálogo en vez
  /// de la firma.
  Plan recienGenerado() =>
      (Generador(biblioteca: cargarBibliotecaReal()).generar(
                PeticionGeneracion(
                  categoria: Categoria.precompetitivo,
                  estiloObjetivo: Estilo.libre,
                  pruebaObjetivo: '100 Libre',
                  faseAtr: FaseAtr.acumulacion,
                  componenteAcentuado: 'Técnica de eficiencia',
                  diasDisponibles: [
                    DateTime(2026, 10, 5),
                    DateTime(2026, 10, 7),
                    DateTime(2026, 10, 9),
                  ],
                  longitudPiscina: 25,
                  duracionSesionMinutos: 120,
                ),
              )
              as MicrocicloGenerado)
          .plan;

  group('A4a — el identificador del plan revisado tiene una sola casa', () {
    test('planRevisado lleva el identificador que le dieron al editor', () {
      // **Esta es la medición de la causa.** Antes del arreglo imprimía
      // `planId=plan-1  planRevisado.id=null`.
      final estado = EstadoEditor(biblioteca: cargarBibliotecaReal());
      estado.abrirGenerado(recienGenerado());
      estado.leAsignaronId('plan-1');

      expect(
        estado.planRevisado!.id,
        'plan-1',
        reason:
            'el plan que viaja a firmarse no lleva su identificador, así que '
            'firmarlo crea un plan nuevo: es el hallazgo 6, tal cual',
      );
    });

    test('y abrir otra semana no se queda con el identificador de la anterior', () {
      // EL CONTROL de la de arriba por el otro lado. Sin esto, guardar el
      // identificador en el plan y no limpiarlo al abrir otro haría que la
      // segunda semana generada se escribiera encima de la primera.
      final estado = EstadoEditor(biblioteca: cargarBibliotecaReal());
      estado.abrirGenerado(recienGenerado());
      estado.leAsignaronId('plan-1');

      estado.abrirGenerado(recienGenerado());

      expect(
        estado.planId,
        isNull,
        reason:
            'la semana recién abierta se guardaría encima de la anterior, que '
            'es el mismo defecto mirando al otro lado',
      );
      expect(estado.planRevisado!.id, isNull);
    });
  });

  group('A4b — firmar una semana generada deja un plan, no dos', () {
    /// Abre el HUB, genera [plan] por el camino de verdad y lo firma.
    Future<void> generarYFirmar(WidgetTester tester, Plan plan) async {
      await abrirHub(tester, await montarHub(rol: Rol.entrenador));

      await tester.tap(find.text(Destino.generar.etiqueta).last);
      await tester.pumpAndSettle();

      final pantalla = tester.widget<PantallaPeticion>(
        find.byType(PantallaPeticion),
      );
      pantalla.alGenerar(MicrocicloGenerado(plan: plan));
      await tester.pumpAndSettle();

      // **Primero se comprueba que existe lo que se va a tocar.** Es la regla
      // que dejó la 017: una prueba que pasa porque no encontró nada es
      // indistinguible de una que pasa porque el código está bien.
      final revisar = find.text('Revisar y entregar');
      expect(
        revisar,
        findsOneWidget,
        reason: 'sin ese botón no hay nada que firmar: esto no mide nada',
      );
      await tester.tap(revisar);
      await tester.pumpAndSettle();

      final aprobar = find.widgetWithText(FloatingActionButton, 'Aprobar');
      expect(aprobar, findsOneWidget, reason: 'no se llegó a la pantalla del plan');
      await tester.tap(aprobar);
      await tester.pumpAndSettle();

      final confirmar = find.descendant(
        of: find.byType(Dialog),
        matching: find.widgetWithText(FilledButton, 'Aprobar'),
      );
      expect(
        confirmar,
        findsOneWidget,
        reason: 'no apareció el diálogo de aprobación',
      );
      await tester.tap(confirmar);
      await tester.pumpAndSettle();
    }

    testWidgets('queda uno solo, y queda aprobado', (tester) async {
      await generarYFirmar(tester, recienGenerado());

      final guardados = await ultimoRepoDePlanes!.listar();
      expect(
        guardados,
        hasLength(1),
        reason:
            'firmar creó un plan de más: el borrador que ya existía desde que '
            'se generó la semana, y otro nacido al firmar',
      );
      expect(guardados.single.estado, EstadoPlan.aprobado);
    });

    testWidgets('y el que queda es el que se generó, con sus sesiones', (
      tester,
    ) async {
      // EL CONTROL de la de arriba: contar uno también lo daría un arreglo que
      // dejara el plan equivocado, o uno vacío.
      await generarYFirmar(tester, recienGenerado());

      final id = (await ultimoRepoDePlanes!.listar()).single.id!;
      final guardado = await ultimoRepoDePlanes!.obtener(id);

      expect(guardado!.sesiones, hasLength(3));
      expect(guardado.estado, EstadoPlan.aprobado);
    });
  });

  group('A4c — mientras la firma va en camino, el botón no admite otra', () {
    /// La escritura se queda detenida hasta que la prueba la suelta, que es la
    /// condición que él tuvo en el teléfono: segundos de red con el botón vivo.
    testWidgets('dos toques dejan una sola escritura', (tester) async {
      final escrituras = <Plan>[];
      final puerta = Completer<void>();

      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: recienGenerado().copiarCon(id: 'p-uno'),
            versionMetodologia: '3.6.0',
            alAprobar: (firmado, _) async {
              escrituras.add(firmado);
              await puerta.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // **Se busca el botón por su tipo y no por su texto.** Por el texto, la
      // prueba pasaría solo porque mientras firma pone «Firmando…»: estaría
      // midiendo la etiqueta en vez del cerrojo. Medido: con el cerrojo
      // quitado y la etiqueta puesta, buscar por texto pasa igual.
      Future<void> tocarYConfirmar() async {
        final boton = find.byType(FloatingActionButton);
        if (boton.evaluate().isEmpty) return;
        await tester.tap(boton, warnIfMissed: false);
        await tester.pump();
        final confirmar = find.descendant(
          of: find.byType(Dialog),
          matching: find.widgetWithText(FilledButton, 'Aprobar'),
        );
        if (confirmar.evaluate().isEmpty) return;
        await tester.tap(confirmar);
        await tester.pump();
      }

      await tocarYConfirmar();
      expect(
        escrituras,
        hasLength(1),
        reason: 'el primer toque no llegó a escribir: esto no mide nada',
      );

      // El segundo toque, con la primera escritura todavía en camino.
      await tocarYConfirmar();

      puerta.complete();
      await tester.pumpAndSettle();

      expect(
        escrituras,
        hasLength(1),
        reason:
            'firmó dos veces el mismo plan. Medido antes del cerrojo: '
            'escrituras=2',
      );
    });

    testWidgets('y mientras tanto el botón lo dice', (tester) async {
      // EL CONTROL de la de arriba: un botón que deja de responder sin decir
      // por qué se vuelve a pulsar, que es cómo empezó esto.
      final puerta = Completer<void>();

      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPlan(
            plan: recienGenerado().copiarCon(id: 'p-uno'),
            versionMetodologia: '3.6.0',
            alAprobar: (_, _) async => puerta.future,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FloatingActionButton, 'Aprobar'));
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.widgetWithText(FilledButton, 'Aprobar'),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Firmando…'), findsOneWidget);

      puerta.complete();
      await tester.pumpAndSettle();
    });
  });
}
