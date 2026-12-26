/// El recorrido del alta — escenarios C1, C2 y C4.
///
/// Lo que se comprueba aquí no es que las pantallas se pinten: es que **el
/// recorrido no pierde lo que alguien escribió**. Un alta que obliga a
/// reescribir un campo al volver atrás es un alta que la gente abandona, y
/// quien la abandona no entra a la app.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/alta/pantalla_alta.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:provider/provider.dart';

void main() {
  final hoy = DateTime(2026, 10, 21);

  EstadoAlta estadoCon({OperacionesDelServidor? servidor}) => EstadoAlta(
    operaciones: servidor ?? _ServidorQueAcepta(),
    correoDeLaCuenta: 'nadador@ejemplo.com',
    nadadorId: 'n1',
    reloj: () => hoy,
  );

  Future<void> abrir(
    WidgetTester tester,
    EstadoAlta estado, {
    void Function(ResultadoDelAlta)? alTerminar,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: ChangeNotifierProvider<EstadoAlta>.value(
          value: estado,
          child: PantallaAlta(alTerminar: alTerminar ?? (_) {}),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> continuar(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('alta-siguiente')));
    await tester.pump();
  }

  group('C1 — los pasos se recorren', () {
    testWidgets('empieza por el nombre, y dice en qué paso va', (tester) async {
      final estado = estadoCon();
      await abrir(tester, estado);

      expect(find.text('¿Cómo te llamas?'), findsOneWidget);
      // El número del paso, no el total: el total cambia cada vez que el
      // alta gana uno —T073 le añadió el de la categoría— y lo que esto
      // vigila es que empiece por el primero y lo diga.
      expect(find.text('Paso 1 de ${estado.totalDePasos}'), findsOneWidget);
    });

    testWidgets('no se puede continuar con el paso a medias', (tester) async {
      // Un botón que se puede pulsar y no hace nada es peor que uno apagado:
      // el segundo dice que falta algo.
      final estado = estadoCon();
      await abrir(tester, estado);

      final boton = tester.widget<FilledButton>(
        find.byKey(const Key('alta-siguiente')),
      );
      expect(boton.onPressed, isNull);
    });

    testWidgets('con el nombre escrito, sí', (tester) async {
      final estado = estadoCon();
      await abrir(tester, estado);

      await tester.enterText(
        find.byKey(const Key('alta-campo-nombre')),
        'Ana María',
      );
      await tester.pump();
      await continuar(tester);

      expect(find.text('¿Cuándo naciste?'), findsOneWidget);
      expect(find.text('Paso 2 de ${estado.totalDePasos}'), findsOneWidget);
    });

    testWidgets('el país se puede dejar en blanco', (tester) async {
      // Es opcional (FR-009): un dato que no decide nada no bloquea a nadie.
      final estado = estadoCon();
      estado
        ..escribirNombre('Ana')
        ..escribirNacimiento(DateTime(1995, 4, 12))
        ..elegirCategoria(Categoria.precompetitivo);

      // Hasta el paso del país, sea cual sea su número: contar avances a
      // mano ata la prueba al orden de hoy.
      while (estado.pasoActual != PasoDelAlta.pais) {
        estado.avanzar();
      }

      await abrir(tester, estado);

      expect(find.text('¿De dónde eres?'), findsOneWidget);
      final boton = tester.widget<FilledButton>(
        find.byKey(const Key('alta-siguiente')),
      );
      expect(boton.onPressed, isNotNull);
    });
  });

  group('C2 — volver atrás no borra nada', () {
    testWidgets('lo escrito sigue ahí', (tester) async {
      final estado = estadoCon();
      await abrir(tester, estado);

      await tester.enterText(
        find.byKey(const Key('alta-campo-nombre')),
        'Juan Esteban',
      );
      await tester.pump();
      await continuar(tester);

      await tester.tap(find.byKey(const Key('alta-volver')));
      await tester.pump();

      expect(estado.perfil.nombre, 'Juan Esteban');
      expect(find.text('Juan Esteban'), findsOneWidget);
    });

    testWidgets('en el primer paso no hay a dónde volver', (tester) async {
      await abrir(tester, estadoCon());

      expect(find.byKey(const Key('alta-volver')), findsNothing);
    });
  });

  group('C4 — un menor recorre un paso más', () {
    testWidgets('al poner una fecha de menor, aparece el del acudiente', (
      tester,
    ) async {
      final estado = estadoCon();
      await abrir(tester, estado);

      // **Uno más, no cinco.** Contar en absoluto ata esta prueba al
      // alta de hoy: cuando T073 añadió el paso de la categoría, lo que
      // se rompió fue el número, no lo que aquí se mide.
      final deAdulta = estado.totalDePasos;

      estado.escribirNacimiento(DateTime(2014, 3, 10));
      await tester.pump();

      expect(
        estado.totalDePasos,
        deAdulta + 1,
        reason:
            'El paso del acudiente aparece en cuanto la fecha dice que es '
            'menor, no antes',
      );
      expect(estado.pasos.last, PasoDelAlta.acudiente);
    });

    testWidgets('y se avisa en el mismo paso de la fecha', (tester) async {
      final estado = estadoCon()..escribirNombre('Ana');
      estado.avanzar();
      await abrir(tester, estado);

      estado.escribirNacimiento(DateTime(2014, 3, 10));
      await tester.pump();

      expect(find.byKey(const Key('alta-aviso-menor')), findsOneWidget);
    });

    testWidgets('si corrige la fecha a una de adulto, el paso desaparece', (
      tester,
    ) async {
      final estado = estadoCon()
        ..escribirNombre('Ana')
        ..escribirNacimiento(DateTime(2014, 3, 10));

      final deMenor = estado.totalDePasos;

      estado.escribirNacimiento(DateTime(1995, 4, 12));
      expect(estado.totalDePasos, deMenor - 1);
      expect(estado.pasos, isNot(contains(PasoDelAlta.acudiente)));
    });
  });

  group('al terminar', () {
    testWidgets('un adulto queda listo, sin solicitud', (tester) async {
      final servidor = _ServidorQueAcepta();
      final estado = estadoCon(servidor: servidor)
        ..escribirNombre('Juan')
        ..escribirNacimiento(DateTime(1995, 4, 12))
        ..aceptarTerminos(aceptados: true);

      final resultado = await estado.terminar();

      expect(resultado, ResultadoDelAlta.listo);
      expect(servidor.perfilesGuardados, 1);
      expect(
        servidor.solicitudes,
        isEmpty,
        reason: 'A un adulto no se le pide consentimiento de nadie',
      );
    });

    testWidgets('un menor con correo deja la solicitud emitida', (
      tester,
    ) async {
      final servidor = _ServidorQueAcepta(esMenor: true);
      final estado = estadoCon(servidor: servidor)
        ..escribirNombre('Ana')
        ..escribirNacimiento(DateTime(2014, 3, 10))
        ..aceptarTerminos(aceptados: true)
        ..escribirCorreoDelAcudiente('madre@ejemplo.com');

      final resultado = await estado.terminar();

      expect(resultado, ResultadoDelAlta.listoConSolicitud);
      expect(servidor.solicitudes, ['madre@ejemplo.com']);
    });

    testWidgets('un menor sin correo entra igual, y consta', (tester) async {
      // **No es un fallo** (FR-019). Lo que toca es decirle qué no podrá
      // hacer, no bloquearla.
      final servidor = _ServidorQueAcepta(esMenor: true);
      final estado = estadoCon(servidor: servidor)
        ..escribirNombre('Ana')
        ..escribirNacimiento(DateTime(2014, 3, 10))
        ..aceptarTerminos(aceptados: true);

      final resultado = await estado.terminar();

      expect(resultado, ResultadoDelAlta.listoSinAcudiente);
      expect(servidor.solicitudes, isEmpty);
    });

    testWidgets('sin servidor lo dice, y no pierde lo escrito', (tester) async {
      final estado =
          EstadoAlta(
              operaciones: null,
              correoDeLaCuenta: 'nadador@ejemplo.com',
              reloj: () => hoy,
            )
            ..escribirNombre('Juan')
            ..escribirNacimiento(DateTime(1995, 4, 12))
            ..aceptarTerminos(aceptados: true);

      final resultado = await estado.terminar();

      expect(resultado, isNull);
      expect(estado.fallo, contains('no se ha perdido'));
      expect(estado.perfil.nombre, 'Juan');
    });
  });

  group('C6 — el correo del acudiente no puede ser el suyo', () {
    test('se avisa en el propio campo', () {
      final estado = estadoCon()
        ..escribirNacimiento(DateTime(2014, 3, 10))
        ..escribirCorreoDelAcudiente('nadador@ejemplo.com');

      expect(estado.problemaDelAcudiente, isNotNull);
      expect(estado.elPasoEstaListo, isFalse);
    });

    test('el de su madre sí vale', () {
      final estado = estadoCon()
        ..escribirNacimiento(DateTime(2014, 3, 10))
        ..escribirCorreoDelAcudiente('madre@ejemplo.com');

      expect(estado.problemaDelAcudiente, isNull);
    });

    test('dejarlo en blanco también deja continuar', () {
      final estado = estadoCon()..escribirNacimiento(DateTime(2014, 3, 10));

      expect(estado.problemaDelAcudiente, isNull);
    });
  });

  group('T074 — el botón de continuar sobrevive al selector de fecha', () {
    /// Su hallazgo 7, del recorrido del 2026-12-15:
    ///
    /// > En el alta, cuando se organiza la fecha de nacimiento desde el botón
    /// > de editar, al cerrar el widget, se distorsiona el tamaño de la página
    /// > y queda oculto el botón de continuar.
    ///
    /// **No se reprodujo leyendo.** Esta pantalla tiene la forma que debería
    /// impedirlo: un `Expanded` con el scroll dentro y el botón fuera. Así que
    /// estas pruebas atacan lo que no se ve en el código —la pantalla corta, el
    /// teclado comiéndose el alto, y la segunda vuelta por el botón que ya
    /// lleva fecha, que es el dato con el que él acotó dónde mirar—.
    ///
    /// Lo que fijan es la **propiedad** y no la causa: pase lo que pase con el
    /// selector, el botón de continuar tiene que seguir donde se pueda tocar.
    /// Una prueba así sigue valiendo el día que la causa resulte ser otra.
    Future<void> enElPasoDeLaFecha(
      WidgetTester tester, {
      double alto = 900,
    }) async {
      // El nombre se pone en el estado y no tecleándolo: lo que esta prueba
      // mide es el paso siguiente, y pasar por el teclado aquí solo añade
      // maneras de fallar que no son la que se busca.
      final estado = estadoCon()..escribirNombre('Ana María Restrepo');
      await abrir(tester, estado);
      tester.view.physicalSize = Size(400, alto);
      await tester.pumpAndSettle();

      await continuar(tester);
      await tester.pumpAndSettle();

      // **Primero, que estamos donde creemos.** Sin esto, un paso que no
      // cargara dejaría pasar todo lo de abajo por no encontrar nada.
      expect(find.byKey(const Key('alta-elegir-fecha')), findsOneWidget);
    }

    Future<void> elegirLaFecha(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('alta-elegir-fecha')));
      await tester.pumpAndSettle();

      expect(
        find.byType(DatePickerDialog),
        findsOneWidget,
        reason: 'no abrió el selector: esto no mide nada',
      );

      await tester.tap(find.text('Listo'));
      await tester.pumpAndSettle();
    }

    testWidgets('al cerrarlo, el botón sigue y se puede tocar', (tester) async {
      await enElPasoDeLaFecha(tester);
      await elegirLaFecha(tester);

      expect(find.byKey(const Key('alta-siguiente')), findsOneWidget);

      // **Que esté pintado no basta: tiene que poderse tocar.** Un botón
      // empujado fuera de la pantalla sigue existiendo en el árbol, que es
      // justo la forma del defecto que él describe.
      await continuar(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('alta-elegir-fecha')), findsNothing);
    });

    testWidgets('y por el botón de EDITAR, que es como él lo vio', (
      tester,
    ) async {
      // La segunda vuelta no es la misma que la primera: el selector abre sobre
      // la fecha ya elegida y no sobre el valor por defecto.
      await enElPasoDeLaFecha(tester);
      await elegirLaFecha(tester);
      await elegirLaFecha(tester);

      expect(find.byKey(const Key('alta-siguiente')), findsOneWidget);
      await continuar(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('alta-elegir-fecha')), findsNothing);
    });

    testWidgets('y en una pantalla corta, con el teclado comiendo el alto', (
      tester,
    ) async {
      // 600 de alto es un teléfono con el teclado abierto encima, y el inset de
      // abajo es lo que el teclado le quita al `Scaffold`. Se pone a mano
      // porque en una prueba no hay teclado que abrir, y es la condición que
      // más se parece a «se distorsiona el tamaño de la página».
      await enElPasoDeLaFecha(tester, alto: 600);
      await elegirLaFecha(tester);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('alta-siguiente')), findsOneWidget);
      await continuar(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('alta-elegir-fecha')), findsNothing);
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

  _ServidorQueAcepta({this.esMenor = false});

  final bool esMenor;
  int perfilesGuardados = 0;
  final solicitudes = <String>[];

  @override
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  }) async {
    perfilesGuardados++;
    return PerfilGuardado(esMenor: esMenor, nadadorId: 'n1');
  }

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
