/// A6 de la 023 — **la puerta que nombra un camino le debe una respuesta al
/// camino** (su hallazgo 4).
///
/// Sus palabras, del recorrido del 2026-12-16 contra producción:
///
/// > Cuando pido unirme a una comunidad no me da ningún aviso, ni me muestra
/// > que quedó pendiente.
///
/// US2 de esta misma tanda cerró la puerta a quien no tiene entrenador y, para
/// no dejarla en un muro, añadió la frase que la manda a buscar su grupo desde
/// Ajustes. La frase llevaba a un sitio donde sí se puede pedir —eso lo
/// resolvió la feature 012— pero pedir no contestaba nada: la hoja se cerraba
/// y la app se quedaba igual que antes.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/comunidad.dart';
import 'package:natacion_app/dominio/comunidad/solicitud_de_ingreso.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

import 'ayuda_hub.dart';

void main() {
  /// Abre el HUB de la nadadora, va a Ajustes y pide entrar en la comunidad.
  Future<_Solicitudes> pedirEntrar(
    WidgetTester tester, {
    bool falla = false,
  }) async {
    tester.view.physicalSize = const Size(900, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final solicitudes = _Solicitudes(falla: falla);

    await abrirHub(
      tester,
      await montarHub(
        rol: Rol.nadador,
        nadadores: const [nadadorDePrueba],
        solicitudes: solicitudes,
        comunidades: _Comunidades(),
      ),
    );

    await tester.tap(find.text(Destino.ajustes.etiqueta).last);
    await tester.pumpAndSettle();

    // Ajustes es un índice de secciones; la comunidad vive en la suya.
    await tester.tap(find.text('Con quién entrenas'));
    await tester.pumpAndSettle();

    // **Primero, que exista el botón que se va a tocar.** Sin esto, unos
    // ajustes que no pintaran nada pasarían estas pruebas igual: es la regla
    // que dejó la 017.
    final pedir = find.byKey(const Key('pedir-entrar'));
    expect(
      pedir,
      findsOneWidget,
      reason:
          'no hay desde dónde pedir: la frase que US2 añadió nombraría un '
          'camino que sigue sin existir',
    );
    await tester.tap(pedir);
    await tester.pumpAndSettle();

    final comunidad = find.byKey(const Key('comunidad-e-uno'));
    expect(comunidad, findsOneWidget, reason: 'no se abrió la hoja de elegir');
    await tester.tap(comunidad);
    await tester.pumpAndSettle();

    return solicitudes;
  }

  group('A6 — pedir entrar contesta', () {
    testWidgets('la solicitud se escribe', (tester) async {
      // Lo primero, porque sin esto lo demás mediría un mensaje sobre nada.
      final solicitudes = await pedirEntrar(tester);

      expect(solicitudes.pedidas, hasLength(1));
      expect(solicitudes.pedidas.single.comunidadId, 'e-uno');
    });

    testWidgets('y se lo dice, nombrando la comunidad', (tester) async {
      await pedirEntrar(tester);

      // **Dentro del aviso, no en cualquier parte de la pantalla.** Buscar el
      // nombre a secas pasaba por la tarjeta de «Lo que pediste», que también
      // lo nombra: estaría midiendo la otra mitad del arreglo y no ésta.
      // Medido: con el aviso quitado, buscar por toda la pantalla pasa igual.
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining('Club Acuático del Valle'),
        ),
        findsOneWidget,
        reason:
            'pidió entrar y la app no contestó nada: es el hallazgo 4, tal '
            'cual',
      );
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.textContaining('tiene que aceptarte'),
        ),
        findsOneWidget,
        reason: 'no le dice qué falta ahora, que es lo que la deja esperando',
      );
    });

    testWidgets('y la pantalla pasa a decir que quedó pendiente', (
      tester,
    ) async {
      // La segunda mitad de su hallazgo: «ni me muestra que quedó pendiente».
      // La tarjeta de «Lo que pediste» existe desde la feature 012; lo que no
      // se había medido es que aparezca **sin recargar la app**.
      await pedirEntrar(tester);

      expect(
        find.byKey(const Key('mi-solicitud')),
        findsOneWidget,
        reason: 'siguió ofreciéndole pedir algo que ya pidió',
      );
      expect(find.byKey(const Key('todavia-sin-comunidad')), findsNothing);
    });

    testWidgets('EL CONTROL: si la escritura falla, no dice que quedó pedido', (
      tester,
    ) async {
      // Sin esta, un mensaje fijo pasaría las de arriba. Y decirle que pidió
      // sobre algo que no se escribió la dejaría esperando a alguien que no
      // sabe que existe, que es la peor de las dos formas de fallar.
      final solicitudes = await pedirEntrar(tester, falla: true);

      expect(solicitudes.pedidas, isEmpty);
      expect(
        find.textContaining('No se pudo pedir el ingreso'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('mi-solicitud')), findsNothing);
    });
  });
}

class _Comunidades implements RepositorioComunidades {
  static final laUnica = Comunidad(
    id: 'e-uno',
    entrenadorId: 'u-entrenador',
    nombre: 'Club Acuático del Valle',
  );

  @override
  Future<Comunidad?> deEntrenador(String entrenadorId) async => laUnica;

  @override
  Future<Comunidad?> obtener(String comunidadId) async =>
      comunidadId == laUnica.id ? laUnica : null;

  @override
  Future<List<Comunidad>> lasQueSePuedenOfrecer() async => [laUnica];

  @override
  Future<void> guardar(Comunidad comunidad) async {}
}

class _Solicitudes implements RepositorioSolicitudes {
  _Solicitudes({this.falla = false});

  final bool falla;
  final List<SolicitudDeIngreso> pedidas = [];

  @override
  Future<SolicitudDeIngreso?> laMia(String nadadorId) async =>
      pedidas.where((s) => s.nadadorId == nadadorId).firstOrNull;

  @override
  Future<List<SolicitudDeIngreso>> lasQueEsperanEn(String comunidadId) async =>
      pedidas.where((s) => s.comunidadId == comunidadId).toList();

  @override
  Future<void> pedir(SolicitudDeIngreso solicitud) async {
    if (falla) throw const FalloDeDatos('sin respuesta del servidor');
    pedidas.add(solicitud);
  }

  @override
  Future<void> retirar(String nadadorId, String comunidadId) async {
    pedidas.removeWhere(
      (s) => s.nadadorId == nadadorId && s.comunidadId == comunidadId,
    );
  }
}
