/// Garantía V12 — hay cuatro tonos, y «guardado» no es uno de error.
///
/// Esta es la prueba que resume para qué existía la decisión D5. Antes de esta
/// feature la app tenía **un solo tono**: de los cincuenta y cuatro usos de
/// color semántico, treinta y cuatro eran de la familia de error, y solo dos
/// sitios eran errores de verdad.
///
/// El peor de todos era este: «Guardado. Se enviará cuando tengas internet»
/// salía en rojo. Es una **buena noticia** —significa que la bandeja de salida
/// de la feature 003 hizo su trabajo y el nadador no perdió nada—, y el nadador
/// la veía con cara de alarma, mojado, al borde de la piscina, después de
/// anotar su sesión.
///
/// Un rojo que sale siempre deja de significar nada. Cuando aparezca uno de
/// verdad, nadie lo mirará.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/envio_pendiente.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/nadador/aviso_sincronizacion.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/tema.dart';

void main() {
  final hoy = DateTime(2026, 10, 20, 7);

  EstadoNadador estadoCon({required bool pendientes}) {
    final bandeja = _Bandeja(pendientes: pendientes);

    // **La cola apunta a un registro que existe**, y antes no hacía falta.
    //
    // Había una puerta de red delante del envío, así que con `_SinRed` nunca
    // se llegaba a buscar el registro. Quitada la puerta (feature 011, D1) sí
    // se busca, no estaba, y la bandeja hacía lo correcto: una entrada que
    // apunta a un registro borrado se saca de la cola, porque reintentarla
    // eternamente no la va a resucitar. El aviso desaparecía por una razón
    // legítima y por un doble incompleto.
    final registros = _Registros();
    if (pendientes) {
      registros.sembrar(
        RegistroDeSesion(
          nadadorId: 'n1',
          planId: 'p1',
          sesionId: 's1',
          versionDePlan: '1',
          realizada: true,
          registradoEn: hoy,
        ),
        como: 'r1',
      );
    }

    final estado = EstadoNadador(
      sincronizador: Sincronizador(
        registros: registros,
        bandeja: bandeja,
        red: _SinRed(),
        transporte: _Quieto(hoy),
        reloj: () => hoy,
      ),
      reloj: () => hoy,
    );
    estado.abrirComo(const Nadador(id: 'n1', nombre: 'Prueba'));
    return estado;
  }

  Future<void> montar(
    WidgetTester tester,
    EstadoNadador estado, {
    bool oscuro = false,
  }) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: oscuro ? Tema.oscuro() : Tema.claro(),
        home: Scaffold(body: AvisoSincronizacion(estado: estado)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('V12 — «guardado, se enviará» es una buena noticia', () {
    for (final oscuro in [false, true]) {
      testWidgets(oscuro ? 'en oscuro' : 'en claro', (tester) async {
        final estado = estadoCon(pendientes: true);
        await estado.sincronizar();
        await montar(tester, estado, oscuro: oscuro);

        final avisos = tester.widgetList<Aviso>(find.byType(Aviso));
        expect(
          avisos,
          hasLength(1),
          reason:
              'Con algo pendiente de enviar tiene que haber un aviso, y '
              'uno solo',
        );

        expect(
          avisos.single.tono,
          TonoDeAviso.exito,
          reason:
              'Significa que el progreso quedó guardado y que se enviará '
              'solo. El nadador no ha hecho nada mal y no tiene que hacer '
              'nada: pintarlo de rojo le pide una reacción que no existe',
        );
      });
    }

    testWidgets('dice lo mismo que decía antes', (tester) async {
      // El tono cambia; el texto no. La feature 003 eligió esas palabras para
      // no enseñarle al nadador un error de red ni un botón de reintentar.
      final estado = estadoCon(pendientes: true);
      await estado.sincronizar();
      await montar(tester, estado);

      expect(find.text(avisoProgresoGuardado), findsOneWidget);
    });

    testWidgets('sin nada pendiente, no ocupa pantalla', (tester) async {
      final estado = estadoCon(pendientes: false);
      await estado.sincronizar();
      await montar(tester, estado);

      expect(find.byType(Aviso), findsNothing);
    });
  });

  group('los cuatro tonos existen y se distinguen', () {
    test('son cuatro, y ninguno es «rojo para todo»', () {
      expect(TonoDeAviso.values, hasLength(4));
      expect(TonoDeAviso.values.map((t) => t.name).toList(), [
        'informativo',
        'exito',
        'cuidado',
        'error',
      ]);
    });

    test('cada uno lleva su icono, distinto de los demás', () {
      // FR-015: el color nunca es la única señal.
      expect(
        TonoDeAviso.values.map((t) => t.icono).toSet(),
        hasLength(TonoDeAviso.values.length),
      );
    });

    testWidgets('cada uno tiene su color, en los dos modos', (tester) async {
      for (final oscuro in [false, true]) {
        late ColoresDelDominio colores;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            theme: oscuro ? Tema.oscuro() : Tema.claro(),
            home: Builder(
              builder: (context) {
                colores = context.colores;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();

        expect(
          TonoDeAviso.values.map(colores.deTono).toSet(),
          hasLength(TonoDeAviso.values.length),
        );
      }
    });
  });

  group('FR-016 — el rojo solo sale donde algo falló de verdad', () {
    // Este es el cerrojo que evita que la feature se deshaga sola.
    //
    // El inventario de partida (research.md, D6) contó **treinta y cuatro de
    // cincuenta y cuatro** usos de color semántico en la familia de error, y
    // encontró que solo dos sitios eran errores de verdad: no se pudo entrar, y
    // no se pudo confirmar el consentimiento.
    //
    // Sin una prueba, el primero que necesite «que se note» volverá a escribir
    // `colorScheme.error`, y en seis meses estaremos otra vez en treinta y
    // cuatro. Con ella, quien lo intente tiene que leer por qué no.

    /// Los dos sitios donde un rojo es correcto.
    const permitidos = <String>[
      'lib/ui/acceso/pantalla_acceso.dart',
      'lib/ui/consentimiento/pantalla_confirmacion.dart',
      // Los tokens y el tema definen el color; no lo aplican a nada.
      'lib/ui/tema/',
    ];

    test('solo dos pantallas usan el color de error', () {
      final patron = RegExp(r'\.(error|errorContainer|onErrorContainer)\b');
      final infracciones = <String>[];

      for (final archivo
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))) {
        final ruta = archivo.path.replaceAll(r'\', '/');
        if (permitidos.any(ruta.contains)) continue;

        final lineas = archivo.readAsLinesSync();
        for (var i = 0; i < lineas.length; i++) {
          final limpia = lineas[i].trimLeft();
          if (limpia.startsWith('//')) continue;

          // `instantanea.error` es el fallo de un `Future`, no un color.
          if (lineas[i].contains('instantanea.error')) continue;

          // **`TonoDeAviso.error` tampoco es un color.** Es el tono del
          // componente `Aviso`, que esta misma feature creó como la forma
          // sancionada de decir «algo falló y hay que actuar», y el color lo
          // aplica `lib/ui/tema/`, que ya está permitido.
          //
          // Esto se añadió en la feature 007, cuando `Ajustes` necesitó
          // reportar tres fallos de verdad —el servidor rechazó la corrección,
          // no se pudieron leer los datos, la supresión no se pudo hacer— y el
          // patrón los contó como si hubieran pintado algo de rojo. Tal como
          // estaba, **ninguna pantalla nueva podía reportar un fallo**, que no
          // es lo que el inventario de D6 quiso evitar: ese contaba usos de
          // `colorScheme.error`.
          //
          // Lo que esto **no** permite sigue igual: aplicar el color a mano.
          // Y lo que la 007 no hizo fue pintar de rojo el botón de borrar;
          // pedir un borrado no es un fallo.
          if (lineas[i].contains('TonoDeAviso.error')) continue;

          if (patron.hasMatch(lineas[i])) {
            infracciones.add('$ruta:${i + 1}  ${lineas[i].trim()}');
          }
        }
      }

      expect(
        infracciones,
        isEmpty,
        reason:
            'Un rojo que sale siempre deja de significar nada, y cuando '
            'aparezca uno de verdad nadie lo mirará. Si esto que marcas pide '
            'atención sin que nada haya fallado, su tono es **cuidado**; si '
            'solo informa, es **informativo**.\n\n'
            '${infracciones.join('\n')}',
      );
    });

    test('la prueba no pasa por vacía', () {
      // Los dos sitios permitidos tienen que seguir usándolo: si dejaran de
      // hacerlo, la lista de permitidos estaría de adorno y esta prueba
      // aprobaría un proyecto sin ningún rojo, que tampoco es lo que queremos.
      for (final ruta in permitidos.where((p) => p.endsWith('.dart'))) {
        expect(
          File(ruta).readAsStringSync(),
          contains('colorScheme.error'),
          reason:
              '$ruta ya no usa el color de error. Si el cambio es bueno, '
              'quítalo de la lista de permitidos',
        );
      }
    });
  });

  group('el tono se declara siempre, no se hereda', () {
    testWidgets('el aviso exige que le digan de qué tono es', (tester) async {
      // No hay valor por omisión a propósito. Un valor por omisión sería el
      // camino de vuelta a que todo sea del mismo color sin que nadie lo
      // decidiera.
      for (final tono in TonoDeAviso.values) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            theme: Tema.claro(),
            home: Scaffold(
              body: Aviso(tono: tono, mensaje: 'Mensaje'),
            ),
          ),
        );
        await tester.pump();

        expect(tester.widget<Aviso>(find.byType(Aviso)).tono, tono);
      }
    });
  });
}

