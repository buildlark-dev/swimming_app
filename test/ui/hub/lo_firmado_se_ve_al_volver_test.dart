/// A5 de la 023 — **lo que acaba de firmar se ve al volver** (su hallazgo 7).
///
/// Sus palabras, del recorrido del 2026-12-16 contra producción:
///
/// > Al aprobar no se actualiza en tiempo real, hay que cerrar y volver a
/// > abrir la app.
///
/// ## El hueco, y quién no lo tiene
///
/// El HUB recarga su lista después de cada escritura: `_entregar` llama a
/// `_recargar`, y `_borrarElPlan` también. **Firmar no lo hacía.** Escribía el
/// plan y volvía a una lista que seguía siendo la de antes, con el plan en
/// «Borrador» y el recuento de «esperando tu firma» sin bajar.
///
/// ## Quién comparte el hueco, medido quitando la recarga de cada uno
///
/// La tarea pedía comprobarlo, no razonarlo. Quitada `_recargar` de cada sitio,
/// una vez por sitio, sobre las 3540 pruebas:
///
/// | Dónde | Qué cae |
/// |---|---|
/// | `_firmar` | **1**: la de aquí abajo |
/// | `_borrarElPlan` | **2**, en `borrar_un_borrador_test.dart` |
/// | `_entregar` | **ninguna**, y ahora **1** |
///
/// Entregar tenía la recarga en el código y ninguna prueba, y la razón no era
/// pereza: el diálogo de entrega no se podía conducir desde el HUB, porque
/// nadie le pasaba `conConsentimiento` a `PantallaPlan` y la entrega estaba
/// cerrada a todo el mundo. Eso resultó ser el hallazgo 9, y A7 lo arregló.
/// Así que la prueba que faltaba está escrita abajo y **el hueco de entregar ya
/// está medido**: quitada su recarga, cae.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';
import 'ayuda_hub.dart';

void main() {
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

  /// Una adulta, para que la puerta de consentimiento la deje recibir (A7).
  final adulta = Nadador(
    id: 'n-adulta',
    nombre: 'Carolina Agudelo',
    fechaNacimiento: DateTime(hoy.year - 30, 5, 20),
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
  );

  Future<void> generarYFirmar(WidgetTester tester) async {
    await abrirHub(
      tester,
      await montarHub(rol: Rol.entrenador, nadadores: [adulta]),
    );

    await tester.tap(find.text(Destino.generar.etiqueta).last);
    await tester.pumpAndSettle();

    tester
        .widget<PantallaPeticion>(find.byType(PantallaPeticion))
        .alGenerar(MicrocicloGenerado(plan: recienGenerado()));
    await tester.pumpAndSettle();

    final revisar = find.text('Revisar y entregar');
    expect(revisar, findsOneWidget, reason: 'no hay nada que firmar');
    await tester.tap(revisar);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Aprobar'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.widgetWithText(FilledButton, 'Aprobar'),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Vuelve de la pantalla del plan al HUB, como él con la flecha de atrás.
  Future<void> volverAlHub(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  group('A5 — la lista del HUB se entera de la firma', () {
    testWidgets('al volver, el plan ya no dice Borrador', (tester) async {
      await generarYFirmar(tester);
      await volverAlHub(tester);

      await tester.tap(find.text(Destino.verPlan.etiqueta).last);
      await tester.pumpAndSettle();

      // **Primero, que haya lista que mirar.** Sin esto, un HUB que no pintara
      // nada pasaría esta prueba igual: es la regla de la 017.
      expect(
        find.byKey(const Key('ver-plan-del-entrenador')),
        findsOneWidget,
        reason: 'no se llegó a «Ver Plan»: esto no mide nada',
      );

      expect(
        find.text('Aprobado'),
        findsWidgets,
        reason:
            'la lista sigue mostrando lo de antes de firmar: es el hallazgo 7, '
            'tal cual. «Hay que cerrar y volver a abrir la app»',
      );
      expect(find.text('Borrador'), findsNothing);
    });

    testWidgets('y al entregarlo, tampoco hay que reabrir nada', (
      tester,
    ) async {
      // **La que A5 dejó pendiente**, y que A7 desbloqueó. Entregar tenía su
      // recarga desde siempre y ninguna prueba la medía.
      await generarYFirmar(tester);

      final entregar = find.widgetWithText(
        FloatingActionButton,
        'Entregar al nadador',
      );
      expect(
        entregar,
        findsOneWidget,
        reason: 'la firma no dejó el plan aprobado: esto no mide la entrega',
      );
      await tester.tap(entregar);
      await tester.pumpAndSettle();

      final casilla = find.widgetWithText(CheckboxListTile, 'Carolina Agudelo');
      expect(
        casilla,
        findsOneWidget,
        reason: 'no se abrió el diálogo de entrega',
      );
      expect(
        tester.widget<CheckboxListTile>(casilla).enabled,
        isTrue,
        reason: 'la puerta de consentimiento retiene a una adulta (hallazgo 9)',
      );
      await tester.tap(casilla);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Publicar y entregar'));
      await tester.pumpAndSettle();

      await volverAlHub(tester);
      await tester.tap(find.text(Destino.verPlan.etiqueta).last);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('ver-plan-del-entrenador')),
        findsOneWidget,
        reason: 'no se llegó a «Ver Plan»: esto no mide nada',
      );
      expect(
        find.text('Publicado'),
        findsWidgets,
        reason: 'la lista no se enteró de la entrega',
      );
    });
  });
}
