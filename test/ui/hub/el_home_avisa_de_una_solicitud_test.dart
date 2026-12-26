/// **La portada avisa de que alguien quiere entrar.**
///
/// Hallazgo 4 de la tanda de correcciones. Su Home no decía nada de una
/// solicitud nueva, así que la única forma de encontrar una era ir a buscarla a
/// la sub-pestaña `Solicitudes` de `Generar`. Alguien que pide entrar y no
/// recibe respuesta en días no sabe si lo pensó o lo ignoraron.
///
/// **El recuento se lee aparte del resumen, y eso es el arreglo, no un detalle.**
/// El resumen se construye de los planes dentro del `try` de `_recargar`. Si el
/// recuento viviera ahí, un fallo leyendo solicitudes se llevaría la portada
/// entera —y entonces el aviso que esta feature añade desaparecería justo
/// cuando hay algo que avisar—. La cola ya había aprendido lo mismo: lee sus
/// ingresos en su propio método, «aparte de `_cargar` a propósito», dice su
/// comentario desde la feature 012.
///
/// Por eso el aviso se pinta en **las tres ramas** de la portada: la normal, la
/// que cuenta todavía, y la que no pudo contar los planes.
///
/// ## El control negativo, medido (T022)
///
/// Quitado `_contarLosIngresos()` de `_cargar`, fallan **cuatro**: las tres de
/// T019 —no hay nada que avisar porque nadie cuenta— y la primera de T021,
/// porque sin lectura no hay fallo de lectura que contar.
///
/// Y **las dos de T020 siguen pasando**, que es lo correcto y conviene decirlo:
/// esas comprueban que sin solicitudes no se avisa, y sin contar tampoco se
/// avisa. Una guarda de vacuidad no distingue «no hay nada» de «nadie miró», así
/// que no alcanza sola. Por eso van las tres juntas.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/comunidad/solicitud_de_ingreso.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

import 'ayuda_hub.dart';

