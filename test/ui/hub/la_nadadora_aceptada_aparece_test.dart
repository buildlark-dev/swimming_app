/// **La nadadora que acaba de aceptar aparece en todas sus listas.**
///
/// Hallazgos 3 y 4 de la tanda de correcciones. Él aceptaba a alguien, la veía
/// en `Análisis` y **no** en la pestaña `Nadadores` de `Ver Plan`.
///
/// El roadmap decía que era un filtro. No lo es. Las dos pantallas corren la
/// misma consulta; lo que cambia es **cuándo**. El HUB mantiene vivos todos los
/// destinos en un `IndexedStack` —su propia documentación lo dice— y cada uno
/// lee su lista una vez, en `initState`, sin stream y sin volver a leer.
///
/// Y el mecanismo para despertarlos **ya existía**: `hub.dart` incrementa
/// `_vecesQueCambioLaComunidad` al aceptar, y `contenidos.dart` lo gasta como
/// `ValueKey` en una sola pantalla, `Análisis`. Al cambiar la llave, Flutter
/// hace elemento nuevo, estado nuevo, y `initState` vuelve a correr.
///
/// **Nadie más recibía la llave.** Es la octava aparición de la forma que esta
/// tanda persigue —un arreglo añade un mecanismo y el lector que solo conocía
/// el anterior se queda atrás— y la primera encontrada dentro de la reparación
/// de otra. Y no había ni una prueba que mencionara el contador, que es por lo
/// que nadie se enteró.
///
/// **El orden de los pasos ES el defecto**: hay que abrir `Ver Plan` primero.
/// Al revés, la pestaña se construye después de aceptar y la lista sale bien
/// por casualidad.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/comunidad/solicitud_de_ingreso.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

import 'ayuda_hub.dart';