// ---------------------------------------------------------------------------

class _Bandeja implements BandejaDeSalida {
  _Bandeja({required bool pendientes}) {
    if (pendientes) _envios['r1'] = EnvioPendiente(registroId: 'r1');
  }

  final Map<String, EnvioPendiente> _envios = {};

  @override
  Future<void> encolar(String id) async =>
      _envios[id] = EnvioPendiente(registroId: id);

  @override
  Future<List<EnvioPendiente>> pendientes() async =>
      _envios.values.where((e) => e.esperaEnvio).toList();

  @override
  Future<EnvioPendiente?> estadoDe(String id) async => _envios[id];

  @override
  Future<void> actualizar(EnvioPendiente envio) async =>
      _envios[envio.registroId] = envio;
}

class _Registros implements RepositorioRegistros {
  @override
  Future<Map<String, Set<String>>> nadadoresConRegistros() async {
    final porNadador = <String, Set<String>>{};
    for (final registro in _guardados.values) {
      porNadador
          .putIfAbsent(registro.nadadorId, () => <String>{})
          .add(registro.planId);
    }
    return porNadador;
  }

  final Map<String, RegistroDeSesion> _guardados = {};

  /// Pone un registro bajo el identificador que la cola espera.
  void sembrar(RegistroDeSesion registro, {required String como}) =>
      _guardados[como] = registro;

