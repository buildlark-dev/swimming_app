/// Le ofrecen el mes, y puede saber qué es cada cosa antes de elegir.
///
/// **FR-018 a FR-020, y FR-025 como control.** Esta es la pantalla que la
/// feature existe para poner: hasta hoy, a una desconocida que abría la app se
/// le decía «todavía no te has unido a ningún entrenador» y ahí se acababa el
/// producto. La frase era cierta y el camino no llevaba a ninguna parte.
///
/// Las tres cosas que esta prueba vigila, y las tres son promesas que se pueden
/// romper sin que nada falle:
///
/// 1. **Las tres se distinguen desde la lista.** Si hay que abrir una para
///    saber qué es, elegir entre tres no es elegir: es tres veces apostar.
/// 2. **La duración y el final se dicen antes**, no después de elegir. Un mes
///    que se acaba sin haberlo dicho es la escasez que el principio VI prohíbe.
/// 3. **Quien ya pertenece a una comunidad no ve nada de esto.** Su entrenador
///    le va a dar un plan hecho para ella, y ofrecerle una demostración sería
///    ofrecerle menos.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  RepositorioDemostracionMemoria conLasTres() =>
      RepositorioDemostracionMemoria(estructuras: lasTres());

  testWidgets('con tres confirmadas, se le ofrece el mes', (tester) async {
    final estado = estadoDeElla(demostracion: conLasTres());
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('elige-tu-mes')), findsOneWidget);
  });

  testWidgets('las tres se distinguen sin abrir ninguna', (tester) async {
    // FR-019. Título, acento y para qué sirve, **de las tres a la vez**.
    final estado = estadoDeElla(demostracion: conLasTres());
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    for (final acento in ['Base aerobia', 'Técnica', 'Umbral']) {
      expect(
        find.textContaining(acento, findRichText: true),
        findsWidgets,
        reason: '«$acento» no se lee en la lista, así que no distingue nada',
      );
      expect(
        find.textContaining('Para trabajar sobre todo $acento'),
        findsOneWidget,
        reason: 'FR-007: el texto que él escribió para ella',
      );
    }

    expect(find.byKey(const Key('elegir-e-1')), findsOneWidget);
    expect(find.byKey(const Key('elegir-e-2')), findsOneWidget);
    expect(find.byKey(const Key('elegir-e-3')), findsOneWidget);
  });

  testWidgets('la duración y el final se dicen antes de elegir', (
    tester,
  ) async {
    // FR-020. Y se comprueba **en la misma pantalla en la que todavía no ha
    // elegido**: decirlo después sería decirlo cuando ya no sirve.
    final estado = estadoDeElla(demostracion: conLasTres());
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('lo-que-dura-y-como-acaba')), findsOneWidget);

    final texto = tester
        .widget<Text>(find.byKey(const Key('lo-que-dura-y-como-acaba')))
        .data!;
    expect(
      texto,
      contains('$diasDeUnMesDeDemostracion'),
      reason: 'cuánto dura, con su número',
    );
    expect(
      texto.toLowerCase(),
      contains('podrás seguir viendo'),
      reason: 'qué pasa al acabar: queda en solo lectura, no desaparece',
    );
  });

  testWidgets('y lleva su nombre', (tester) async {
    // FR-009a. El mes es su diseño, regalado a propósito: el escaparate no es
    // anónimo.
    final estado = estadoDeElla(demostracion: conLasTres());
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.textContaining('Sebastián Gallón'), findsWidgets);
  });

  testWidgets('dice que es para su categoría y no para ella', (tester) async {
    // FR-013 y SC-006. La frase que hace honesto todo lo demás.
    final estado = estadoDeElla(demostracion: conLasTres());
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('es-para-tu-categoria')), findsOneWidget);
    final texto = tester
        .widget<Text>(find.byKey(const Key('es-para-tu-categoria')))
        .data!;
    expect(texto, contains('Precompetitivo'));
    expect(texto.toLowerCase(), contains('no está hecho para ti'));
  });

  testWidgets('mientras busca, no dice que no haya nada', (tester) async {
    // El defecto de la feature 011, en esta pantalla: «todavía no sé» no es
    // «no hay». Nadie ha mirado todavía, así que no se afirma nada.
    // El doble **cuelga**, que es lo que hace Firestore sin red: no lanza,
    // deja el Future abierto. Con un doble que contesta no habría «mientras»
    // que comprobar: la pantalla pide el catálogo al entrar y la respuesta
    // llega en el mismo turno.
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(
        estructuras: lasTres(),
        cuelga: true,
      ),
    );
    await montar(tester, estado, const ElegirElMes());

    expect(find.byKey(const Key('buscando-el-mes')), findsOneWidget);
    expect(find.byKey(const Key('sin-mes-para-tu-categoria')), findsNothing);
    expect(find.byKey(const Key('elige-tu-mes')), findsNothing);

    // Se deja vencer el plazo: la lectura que cuelga tiene uno, y sin esto la
    // prueba acabaría con un temporizador suyo pendiente.
    await tester.pump(loQueSeEsperaAlElegir + const Duration(seconds: 1));
  });

  testWidgets('sin catálogo para su categoría, se le dice en palabras', (
    tester,
  ) async {
    // FR-004: ni un selector corto ni uno vacío.
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(
        estructuras: [estructuraOfrecida(id: 'e-1')],
      ),
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sin-mes-para-tu-categoria')), findsOneWidget);
    expect(find.byKey(const Key('elegir-e-1')), findsNothing);
    expect(
      find.byKey(const Key('no-se-pudo-leer-el-mes')),
      findsNothing,
      reason:
          'FR-005: esto no es un fallo de lectura y no se dice como si lo '
          'fuera',
    );
  });

  testWidgets('y si no se pudo leer, eso es otra pantalla', (tester) async {
    // FR-005 y SC-008. El defecto que este proyecto ya pagó cuatro veces.
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(
        estructuras: lasTres(),
        falla: true,
      ),
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('no-se-pudo-leer-el-mes')), findsOneWidget);
    expect(find.byKey(const Key('sin-mes-para-tu-categoria')), findsNothing);
  });

  group('la piscina es una sola, y el HUB monta tres pantallas', () {
    // **FR-015, y el defecto que la revisión encontró.** El HUB mantiene los
    // cinco destinos vivos en un `IndexedStack`, así que las tres pantallas que
    // ofrecen el mes están montadas a la vez. Con la longitud de la piscina en
    // el estado del widget había tres copias: marcar «50 metros» en una y
    // elegir en otra componía su mes a 25 **sin decir nada**.
    //
    // Y no hay segunda oportunidad: el mes es inmutable y uno por cuenta. La
    // piscina es el único campo de su perfil que puede variar el plan.

    testWidgets('marcarla en una instancia la marca en las tres', (
      tester,
    ) async {
      final estado = estadoDeElla(demostracion: conLasTres());
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      await pulsar(tester, find.byKey(const Key('piscina-del-mes-50')));

      expect(estado.laPiscina, 50);

      // Otra instancia, como la de otra pestaña del HUB: la ve marcada.
      await volverAEntrar(tester, estado, const ElegirElMes());
      final chip = tester.widget<ChoiceChip>(
        find.byKey(const Key('piscina-del-mes-50')),
      );
      expect(chip.selected, isTrue);
    });

    testWidgets('y el mes se compone con la que marcó', (tester) async {
      final repo = conLasTres();
      final estado = estadoDeElla(demostracion: repo);
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      await pulsar(tester, find.byKey(const Key('piscina-del-mes-50')));
      await pulsar(tester, find.byKey(const Key('elegir-e-1')));

      expect(repo.guardados['n-ana']!.longitudPiscina, 50);
      expect(repo.guardados['n-ana']!.plan.longitudPiscina, 50);
    });

    testWidgets('CONTROL: sin tocar nada, son 25', (tester) async {
      // Lo que su pantalla trae marcado, igual que la de pedir un plan. Sin
      // este control, la prueba de arriba pasaría contra un 50 por omisión.
      final repo = conLasTres();
      final estado = estadoDeElla(demostracion: repo);
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      await pulsar(tester, find.byKey(const Key('elegir-e-1')));

      expect(repo.guardados['n-ana']!.longitudPiscina, 25);
    });
  });

  group('el reintento es de la app, no de ella', () {
    // El contrato de la feature 003: nunca un botón de reintentar en lo que una
    // nadadora lee, porque el reintento es trabajo de la app.
    //
    // **La primera versión quitó el botón y no puso el reintento**, y la
    // revisión lo encontró: el primer intento vivía en el `initState` de la
    // pantalla, el HUB mantiene los destinos vivos en un `IndexedStack`, y por
    // tanto ese `initState` corría una vez por sesión y nunca más. Una lectura
    // fallida la dejaba encerrada en «no pudimos mirar» —con un texto que le
    // prometía que la app lo miraría otra vez— hasta que matara la app.
    //
    // Ahora el primer intento lo hace `hub.dart` al abrir su perfil y el
    // reintento vive en `sincronizar`, que corre al cargar y cada vez que ella
    // anota algo.

    testWidgets('sin botón de reintentar, en ningún estado', (tester) async {
      final repo = RepositorioDemostracionMemoria(
        estructuras: lasTres(),
        falla: true,
      );
      final estado = estadoDeElla(demostracion: repo);
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('no-se-pudo-leer-el-mes')), findsOneWidget);
      for (final clave in ['reintentar-el-mes', 'reintentar-catalogo']) {
        expect(find.byKey(Key(clave)), findsNothing);
      }
    });

    testWidgets('y la pantalla no lee nada por su cuenta', (tester) async {
      // **El cerrojo del defecto.** Montarla no dispara ninguna lectura: si
      // volviera a hacerlo, volvería a haber tres instancias leyendo y un
      // reintento que depende de un remontaje que el `IndexedStack` no hace.
      final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
      final estado = estadoDeElla(demostracion: repo);

      await montar(tester, estado, const ElegirElMes());
      await tester.pumpAndSettle();

      expect(estado.catalogoDelMes, isNull);
      expect(find.byKey(const Key('buscando-el-mes')), findsOneWidget);
    });

    testWidgets('lo que falló se vuelve a mirar al sincronizar', (
      tester,
    ) async {
      final repo = RepositorioDemostracionMemoria(
        estructuras: lasTres(),
        falla: true,
      );
      final estado = estadoDeElla(demostracion: repo);
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('no-se-pudo-leer-el-mes')), findsOneWidget);

      // Y ahora el servidor sí contesta. Ella no toca nada.
      repo.falla = false;
      await estado.sincronizar();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('elige-tu-mes')), findsOneWidget);
    });

    testWidgets('pero lo que ya contestó no se vuelve a preguntar', (
      tester,
    ) async {
      // Sin esto, el reintento sería una consulta en cada sincronización, que
      // es el bucle apretado que el contrato de la 003 prohíbe por su nombre.
      final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
      final estado = estadoDeElla(demostracion: repo);
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(estado.catalogoDelMes, isA<HayTres>());

      // Se retira una estructura: si volviera a mirar, el catálogo cambiaría.
      repo.retirar('e-1');
      await estado.sincronizar();
      await tester.pumpAndSettle();

      expect(
        estado.catalogoDelMes,
        isA<HayTres>(),
        reason: 'ya había respuesta buena: no hay nada que reintentar',
      );
    });

    testWidgets('y con mes ya leído, tampoco', (tester) async {
      final repo = RepositorioDemostracionMemoria(estructuras: lasTres());
      final estado = estadoDeElla(demostracion: repo);
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();
      await estado.elegirElMes(lasTres()[0]);

      // Si el servidor se cayera después, su mes no se pierde de la pantalla.
      repo.falla = true;
      await estado.sincronizar();
      await tester.pumpAndSettle();

      expect(estado.miMes, isNotNull);
      expect(find.byKey(const Key('ya-es-tuyo')), findsOneWidget);
    });
  });

  group('EL CONTROL: quien ya tiene entrenador no ve nada de esto', () {
    testWidgets('pertenece a una comunidad: no se le ofrece', (tester) async {
      // FR-025. Sin este control, las pruebas de arriba comprobarían una
      // pantalla que se le enseña a todo el mundo.
      final estado = estadoDeElla(
        demostracion: conLasTres(),
        donde: Pertenece(
          Membresia(
            nadadorId: 'n-ana',
            comunidadId: 'c-1',
            desde: DateTime(2026, 11, 1),
          ),
        ),
      );
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('elige-tu-mes')), findsNothing);
      expect(find.byKey(const Key('elegir-e-1')), findsNothing);
    });

    testWidgets('y esperando que la acepten, tampoco', (tester) async {
      // Ya pidió: lo que viene es un plan hecho para ella. Ofrecerle una
      // demostración ahora sería ofrecerle menos de lo que ya está esperando.
      final estado = estadoDeElla(
        demostracion: conLasTres(),
        donde: const Esperando('c-1'),
      );
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('elige-tu-mes')), findsNothing);
    });

    testWidgets('pero a quien le dijeron que no, sí', (tester) async {
      // **No estaba en la lista de tareas, que solo nombra `NoHaPedido`.**
      //
      // FR-018 dice «quien no pertenece a ninguna comunidad», y ella no
      // pertenece a ninguna: pidió y le dijeron que no. Dejarla fuera la
      // devolvería al callejón sin salida que esta feature existe para quitar,
      // con el agravante de que a ella ya le dijeron que no una vez.
      final estado = estadoDeElla(
        demostracion: conLasTres(),
        donde: const LeDijeronQueNo('c-1'),
      );
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('elige-tu-mes')), findsOneWidget);
    });

    testWidgets('ni a quien acaban de sacar de una comunidad', (tester) async {
      // La casilla contraria, y también deliberada: ella ya tuvo un plan de
      // verdad, hecho para ella. Lo que le toca leer es que ya no está en la
      // comunidad y desde cuándo (FR-026), no una oferta de prueba.
      final estado = estadoDeElla(
        demostracion: conLasTres(),
        quien: Nadador(
          id: 'n-ana',
          nombre: 'Ana María Restrepo',
          categoria: Categoria.precompetitivo,
          pertenenciaTerminadaEn: DateTime(2026, 12, 1),
        ),
      );
      await montar(tester, estado, const ElegirElMes());
      await estado.mirarElMesDeDemostracion();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('elige-tu-mes')), findsNothing);
    });
  });
}
