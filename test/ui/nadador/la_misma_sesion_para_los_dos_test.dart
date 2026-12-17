/// La misma sesión, leída por ella y por él.
///
/// **Esta prueba es la guarda de la fase 2 de la feature 024.** Lo que esa fase
/// hizo fue generalizar `SesionEnLectura` para que el entrenador también pueda
/// abrirla, en vez de escribirle un visor aparte. Escribirle uno habría dejado
/// dos sitios donde la notación del entrenador puede empezar a leerse distinto,
/// que es lo mismo que este archivo ya rechazó una vez con `ParteDeSesion`.
///
/// Generalizar tiene un riesgo concreto y es el que estas pruebas vigilan: que
/// al abrirle la puerta a él se le haya movido algo a ella. Por eso la primera
/// mitad no mira nada nuevo —mira que lo de ella sigue exactamente igual— y la
/// segunda mira que lo único que cambia son las tres cosas que estaban escritas
/// para ella y a él le mentirían:
///
/// 1. El título. A él no se le dice «Tu sesión».
/// 2. Lo que ella contestó. Él abre un plan para leer lo planificado, y sin
///    registro la frase saldría «Todavía no has contestado esta sesión», que es
///    falsa dicha a quien no tenía que contestar nada.
/// 3. La invitación al test. Invita a ella a medir sus tiempos.
///
/// **Y el contenido de la sesión tiene que ser el mismo para los dos.** Esa es
/// la mitad que justifica la generalización: si lo que se lee fuera distinto,
/// no habría un visor, habría dos con un parámetro.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';

void main() {
  final sesion = Sesion(
    id: 's1',
    microcicloId: 'm1',
    fecha: DateTime(2026, 1, 12),
    objetivoTecnico: 'Técnica de eficiencia en Libre',
    objetivoFisiologico: 'Base aeróbica con énfasis en economía de nado',
    // **Con series de verdad, no solo con el texto original.** Todo cálculo
    // usa las series (FR-037), y la pantalla pinta las series: una parte con
    // texto y sin series no enseña nada, así que no probaría nada.
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        textoOriginal: "4x100 AL / 2'",
        series: [Serie(repeticiones: 4, distancia: 100)],
      ),
      Parte(
        tipo: TipoParte.central,
        textoOriginal: '8x50 Libre',
        series: [Serie(repeticiones: 8, distancia: 50)],
      ),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  Future<void> montar(WidgetTester tester, {required bool paraElEntrenador}) =>
      tester.pumpWidget(
        MaterialApp(
          home: SesionEnLectura(
            sesion: sesion,
            paraElEntrenador: paraElEntrenador,
          ),
        ),
      );

  group('lo de ella no se movió', () {
    testWidgets('sigue siendo «Tu sesión», con su día', (tester) async {
      await montar(tester, paraElEntrenador: false);

      // Primero que existe lo que vamos a mirar (la regla de la 017).
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Tu sesión del 12/01'), findsOneWidget);
    });

    testWidgets('y su sesión sigue teniendo su contenido dentro', (
      tester,
    ) async {
      await montar(tester, paraElEntrenador: false);

      final dentro = find.byKey(const Key('sesion-en-lectura'));
      expect(dentro, findsOneWidget);
      expect(
        find.descendant(
          of: dentro,
          matching: find.text('Técnica de eficiencia en Libre'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('y se le sigue diciendo que no ha contestado', (tester) async {
      await montar(tester, paraElEntrenador: false);

      expect(
        find.byKey(const Key('lo-que-contesto-en-lectura')),
        findsOneWidget,
      );
    });

    testWidgets('y se la sigue invitando a medir sus tiempos', (tester) async {
      await montar(tester, paraElEntrenador: false);

      // Ninguna serie de esta sesión lleva tiempo de salida, que es la señal
      // de que no hay velocidad crítica medida.
      expect(find.byKey(const Key('invitacion-al-test')), findsOneWidget);
    });
  });

  group('y a él se le dice lo que es suyo y nada más', () {
    testWidgets('el título no le dice «tu»', (tester) async {
      await montar(tester, paraElEntrenador: true);

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('La sesión del 12/01'), findsOneWidget);
      expect(find.text('Tu sesión del 12/01'), findsNothing);
    });

    testWidgets('no se le dice que no ha contestado, porque no tenía que', (
      tester,
    ) async {
      await montar(tester, paraElEntrenador: true);

      expect(find.byKey(const Key('sesion-en-lectura')), findsOneWidget);
      expect(find.byKey(const Key('lo-que-contesto-en-lectura')), findsNothing);
    });

    testWidgets('ni se le invita a medir sus tiempos', (tester) async {
      await montar(tester, paraElEntrenador: true);

      expect(find.byKey(const Key('invitacion-al-test')), findsNothing);
    });

    testWidgets('pero la sesión que lee es la misma que lee ella', (
      tester,
    ) async {
      await montar(tester, paraElEntrenador: true);

      final dentro = find.byKey(const Key('sesion-en-lectura'));
      expect(dentro, findsOneWidget);
      expect(
        find.descendant(
          of: dentro,
          matching: find.text('Técnica de eficiencia en Libre'),
        ),
        findsOneWidget,
      );
      // **La notación va en `RichText`, no en `Text`.** Sin `findRichText`
      // esto no encuentra nada, y la prueba fallaría por el motivo
      // equivocado: hay que buscarla donde de verdad está.
      expect(
        find.descendant(of: dentro, matching: find.text('Inicial')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dentro,
          matching: find.textContaining('4×100', findRichText: true),
        ),
        findsWidgets,
      );
    });
  });
}
