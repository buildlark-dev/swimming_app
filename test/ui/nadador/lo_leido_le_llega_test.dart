/// Lo que el HUB lee **después** de construir su estado tiene que llegarle.
///
/// **Esta prueba existe por un defecto que la suite entera no veía**, y conviene
/// decir por qué no lo veía: todas las pruebas de la 021 y la 022 construyen
/// `CalendarioDeCitas` —o `EstadoNadador`— **con las horas ya dentro**. Contra
/// un estado nacido lleno, un estado que no sabe llenarse pasa en verde.
///
/// El recorrido del 2026-12-24 lo encontró a mano. El HUB construye el estado
/// de ella una sola vez (`late final`) y arranca las lecturas en su
/// `initState`, que terminan después; con los campos finales, lo leído se
/// quedaba fuera. La consola decía `horas recibidas = 2` y la pantalla decía
/// «Todavía no hay horas abiertas», **a la vez**.
///
/// Así que aquí **no se construye el estado con las horas puestas**: se
/// construye vacío, como nace de verdad, y llegan después. Esa es la diferencia
/// entre esta prueba y las que ya había, y es toda la diferencia.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/dominio/sincronizacion/despertador.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/pantalla_sesion_del_dia.dart';
import 'package:provider/provider.dart';

import '../../dominio/sincronizacion/dobles_de_sincronizacion.dart';

void main() {
  const ella = Nadador(
    id: 'n-ana',
    nombre: 'Ana María Restrepo',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
  );

  Sincronizador quieto() => Sincronizador(
    registros: RegistrosDeMentiraLocales(),
    bandeja: BandejaDeMentira(),
    red: RedDeMentira(),
    transporte: TransporteMudo(),
    despertador: const DespertadorQuieto(),
  );

  final ahora = DateTime(2026, 12, 24, 10);

  HoraAbierta unaHora() => HoraAbierta(
    id: 'h-libre',
    empiezaEn: ahora.add(const Duration(days: 4)),
    lugar: piscinaDeSiempre,
    centavosCotizados: sueloDeLaSesionPresencial + 15000,
  );

  /// El estado **como nace de verdad**: vacío, y con la vía de pedir abierta.
  EstadoNadador estadoReciennacido() {
    final estado = EstadoNadador(
      sincronizador: quieto(),
      reloj: () => ahora,
      alPedirLaHora: (_, _) {},
    );
    estado.abrirComo(ella);
    return estado;
  }

  Future<void> montar(WidgetTester tester, EstadoNadador estado) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<EstadoNadador>.value(
          value: estado,
          child: const PantallaSesionDelDia(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('lo que llega después de construir el estado, le llega a ella', () {
    testWidgets('una hora leída después aparece, y el vacío desaparece', (
      tester,
    ) async {
      final estado = estadoReciennacido();
      await montar(tester, estado);

      // Primero se afirma que existe lo que se va a mirar (017): nace vacío.
      expect(
        find.byKey(const Key('sin-horas-abiertas')),
        findsOneWidget,
        reason: 'el estado nace sin horas, así que la pantalla tiene que '
            'decirlo antes de que llegue nada',
      );
      expect(find.byKey(const Key('hora-libre-h-libre')), findsNothing);

      // Y ahora llega la lectura, **como llega en la app**: después.
      estado.loDeLasReservas(horas: [unaHora()], noSePudoLeerLasHoras: false);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hora-libre-h-libre')),
        findsOneWidget,
        reason: 'ESTE es el defecto que el recorrido encontró: el HUB recibía '
            'las horas y la pantalla seguía diciendo que no había ninguna',
      );
      expect(
        find.byKey(const Key('sin-horas-abiertas')),
        findsNothing,
        reason: 'con una hora a la vista, seguir diciendo que no hay ninguna '
            'miente en la cara de quien la está viendo',
      );
    });

    testWidgets('y el estado avisa, que es lo que repinta', (tester) async {
      final estado = estadoReciennacido();
      var avisos = 0;
      estado.addListener(() => avisos++);

      estado.loDeLasReservas(horas: [unaHora()]);

      expect(
        avisos,
        greaterThan(0),
        reason: 'sin aviso, el dato entra en el objeto y nadie repinta: '
            'sería el mismo defecto con otra cara',
      );
      expect(estado.horasAbiertas, hasLength(1));
    });

    testWidgets('poner las horas no borra lo que no se nombró', (tester) async {
      final estado = estadoReciennacido();
      estado.loDeLasReservas(horas: [unaHora()]);
      estado.loDeLasReservas(noSePudoLeerLasHoras: false);

      expect(
        estado.horasAbiertas,
        hasLength(1),
        reason: 'cada cargador llama con lo suyo; si un argumento omitido '
            'borrara el campo, leer las plazas se llevaría las horas',
      );
    });
  });

  group('un fallo al leer NO es «no hay horas»', () {
    testWidgets('se dice que no se pudo leer, y no que no hay', (tester) async {
      final estado = estadoReciennacido();
      await montar(tester, estado);

      estado.loDeLasReservas(noSePudoLeerLasHoras: true);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('no-se-pudieron-leer-las-horas')),
        findsOneWidget,
        reason: 'un fallo de lectura tiene que decirse como lo que es',
      );
      expect(
        find.byKey(const Key('sin-horas-abiertas')),
        findsNothing,
        reason: 'afirmar que el entrenador no ha abierto ninguna, cuando no se '
            'pudo ni preguntar, es inventarse la respuesta: es el mismo '
            'defecto que tenía el enlace del acudiente',
      );
    });

    testWidgets('y cuando la lectura vuelve, se deja de decir', (tester) async {
      final estado = estadoReciennacido();
      await montar(tester, estado);

      estado.loDeLasReservas(noSePudoLeerLasHoras: true);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('no-se-pudieron-leer-las-horas')),
        findsOneWidget,
      );

      estado.loDeLasReservas(horas: [unaHora()], noSePudoLeerLasHoras: false);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('no-se-pudieron-leer-las-horas')),
        findsNothing,
        reason: 'un aviso de fallo que no se va es una alarma rota',
      );
      expect(find.byKey(const Key('hora-libre-h-libre')), findsOneWidget);
    });
  });

  _elHubLoBaja();
}

