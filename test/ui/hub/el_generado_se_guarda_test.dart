/// **Un plan generado sobrevive a haber sido generado.**
///
/// Hallazgo 1 de la tanda de correcciones, y el que rompe su recorrido del
/// 2026-12-09: pedía una semana al generador, se abría en el editor, y al salir
/// de la pantalla no quedaba nada. Nunca llegaba a «Ver Plan».
///
/// **Es un defecto con tres síntomas, no tres defectos.** La causa es que nada
/// lo persistía, y de ahí salen los tres:
///
/// 1. No aparecía en «Ver Plan», porque no tenía identificador.
/// 2. El propio botón de guardar del editor estaba apagado:
///    `puedeGuardar => repositorio != null && planId != null`.
/// 3. No tenía botón de borrar, porque ese control solo se le ofrece a un plan
///    que está en la lista.
///
/// Y `guardarBorrador` existía en el repositorio desde la feature 001, con sus
/// pruebas y con su regla de Firestore. Ninguna pantalla lo llamaba para un
/// plan generado: su única salida era firmar y entregar.
///
/// **El orden importa y está probado abajo**: primero se abre el editor, después
/// se guarda. Al revés, un guardado que tarda o que falla se llevaría por
/// delante la semana que acabó de generarse, que es el defecto otra vez con
/// otra excusa.
///
/// ## El control negativo, medido (T009)
///
/// Comentada la llamada a `_guardarElGenerado` en `hub.dart`, **fallan seis**:
/// las dos de T005, las dos de T006, la de T008 en
/// `borrar_el_generado_test.dart` y la de T013 —esta última porque sin guardado
/// no hay fallo de guardado que avisar—.
///
/// **Y las tres de T007 pasan igual**, lo cual conviene decir en vez de dejarlo
/// implicándose: T007 vive en `test/ui/persistencia_editor_test.dart`, es prueba
/// de unidad del editor y no toca esta llamada. Su control es el que lleva
/// dentro —que el identificador solo no alcanza sin repositorio—, no este.
/// Un control que se dice cubrir algo que no cubre es peor que no tenerlo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';

import 'ayuda_hub.dart';

