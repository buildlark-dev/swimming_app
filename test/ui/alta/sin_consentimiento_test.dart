/// A un adulto **no se le menciona nada** de acudientes ni consentimiento.
///
/// Parece una obviedad y no lo es: lo fácil al construir esto es enseñar el
/// paso siempre y deshabilitarlo, o poner una nota explicando que «si fueras
/// menor haría falta...». A un adulto eso le sobra, y lo que sobra confunde.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/alta/pantalla_alta.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:provider/provider.dart';

void main() {
  final hoy = DateTime(2026, 10, 21);

  EstadoAlta deAdulto() =>
      EstadoAlta(
          operaciones: _Servidor(),
          correoDeLaCuenta: 'adulto@ejemplo.com',
          reloj: () => hoy,
        )
        ..escribirNombre('Juan Esteban')
        ..escribirNacimiento(DateTime(1990, 4, 12));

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

  test('un adulto recorre un paso menos que un menor', () {
    // Se mide la diferencia y no el total: el total cambia cada vez que
    // el alta gana un paso —T073 le añadió el de la categoría— y lo que
    // esta prueba vigila no es cuántos son, sino cuál falta.
    final adulto = deAdulto();
    final menor = deAdulto()..escribirNacimiento(DateTime(2014, 3, 10));

    expect(adulto.totalDePasos, menor.totalDePasos - 1);
    expect(adulto.pasos, isNot(contains(PasoDelAlta.acudiente)));
    expect(menor.pasos, contains(PasoDelAlta.acudiente));
  });

  testWidgets('en el paso de la fecha no se le avisa de nada', (tester) async {
    final estado = deAdulto();
    estado.avanzar();
    await abrir(tester, estado);

    expect(find.byKey(const Key('alta-aviso-menor')), findsNothing);
  });

  testWidgets('la palabra «acudiente» no aparece en ningún paso suyo', (
    tester,
  ) async {
    final estado = deAdulto();

    for (var i = 0; i < estado.totalDePasos; i++) {
      // **El paso de los términos se salta, y no es una excusa.** Ese texto es
      // un documento legal: tiene que explicar qué pasa con los menores
      // aunque quien lo lea sea adulto, igual que un contrato de alquiler
      // habla de la fianza aunque tú no vayas a perderla.
      //
      // Lo que esta prueba vigila son **las palabras de la app**, no las del
      // documento que enseña.
      if (estado.pasoActual != PasoDelAlta.terminos) {
        await abrir(tester, estado);
        expect(
          find.textContaining('acudiente'),
          findsNothing,
          reason: 'Paso ${estado.numeroDePaso}: a un adulto le sobra',
        );
        expect(find.textContaining('consentimiento'), findsNothing);
      }

      if (!estado.esElUltimo && estado.elPasoEstaListo) estado.avanzar();
    }
  });

  test('al terminar, no se pide consentimiento a nadie', () async {
    final servidor = _Servidor();
    final estado =
        EstadoAlta(
            operaciones: servidor,
            correoDeLaCuenta: 'adulto@ejemplo.com',
            reloj: () => hoy,
          )
          ..escribirNombre('Juan')
          ..escribirNacimiento(DateTime(1990, 4, 12))
          ..aceptarTerminos(aceptados: true);

    await estado.terminar();

    expect(servidor.solicitudes, isEmpty);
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

  final solicitudes = <String>[];

  @override
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  }) async => const PerfilGuardado(esMenor: false, nadadorId: 'n1');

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
