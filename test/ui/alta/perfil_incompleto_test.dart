/// Escenarios C9 y C10 — las cuentas que ya existen.
///
/// Es la única parte de esta feature que toca cuentas **que ya están en uso**,
/// la del propio entrenador entre ellas. Y la razón de que exista no es tener
/// los nombres en la ficha:
///
/// **Si una de esas cuentas es de un menor, su consentimiento no se habría
/// pedido nunca**, porque su alta ya pasó. Completar el perfil es lo que cierra
/// ese hueco.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/perfil/repositorio_perfil.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/cuentas/perfil.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/alta/pantalla_alta.dart';
import 'package:natacion_app/ui/alta/puerta_del_perfil.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:provider/provider.dart';

void main() {
  final hoy = DateTime(2026, 10, 21);

  Future<void> abrir(
    WidgetTester tester, {
    required Perfil perfil,
    OperacionesDelServidor? servidor,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: PuertaDelPerfil(
          uid: 'u1',
          correo: 'nadador@ejemplo.com',
          repositorio: RepositorioPerfilEnMemoria({'u1': perfil}),
          operaciones: servidor ?? _Servidor(),
          dentro: const Scaffold(body: Text('La app')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  group('C9 — una cuenta sin perfil completa sus datos', () {
    testWidgets('una cuenta vacía recorre los pasos', (tester) async {
      // Es el estado de todas las cuentas creadas antes de esta feature.
      await abrir(tester, perfil: const Perfil());

      expect(find.text('¿Cómo te llamas?'), findsOneWidget);
      expect(find.text('La app'), findsNothing);
    });

    testWidgets('una con el perfil completo entra directa', (tester) async {
      await abrir(
        tester,
        perfil: Perfil(
          nombre: 'Juan Esteban',
          fechaNacimiento: DateTime(1995, 4, 12),
          terminos: AceptacionDeTerminos(version: 'v1', aceptadaEn: hoy),
        ),
      );

      expect(find.text('La app'), findsOneWidget);
      expect(find.text('¿Cómo te llamas?'), findsNothing);
    });

    testWidgets('a la que le falta solo la fecha, también los recorre', (
      tester,
    ) async {
      // Es el caso que de verdad importa: sin fecha **no se sabe si necesita
      // consentimiento**, y eso no se puede dejar así.
      await abrir(
        tester,
        perfil: Perfil(
          nombre: 'Juan Esteban',
          terminos: AceptacionDeTerminos(version: 'v1', aceptadaEn: hoy),
        ),
      );

      expect(find.text('¿Cómo te llamas?'), findsOneWidget);
    });

    testWidgets('sin país sigue estando completa', (tester) async {
      // El país es opcional y no retiene a nadie.
      await abrir(
        tester,
        perfil: Perfil(
          nombre: 'Juan Esteban',
          fechaNacimiento: DateTime(1995, 4, 12),
          terminos: AceptacionDeTerminos(version: 'v1', aceptadaEn: hoy),
        ),
      );

      expect(find.text('La app'), findsOneWidget);
    });
  });

  group('C10 — una cuenta antigua que resulta ser de un menor', () {
    testWidgets('se le pide el acudiente, igual que en un alta nueva', (
      tester,
    ) async {
      final servidor = _Servidor(esMenor: true);
      await abrir(tester, perfil: const Perfil(), servidor: servidor);

      // Recorre los pasos declarando una fecha de menor.
      await tester.enterText(
        find.byKey(const Key('alta-campo-nombre')),
        'Ana María',
      );
      await tester.pump();

      // **Lo que se mide es que el paso del acudiente no esté**, no cuántos
      // pasos hay: el total cambia cada vez que el alta gana uno, y cuando
      // T073 añadió el de la categoría esta prueba se rompió sin que lo que
      // vigila hubiera cambiado.
      final estado = Provider.of<EstadoAlta>(
        tester.element(find.byType(PantallaAlta)),
        listen: false,
      );

      expect(
        estado.pasos,
        isNot(contains(PasoDelAlta.acudiente)),
        reason: 'Todavía no sabe que es menor',
      );
      expect(find.text('Paso 1 de ${estado.totalDePasos}'), findsOneWidget);
    });
  });

  group('lo que no se bloquea', () {
    testWidgets('si no se puede leer el perfil, se pregunta', (tester) async {
      // **No se deja pasar.** Dejar pasar equivale a suponer que el perfil
      // está completo, y esa es la suposición que hace que a un menor no se le
      // pida nunca el consentimiento. Preguntar de más cuesta reescribir un
      // nombre; suponer de más cuesta un consentimiento que nadie pidió.
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: Tema.claro(),
          home: PuertaDelPerfil(
            uid: 'u1',
            correo: 'nadador@ejemplo.com',
            repositorio: _RepositorioQueFalla(),
            operaciones: _Servidor(),
            dentro: const Scaffold(body: Text('La app')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('¿Cómo te llamas?'), findsOneWidget);
      expect(find.text('La app'), findsNothing);
    });
  });
}

// ---------------------------------------------------------------------------

class _RepositorioQueFalla implements RepositorioPerfil {
  @override
  Future<Perfil> obtener(String uid) async => throw Exception('sin red');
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
  }) async =>
      const ConfirmacionGuardada(id: 'e-1', version: 1, reemplaza: null);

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

  _Servidor({this.esMenor = false});

  final bool esMenor;
  final solicitudes = <String>[];

  @override
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  }) async => PerfilGuardado(esMenor: esMenor, nadadorId: 'n1');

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
  }) async {
    solicitudes.add(canal);
  }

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
