/// Marcar la sesión pasa página, y dice cuándo es la siguiente.
///
/// **Hallazgo 8 del recorrido de la PWA.** Ella marcaba la sesión del día y la
/// pantalla se quedaba exactamente igual: el formulario entero otra vez, con su
/// «Marcar como realizada», y la única señal de haber avanzado era un chip
/// pequeño arriba. Nada le decía cuándo es la próxima, así que lo único que
/// podía hacer con esa pantalla era volver a marcar lo mismo.
///
/// Lo que estas pruebas vigilan:
///
/// 1. **Que la pantalla cambie al contestar**, y que antes de contestar no
///    enseñe ya la siguiente: si la enseñara siempre, lo primero pasaría sin
///    que marcar hiciera nada.
/// 2. **Que la siguiente sea texto y nada más.** No se marca desde aquí, y se
///    le dice en qué día podrá: `puedeMarcarse` niega una sesión cuyo día no
///    llegó, y ofrecer un control que el dominio va a rechazar es el señuelo
///    que la feature 007 prohibió (H12).
/// 3. **Que «no pude hacerla» se lea distinto de no haber contestado.** Es una
///    respuesta que ella escribió (escenario R3), y antes dejaba la pantalla
///    idéntica a no haber tocado nada.
/// 4. **Que lo que anotó no se pierda**: puede volver al formulario.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/dominio/sincronizacion/despertador.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/pantalla_sesion_del_dia.dart';
import 'package:provider/provider.dart';

import '../../dominio/sincronizacion/dobles_de_sincronizacion.dart';
import 'ayuda_demostracion_ui.dart';

