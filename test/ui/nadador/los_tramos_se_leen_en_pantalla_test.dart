/// La nadadora lee una repetición compuesta y sabe qué hace en cada tramo.
///
/// Una repetición que la app guarda bien y muestra mal es el defecto que este
/// proyecto ya entregó una vez: una sesión cuya etiqueta contradecía su
/// contenido. Y la que ejecuta la transferencia es ella, que muchas veces no ha
/// tenido entrenador nunca.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

void main() {
  final analizador = Analizador(biblioteca: cargarBibliotecaReal());

  Future<void> mostrar(WidgetTester tester, String linea) async {
    final sesion = Sesion(
      fecha: DateTime(2026, 12, 9),
      microcicloId: 'mc-1',
      objetivoTecnico: 'Técnica de Libre',
      objetivoFisiologico: 'Base aeróbica · de A1 a A2',
      // La pantalla pide las tres partes: una sesion sin parte inicial no es
      // una sesion, y el widget tiene razon en no inventarsela.
      partes: [
        Parte(
          tipo: TipoParte.inicial,
          series: analizador.analizar("200 N").series,
        ),
        Parte(
          tipo: TipoParte.central,
          series: analizador.analizar(linea).series,
        ),
        Parte(
          tipo: TipoParte.cierre,
          series: analizador.analizar("100 REC").series,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SesionEnLectura(sesion: sesion)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('la transferencia se lee con sus dos tramos en orden', (
    tester,
  ) async {
    await mostrar(tester, '6x50 L (25 ROZAR SUPERFICIE + 25N)');

    // Una línea, los dos tramos, el ejercicio nombrado y el nado dicho.
    expect(find.textContaining('25 ROZAR SUPERFICIE + 25N'), findsOneWidget);
    expect(find.textContaining('6×50'), findsOneWidget);
  });

  testWidgets('el ejercicio va primero, y el orden es la subcadena', (
    tester,
  ) async {
    // El orden no se comprueba contando widgets: se comprueba porque
    // «25 ROZAR SUPERFICIE + 25N» **es** el orden. Si el nado saliera
    // primero, esa subcadena literal no estaría en la pantalla.
    await mostrar(tester, '6x50 L (25 ROZAR SUPERFICIE + 25N)');

    expect(find.textContaining('25 ROZAR SUPERFICIE + 25N'), findsOneWidget);
    expect(find.textContaining('25N + 25 ROZAR SUPERFICIE'), findsNothing);
  });

  testWidgets('una compuesta sin zona propia conserva su línea de esfuerzo', (
    tester,
  ) async {
    // `4x50 (25A3 + 25A1)` no tiene zona de serie. Antes, esta parte se quedaba
    // sin su línea de descanso y esfuerzo: la nadadora leía los metros y no a
    // qué esfuerzo hacerlos.
    await mostrar(tester, '4x50 (25A3 + 25A1)');

    expect(find.textContaining('A3:'), findsOneWidget);
    expect(find.textContaining('A1:'), findsOneWidget);
  });

  testWidgets('y el esfuerzo se dice en palabras, no solo la abreviatura', (
    tester,
  ) async {
    await mostrar(tester, '4x50 (25A3 + 25A1)');

    // «moderado» es A3 y «suave» es A1, de la escala RPE de las propias zonas.
    expect(find.textContaining('moderado'), findsOneWidget);
    expect(find.textContaining('descansa'), findsWidgets);
  });

  testWidgets('un descanso para la repetición, ninguno entre tramos', (
    tester,
  ) async {
    await mostrar(tester, '4x50 (25A3 + 25A1)');

    final lineas = tester
        .widgetList(find.textContaining('descansa'))
        .whereType<Text>()
        .map((t) => t.data ?? '')
        .toList();

    // Dos líneas de esfuerzo —una por zona—, y las dos con el mismo descanso:
    // el de la repetición. La transferencia funciona porque no hay pausa en
    // medio.
    final descansos = lineas
        .map((l) => l.substring(l.indexOf('descansa')))
        .toSet();

    expect(descansos, hasLength(1));
  });

  testWidgets('EL CONTROL: una serie simple sigue leyéndose como antes', (
    tester,
  ) async {
    await mostrar(tester, '8x50 L (A2)');

    expect(find.textContaining('8×50 Nado Libre (A2)'), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
  });
}
