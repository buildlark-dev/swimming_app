/// El camino completo del acudiente, de principio a fin.
///
/// **Esta prueba existe porque el camino no existía.** La feature 004 construyó
/// el formulario, el mecanismo de solicitud y la puerta que retiene los datos,
/// y los tres nunca se tocaron entre sí fuera de las pruebas: no había ruta que
/// entendiera el enlace, así que el correo que un acudiente recibiera no
/// llevaba a ninguna parte.
///
/// No se notó porque cada pieza tenía su prueba de unidad y ninguna montaba el
/// camino entero. Es el mismo patrón que la feature 005 encontró dos veces: un
/// banco solo mide los caminos que monta.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/recursos/textos_legales.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/ui/consentimiento/enlace_del_acudiente.dart';
import 'package:natacion_app/ui/consentimiento/pagina_del_acudiente.dart';
import 'package:natacion_app/ui/tema/tema.dart';

void main() {
  group('el enlace se entiende', () {
    test('un enlace con token', () {
      expect(
        tokenDelEnlace(
          Uri.parse('https://app.example/consentimiento?t=abc123'),
        ),
        'abc123',
      );
    });

    test('servido desde una subcarpeta', () {
      expect(
        tokenDelEnlace(Uri.parse('https://x/app/consentimiento?t=abc')),
        'abc',
      );
    });

    test('con barra final', () {
      expect(
        tokenDelEnlace(Uri.parse('https://x/consentimiento/?t=abc')),
        'abc',
      );
    });

    test('cualquier otra ruta no es asunto suyo', () {
      // Si esto devolviera algo, abrir la app normalmente llevaría al
      // formulario del acudiente, que sería bastante peor que no tener ruta.
      expect(tokenDelEnlace(Uri.parse('https://x/')), isNull);
      expect(tokenDelEnlace(Uri.parse('https://x/planes?t=abc')), isNull);
    });
    test('EL TOKEN DENTRO DEL FRAGMENTO, que es la forma de una PWA', () {
      // **Este es el defecto que la 020 encontró y anotó sin tocar.**
      //
      // La comprobación de la ruta de arriba YA acepta el fragmento —dice
      // `url.fragment.startsWith('/consentimiento')`—, así que un enlace de esta
      // forma pasa la puerta y luego se queda sin token, porque en
      // `https://…/#/consentimiento?t=abc` el `?t=abc` es parte del FRAGMENTO y
      // `queryParameters` está vacío.
      //
      // El resultado para un acudiente: la app le dice que su enlace no sirve.
      // Y no se puede distinguir de un enlace de verdad caducado, porque los
      // tres motivos se callan a propósito.
      expect(
        tokenDelEnlace(Uri.parse('https://x/#/consentimiento?t=abc')),
        'abc',
        reason:
            'un enlace de PWA pasa la comprobación de ruta y pierde el '
            'token: al acudiente se le dice que no sirve',
      );
    });

    test('y con la app servida desde una subcarpeta, también', () {
      expect(
        tokenDelEnlace(Uri.parse('https://x/app/#/consentimiento?t=abc')),
        'abc',
      );
    });

    test('el fragmento sin token sigue sin servir', () {
      expect(tokenDelEnlace(Uri.parse('https://x/#/consentimiento')), isNull);
      expect(
        tokenDelEnlace(Uri.parse('https://x/#/consentimiento?t=')),
        isNull,
      );
    });

    test('la ruta correcta sin token tampoco sirve', () {
      expect(tokenDelEnlace(Uri.parse('https://x/consentimiento')), isNull);
      expect(tokenDelEnlace(Uri.parse('https://x/consentimiento?t=')), isNull);
      expect(
        tokenDelEnlace(Uri.parse('https://x/consentimiento?t=%20%20')),
        isNull,
      );
    });
  });

  group('la página lleva al formulario', () {
    Future<void> abrir(
      WidgetTester tester, {
      OperacionesDelServidor? operaciones,
      Future<String> Function(String)? texto,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: Tema.claro(),
          home: PaginaDelAcudiente(
            token: 'un-token',
            operaciones: operaciones,
            textos: CargadorTextosLegales(
              cargar: texto ?? (_) async => 'Texto informativo de prueba',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('con el texto cargado, enseña el formulario', (tester) async {
      await abrir(tester, operaciones: _ServidorQueAcepta());

      expect(find.byKey(const Key('texto-informativo')), findsOneWidget);
      expect(find.text('Texto informativo de prueba'), findsOneWidget);
      expect(find.byKey(const Key('boton-confirmar')), findsOneWidget);
    });

    testWidgets('sin servidor, lo dice y no enseña formulario', (tester) async {
      // Enseñar un formulario que no va a funcionar sería peor que no
      // enseñarlo: el acudiente lo rellenaría y no pasaría nada.
      await abrir(tester, operaciones: null);

      expect(find.byKey(const Key('boton-confirmar')), findsNothing);
      expect(find.textContaining('No se pudo conectar'), findsOneWidget);
    });

    testWidgets('sin el texto informativo, tampoco', (tester) async {
      // **Autorizar sin leer qué se autoriza no es consentimiento informado.**
      // Enseñar el formulario sin el texto sería fingir que sí lo es.
      await abrir(
        tester,
        operaciones: _ServidorQueAcepta(),
        texto: (_) async => throw Exception('no está el recurso'),
      );

      expect(find.byKey(const Key('boton-confirmar')), findsNothing);
      expect(find.textContaining('antes de autorizar'), findsOneWidget);
    });
  });

  group('el ciclo cierra', () {
    Future<void> rellenarYConfirmar(WidgetTester tester) async {
      await tester.enterText(
        find.byKey(const Key('campo-nombre')),
        'María Restrepo',
      );
      await tester.enterText(
        find.byKey(const Key('campo-documento')),
        '43218765',
      );
      await tester.enterText(find.byKey(const Key('campo-calidad')), 'madre');
      await tester.pump();
      await tester.tap(find.byKey(const Key('casilla-representante')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('casilla-menor-oido')));
      await tester.pump();

      // El formulario no cabe entero: hay que llegar al botón, como llega un
      // acudiente con el dedo.
      await tester.ensureVisible(find.byKey(const Key('boton-confirmar')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('boton-confirmar')));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('al autorizar, el token llega al servidor', (tester) async {
      final servidor = _ServidorQueAcepta();

      await tester.pumpWidget(
        MaterialApp(
          theme: Tema.claro(),
          home: PaginaDelAcudiente(
            token: 'el-token-del-enlace',
            operaciones: servidor,
            textos: CargadorTextosLegales(
              cargar: (_) async => 'Texto informativo de prueba',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await rellenarYConfirmar(tester);

      expect(
        servidor.canjeados,
        ['el-token-del-enlace'],
        reason:
            'Es el camino entero: el enlace trae un token, el formulario '
            'lo rellena un acudiente, y el servidor lo canjea',
      );
      expect(find.textContaining('Queda registrada'), findsOneWidget);
    });

    testWidgets('un enlace que ya no sirve lo dice sin decir por qué', (
      tester,
    ) async {
      // El servidor no distingue cuál de los tres motivos fue, y aquí tampoco:
      // distinguirlos le diría a quien prueba enlaces cuáles existieron.
      await tester.pumpWidget(
        MaterialApp(
          theme: Tema.claro(),
          home: PaginaDelAcudiente(
            token: 'uno-viejo',
            operaciones: _ServidorQueRechaza(),
            textos: CargadorTextosLegales(
              cargar: (_) async => 'Texto informativo de prueba',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await rellenarYConfirmar(tester);

      expect(find.byKey(const Key('error-de-confirmacion')), findsOneWidget);
      expect(find.textContaining('Queda registrada'), findsNothing);
    });
  });
}

// ---------------------------------------------------------------------------

class _ServidorQueAcepta implements OperacionesDelServidor {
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

  final canjeados = <String>[];

  @override
  Future<void> canjear({
    required String token,
    required String nombre,
    required String documento,
    required String calidad,
    required bool esRepresentanteLegal,
    required bool menorFueOido,
    required String versionDelTexto,
  }) async {
    canjeados.add(token);
  }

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
  }) async {}
}

class _ServidorQueRechaza extends _ServidorQueAcepta {
  @override
  Future<void> canjear({
    required String token,
    required String nombre,
    required String documento,
    required String calidad,
    required bool esRepresentanteLegal,
    required bool menorFueOido,
    required String versionDelTexto,
  }) async {
    throw const FalloDelServidor('Este enlace ya no sirve.');
  }
}