void main() {
  const laQuePide = Nadador(
    id: 'n-nueva',
    nombre: 'Lucía Betancur',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '100 Libre',
  );

  /// Monta el HUB del entrenador con una solicitud esperando.
  ///
  /// El doble del servidor **hace lo que el servidor hace**: al aceptar, la
  /// ficha de ella pasa a ser de su comunidad, y entonces su lista la incluye.
  /// En Firestore eso es escribir `comunidadId` en su documento y que
  /// `MisNadadores` la encuentre; aquí es añadirla al repositorio, que es el
  /// mismo efecto observable. El doble en memoria no filtra por comunidad, así
  /// que fingir que sí sería mentir sobre lo que se está probando.
  Future<void> montar(WidgetTester tester, {bool conSolicitud = true}) async {
    tester.view.physicalSize = const Size(900, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final solicitudes = _Solicitudes([
      if (conSolicitud)
        SolicitudDeIngreso(
          nadadorId: 'n-nueva',
          comunidadId: 'u1', // la comunidad del entrenador ES su cuenta
          pedidaEn: hoy.subtract(const Duration(days: 1)),
          nombre: 'Lucía Betancur',
        ),
    ]);

    await abrirHub(
      tester,
      await montarHub(
        rol: Rol.entrenador,
        // Nadie suyo todavía: así, si aparece, es porque la aceptó.
        nadadores: const [],
        solicitudes: solicitudes,
        operaciones: _AceptaComoElServidor(
          alAceptar: (id) async {
            await ultimoRepoDeNadadores!.guardar(laQuePide);
            await solicitudes.resolver(id);
          },
        ),
      ),
    );
  }

  Future<void> irA(WidgetTester tester, Destino destino) async {
    await tester.tap(find.text(destino.etiqueta).last);
    await tester.pumpAndSettle();
  }

  Future<void> abrirLaPestanaNadadores(WidgetTester tester) async {
    await irA(tester, Destino.verPlan);
    // `.last`: «Nadadores» también es el rótulo de un segmento del selector.
    await tester.tap(find.text('Nadadores').last);
    await tester.pumpAndSettle();
  }

  /// La cola vive en la sub-pestaña `Solicitudes` de `Generar`, no en `Generar`
  /// a secas: ese destino lleva cuatro —Generador, Editor, Solicitudes y
  /// Demostración— desde la feature 013.
  Future<void> aceptarla(WidgetTester tester) async {
    await irA(tester, Destino.generar);
    await tester.tap(find.text('Solicitudes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('aceptar-n-nueva')));
    await tester.pumpAndSettle();
  }

  group('T017 — la pestaña Nadadores de Ver Plan', () {
    testWidgets('la enseña después de aceptarla, sin reiniciar', (
      tester,
    ) async {
      await montar(tester);

      // **Primero** se abre, que es lo que la deja rancia.
      await abrirLaPestanaNadadores(tester);
      expect(
        find.text('Lucía Betancur'),
        findsNothing,
        reason: 'todavía no la ha aceptado',
      );

      await aceptarla(tester);
      await abrirLaPestanaNadadores(tester);

      expect(
        find.text('Lucía Betancur'),
        findsWidgets,
        reason:
            'la pestaña había leído su lista en initState y nada la volvía a '
            'leer: seguía sin ella hasta el siguiente arranque de la app',
      );
    });

    testWidgets('EL CONTROL: sin aceptarla, no aparece', (tester) async {
      // Sin esto, una pantalla que pintara a cualquiera pasaría la de arriba.
      await montar(tester);
      await abrirLaPestanaNadadores(tester);
      await irA(tester, Destino.generar);
      await tester.tap(find.text('Solicitudes'));
      await tester.pumpAndSettle();
      await abrirLaPestanaNadadores(tester);

      expect(find.text('Lucía Betancur'), findsNothing);
    });
  });

  group('T018 — y las otras dos listas que cachean', () {
    testWidgets('Análisis, que era la única que despertaba', (tester) async {
      await montar(tester);

      await irA(tester, Destino.analisis);
      await aceptarla(tester);
      await irA(tester, Destino.analisis);

      expect(find.text('Lucía Betancur'), findsWidgets);
    });

    testWidgets('y los chips de filtro de la pestaña Planes', (tester) async {
      // **Esta lista la encontró la sonda de la 018, no el roadmap.**
      // `planes_del_entrenador.dart` guarda `List<Nadador> _suyos` cargada en
      // `initState` para los chips con los que él filtra sus planes. Tercera
      // lista rancia, y nadie la había nombrado.
      await montar(tester);

      await irA(tester, Destino.verPlan);
      await aceptarla(tester);
      await irA(tester, Destino.verPlan);

      expect(
        find.widgetWithText(ChoiceChip, 'Lucía Betancur'),
        findsWidgets,
        reason:
            'si no está, no puede filtrar sus planes por la nadadora que acaba '
            'de aceptar',
      );
    });
  });
}

/// Un repositorio de solicitudes con las que se le siembren.
class _Solicitudes implements RepositorioSolicitudes {
  _Solicitudes(this._todas);

  final List<SolicitudDeIngreso> _todas;

  Future<void> resolver(String nadadorId) async {
    _todas.removeWhere((s) => s.nadadorId == nadadorId);
  }

  @override
  Future<List<SolicitudDeIngreso>> lasQueEsperanEn(String comunidadId) async =>
      _todas.where((s) => s.comunidadId == comunidadId).toList();

  @override
  Future<SolicitudDeIngreso?> laMia(String nadadorId) async =>
      _todas.where((s) => s.nadadorId == nadadorId).firstOrNull;

  @override
  Future<void> pedir(SolicitudDeIngreso solicitud) async =>
      _todas.add(solicitud);

  @override
  Future<void> retirar(String nadadorId, String comunidadId) =>
      resolver(nadadorId);
}

/// El servidor, en lo único que esta prueba le pide.
///
/// Lo demás revienta diciendo qué se le pidió: un doble que contesta a todo
/// con `null` hace pasar pruebas sobre caminos que nadie recorrió.
class _AceptaComoElServidor implements OperacionesDelServidor {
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
  _AceptaComoElServidor({required this.alAceptar});

  final Future<void> Function(String nadadorId) alAceptar;

  @override
  Future<void> aceptarIngreso({required String nadadorId}) =>
      alAceptar(nadadorId);

  @override
  dynamic noSuchMethod(Invocation peticion) => throw UnimplementedError(
    'este doble solo acepta ingresos; le pidieron '
    '${peticion.memberName}',
  );
}
