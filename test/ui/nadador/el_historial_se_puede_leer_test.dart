/// El historial de Análisis se puede abrir y leer.
///
/// **Hallazgo 9 del recorrido de la PWA.** El historial enseñaba de cada sesión
/// el objetivo, el día, los metros y el RPE, y nada más. Las series —lo que de
/// verdad nadó— no se podían ver desde ahí: para leer una sesión del pasado
/// había que volver a `Ver Plan` y buscarla, y con un mes de prueba, que no
/// tiene macrociclo, no había ningún otro sitio.
///
/// Lo que estas pruebas vigilan:
///
/// 1. **Que se abra, y que se vea que se abre.** Una fila que se abre sin
///    decirlo es una fila que nadie toca.
/// 2. **Que dentro estén las series**, con el control de que en la fila no
///    estaban: si estuvieran en las dos, abrir no serviría de nada.
/// 3. **Que sea lectura y nada más.** Marcar tiene su sitio y su regla
///    —`puedeMarcarse`, sobre el día—, y una segunda puerta a lo mismo
///    duplicaría una decisión que vive en un solo lugar.
/// 4. **Que las tres respuestas se lean distintas**: la hizo, dijo que no
///    pudo, y no ha contestado. Leer las dos últimas igual le enseñaría un
///    hueco donde hay una respuesta suya.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';

import 'ayuda_pedir_feedback.dart';

void main() {
  late BancoDelNadador banco;
  late EstadoNadador estado;

  /// Tres sesiones pasadas: una hecha con RPE, una que dijo que no pudo, y una
  /// sin contestar.
  RegistroDeSesion registro({
    required String sesionId,
    required bool realizada,
    int? rpe,
    String observaciones = '',
    ReporteDeMolestia? molestia,
  }) => RegistroDeSesion(
    nadadorId: 'n-ana',
    planId: 'p1',
    sesionId: sesionId,
    versionDePlan: '3.6.0',
    realizada: realizada,
    registradoEn: banco.hoy,
    rpePercibido: rpe,
    observaciones: observaciones,
    molestia: molestia,
  );

  Future<void> abrirElHistorial(
    WidgetTester tester, {
    List<RegistroDeSesion>? registros,
  }) async {
    estado.abrirComo(
      const Nadador(id: 'n-ana', nombre: 'Ana María Restrepo'),
      plan: banco.planCon([
        banco.sesion(
          id: 's1',
          fecha: banco.hoy.subtract(const Duration(days: 4)),
        ),
        banco.sesion(
          id: 's2',
          fecha: banco.hoy.subtract(const Duration(days: 2)),
        ),
        banco.sesion(id: 's3', fecha: banco.hoy),
      ]),
      registros: registros,
    );

    await tester.pumpWidget(banco.app());
    await tester.pumpAndSettle();
  }

  setUp(() {
    // Sin peticiones de feedback: lo que se mide aquí es el historial.
    banco = BancoDelNadador(conPeticiones: false);
    estado = banco.estado;
  });

  group('las filas del historial se abren', () {
    testWidgets('cada una tiene por dónde, y una flecha que lo dice', (
      tester,
    ) async {
      await abrirElHistorial(tester);

      for (final id in ['s1', 's2', 's3']) {
        expect(find.byKey(Key('abrir-sesion-$id')), findsOneWidget);
      }
      expect(find.byIcon(Icons.chevron_right), findsNWidgets(3));
    });

    testWidgets('al abrir una, se ven sus series', (tester) async {
      await abrirElHistorial(tester);

      // EL CONTROL: en la fila no estaban. Si estuvieran en las dos, abrir no
      // serviría de nada y esta prueba pasaría sin que hubiera pantalla.
      expect(
        find.textContaining('4×100'),
        findsNothing,
        reason: 'el historial no enseña las series: por eso hace falta abrir',
      );

      await tester.tap(find.byKey(const Key('abrir-sesion-s1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sesion-en-lectura')), findsOneWidget);
      expect(find.textContaining('4×100'), findsOneWidget);
      expect(find.text('Técnica de eficiencia en Libre'), findsOneWidget);
    });

    testWidgets('y se puede volver al historial', (tester) async {
      await abrirElHistorial(tester);

      await tester.tap(find.byKey(const Key('abrir-sesion-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sesion-en-lectura')), findsNothing);
      expect(find.text('Historial'), findsOneWidget);
    });
  });

  group('dentro es lectura y nada más', () {
    testWidgets('no hay formulario ni botón de marcar', (tester) async {
      // Marcar tiene su sitio y su regla. Una segunda puerta a lo mismo
      // duplicaría una decisión que vive en un solo lugar.
      await abrirElHistorial(tester);
      await tester.tap(find.byKey(const Key('abrir-sesion-s1')));
      await tester.pumpAndSettle();

      expect(find.text('Marcar como realizada'), findsNothing);
      expect(find.text('No pude hacerla'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });
  });

  group('las tres respuestas se leen distintas', () {
    Future<String> loQueDice(WidgetTester tester, String sesionId) async {
      await tester.tap(find.byKey(Key('abrir-sesion-$sesionId')));
      await tester.pumpAndSettle();
      final texto = tester
          .widget<Text>(find.byKey(const Key('lo-que-contesto-en-lectura')))
          .data!;
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      return texto;
    }

    testWidgets('la hizo, no pudo, y todavía no ha contestado', (tester) async {
      await abrirElHistorial(
        tester,
        registros: [
          registro(sesionId: 's1', realizada: true, rpe: 7),
          registro(sesionId: 's2', realizada: false),
          // s3 sin registro: no ha contestado.
        ],
      );

      expect(await loQueDice(tester, 's1'), contains('7 de 10'));
      expect(await loQueDice(tester, 's2'), contains('no pudiste'));
      expect(await loQueDice(tester, 's3'), contains('no has contestado'));
    });

    testWidgets('sin esfuerzo anotado no se inventa un cero', (tester) async {
      // Dejar el RPE sin contestar es válido (FR-010).
      await abrirElHistorial(
        tester,
        registros: [registro(sesionId: 's1', realizada: true)],
      );

      final dice = await loQueDice(tester, 's1');
      expect(dice, contains('realizada'));
      expect(dice, isNot(contains('0 de 10')));
    });
  });

  group('lo que escribió viaja con la sesión', () {
    testWidgets('las observaciones y la molestia se leen dentro', (
      tester,
    ) async {
      await abrirElHistorial(
        tester,
        registros: [
          registro(
            sesionId: 's1',
            realizada: true,
            rpe: 8,
            observaciones: 'Me costó el último 400.',
            molestia: const ReporteDeMolestia(
              descripcion: 'Tirón al respirar',
              zonaDelCuerpo: 'hombro derecho',
            ),
          ),
        ],
      );

      await tester.tap(find.byKey(const Key('abrir-sesion-s1')));
      await tester.pumpAndSettle();

      expect(find.text('Me costó el último 400.'), findsOneWidget);
      expect(find.byKey(const Key('la-molestia-en-lectura')), findsOneWidget);
      expect(find.textContaining('Tirón al respirar'), findsOneWidget);
    });
  });
}
