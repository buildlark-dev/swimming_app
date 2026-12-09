/// Una parte se abre y se explica, en la pantalla y sin conexión.
///
/// **T028 — el hallazgo 5 por el lado de la pantalla.** Lo que el motor sabe
/// decir de una parte no sirve de nada si no hay por dónde leerlo.
///
/// Dos cosas se vigilan:
///
/// 1. **Que se abra y diga algo**, con el nombre del ejercicio tal como la
///    Biblioteca lo escribe.
/// 2. **Que una parte que no se puede explicar lo diga**, en lugar de abrirse
///    a un hueco. Un desplegable vacío se lee como un fallo de la app.
///
/// Sin conexión por construcción: todo lo que la explicación dice sale de la
/// sesión que ya está en el dispositivo. El doble de red de este banco no
/// contesta nada y la pantalla se lee igual.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';

void main() {
  Sesion laSesion({bool conSeries = true}) => Sesion(
    microcicloId: 'mc-1',
    fecha: DateTime(2026, 12, 8),
    objetivoTecnico: 'Técnica de eficiencia en Libre',
    objetivoFisiologico: 'Base aeróbica',
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: conSeries
            ? const [
                Serie(
                  repeticiones: 8,
                  distancia: 50,
                  zona: Zona.a1,
                  estilo: Estilo.libre,
                ),
              ]
            : const [],
      ),
      const Parte(tipo: TipoParte.central),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  Future<void> abrir(WidgetTester tester, {bool conSeries = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SesionEnLectura(
          sesion: laSesion(conSeries: conSeries),
          fase: FaseAtr.acumulacion,
          componenteAcentuado: 'Técnica de eficiencia',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('la parte se abre y dice qué es', () {
    testWidgets('hay por dónde abrirla', (tester) async {
      await abrir(tester);

      expect(find.byKey(const Key('explicar-inicial')), findsOneWidget);
      expect(find.text('¿Qué es esta parte?'), findsOneWidget);
    });

    testWidgets('y al abrirla se lee para qué es', (tester) async {
      await abrir(tester);

      // EL CONTROL de la de abajo: plegada, el texto no está.
      expect(find.textContaining('Entrar en calor'), findsNothing);

      await tester.tap(find.byKey(const Key('explicar-inicial')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Entrar en calor'), findsOneWidget);
      expect(
        find.textContaining('Técnica de eficiencia'),
        findsWidgets,
        reason: 'lo que la semana acentúa es parte de para qué es',
      );
      expect(find.textContaining('Acumulación'), findsWidgets);
    });

    testWidgets('y dice cómo se siente, de la zona y no de ella', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(find.byKey(const Key('explicar-inicial')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          '${Zona.a1.rpeMinimo} a ${Zona.a1.rpeMaximo} sobre 10',
        ),
        findsOneWidget,
      );
    });
  });

  group('lo que no se puede explicar se dice', () {
    testWidgets('una parte sin series no se abre a un hueco', (tester) async {
      // Una parte vacía no se pinta en absoluto —`ParteDeSesion` la descarta—
      // así que lo que se comprueba es que no quede un desplegable suelto.
      await abrir(tester, conSeries: false);

      expect(find.byKey(const Key('explicar-inicial')), findsNothing);
      expect(find.text('¿Qué es esta parte?'), findsNothing);
    });
  });
}
