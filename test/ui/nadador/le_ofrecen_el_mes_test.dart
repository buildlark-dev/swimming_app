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

  testWidgets('y el reintento es de la app, no de ella', (tester) async {
    // El contrato de la feature 003: nunca un botón de reintentar en lo que una
    // nadadora lee, porque el reintento es trabajo de la app. Lo que esta
    // prueba fija es que entonces **la app lo haga de verdad**: quitar el
    // botón sin poner el reintento la dejaría encerrada en «no pudimos mirar».
    final repo = RepositorioDemostracionMemoria(
      estructuras: lasTres(),
      falla: true,
    );
    final estado = estadoDeElla(demostracion: repo);
    await montar(tester, estado, const ElegirElMes());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('no-se-pudo-leer-el-mes')), findsOneWidget);
    for (final clave in ['reintentar-el-mes', 'reintentar-catalogo']) {
      expect(find.byKey(Key(clave)), findsNothing);
    }

    // Vuelve a entrar —y ahora el servidor sí contesta—: la pantalla mira otra
    // vez por su cuenta, sin que ella toque nada.
    repo.falla = false;
    await volverAEntrar(tester, estado, const ElegirElMes());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('elige-tu-mes')), findsOneWidget);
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
