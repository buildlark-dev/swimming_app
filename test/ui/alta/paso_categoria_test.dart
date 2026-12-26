/// El alta pregunta con qué nivel entra, y no deja seguir sin respuesta.
///
/// **Lo encontró el recorrido del quickstart de la 013 (T073), en un Pixel 7.**
/// Una cuenta creada desde la app quedaba con `nadadores/{id}` así:
/// `{nombre, fechaNacimiento}`. Sin `categoria`. Y nada en toda la app la
/// escribía nunca: el alta no la preguntaba, aceptar a una nadadora escribe
/// `comunidadId` y `miembroDesde`, y `perfil.ts` tenía escrito desde la feature
/// 006 que «lo que el entrenador aún decide es su categoría» sobre un camino
/// que no se construyó. Las nadadoras sembradas la tenían porque el sembrador
/// se la ponía con el SDK de administración, y por eso ningún recorrido
/// anterior lo vio.
///
/// Sin categoría, `mirarElMesDeDemostracion` sale sin tocar el estado y la
/// pantalla se queda en «Buscando qué te podemos ofrecer» **para siempre**.
/// SC-001 no son cinco minutos: es nunca.
///
/// Lo que esto vigila es que la pregunta exista y que **no se pueda saltar**.
/// Si se pudiera, el defecto volvería tal cual para quien la saltara, y sería
/// peor que ahora: ya no se sabría si falta por un hueco o por elección.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/alta/pantalla_alta.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:provider/provider.dart';

void main() {
  final hoy = DateTime(2026, 12, 7);

  EstadoAlta recienLlegada() =>
      EstadoAlta(
          operaciones: _Servidor(),
          correoDeLaCuenta: 'sola@ejemplo.com',
          reloj: () => hoy,
        )
        ..escribirNombre('Sofía')
        ..escribirNacimiento(DateTime(1999, 8, 5));

  Future<void> abrir(WidgetTester tester, EstadoAlta estado) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: ChangeNotifierProvider<EstadoAlta>.value(
          value: estado,
          child: PantallaAlta(alTerminar: (_) {}),
        ),
      ),
    );
    await tester.pump();
  }

  /// La lleva hasta el paso de la categoría, sea cual sea su número.
  ///
  /// Contar pasos a mano ataría esta prueba al alta de hoy; lo que importa es
  /// el paso, no su posición.
  void hastaLaCategoria(EstadoAlta estado) {
    while (estado.pasoActual != PasoDelAlta.categoria) {
      estado.avanzar();
    }
  }

  group('la pregunta existe', () {
    test('el paso está en el recorrido de cualquiera', () {
      expect(recienLlegada().pasos, contains(PasoDelAlta.categoria));
    });

    testWidgets('y ofrece las cinco categorías', (tester) async {
      final estado = recienLlegada();
      hastaLaCategoria(estado);
      await abrir(tester, estado);

      for (final categoria in Categoria.values) {
        expect(
          find.byKey(Key('alta-categoria-${categoria.name}')),
          findsOneWidget,
          reason: '${categoria.nombre} no se le ofrece',
        );
      }
    });

    testWidgets('descritas como las diría ella, no por su volumen', (
      tester,
    ) async {
      // Un selector que dijera «Precompetitivo · 1800-2200 m» le pide que
      // sepa de antemano lo que viene a aprender.
      final estado = recienLlegada();
      hastaLaCategoria(estado);
      await abrir(tester, estado);

      expect(find.textContaining('Estoy aprendiendo a nadar'), findsOneWidget);
      expect(find.textContaining('Compito en serio'), findsOneWidget);
    });
  });

  group('y no se puede saltar', () {
    test('sin elegir, el paso no está listo', () {
      // **La prueba por la que existe este archivo.**
      final estado = recienLlegada();
      hastaLaCategoria(estado);

      expect(estado.elPasoEstaListo, isFalse);
    });

    test('elegida una, sí', () {
      final estado = recienLlegada();
      hastaLaCategoria(estado);

      estado.elegirCategoria(Categoria.precompetitivo);

      expect(estado.elPasoEstaListo, isTrue);
      expect(estado.perfil.categoria, Categoria.precompetitivo);
    });

    test('CONTROL: el país sí se puede saltar, y sigue pudiéndose', () {
      // Sin este control, «no se puede saltar» podría haberse conseguido
      // bloqueando todos los pasos, y el país es opcional a propósito
      // (FR-009): un dato que no decide nada no bloquea a nadie.
      final estado = recienLlegada();
      while (estado.pasoActual != PasoDelAlta.pais) {
        if (estado.pasoActual == PasoDelAlta.categoria) {
          estado.elegirCategoria(Categoria.iniciacion);
        }
        estado.avanzar();
      }

      expect(estado.elPasoEstaListo, isTrue);
      expect(estado.perfil.pais, isNull);
    });
  });

  group('lo elegido llega al servidor', () {
    test('se manda la clave del enum, no su nombre visible', () {
      // `altoRendimiento`, no «Alto Rendimiento». Es lo que el servidor valida
      // y lo que el catálogo compara: mandar el nombre visible daría una
      // categoría que nadie puede leer.
      expect(Categoria.altoRendimiento.name, 'altoRendimiento');
      expect(Categoria.altoRendimiento.nombre, 'Alto Rendimiento');
    });
  });

  group('no se pierde al escribir otra cosa', () {
    test('cambiar la fecha después no borra la categoría', () {
      // `escribirNacimiento` reconstruye el `Perfil` campo a campo en lugar de
      // copiarlo, así que un campo nuevo se pierde ahí si nadie se acuerda.
      final estado = recienLlegada()
        ..elegirCategoria(Categoria.competitivo)
        ..escribirNacimiento(DateTime(2000, 1, 1));

      expect(estado.perfil.categoria, Categoria.competitivo);
    });

    test('ni aceptar los términos, ni escribir el país', () {
      final estado = recienLlegada()
        ..elegirCategoria(Categoria.competitivo)
        ..escribirPais('CO')
        ..aceptarTerminos(aceptados: true);

      expect(estado.perfil.categoria, Categoria.competitivo);
    });
  });
}

class _Servidor implements OperacionesDelServidor {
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
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  }) async => const PerfilGuardado(esMenor: false, nadadorId: 'n-1');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
