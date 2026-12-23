/// Lo que cuesta, entero y de un solo sitio (feature 020, US1).
///
/// Las cifras que se esperan **salen de la fuente única de verdad**, nunca
/// escritas aquí. Esa es la mitad de SC-002: el día que el entrenador cambie
/// un precio, esta prueba espera el precio nuevo sola, y si la pantalla lo
/// llevara escrito a mano se caería. La otra mitad la pone
/// `las_cifras_viven_en_un_sitio_test.dart`, que lee `lib/` y falla si una
/// cifra aparece copiada.
///
/// Todo texto de dinero o de cuota se compara **carácter a carácter** y no con
/// `findsOneWidget`: Flutter recorta en silencio —por eso el control 10 de la
/// 027 no disparó— y un precio recortado es un precio que la app dio mal.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_niveles.dart';

import '../analisis/ayuda_analisis.dart';

Future<void> montarNiveles(
  WidgetTester tester, {
  CicloDeCobro ciclo = CicloDeCobro.mensual,
  int? plazasOcupadas,
  void Function(ClaveDeNivel, CicloDeCobro)? alSuscribirse,
}) async {
  conPantallaAlta(tester);
  // La pantalla entera, con su propio desplazamiento. Montarla dentro de un
  // `ListView` de la prueba la probaría en un sitio donde no vive, y fue justo
  // lo que escondió que no desplazaba: el banco de pantallas la montó como
  // pantalla y desbordó 68 píxeles.
  await tester.pumpWidget(
    MaterialApp(
      home: PantallaNiveles(
        ciclo: ciclo,
        plazasOcupadas: plazasOcupadas,
        alSuscribirse: alSuscribirse,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// El texto de un control, buscado **por clave** y nunca por su contenido.
String textoDe(WidgetTester tester, String clave) {
  final encontrado = find.byKey(Key(clave));
  expect(
    encontrado,
    findsOneWidget,
    reason: 'no existe el control «$clave»: no hay nada que comparar',
  );
  return tester.widget<Text>(encontrado).data!;
}

void main() {
  testWidgets('cada nivel enseña su precio, carácter a carácter', (
    tester,
  ) async {
    await montarNiveles(tester);

    // Primero que exista lo que se va a mirar (lección de la 017).
    expect(find.byKey(const Key('niveles')), findsOneWidget);

    expect(textoDe(tester, 'precio-gratis'), 'Gratis');
    expect(
      textoDe(tester, 'precio-basico'),
      '${pesos(niveles[ClaveDeNivel.basico]!.precioAlMes)} al mes',
    );
    expect(
      textoDe(tester, 'precio-premium'),
      '${pesos(niveles[ClaveDeNivel.premium]!.precioAlMes)} al mes',
    );
  });

  testWidgets('y el precio al año es el del año, no doce veces el del mes', (
    tester,
  ) async {
    // **Lo que se cobra no es lo que se mide.** Que el anual cueste diez meses
    // y no doce es una decisión del entrenador, y una pantalla que multiplicara
    // el mensual se la comería sin que nada fallara.
    await montarNiveles(tester, ciclo: CicloDeCobro.anual);

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    final basico = niveles[ClaveDeNivel.basico]!;
    expect(
      textoDe(tester, 'precio-basico'),
      '${pesos(basico.precioAlAno)} al año',
    );
    expect(basico.precioAlAno, lessThan(basico.precioAlMes * 12));
  });

  testWidgets('la cuota de vídeo de cada nivel, con su número', (tester) async {
    await montarNiveles(tester);

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    expect(textoDe(tester, 'cuota-de-video-gratis'), 'Sin vídeos de análisis');
    expect(
      textoDe(tester, 'cuota-de-video-basico'),
      '${niveles[ClaveDeNivel.basico]!.videosAlMes} vídeo de análisis al mes',
    );
    expect(
      textoDe(tester, 'cuota-de-video-premium'),
      '${niveles[ClaveDeNivel.premium]!.videosAlMes} vídeos de análisis '
      'al mes',
    );
  });

  testWidgets('que las cuotas no se acumulan, antes de cobrar', (tester) async {
    await montarNiveles(tester);

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    // Y no se pide ni un dato de pago en la misma pantalla, así que esto se
    // lee **antes** de cualquier cobro y no en unos términos que se aceptan.
    expect(textoDe(tester, 'no-se-acumula'), contains('no se acumulan'));
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('no se pide un solo dato de pago aquí', (tester) async {
    // FR-005. Enseñar el precio y pedir la tarjeta son dos momentos; juntarlos
    // es la forma más barata de que alguien pague sin leer qué compra.
    await montarNiveles(tester, alSuscribirse: (_, _) {});

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(TextFormField), findsNothing);

    for (final texto in tester.widgetList<Text>(find.byType(Text))) {
      final frase = (texto.data ?? '').toLowerCase();
      for (final palabra in ['tarjeta', 'cvv', 'cvc', 'titular', 'caducidad']) {
        expect(
          frase,
          isNot(contains(palabra)),
          reason: 'la pantalla de niveles pide «$palabra»',
        );
      }
    }
  });

  testWidgets('el cupo que se enseña es el que hay', (tester) async {
    final plazas = niveles[ClaveDeNivel.premium]!.plazas!;
    await montarNiveles(tester, plazasOcupadas: plazas - 7);

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    expect(textoDe(tester, 'plazas-de-premium'), 'Quedan 7 plazas de $plazas.');
    expect(find.byKey(const Key('cupo-lleno-premium')), findsNothing);
  });

  testWidgets('y cuando no queda ninguna, se dice', (tester) async {
    final plazas = niveles[ClaveDeNivel.premium]!.plazas!;
    await montarNiveles(tester, plazasOcupadas: plazas, alSuscribirse: (_, _) {});

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    expect(find.byKey(const Key('cupo-lleno-premium')), findsOneWidget);
    expect(find.byKey(const Key('plazas-de-premium')), findsNothing);

    // **Lo que importa del cupo lleno**: Premium no se puede pedir y Básico
    // sigue pudiéndose. Un cupo que apagara las dos ventas le costaría al
    // entrenador el nivel que sí puede entregar.
    expect(estaApagado(tester, 'suscribirse-premium'), isTrue);
    expect(estaApagado(tester, 'suscribirse-basico'), isFalse);
  });

  testWidgets('sin saber cuántas plazas hay, no se promete ni se niega', (
    tester,
  ) async {
    // Nulo no es cero. Sin servidor nadie contó, y decir «quedan 50» sin
    // haberlo mirado sería inventarse el dato en la dirección que más vende.
    await montarNiveles(tester, plazasOcupadas: null, alSuscribirse: (_, _) {});

    expect(find.byKey(const Key('niveles')), findsOneWidget);
    expect(find.byKey(const Key('cupo-lleno-premium')), findsNothing);
    expect(find.byKey(const Key('plazas-de-premium')), findsNothing);
    expect(estaApagado(tester, 'suscribirse-premium'), isFalse);
  });

  testWidgets('a él se le dice cuántas plazas le quedan libres', (tester) async {
    conPantallaAlta(tester);
    final plazas = niveles[ClaveDeNivel.premium]!.plazas!;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PlazasLibres(plazasOcupadas: 11)),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      textoDe(tester, 'plazas-libres'),
      'Quedan ${plazas - 11} de $plazas plazas de Premium.',
    );
  });

  test('la pantalla no lleva ninguna cifra escrita a mano', () {
    // SC-008 por el lado del código: si la fuente única desapareciera, no
    // quedaría ninguna cifra en pie en la pantalla.
    //
    // **Lo que esta afirmación no alcanza, dicho aquí**: una cuota de un solo
    // dígito escrita a mano —un «1 vídeo» puesto a pelo— pasaría, porque los
    // dígitos sueltos se usan para concordar el plural y buscarlos casaría con
    // eso. Lo que sí caza es todo precio, todo cupo y toda cuota de dos cifras
    // para arriba. La parte que falta la cubren las pruebas de arriba, que
    // comparan el texto contra la fuente.
    final codigo = File('lib/ui/suscripcion/pantalla_niveles.dart')
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .where((l) => !l.trimLeft().startsWith('///'))
        .join('\n');

    expect(
      codigo,
      isNot(matches(RegExp(r'[0-9]{2,}'))),
      reason: 'hay una cifra de dos o más dígitos escrita en la pantalla',
    );
  });
}

/// Si un botón está apagado, mirado **por clave y por tipo**, nunca por su
/// texto (lección de la fase 10 de la 023).
bool estaApagado(WidgetTester tester, String clave) {
  final boton = find.byKey(Key(clave));
  expect(boton, findsOneWidget, reason: 'no hay botón en «$clave»');
  return tester.widget<ButtonStyleButton>(boton).onPressed == null;
}
