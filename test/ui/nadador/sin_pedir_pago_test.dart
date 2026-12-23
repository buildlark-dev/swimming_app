/// En todo el recorrido de la demostración no se le pide un solo dato de pago.
///
/// **FR-022 y SC-005, y la razón por la que esta prueba se escribe hoy y no
/// con la feature 015.** Ahora mismo es trivialmente cierta: no hay cobro en el
/// código. Lo que la hace valer es que **tiene que seguir pasando cuando lo
/// haya**: el día que existan precios, niveles y cupos, alguien va a tener que
/// decidir dónde se piden, y esta prueba es la que dice que no es aquí.
///
/// Se recorre la pantalla entera en sus cuatro estados y se busca por dos
/// caminos: los campos de texto que podrían pedir un número, y las palabras del
/// dinero en cualquier texto visible. Lo segundo es lo que atrapa una frase
/// como «prueba gratis y luego suscríbete», que no es un campo y es igual de
/// grave.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/ui/nadador/elegir_el_mes.dart';

import 'ayuda_demostracion_ui.dart';

/// Lo que ninguna pantalla de este recorrido puede nombrar.
///
/// Ni una forma de pedir plata, ni una de prometerla para después. «Gratis» no
/// está en la lista a propósito: decirle que el mes es gratis es verdad.
const List<String> palabrasDelDinero = [
  'tarjeta',
  'pago',
  'pagar',
  'precio',
  'cuesta',
  'suscrip',
  'suscríb',
  'mensualidad',
  'cobro',
  'cuota',
  'factura',
  'COP',
  '\$',
];

void main() {
  /// Todo el texto que se le enseña, en minúsculas.
  List<String> loQueSeLee(WidgetTester tester) => [
    for (final texto in tester.widgetList<Text>(find.byType(Text)))
      (texto.data ?? '').toLowerCase(),
    for (final campo in tester.widgetList<TextField>(find.byType(TextField)))
      (campo.decoration?.labelText ?? '').toLowerCase(),
  ];

  void noSeHablaDeDinero(WidgetTester tester, String donde) {
    final leido = loQueSeLee(tester);

    for (final palabra in palabrasDelDinero) {
      for (final frase in leido) {
        expect(
          frase,
          isNot(contains(palabra.toLowerCase())),
          reason: 'en «$donde» se lee «$palabra»: «$frase»',
        );
      }
    }
  }

  testWidgets('CONTROL: la lista de palabras caza algo', (tester) async {
    // Sin este control, el archivo entero pasaría con una lista mal escrita, y
    // nadie se daría cuenta hasta que existiera el cobro.
    final leido = ['tu tarjeta de crédito'.toLowerCase()];
    expect(
      palabrasDelDinero.any(
        (p) => leido.any((f) => f.contains(p.toLowerCase())),
      ),
      isTrue,
    );
  });

  testWidgets('mientras busca', (tester) async {
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(estructuras: lasTres()),
    );
    await montar(tester, estado, const ElegirElMes());

    noSeHablaDeDinero(tester, 'buscando');
  });

  testWidgets('en la oferta de las tres', (tester) async {
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(estructuras: lasTres()),
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('elige-tu-mes')), findsOneWidget);
    noSeHablaDeDinero(tester, 'la oferta');

    // Y ni un campo donde escribir un número de nada.
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('cuando ya es suyo', (tester) async {
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(estructuras: lasTres()),
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();
    await pulsar(tester, find.byKey(const Key('elegir-e-1')));

    expect(find.byKey(const Key('ya-es-tuyo')), findsOneWidget);
    noSeHablaDeDinero(tester, 'ya es tuyo');
  });

  testWidgets('cuando no hay catálogo para su categoría', (tester) async {
    // **El estado en el que más tentaría.** «No hay un mes para tu categoría»
    // es justo donde cabría un «pero puedes pagar», y por eso se comprueba.
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(
        estructuras: [estructuraOfrecida(id: 'e-1')],
      ),
    );
    await montar(tester, estado, const ElegirElMes());
    await estado.mirarElMesDeDemostracion();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sin-mes-para-tu-categoria')), findsOneWidget);
    noSeHablaDeDinero(tester, 'sin catálogo');
  });

  testWidgets('y cuando no se pudo leer', (tester) async {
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
    noSeHablaDeDinero(tester, 'no se pudo leer');
  });

  testWidgets('tampoco en la fuente de la pantalla', (tester) async {
    // El respaldo de todo lo de arriba: un texto que se enseñe por un camino
    // que estas pruebas no recorren seguiría estando en el archivo.
    //
    // Se lee sin los comentarios, porque este mismo archivo los llena de
    // palabras del dinero al explicar por qué no van.
    //
    // **Y sin las líneas de import, desde la 020, con su razón.** Esta prueba
    // disparó el día que la 020 mudó los límites del nivel gratuito a su
    // fuente única de verdad, porque esa fuente vive en
    // `dominio/suscripcion/niveles.dart` y la ruta lleva la palabra. Hizo
    // exactamente lo que tenía que hacer: preguntar por qué esta pantalla
    // nombra una suscripción. La respuesta es que lee **cuánto dura el mes que
    // se regala**, que la constitución obliga a declarar en un solo sitio
    // junto con los precios, y leer un límite del nivel gratuito es lo
    // contrario de pedir un pago.
    //
    // Excluir los imports a secas la debilitaría, así que debajo se añade una
    // afirmación **más estricta** sobre ellos: de `suscripcion/` solo se
    // admite la fuente única, nombrada. Un import de un cliente de pasarela o
    // de cualquier cosa que cobre lo caza por nombre y no por casualidad de
    // que contenga «suscrip».
    final fuente = soloElCodigoDe('lib/ui/nadador/elegir_el_mes.dart');
    final codigo = fuente
        .split('\n')
        .where((l) => !l.trimLeft().startsWith('import '))
        .join('\n');

    final importsDeSuscripcion = fuente
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.startsWith('import ') && l.contains('/suscripcion/'))
        .toList();
    expect(
      importsDeSuscripcion,
      ["import 'package:natacion_app/dominio/suscripcion/niveles.dart';"],
      reason:
          'esta pantalla solo puede tocar la fuente única de verdad, y nada '
          'más de lo que cobra',
    );

    // **Sin «tarjeta», y no por descuido**: `Tarjeta` es el componente de
    // tarjetas del proyecto, así que esa palabra está en el código de media
    // app y aquí no distinguiría nada. En pantalla sí se comprueba, porque
    // allí solo se lee el texto que ella ve y el nombre de un widget no sale.
    for (final palabra in [
      'suscrip',
      'mensualidad',
      'precio',
      'cobro',
      'pagar',
    ]) {
      expect(
        codigo.toLowerCase(),
        isNot(contains(palabra)),
        reason: '«$palabra» aparece en el código de la pantalla',
      );
    }
  });
}