void main() {
  SolicitudDeIngreso pide(String nadadorId, String nombre) =>
      SolicitudDeIngreso(
        nadadorId: nadadorId,
        comunidadId: 'u1',
        pedidaEn: hoy.subtract(const Duration(days: 2)),
        nombre: nombre,
      );

  Future<void> montar(
    WidgetTester tester, {
    List<SolicitudDeIngreso> solicitudes = const [],
    bool quePetan = false,
  }) async {
    tester.view.physicalSize = const Size(900, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await abrirHub(
      tester,
      await montarHub(
        rol: Rol.entrenador,
        planes: [planDePrueba(id: 'p1')],
        solicitudes: quePetan
            ? _SolicitudesQuePetan()
            : _Solicitudes(solicitudes),
        // Sin servidor la cola no pinta los botones —uno que no lleva a
        // ninguna parte es peor que no tenerlo, decidió la 012—, así que para
        // comprobar que el aviso lleva **a donde se deciden** hace falta.
        operaciones: _UnServidorQueNoSeUsa(),
      ),
    );
  }

  group('T019 — con alguien esperando, lo dice', () {
    testWidgets('y nombra cuántas son', (tester) async {
      await montar(tester, solicitudes: [pide('n-1', 'Lucía Betancur')]);

      expect(find.byKey(const Key('home-ingresos-esperando')), findsOneWidget);
      expect(find.textContaining('Alguien quiere entrar'), findsOneWidget);
    });

    testWidgets('en plural cuando son varias', (tester) async {
      await montar(
        tester,
        solicitudes: [pide('n-1', 'Lucía'), pide('n-2', 'Mateo')],
      );

      expect(find.textContaining('2 personas quieren entrar'), findsOneWidget);
    });

    testWidgets('y lleva a donde se deciden, no a Generar a secas', (
      tester,
    ) async {
      await montar(tester, solicitudes: [pide('n-1', 'Lucía Betancur')]);

      await tester.tap(find.byKey(const Key('home-ver-solicitudes')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('aceptar-n-1')),
        findsOneWidget,
        reason:
            'dejarlo en «Generar» y que él tenga que encontrar la sub-pestaña '
            'sería media reparación, que es de lo que esta tanda trata',
      );
    });
  });

  group('T020 — EL CONTROL: sin solicitudes no se inventa ninguna', () {
    testWidgets('no hay aviso', (tester) async {
      // Sin esto, un aviso puesto siempre pasaría las tres de arriba.
      await montar(tester);

      expect(find.byKey(const Key('home-ingresos-esperando')), findsNothing);
      expect(find.textContaining('quiere entrar'), findsNothing);
      expect(find.textContaining('quieren entrar'), findsNothing);
    });

    testWidgets('y la portada sigue enseñando sus números', (tester) async {
      await montar(tester);

      expect(find.byKey(const Key('numero-planes')), findsOneWidget);
    });
  });

  group('T021 — si no se pudieron leer, lo dice y no borra la portada', () {
    testWidgets('el aviso del fallo está', (tester) async {
      await montar(tester, quePetan: true);

      expect(
        find.byKey(const Key('home-ingresos-no-se-pudieron-leer')),
        findsOneWidget,
      );
    });

    testWidgets('y los números de los planes siguen ahí', (tester) async {
      // Esta es la que justifica leerlo aparte. Si el recuento viviera en el
      // resumen, este fallo dejaría la portada en el aviso de «no se pudieron
      // contar tus planes» y sin un número.
      await montar(tester, quePetan: true);

      expect(find.byKey(const Key('numero-planes')), findsOneWidget);
      expect(find.byKey(const Key('home-no-se-pudo-contar')), findsNothing);
    });
  });
}

/// Está para que la cola pinte sus botones. Si alguien lo llama, revienta
/// diciendo qué le pidieron: ninguna de estas pruebas resuelve una solicitud.
class _UnServidorQueNoSeUsa implements OperacionesDelServidor {
  // **Los cuatro miembros que la 029 añadió, y este doble LANZA en vez de
  // fingir.** Un doble que devolviera un pago creíble dejaría pasar una prueba
  // que cree estar pagando sin que nada pague, que es la forma exacta en que
  // esta feature nació: un camino escrito, afirmado y jamás caminado.
  @override
  Future<void> pedirElPagoDeUnaCita({
    required String nadadorId,
    required String horaId,
  }) =>
      throw UnimplementedError('este doble no paga citas');

  @override
  Future<bool> usarElPagoEnOtraHora({
    required String nadadorId,
    required String referencia,
    required String horaId,
  }) =>
      throw UnimplementedError('este doble no mueve pagos de hora');

  @override
  Future<void> pedirLaDevolucion({
    required String nadadorId,
    required String referencia,
  }) =>
      throw UnimplementedError('este doble no pide devoluciones');

  @override
  Future<void> marcarDevolucionResuelta(String peticionId) =>
      throw UnimplementedError('este doble no cierra devoluciones');
  @override
  dynamic noSuchMethod(Invocation peticion) => throw UnimplementedError(
    'esta prueba no resuelve solicitudes; le pidieron ${peticion.memberName}',
  );
}

class _Solicitudes implements RepositorioSolicitudes {
  _Solicitudes(this._todas);

  final List<SolicitudDeIngreso> _todas;

  @override
  Future<List<SolicitudDeIngreso>> lasQueEsperanEn(String comunidadId) async =>
      _todas.where((s) => s.comunidadId == comunidadId).toList();

  @override
  Future<SolicitudDeIngreso?> laMia(String nadadorId) async => null;

  @override
  Future<void> pedir(SolicitudDeIngreso solicitud) async {}

  @override
  Future<void> retirar(String nadadorId, String comunidadId) async {}
}

/// Revienta con un error **sin nombre**, como el `TypeError` que la app
/// encontró en vivo: así se comprueba que el `catch` no es por tipo.
class _SolicitudesQuePetan implements RepositorioSolicitudes {
  @override
  Future<List<SolicitudDeIngreso>> lasQueEsperanEn(String comunidadId) async =>
      throw TypeError();

  @override
  Future<SolicitudDeIngreso?> laMia(String nadadorId) async => null;

  @override
  Future<void> pedir(SolicitudDeIngreso solicitud) async {}

  @override
  Future<void> retirar(String nadadorId, String comunidadId) async {}
}