/// **El otro extremo: que el HUB llame.**
///
/// Las pruebas de arriba miden el estado. Si el HUB dejara de bajarle lo que
/// lee, todas seguirían en verde y el defecto volvería entero — que es
/// exactamente cómo llegó la primera vez. Así que esto recorre la fuente.
///
/// Se lee el archivo **dentro** de la prueba (`expect` fuera de un test lanza
/// `OutsideTestException`) y se quitan antes las líneas de comentario, porque
/// una afirmación sobre la fuente que no las excluye acaba midiendo su propia
/// prosa: lo pagó la 021.
void _elHubLoBaja() {
  group('el HUB baja al estado de ella lo que acaba de leer', () {
    late List<String> lineas;

    setUp(() {
      lineas = File('lib/ui/hub/hub.dart')
          .readAsStringSync()
          .split('\n')
          .where((l) {
            final s = l.trimLeft();
            return !s.startsWith('//') && !s.startsWith('///') &&
                !s.startsWith('*');
          })
          .toList();
    });

    test('hay un solo sitio que lo baja, y usa el método que avisa', () {
      final fuente = lineas.join('\n');
      expect(
        fuente,
        contains('void _ponerAlDiaLoDeElla('),
        reason: 'sin un sitio único, cada cargador pone al día lo suyo y se '
            'olvida de lo demás: ese olvido ES el defecto',
      );
      expect(
        fuente,
        contains('_nadador.loDeLasReservas('),
        reason: 'bajarlo sin pasar por el método que avisa deja el dato '
            'dentro del objeto sin que nadie repinte',
      );
    });

    test('los DOS cargadores lo llaman, no solo uno', () {
      for (final cargador in const ['_cargarLasHoras', '_cargarLasPlazas']) {
        final desde = lineas.indexWhere(
          (l) => l.contains('Future<void> $cargador() async {'),
        );
        expect(desde, isNot(-1), reason: 'no se halla «$cargador»');

        // Hasta el siguiente método del mismo nivel.
        var hasta = lineas.length;
        for (var n = desde + 1; n < lineas.length; n++) {
          if (lineas[n].startsWith('  Future<') ||
              lineas[n].startsWith('  void ')) {
            hasta = n;
            break;
          }
        }

        expect(
          lineas.sublist(desde, hasta).join('\n'),
          contains('_ponerAlDiaLoDeElla('),
          reason: 'el cargador «$cargador» lee y no se lo baja a ella: es el '
              'defecto del recorrido del 2026-12-24, que llegó justo así',
        );
      }
    });

    test('y el de las horas distingue el fallo del vacío', () {
      final desde = lineas.indexWhere(
        (l) => l.contains('Future<void> _cargarLasHoras() async {'),
      );
      expect(desde, isNot(-1));
      var hasta = lineas.length;
      for (var n = desde + 1; n < lineas.length; n++) {
        if (lineas[n].startsWith('  Future<') ||
            lineas[n].startsWith('  void ')) {
          hasta = n;
          break;
        }
      }
      final cuerpo = lineas.sublist(desde, hasta).join('\n');

      expect(
        cuerpo,
        contains('noSePudoLeerLasHoras: true'),
        reason: 'si el catch no lo marca, un fallo de lectura se le vuelve a '
            'enseñar a la familia como «no hay horas abiertas»',
      );
      expect(
        cuerpo,
        contains('noSePudoLeerLasHoras: false'),
        reason: 'y si el éxito no lo desmarca, el aviso de fallo se queda '
            'puesto para siempre: una alarma rota',
      );
    });
  });
}
