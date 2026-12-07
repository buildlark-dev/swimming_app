/// Lo que se le dice a quien espera a su acudiente, y a quien no.
///
/// **FR-017 y el principio V, y lo encontró el recorrido en el Pixel 7.** A una
/// menor cuyo acudiente no ha autorizado nada, la app le decía:
///
/// > Sin conexión todavía: esto es lo que hay guardado en el teléfono.
/// > **Queda algo tuyo por enviar.**
///
/// Las dos frases eran ciertas y las dos sobraban. Lo suyo no esperaba a la red
/// —esperaba a una persona— y **nunca iba a salir** por mucho que mejorara la
/// conexión. Lo que ella leía era un problema que podía arreglar sola; lo que
/// pasaba era otra cosa, y la app no se lo decía en ninguna parte.
///
/// Es el defecto que este proyecto lleva cerrando desde la feature 003 —decir
/// una causa por otra— aplicado al caso que montó la 004.
///
/// Y la otra mitad: **«sin conexión» no es «no he enviado nada todavía»**. Quien
/// acaba de entrar y no ha anotado nada no tiene qué enviar, y leía que no tenía
/// red teniéndola.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/consentimiento/puerta.dart';
import 'package:natacion_app/dominio/entidades/envio_pendiente.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/ui/hub/home_del_nadador.dart';
import 'package:natacion_app/ui/nadador/aviso_sincronizacion.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:provider/provider.dart';

import '../../dominio/sincronizacion/dobles_de_sincronizacion.dart';
import 'ayuda_demostracion_ui.dart';

/// Una puerta que se abre y se cierra, como el acudiente.
class PuertaQueDecide implements PuertaDeConsentimiento {
  PuertaQueDecide(this.abierta);

  bool abierta;

  @override
  Future<bool> puedeSalir(String nadadorId) async => abierta;
}

/// Una bandeja que siempre dice que queda algo. El transporte mudo vacía la de
/// mentira en cuanto se sincroniza, y lo que estas pruebas miden es qué se dice
/// **mientras** queda algo.
class _BandejaConAlgo extends BandejaDeMentira {
  @override
  Future<List<EnvioPendiente>> pendientes() async => [
    const EnvioPendiente(registroId: 'r-1'),
  ];
}

BandejaDeSalida _bandejaCon(bool pendientes) =>
    pendientes ? _BandejaConAlgo() : BandejaDeMentira();

void main() {
  /// Su estado, con la puerta en el estado que se diga y con o sin pendientes.
  Future<EstadoNadador> suya({
    required bool puertaAbierta,
    required bool conPendientes,
  }) async {
    final estado = EstadoNadador(
      sincronizador: Sincronizador(
        registros: RegistrosDeMentiraLocales(),
        bandeja: _bandejaCon(conPendientes),
        red: RedDeMentira(),
        transporte: TransporteMudo(),
      ),
      reloj: () => DateTime(2026, 12, 7),
      puerta: PuertaQueDecide(puertaAbierta),
    );
    estado.abrirComo(ella);
    // `abrirComo` no lee la bandeja: lo hace `sincronizar`, que es lo que corre
    // al cargar el perfil en el HUB.
    await estado.sincronizar();
    return estado;
  }

  Future<void> montarLaPortada(
    WidgetTester tester,
    EstadoNadador estado,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<EstadoNadador>.value(
          value: estado,
          child: Scaffold(body: HomeDelNadador(irAVerPlan: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String loQueDice(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('home-de-cuando-texto'))).data!;

  group('con la puerta cerrada y algo pendiente', () {
    testWidgets('se le dice de quién depende, no de la red', (tester) async {
      final estado = await suya(puertaAbierta: false, conPendientes: true);
      await montarLaPortada(tester, estado);

      final dice = loQueDice(tester);
      expect(dice.toLowerCase(), contains('acudiente'));
      expect(
        dice.toLowerCase(),
        isNot(contains('sin conexión')),
        reason: 'no es la conexión lo que lo retiene',
      );
    });

    testWidgets('y el aviso de guardado tampoco le promete internet', (
      tester,
    ) async {
      // La frase de FR-017 dice «se enviará cuando tengas acceso a internet», y
      // para ella eso es falso: no depende de internet.
      final estado = await suya(puertaAbierta: false, conPendientes: true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AvisoSincronizacion(estado: estado)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('espera-a-tu-acudiente')), findsOneWidget);
      expect(find.textContaining('acceso a internet'), findsNothing);
    });
  });

  group('EL CONTROL: con la puerta abierta, la frase de siempre', () {
    testWidgets('lo pendiente espera a la red, y eso se le dice', (
      tester,
    ) async {
      // Sin este control, lo de arriba pasaría contra una app que le hablara
      // del acudiente a todo el mundo.
      final estado = await suya(puertaAbierta: true, conPendientes: true);
      await montarLaPortada(tester, estado);

      final dice = loQueDice(tester).toLowerCase();
      expect(dice, contains('conexión'));
      expect(dice, isNot(contains('acudiente')));
    });

    testWidgets('y el aviso es el de FR-017, al pie de la letra', (
      tester,
    ) async {
      final estado = await suya(puertaAbierta: true, conPendientes: true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AvisoSincronizacion(estado: estado)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(avisoProgresoGuardado), findsOneWidget);
      expect(find.byKey(const Key('espera-a-tu-acudiente')), findsNothing);
    });
  });

  group('sin nada pendiente, no se habla de conexión', () {
    testWidgets('quien no ha anotado nada no tiene qué enviar', (tester) async {
      // **La otra mitad del defecto.** «Sin conexión todavía» salía de que no
      // se hubiera sincronizado nunca, y eso también es verdad el primer día.
      final estado = await suya(puertaAbierta: true, conPendientes: false);
      await montarLaPortada(tester, estado);

      final dice = loQueDice(tester).toLowerCase();
      expect(
        dice,
        isNot(contains('sin conexión')),
        reason: 'no hay nada que enviar: la red no tiene la culpa de nada',
      );
      expect(dice, contains('se guarda'));
    });

    testWidgets('y con la puerta cerrada tampoco, si no hay nada', (
      tester,
    ) async {
      final estado = await suya(puertaAbierta: false, conPendientes: false);
      await montarLaPortada(tester, estado);

      expect(loQueDice(tester).toLowerCase(), isNot(contains('acudiente')));
    });
  });

  group('sin puerta no se afirma nada', () {
    testWidgets('en modo local, la frase de siempre', (tester) async {
      // Nula es «no se sabe», y sobre eso no se le dice que espera a nadie.
      final estado = EstadoNadador(
        sincronizador: Sincronizador(
          registros: RegistrosDeMentiraLocales(),
          bandeja: _bandejaCon(true),
          red: RedDeMentira(),
          transporte: TransporteMudo(),
        ),
        reloj: () => DateTime(2026, 12, 7),
      );
      estado.abrirComo(ella);
      await estado.sincronizar();
      await montarLaPortada(tester, estado);

      expect(estado.loSuyoPuedeSalir, isNull);
      expect(estado.esperaASuAcudiente, isFalse);
      expect(loQueDice(tester).toLowerCase(), isNot(contains('acudiente')));
    });
  });
}
