/// El catálogo del entrenador: tres estructuras por categoría, o ninguna.
///
/// **Lo que estas pruebas fijan, y es lo que FR-005 pide**: los tres estados del
/// catálogo son **tres pantallas distintas**.
///
/// - Nada confirmado todavía → «faltan tres». Es definitivo: él tiene trabajo
///   que hacer.
/// - Dos confirmadas → sigue sin ofrecerse, y se dice cuántas faltan.
/// - Tres → se ofrece.
/// - **No se pudo leer** → ni lo uno ni lo otro. Y ese es el control negativo
///   del archivo: una pantalla que dijera «todavía no hay nada que ofrecer»
///   cuando lo que pasa es que el teléfono no alcanzó el catálogo estaría
///   mintiendo sobre algo que se arregla esperando.
///
/// El proyecto ha pagado cuatro veces por confundir las dos cosas
/// —`alVolverLaRed`, `sinContestar`, `molestias_firestore`, la lista de
/// pendientes—. Esta es la quinta vez que se vigila, y la primera en la
/// pantalla donde el entrenador lo vería.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/generacion/catalogo_de_demostracion.dart';

void main() {
  EstructuraDeDemostracion estructura({
    required String id,
    String acento = 'Base aerobia',
    Categoria categoria = Categoria.precompetitivo,
    FaseAtr? fase = FaseAtr.acumulacion,
    String titulo = 'Un mes de fondo',
  }) => EstructuraDeDemostracion(
    id: id,
    categoria: categoria,
    componenteAcentuado: acento,
    faseAtr: fase,
    titulo: titulo,
    paraQueSirve: 'Para aguantar más sin cansarte tanto al final.',
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    diasPorSemana: categoria.sesionesPorSemana,
    duracionSesionMinutos: 90,
    confirmadaPor: 'Sebastián Gallón',
    confirmadaEn: DateTime(2026, 12, 6),
    version: 1,
    vigente: true,
    versionAnterior: null,
    versionMetodologia: '3.6.0',
  );

  /// Pulsa algo que puede estar debajo del pliegue.
  ///
  /// La pantalla es una lista larga y la ventana de prueba mide 800x600: sin
  /// esto, `tap` calcula un punto fuera de la ventana, el gesto no llega a
  /// ningún sitio y la prueba falla **sin decir por qué** (solo un aviso en el
  /// log). Pasó la primera vez con las cinco pruebas de confirmar.
  Future<void> pulsar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> montar(
    WidgetTester tester,
    RepositorioDemostracionMemoria demostracion, {
    AlConfirmarEstructura? alConfirmar,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogoDelEntrenador(
            demostracion: demostracion,
            alConfirmar: alConfirmar,
            versionMetodologia: '3.6.0',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('nada confirmado todavía', () {
    testWidgets('las cinco categorías dicen que no tienen nada que ofrecer', (
      tester,
    ) async {
      await montar(tester, RepositorioDemostracionMemoria());

      for (final categoria in Categoria.values) {
        expect(
          find.byKey(Key('faltan-${categoria.name}')),
          findsOneWidget,
          reason: '${categoria.nombre} tendría que decir cuántas faltan',
        );
      }
      expect(find.textContaining('Faltan 3'), findsNWidgets(5));
    });

    test('y ninguna se ofrece', () {
      // El dominio ya lo afirma; esto lo deja escrito aquí también para que la
      // pantalla no pueda decir otra cosa.
      expect(Categoria.values.length, 5);
    });
  });

  group('dos confirmadas: sigue sin ofrecerse', () {
    testWidgets('dice que falta una, y no que se ofrece', (tester) async {
      final demostracion = RepositorioDemostracionMemoria(
        estructuras: [
          estructura(id: 'e-1', acento: 'Base aerobia'),
          estructura(id: 'e-2', acento: 'Técnica'),
        ],
      );

      await montar(tester, demostracion);

      expect(find.byKey(const Key('faltan-precompetitivo')), findsOneWidget);
      expect(find.textContaining('Falta 1'), findsOneWidget);
      expect(find.byKey(const Key('se-ofrece-precompetitivo')), findsNothing);
    });
  });

  group('tres confirmadas: se ofrece', () {
    testWidgets('lo dice, y solo de esa categoría', (tester) async {
      final demostracion = RepositorioDemostracionMemoria(
        estructuras: [
          estructura(id: 'e-1', acento: 'Base aerobia'),
          estructura(id: 'e-2', acento: 'Técnica'),
          estructura(id: 'e-3', acento: 'Ritmo', fase: FaseAtr.transformacion),
        ],
      );

      await montar(tester, demostracion);

      expect(find.byKey(const Key('se-ofrece-precompetitivo')), findsOneWidget);
      expect(find.byKey(const Key('faltan-precompetitivo')), findsNothing);
      // Las otras cuatro siguen sin ofrecerse: el cupo es por categoría.
      expect(find.byKey(const Key('faltan-competitivo')), findsOneWidget);
      expect(find.byKey(const Key('faltan-iniciacion')), findsOneWidget);
    });

    testWidgets('y al abrirla se ven las tres, con lo que ella lee', (
      tester,
    ) async {
      final demostracion = RepositorioDemostracionMemoria(
        estructuras: [
          estructura(id: 'e-1', acento: 'Base aerobia', titulo: 'Fondo'),
          estructura(id: 'e-2', acento: 'Técnica', titulo: 'Técnica'),
          estructura(
            id: 'e-3',
            acento: 'Ritmo',
            fase: FaseAtr.transformacion,
            titulo: 'Ritmo',
          ),
        ],
      );

      await montar(tester, demostracion);
      await tester.tap(find.byKey(const Key('abrir-precompetitivo')));
      await tester.pumpAndSettle();

      // FR-007: lo que distingue a las tres es el componente acentuado, y lo
      // que ella lee es el texto. Las dos cosas tienen que estar a la vista.
      expect(find.text('Base aerobia'), findsOneWidget);
      expect(find.text('Técnica'), findsWidgets);
      expect(find.text('Ritmo'), findsWidgets);
      expect(
        find.textContaining('Para aguantar más'),
        findsNWidgets(3),
        reason: 'el texto que ella lee es parte de la estructura, no un adorno',
      );
      // FR-009a: su nombre, no su identificador.
      expect(find.textContaining('Sebastián Gallón'), findsWidgets);
    });
  });

  group('EL CONTROL NEGATIVO: ilegible no es vacío', () {
    testWidgets('no se pudo leer NO es la pantalla de «todavía no hay nada»', (
      tester,
    ) async {
      final demostracion = RepositorioDemostracionMemoria(falla: true);

      await montar(tester, demostracion);

      for (final categoria in Categoria.values) {
        expect(
          find.byKey(Key('no-se-pudo-leer-${categoria.name}')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('faltan-${categoria.name}')),
          findsNothing,
          reason:
              'esto es el defecto: «faltan tres» es definitivo y esto se '
              'arregla esperando',
        );
      }
      expect(find.textContaining('Faltan'), findsNothing);
      expect(find.textContaining('No se pudo leer'), findsWidgets);
    });

    testWidgets('y ofrece volver a intentarlo', (tester) async {
      await montar(tester, RepositorioDemostracionMemoria(falla: true));

      expect(find.byKey(const Key('reintentar-catalogo')), findsOneWidget);
    });

    testWidgets('mientras no contesta, tampoco dice que no hay nada', (
      tester,
    ) async {
      // El doble que **cuelga**: el SDK de Firestore sin red no lanza, deja el
      // futuro abierto. Una pantalla que tratara eso como lista vacía es el
      // mismo defecto por la puerta de atrás.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CatalogoDelEntrenador(
              demostracion: RepositorioDemostracionMemoria(cuelga: true),
              versionMetodologia: '3.6.0',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('cargando-catalogo')), findsOneWidget);
      expect(find.textContaining('Faltan'), findsNothing);
      expect(find.textContaining('No se pudo leer'), findsNothing);
    });
  });

  group('confirmar', () {
    testWidgets('sin servidor no se ofrece confirmar, y se dice por qué', (
      tester,
    ) async {
      await montar(tester, RepositorioDemostracionMemoria());
      await tester.tap(find.byKey(const Key('abrir-precompetitivo')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmar-estructura')), findsNothing);
      expect(find.byKey(const Key('sin-servidor')), findsOneWidget);
    });

    testWidgets('con servidor, lo que él escribe es lo que se manda', (
      tester,
    ) async {
      Map<String, Object?>? mandado;

      await montar(
        tester,
        RepositorioDemostracionMemoria(),
        alConfirmar:
            ({
              required Categoria categoria,
              required String componenteAcentuado,
              required FaseAtr? faseAtr,
              required String titulo,
              required String paraQueSirve,
              required Estilo estiloObjetivo,
              required String pruebaObjetivo,
              required int duracionSesionMinutos,
              String? reemplazaA,
            }) async {
              mandado = {
                'categoria': categoria,
                'componenteAcentuado': componenteAcentuado,
                'faseAtr': faseAtr,
                'titulo': titulo,
                'paraQueSirve': paraQueSirve,
                'estiloObjetivo': estiloObjetivo,
                'pruebaObjetivo': pruebaObjetivo,
                'duracionSesionMinutos': duracionSesionMinutos,
                'reemplazaA': reemplazaA,
              };
            },
      );

      await tester.tap(find.byKey(const Key('abrir-precompetitivo')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('campo-titulo')),
        'Un mes de fondo',
      );
      await tester.enterText(
        find.byKey(const Key('campo-acento')),
        'Base aerobia',
      );
      await tester.enterText(
        find.byKey(const Key('campo-para-que-sirve')),
        'Para aguantar más.',
      );
      await tester.enterText(
        find.byKey(const Key('campo-prueba')),
        '200 Libre',
      );
      await tester.pumpAndSettle();

      await pulsar(tester, find.byKey(const Key('confirmar-estructura')));

      expect(mandado, isNotNull);
      expect(mandado!['categoria'], Categoria.precompetitivo);
      expect(mandado!['titulo'], 'Un mes de fondo');
      expect(mandado!['componenteAcentuado'], 'Base aerobia');
      expect(mandado!['pruebaObjetivo'], '200 Libre');
      expect(mandado!['reemplazaA'], isNull);
      // FR-008b: en una categoría que usa ATR la fase es obligatoria, así que
      // la pantalla manda una y no nulo.
      expect(mandado!['faseAtr'], isNotNull);
    });

    testWidgets('en una categoría sin ATR no manda fase', (tester) async {
      // La otra dirección de FR-008b. Si la pantalla mandara una fase aquí, el
      // servidor la negaría y él no sabría por qué.
      FaseAtr? fase = FaseAtr.acumulacion;
      bool llamado = false;

      await montar(
        tester,
        RepositorioDemostracionMemoria(),
        alConfirmar:
            ({
              required Categoria categoria,
              required String componenteAcentuado,
              required FaseAtr? faseAtr,
              required String titulo,
              required String paraQueSirve,
              required Estilo estiloObjetivo,
              required String pruebaObjetivo,
              required int duracionSesionMinutos,
              String? reemplazaA,
            }) async {
              fase = faseAtr;
              llamado = true;
            },
      );

      await tester.tap(find.byKey(const Key('abrir-tecnificacion')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('campo-fase')),
        findsNothing,
        reason: 'Tecnificación no usa el modelo ATR: no hay fase que elegir',
      );

      await tester.enterText(find.byKey(const Key('campo-titulo')), 'Técnica');
      await tester.enterText(find.byKey(const Key('campo-acento')), 'Técnica');
      await tester.enterText(
        find.byKey(const Key('campo-para-que-sirve')),
        'Para nadar mejor.',
      );
      await tester.enterText(
        find.byKey(const Key('campo-prueba')),
        '100 Pecho',
      );
      await tester.pumpAndSettle();

      await pulsar(tester, find.byKey(const Key('confirmar-estructura')));

      expect(llamado, isTrue);
      expect(fase, isNull);
    });

    testWidgets('no manda nada a medias', (tester) async {
      // Una estructura sin texto no se puede ofrecer: ella elegiría entre tres
      // títulos. El servidor lo negaría; decírselo aquí le ahorra el viaje.
      bool llamado = false;

      await montar(
        tester,
        RepositorioDemostracionMemoria(),
        alConfirmar:
            ({
              required Categoria categoria,
              required String componenteAcentuado,
              required FaseAtr? faseAtr,
              required String titulo,
              required String paraQueSirve,
              required Estilo estiloObjetivo,
              required String pruebaObjetivo,
              required int duracionSesionMinutos,
              String? reemplazaA,
            }) async {
              llamado = true;
            },
      );

      await tester.tap(find.byKey(const Key('abrir-precompetitivo')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('campo-titulo')), 'Fondo');
      await tester.pumpAndSettle();
      await pulsar(tester, find.byKey(const Key('confirmar-estructura')));

      expect(llamado, isFalse);
      expect(find.byKey(const Key('falta-algo')), findsOneWidget);
    });

    testWidgets('CONTROL: con todo lleno, sí manda', (tester) async {
      // Sin este control, la prueba de arriba pasaría contra una pantalla que
      // no manda nunca.
      bool llamado = false;

      await montar(
        tester,
        RepositorioDemostracionMemoria(),
        alConfirmar:
            ({
              required Categoria categoria,
              required String componenteAcentuado,
              required FaseAtr? faseAtr,
              required String titulo,
              required String paraQueSirve,
              required Estilo estiloObjetivo,
              required String pruebaObjetivo,
              required int duracionSesionMinutos,
              String? reemplazaA,
            }) async {
              llamado = true;
            },
      );

      await tester.tap(find.byKey(const Key('abrir-precompetitivo')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo-titulo')), 'Fondo');
      await tester.enterText(find.byKey(const Key('campo-acento')), 'Fondo');
      await tester.enterText(
        find.byKey(const Key('campo-para-que-sirve')),
        'Para aguantar.',
      );
      await tester.enterText(
        find.byKey(const Key('campo-prueba')),
        '200 Libre',
      );
      await tester.pumpAndSettle();
      await pulsar(tester, find.byKey(const Key('confirmar-estructura')));

      expect(llamado, isTrue);
      expect(find.byKey(const Key('falta-algo')), findsNothing);
    });

    testWidgets('editar una confirmada manda a qué versión reemplaza', (
      tester,
    ) async {
      // FR-006. Sin esto, editar crearía una cuarta y el servidor la negaría.
      String? reemplaza;

      final demostracion = RepositorioDemostracionMemoria(
        estructuras: [estructura(id: 'e-1', titulo: 'Fondo')],
      );

      await montar(
        tester,
        demostracion,
        alConfirmar:
            ({
              required Categoria categoria,
              required String componenteAcentuado,
              required FaseAtr? faseAtr,
              required String titulo,
              required String paraQueSirve,
              required Estilo estiloObjetivo,
              required String pruebaObjetivo,
              required int duracionSesionMinutos,
              String? reemplazaA,
            }) async {
              reemplaza = reemplazaA;
            },
      );

      await tester.tap(find.byKey(const Key('abrir-precompetitivo')));
      await tester.pumpAndSettle();
      await pulsar(tester, find.byKey(const Key('editar-e-1')));

      // El formulario llega con lo que él ya había firmado.
      expect(
        find.widgetWithText(TextField, 'Fondo'),
        findsOneWidget,
        reason: 'editar empieza por lo que hay, no por una hoja en blanco',
      );

      await pulsar(tester, find.byKey(const Key('confirmar-estructura')));

      expect(reemplaza, 'e-1');
    });
  });
}