  @override
  Future<RegistroDeSesion?> obtener(String id) async => _guardados[id];

  @override
  Future<List<RegistroDeSesion>> obtenerDePlan(String n, String p) async =>
      _guardados.values.toList();

  @override
  Future<void> guardar(RegistroDeSesion registro) async =>
      _guardados[registro.id] = registro;

  @override
  Future<Map<String, dynamic>> exportar(String nadadorId) async => {};

  @override
  Future<void> eliminarDe(String nadadorId) async => _guardados.clear();
}

class _SinRed implements EstadoDeRed {
  @override
  Future<bool> hayConexion() async => false;

  @override
  Stream<bool> get cambios => const Stream<bool>.empty();
}

class _Quieto implements EnvioDeRegistros {
  _Quieto(this.cuando);

  final DateTime cuando;

  /// **No entrega**, y desde la feature 011 esa es la forma de decir «sin
  /// conexión».
  ///
  /// Antes bastaba con un doble de red que contestara que no: había una
  /// puerta delante del envío. La puerta se quitó (D1), porque con el intento
  /// como sondeo preguntar antes es lo que impedía enterarse. Así que ahora
  /// la falta de red se simula donde de verdad está, en el transporte: con
  /// uno que entregaba, el registro salía y el aviso no tenía nada que
  /// anunciar.
  @override
  Future<DateTime> enviar(RegistroDeSesion registro) async =>
      throw Exception('sin conexión con el servidor');
}
