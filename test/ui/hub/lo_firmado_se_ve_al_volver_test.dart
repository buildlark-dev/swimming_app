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
/// | `_entregar` | **ninguna** |
///
/// Entregar **tiene** la recarga en el código, así que en la app funciona; lo
/// que no tiene es prueba. Queda dicho como NO MEDIDO y con su razón, que no es
/// pereza: el diálogo de entrega no se puede conducir desde el HUB todavía.
/// Nadie le pasa `conConsentimiento` a `PantallaPlan` —ni el HUB ni la lista—,
/// y su valor por omisión es el conjunto vacío, así que la entrega está cerrada
/// a todo el mundo. **Eso es el hallazgo 9 y se arregla en A7**; cuando esté,
/// esta prueba de entrega se puede escribir y se escribe.
library;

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

  Future<void> generarYFirmar(WidgetTester tester) async {
    await abrirHub(tester, await montarHub(rol: Rol.entrenador));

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
  });
}