void main() {
  // Lunes 14 de diciembre de 2026, a las siete de la mañana.
  final hoy = DateTime(2026, 12, 14, 7);

  Sesion sesion({
    required String id,
    required DateTime fecha,
    String objetivo = 'Técnica de eficiencia en Libre',
    int metros = 1600,
  }) => Sesion(
    id: id,
    microcicloId: 'm1',
    fecha: fecha,
    objetivoTecnico: objetivo,
    objetivoFisiologico: 'Base aeróbica',
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(
            repeticiones: metros ~/ 100,
            distancia: 100,
            zona: Zona.a1,
            estilo: Estilo.libre,
          ),
        ],
      ),
      const Parte(tipo: TipoParte.central),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  /// Tres sesiones: hoy, en dos días y en cuatro.
  Plan elPlan({List<Sesion>? sesiones}) => Plan(
    id: 'p1',
    nombre: 'Microciclo de base',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.publicado,
    versionMetodologia: '3.6.0',
    microciclos: const [
      Microciclo(
        id: 'm1',
        nombre: 'Semana 1',
        orden: 1,
        objetivo: 'Economía de nado',
      ),
    ],
    sesiones:
        sesiones ??
        [
          sesion(id: 's1', fecha: hoy),
          sesion(
            id: 's2',
            fecha: hoy.add(const Duration(days: 2)),
            objetivo: 'Umbral en Libre',
            metros: 2000,
          ),
          sesion(id: 's3', fecha: hoy.add(const Duration(days: 4))),
        ],
  );

  Future<EstadoNadador> abrir(
    WidgetTester tester, {
    List<Sesion>? sesiones,
  }) async {
    final estado = EstadoNadador(
      // **Un transporte que contesta**, no el mudo: el mudo deja la respuesta
      // en el aire y el banco de pruebas aborta por un temporizador
      // pendiente. Lo que se prueba aquí es la pantalla, no el envío.
      sincronizador: Sincronizador(
        registros: RegistrosDeMentiraLocales(),
        bandeja: BandejaDeMentira(),
        red: RedDeMentira(),
        transporte: TransporteMudo()..contesta = true,
        despertador: const DespertadorQuieto(),
        reloj: () => hoy,
      ),
      reloj: () => hoy,
    );
    estado.abrirComo(
      const Nadador(id: 'n-ana', nombre: 'Ana María Restrepo'),
      plan: elPlan(sesiones: sesiones),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<EstadoNadador>.value(
          value: estado,
          child: const PantallaSesionDelDia(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return estado;
  }

  Future<void> marcar(WidgetTester tester) async {
    await pulsar(tester, find.text('Marcar como realizada'));
  }

  group('antes de contestar, la pantalla es para contestar', () {
    testWidgets('está el formulario y no está la siguiente', (tester) async {
      // EL CONTROL de todo lo que viene después: si la siguiente se enseñara
      // siempre, marcar no cambiaría nada y las pruebas de abajo pasarían
      // igual.
      await abrir(tester);

      expect(find.text('Marcar como realizada'), findsOneWidget);
      expect(find.byKey(const Key('la-que-viene')), findsNothing);
      expect(find.byKey(const Key('lo-que-anote')), findsNothing);
    });
  });

  group('al marcarla, la pantalla pasa página', () {
    testWidgets('lo dice, y el formulario se va', (tester) async {
      await abrir(tester);
      await marcar(tester);

      expect(find.byKey(const Key('ya-la-marcaste')), findsOneWidget);
      expect(
        find.text('Marcar como realizada'),
        findsNothing,
        reason: 'volver a ofrecer marcar lo ya marcado no es pasar página',
      );
      expect(find.byKey(const Key('lo-que-anote')), findsOneWidget);
    });

    testWidgets('y aparece la siguiente, con su día', (tester) async {
      await abrir(tester);
      await marcar(tester);

      expect(find.byKey(const Key('la-que-viene')), findsOneWidget);
      // La del 16, que es la siguiente; no la del 18.
      expect(find.textContaining('16/12'), findsWidgets);
      expect(find.textContaining('Umbral en Libre'), findsOneWidget);
      expect(
        find.textContaining('18/12'),
        findsNothing,
        reason: 'la siguiente es una, y es la primera que viene',
      );
    });

    testWidgets('en texto: no se puede marcar desde aquí, y se dice cuándo', (
      tester,
    ) async {
      await abrir(tester);
      await marcar(tester);

      expect(find.text('La podrás marcar el 16/12.'), findsOneWidget);
      // Ni un control sobre la que viene: `puedeMarcarse` la negaría, y un
      // botón que el dominio va a rechazar es un señuelo.
      expect(find.widgetWithText(ElevatedButton, 'Marcar'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('las partes de la sesión siguen a la vista', (tester) async {
      // Lo que se le ofrece cambia; lo que nadó no se le esconde por haberlo
      // marcado.
      await abrir(tester);
      await marcar(tester);

      expect(find.textContaining('16×100'), findsOneWidget);
    });

    testWidgets('sin ninguna más por delante, lo dice', (tester) async {
      await abrir(
        tester,
        sesiones: [sesion(id: 's1', fecha: hoy)],
      );
      await marcar(tester);

      expect(find.byKey(const Key('no-queda-ninguna-mas')), findsOneWidget);
      expect(find.byKey(const Key('la-que-viene')), findsNothing);
    });
  });

  group('«no pude hacerla» también es una respuesta', () {
    testWidgets('se lee distinto, y pasa página igual', (tester) async {
      await abrir(tester);
      await pulsar(tester, find.text('No pude hacerla'));

      expect(find.byKey(const Key('dijiste-que-no-pudiste')), findsOneWidget);
      expect(find.byKey(const Key('ya-la-marcaste')), findsNothing);
      expect(find.byKey(const Key('la-que-viene')), findsOneWidget);
    });
  });

  group('lo que anotó sigue siendo suyo', () {
    testWidgets('se le enseña, y puede volver al formulario', (tester) async {
      final estado = await abrir(tester);

      // Como si hubiera anotado su esfuerzo antes de marcar.
      await estado.responder(
        sesion: estado.plan!.sesiones.first,
        realizada: true,
        rpePercibido: 7,
        observaciones: 'Me costó el último 400.',
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('7 de 10'), findsOneWidget);
      expect(find.text('Me costó el último 400.'), findsOneWidget);

      await pulsar(tester, find.byKey(const Key('cambiar-lo-que-anote')));

      expect(find.text('Marcar como realizada'), findsOneWidget);
      expect(find.byKey(const Key('lo-que-anote')), findsNothing);
    });

    testWidgets('sin esfuerzo anotado no se inventa un cero', (tester) async {
      // Dejar el RPE sin contestar es válido (FR-010), y un cero sería una
      // respuesta que ella no dio.
      await abrir(tester);
      await marcar(tester);

      expect(find.text('No anotaste el esfuerzo percibido.'), findsOneWidget);
    });
  });
}
