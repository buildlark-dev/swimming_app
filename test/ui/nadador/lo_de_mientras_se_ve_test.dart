/// Lo de mientras se ve, y se va cuando sobra.
///
/// **T072 por el lado de la pantalla.** El descanso sugerido y la invitación
/// al test no sirven de nada si ella no los lee. Y lo que se vigila aquí es lo
/// contrario de lo habitual: que **desaparezcan** en cuanto hay velocidad
/// crítica medida. Una invitación a hacer un test que ya hizo es la app sin
/// enterarse.
///
/// Sin conexión por construcción: todo sale de la sesión que ya está en el
/// dispositivo.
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
  Sesion laSesion({Duration? salida}) => Sesion(
    microcicloId: 'mc-1',
    fecha: DateTime(2026, 12, 8),
    objetivoTecnico: 'Técnica de eficiencia en Libre',
    objetivoFisiologico: 'Base aeróbica',
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(
            repeticiones: 8,
            distancia: 50,
            zona: Zona.a2,
            estilo: Estilo.libre,
            tiempoSalida: salida,
          ),
          Serie(
            repeticiones: 4,
            distancia: 100,
            zona: Zona.at,
            estilo: Estilo.libre,
            tiempoSalida: salida,
          ),
        ],
      ),
      const Parte(tipo: TipoParte.central),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  Future<void> abrir(WidgetTester tester, {Duration? salida}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SesionEnLectura(
          sesion: laSesion(salida: salida),
          fase: FaseAtr.acumulacion,
          componenteAcentuado: 'Técnica de eficiencia',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('sin velocidad crítica, lee el descanso y la invitación', () {
    testWidgets('la invitación nombra las dos marcas', (tester) async {
      await abrir(tester);

      expect(find.byKey(const Key('invitacion-al-test')), findsOneWidget);
      expect(find.textContaining('200'), findsWidgets);
      expect(find.textContaining('400'), findsWidgets);
    });

    testWidgets('y cada zona dice su esfuerzo y su descanso', (tester) async {
      await abrir(tester);

      // Las dos cosas que el entrenador dejó en pie el 2026-12-09 al cerrar
      // los ritmos por categoría: a qué esfuerzo y cuánto se para. Una línea
      // por zona, en el orden de la metodología.
      expect(
        find.text('A2: suave sostenido (2-4 de 10), descansa 20"'),
        findsOneWidget,
      );
      expect(find.text('AT: fuerte (5-6 de 10), descansa 45"'), findsOneWidget);
    });
  });

  group('con velocidad crítica, las dos cosas se van', () {
    testWidgets('EL CONTROL: ni invitación ni descanso suelto', (tester) async {
      await abrir(tester, salida: const Duration(seconds: 100));

      expect(find.byKey(const Key('invitacion-al-test')), findsNothing);
      expect(
        find.textContaining('Descanso entre repeticiones'),
        findsNothing,
        reason: 'el descanso ya va dentro del tiempo de salida',
      );
    });
  });
}