void main() {
  /// Un microciclo recién salido del generador: **sin identificador**, que es
  /// la diferencia que lo rompía todo.
  Plan recienGenerado({String nombre = 'Microciclo generado'}) => Plan(
    nombre: nombre,
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.borrador,
    origen: OrigenPlan.automatico,
    versionMetodologia: '3.6.0',
    microciclos: const [Microciclo(id: 'm1', nombre: 'Semana 1', orden: 1)],
    sesiones: [
      sesionDePrueba('g0', hoy),
      sesionDePrueba('g1', hoy.add(const Duration(days: 2))),
      sesionDePrueba('g2', hoy.add(const Duration(days: 4))),
    ],
  );

  /// Abre el HUB del entrenador, va a `Generar` y entrega [plan] por el mismo
  /// camino por el que el generador lo entrega en la app.
  ///
  /// No se rellena el formulario a mano a propósito: lo que se quiere probar es
  /// qué hace el HUB cuando el generador le da un microciclo, y el cableado
  /// desde la pantalla hasta el HUB es el de verdad.
  Future<void> generar(WidgetTester tester, Plan plan) async {
    await abrirHub(tester, await montarHub(rol: Rol.entrenador));

    await tester.tap(find.text(Destino.generar.etiqueta).last);
    await tester.pumpAndSettle();

    final pantalla = tester.widget<PantallaPeticion>(
      find.byType(PantallaPeticion),
    );
    pantalla.alGenerar(MicrocicloGenerado(plan: plan));
    await tester.pumpAndSettle();
  }

  Future<void> irAVerPlan(WidgetTester tester) async {
    await tester.tap(find.text(Destino.verPlan.etiqueta).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ver-plan-del-entrenador')), findsOneWidget);
  }

  group('T005 — se guarda como borrador al abrirlo para revisar', () {
    testWidgets('el repositorio lo tiene, con identificador', (tester) async {
      await generar(tester, recienGenerado());

      final guardados = await ultimoRepoDePlanes!.listar();
      expect(guardados, hasLength(1));
      expect(guardados.single.id, isNotNull);
      expect(guardados.single.estado, EstadoPlan.borrador);
    });

    testWidgets('y aparece en «Ver Plan»', (tester) async {
      await generar(tester, recienGenerado(nombre: 'Semana de base'));
      await irAVerPlan(tester);

      expect(find.text('Semana de base'), findsWidgets);
    });

    testWidgets('EL CONTROL: sin generar nada, la lista está vacía', (
      tester,
    ) async {
      // Sin esto, una pantalla que pintara cualquier cosa pasaría la de
      // arriba, y un repositorio sembrado de antemano también.
      await abrirHub(tester, await montarHub(rol: Rol.entrenador));
      await irAVerPlan(tester);

      expect(await ultimoRepoDePlanes!.listar(), isEmpty);
      expect(find.text('Semana de base'), findsNothing);
    });
  });

  group('T006 — lo guardado es lo generado', () {
    testWidgets('las sesiones, la categoría y la versión de metodología', (
      tester,
    ) async {
      await generar(tester, recienGenerado());

      final id = (await ultimoRepoDePlanes!.listar()).single.id!;
      final guardado = await ultimoRepoDePlanes!.obtener(id);

      expect(guardado, isNotNull);
      expect(guardado!.sesiones, hasLength(3));
      expect(guardado.categoria, Categoria.precompetitivo);
      expect(guardado.estiloObjetivo, Estilo.libre);
      expect(
        guardado.versionMetodologia,
        '3.6.0',
        reason:
            'la huella de metodología viaja con el plan desde la 001; un plan '
            'guardado sin ella no se puede auditar después',
      );
    });

    testWidgets('y las series de cada parte, no solo su número', (
      tester,
    ) async {
      // EL CONTROL de la de arriba mide el número de sesiones, que tres
      // sesiones vacías también darían.
      await generar(tester, recienGenerado());

      final id = (await ultimoRepoDePlanes!.listar()).single.id!;
      final guardado = await ultimoRepoDePlanes!.obtener(id);

      final partesConTexto = guardado!.sesiones
          .expand((sesion) => sesion.partes)
          .where((parte) => parte.textoOriginal.trim().isNotEmpty);

      expect(
        partesConTexto,
        isNotEmpty,
        reason:
            'si las partes llegan vacías, se guardó el plan y se perdió lo que '
            'el generador escribió dentro, que es lo mismo que perderlo',
      );
    });
  });

  group('T013 — si el guardado falla, la semana sigue en pantalla', () {
    testWidgets('el editor la tiene y la pantalla lo dice', (tester) async {
      await abrirHub(
        tester,
        await montarHub(rol: Rol.entrenador, planesQueFallan: true),
      );

      await tester.tap(find.text(Destino.generar.etiqueta).last);
      await tester.pumpAndSettle();

      final pantalla = tester.widget<PantallaPeticion>(
        find.byType(PantallaPeticion),
      );
      pantalla.alGenerar(MicrocicloGenerado(plan: recienGenerado()));
      await tester.pumpAndSettle();

      // Lo que no puede pasar: que un guardado fallido se lleve la semana.
      expect(
        find.text('Revisar y entregar'),
        findsOneWidget,
        reason:
            'ese botón solo existe cuando el editor está revisando un generado, '
            'así que verlo es ver la semana todavía en pantalla. Una semana '
            'generada no se pierde porque el guardado falle: se abre primero y '
            'se guarda después, en ese orden',
      );

      expect(
        find.textContaining('no se pudo guardar'),
        findsWidgets,
        reason:
            'y un fallo callado sería el defecto otra vez: él creería que la '
            'tiene guardada',
      );
    });
  });
}
