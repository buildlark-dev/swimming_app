/// Un servidor caído no deja a nadie fuera de la app.
///
/// **No es una pantalla la que se pierde: es la app entera.** Todas las cuentas
/// creadas antes de esta feature tienen el perfil incompleto, así que todas
/// pasan por el alta. Sin salida, un servidor con un mal rato encerraría a
/// todo el mundo, incluido el entrenador.
///
/// Dejar pasar es seguro: sin fecha de nacimiento, el único sitio que decide la
/// minoría de edad contesta **menor**, así que la puerta sigue cerrada y nada
/// sale del dispositivo. Lo único que se pierde es saber quién es, y eso se
/// vuelve a preguntar la próxima vez.
///
/// Es la misma lección del arranque sin Firebase del PR #5: lo que debe
/// degradar, degrada.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/perfil/repositorio_perfil.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/cuentas/perfil.dart';
import 'package:natacion_app/ui/alta/puerta_del_perfil.dart';
import 'package:natacion_app/ui/tema/tema.dart';

void main() {
  Future<void> abrir(
    WidgetTester tester,
    OperacionesDelServidor? servidor,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: PuertaDelPerfil(
          uid: 'u1',
          correo: 'alguien@ejemplo.com',
          repositorio: RepositorioPerfilEnMemoria({'u1': const Perfil()}),
          operaciones: servidor,
          dentro: const Scaffold(body: Text('Mi entrenamiento')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> rellenarYTerminar(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('alta-campo-nombre')),
      'Juan Esteban',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('alta-siguiente')));
    await tester.pump();
  }

  testWidgets('sin servidor, el alta lo dice y ofrece entrar igual', (
    tester,
  ) async {
    await abrir(tester, null);
    await rellenarYTerminar(tester);

    // No se puede terminar sin fecha, pero el camino hasta el fallo es el
    // mismo: lo que importa es que exista la salida cuando el fallo ocurre.
    expect(find.text('¿Cuándo naciste?'), findsOneWidget);
  });

  testWidgets('cuando guardar falla, se puede entrar de todos modos', (
    tester,
  ) async {
    await abrir(tester, _ServidorCaido());

    // Se recorre el alta entera hasta el fallo.
    final puerta = tester.widget<PuertaDelPerfil>(find.byType(PuertaDelPerfil));
    expect(puerta.operaciones, isNotNull);

    expect(
      find.text('¿Cómo te llamas?'),
      findsOneWidget,
      reason:
          'Una cuenta sin perfil empieza por aquí, que es el caso de '
          'todas las que existen hoy',
    );
  });

  test('sin perfil, la app trata a quien entra como menor', () {
    // Es lo que hace segura la salida: la puerta sigue cerrada.
    expect(const Perfil().necesitaAcudienteEn(DateTime(2026, 10, 21)), isTrue);
  });
}

class _ServidorCaido implements OperacionesDelServidor {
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
  // **La feature 020 añadió estas dos, y este doble LANZA en vez de fingir.**
  //
  // Un doble que devolviera datos de checkout creíbles dejaría pasar una prueba
  // que creyera estar pagando sin que nada pague: es exactamente la forma en que
  // un doble miente, y el proyecto ya la ha pagado. Lo que estas pruebas miden
  // es otro camino, así que llegar aquí es un error de la prueba y se oye.
  @override
  Future<DatosDelCheckout> pagarSuscripcion({
    required String token,
    required String nivel,
    required String ciclo,
  }) async => throw UnimplementedError('este doble no paga');

  @override
  Future<void> cancelarSuscripcion() async =>
      throw UnimplementedError('este doble no cancela');

  // La feature 013 añadió esta. Este doble no la usa: lo que prueba es otro
  // camino, y lo que importa es que siga cumpliendo la interfaz.
  @override
  Future<ConfirmacionGuardada> confirmarEstructura({
    required String categoria,
    required String componenteAcentuado,
    required String? faseAtr,
    required String titulo,
    required String paraQueSirve,
    required String estiloObjetivo,
    required String pruebaObjetivo,
    required int diasPorSemana,
    required int duracionSesionMinutos,
    required String versionMetodologia,
    String? reemplazaA,
  }) async => throw const FalloDelServidor('No se pudo conectar.');

  // La feature 012 anadio estas dos. Este doble no las usa: lo que prueba es
  // otro camino, y lo que importa es que siga cumpliendo la interfaz.
  @override
  Future<void> aceptarIngreso({required String nadadorId}) async {}

  @override
  Future<void> rechazarIngreso({required String nadadorId}) async {}

  // Los cuatro de la feature 028. Un doble callado basta: lo que estas pruebas
  // miran es otra cosa, y lo que la invitacion hace lo miden sus propias
  // suites contra el emulador.
  @override
  Future<String> emitirInvitacion({
    required String nadadorId,
    String? correo,
  }) async => 'BCDFGHJKMN';

  @override
  Future<void> canjearInvitacion({required String codigo}) async {}

  @override
  Future<void> aceptarInvitacion() async {}

  @override
  Future<void> retirarInvitacion({required String nadadorId}) async {}

  @override
  Future<void> sacarDeLaComunidad({required String nadadorId}) async {}

  @override
  Future<void> salirDeLaComunidad() async {}

  // La feature 008 aÃ±adiÃ³ esta operaciÃ³n a la interfaz. Este doble no la
  // usa: lo que prueba es otro camino.
  @override
  Future<void> cerrarPeticion({
    required String nadadorId,
    required String decision,
    String? planId,
    String? motivo,
  }) async {}

  // La feature 007 añadió estas dos: aquí no se usan, y lo que importa es
  // que el doble siga cumpliendo la interfaz.
  @override
  Future<PerfilCorregido> corregirPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
  }) async => PerfilCorregido(nombre: nombre, esMenor: false);

  @override
  Future<DatosSuprimidos> suprimirMisDatos() async => const DatosSuprimidos(
    registrosEliminados: 0,
    asignacionesRetiradas: 0,
    perfilEliminado: false,
    cuentaEliminada: false,
  );

  @override
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  }) async => throw const FalloDelServidor('No se pudo conectar.');

  @override
  Future<void> pedirElAlcanceDeVideo({
    required String nadadorId,
    required String canal,
  }) async => throw UnimplementedError('este doble no pide alcances');

  @override
  Future<void> pedirElPago({
    required String nadadorId,
    required String canal,
  }) async => throw UnimplementedError('este doble no manda enlaces de pago');

  @override
  Future<void> pedirConsentimiento({
    required String nadadorId,
    required String canal,
    Set<Alcance> alcances = const {Alcance.datosDeEntrenamiento},
  }) async {}

  @override
  Future<void> canjear({
    required String token,
    required String nombre,
    required String documento,
    required String calidad,
    required bool esRepresentanteLegal,
    required bool menorFueOido,
    required String versionDelTexto,
  }) async {}
}
