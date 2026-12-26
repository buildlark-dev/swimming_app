/// El instrumento con el que se mide esta feature.
///
/// **No afirma nada todavía, y eso es a propósito.** La fase 0 de la 016 se hizo
/// midiendo y no razonando, que es lo que la 015 enseñó: razonar no encuentra
/// nada y medir encontró tres defectos silenciosos en una tarde. Esto es la
/// sonda que hizo la medición, convertida en prueba permanente para que el día
/// que una pantalla empeore se note.
///
/// La T052 la convierte en guardia. Hasta entonces, informa.
///
/// **Lo medido el 2026-12-09, antes de tocar nada:**
///
/// | Pantalla | Textos | Tamaños | Tarjetas | Expansores | Topes |
/// |---|---|---|---|---|---|
/// | hub — entrenador | 7 | 3 | 0 | 0 | 0 |
/// | hub — nadador | 10 | 4 | 1 | 0 | 0 |
/// | petición — la lista de preguntas | 22 | 3 | 3 | 0 | 0 |
/// | petición — en qué va la mía | 18 | 4 | 3 | 0 | 0 |
/// | acceso | 6 | 4 | 0 | 0 | 1 |
/// | sesión del día | 33 | 5 | 4 | 2 | 0 |
/// | mi progreso | 11 | 6 | 3 | 0 | 0 |
/// | perfiles | 12 | 3 | 1 | 0 | 2 |
/// | editor de sesión | 19 | 5 | 4 | 0 | 0 |
/// | petición de plan | 24 | 5 | 3 | 0 | 0 |
/// | alta — nombre | 6 | 5 | 0 | 0 | 0 |
/// | alta — términos | 15 | 5 | 5 | 0 | 1 |
/// | alta — acudiente | 15 | 5 | 5 | 0 | 1 |
/// | confirmación del acudiente | 11 | 5 | 1 | 0 | 1 |
/// | plan | 67 | 6 | 2 | 0 | 0 |
/// | ajustes | 14 | 2 | 0 | 0 | 7 |
/// | macrociclo — estructura | 20 | 5 | 2 | 0 | 0 |
/// | macrociclo — el del nadador | 120 | 5 | 4 | 39 | 0 |
/// | análisis — sus nadadores | 4 | 4 | 1 | 0 | 0 |
/// | análisis — la lectura de una nadadora | 15 | 4 | 4 | 0 | 0 |
/// | macrociclo — revisar | 23 | 4 | 4 | 2 | 0 |
/// | niveles — con plazas | 17 | 5 | 3 | 0 | 1 |
/// | niveles — cupo lleno | 16 | 5 | 3 | 0 | 1 |
/// | suscripción — activa | 20 | 5 | 4 | 0 | 1 |
/// | suscripción — vencida | 17 | 5 | 4 | 0 | 1 |
///
/// **Sus tres quejas están en esa tabla.** «Se lee saturado» son los 120 textos
/// y los 39 expansores de una pantalla, y los 67 de otra. «Demasiado texto» es
/// el mismo número. Y «no es agradable» es la columna de tamaños: una pantalla
/// con seis tamaños de letra no tiene jerarquía, porque cuando todo es de un
/// tamaño distinto nada es más grande.
///
/// Y una cosa que la tabla dice sin querer: **Ajustes es la que mide mejor**
/// —dos tamaños, siete topes de ancho— y es la única construida con el patrón
/// de fila que él pidió, hecha para el hallazgo 3 de la PWA. El sistema que
/// pide ya está aquí, en una pantalla.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

import 'ayuda_pantallas.dart';

/// Lo que se puede contar de una pantalla montada.
class MedidaDePantalla {
  const MedidaDePantalla({
    required this.nombre,
    required this.textos,
    required this.tamanos,
    required this.tarjetas,
    required this.expansores,
    required this.topesDeAncho,
  });

  final String nombre;
  final int textos;

  /// Los `fontSize` distintos en uso. Seis es no tener jerarquía.
  final List<double> tamanos;

  final int tarjetas;
  final int expansores;
  final int topesDeAncho;

  @override
  String toString() =>
      '${nombre.padRight(40)} '
      'textos ${textos.toString().padLeft(3)} · '
      'tamaños ${tamanos.length.toString().padLeft(2)} '
      '[${tamanos.map((t) => t.toStringAsFixed(0)).join(",")}] · '
      'tarjetas ${tarjetas.toString().padLeft(2)} · '
      'expansores ${expansores.toString().padLeft(2)} · '
      'topes $topesDeAncho';
}

/// Mide una pantalla ya montada. Es `WidgetTester` quien la monta.
MedidaDePantalla medir(WidgetTester tester, String nombre) {
  final tamanos = <double>{};
  // **Se recorren ELEMENTOS, no widgets, y eso lo arregló la 029.**
  //
  // Esto hacía `tester.element(find.byWidget(texto))`, y `byWidget` casa por
  // identidad: **dos `Text` constantes idénticos son el MISMO widget**, así que
  // una pantalla con dos botones que dicen lo mismo —una lista, sin ir más
  // lejos— rompía la medición con «Bad state: Too many elements». No era un
  // defecto de la pantalla: era el instrumento sin poder medirla.
  //
  // Cada elemento lleva su propio contexto, que es justo lo que hace falta para
  // leer el estilo heredado, así que esto además es más directo.
  for (final elemento in find.byType(Text).evaluate()) {
    final texto = elemento.widget as Text;
    final propio = texto.style?.fontSize;
    if (propio != null) {
      tamanos.add(propio);
      continue;
    }
    // Sin estilo propio hereda el del contexto, que es el que de verdad se ve.
    final heredado = DefaultTextStyle.of(elemento).style.fontSize;
    if (heredado != null) tamanos.add(heredado);
  }

  return MedidaDePantalla(
    nombre: nombre,
    textos: tester.widgetList<Text>(find.byType(Text)).length,
    tamanos: tamanos.toList()..sort(),
    tarjetas: tester.widgetList<Card>(find.byType(Card)).length,
    expansores: tester
        .widgetList<ExpansionTile>(find.byType(ExpansionTile))
        .length,
    topesDeAncho: tester
        .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
        .where((caja) => caja.constraints.maxWidth.isFinite)
        .length,
  );
}

void main() {
  const telefono = Size(412, 915);

  Future<void> montar(
    WidgetTester tester,
    PantallaMedible pantalla,
    ThemeData tema,
  ) async {
    tester.view.physicalSize = telefono;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: telefono),
        child: MaterialApp(theme: tema, home: pantalla.construir()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('el estado de las pantallas, medido', () {
    for (final pantalla in pantallasDeLaApp()) {
      testWidgets('${pantalla.nombre} se puede medir en claro', (tester) async {
        await montar(tester, pantalla, Tema.claro());
        final medida = medir(tester, pantalla.nombre);

        expect(
          medida.textos,
          greaterThan(0),
          reason: 'una pantalla sin un solo texto no es una pantalla',
        );
        _juzgar(medida, 'claro');
        // ignore: avoid_print
        print('MEDIDA claro  $medida');
      });

      testWidgets('${pantalla.nombre} se puede medir en oscuro', (
        tester,
      ) async {
        await montar(tester, pantalla, Tema.oscuro());
        final medida = medir(tester, pantalla.nombre);

        expect(medida.textos, greaterThan(0));
        _juzgar(medida, 'oscuro');
        // ignore: avoid_print
        print('MEDIDA oscuro $medida');
      });
    }

    test('el banco tiene las cuarenta pantallas medidas hasta hoy', () {
      // Veintiuna de la 016, **cuatro de la 020**, **cuatro de la 022** y
      // **seis de la 028**,
      // medidas antes de cambiar
      // este número y no después: la tabla del encabezado lleva sus cifras.
      //
      // Entraron al banco encontrando un defecto de verdad. `PantallaNiveles`
      // era una columna sin desplazamiento y desbordó 68 píxeles en un
      // teléfono, así que el tercer nivel —el que tiene cupo, el que hay que
      // leer entero antes de pagar— quedaba debajo del pliegue sin forma de
      // llegar. Al 200% de letra habría sido peor.      //
      // **Las cuatro de la 022 entraron encontrando DOS defectos de verdad**, y
      // ese es el argumento de que el instrumento valía la pena arreglarlo: la
      // 021 reportó su cobertura NO MEDIDA porque este banco no le suministraba
      // sus llamadas, y esta feature se las añadió en vez de repetir el informe.
      //
      // Lo que encontró: (1) las dos pantallas devolvían un `Column` desnudo, y
      // el banco las montó como `home:` —que es como se entrega una pantalla— y
      // desbordó, así que un mes de horas abiertas habría desbordado también en
      // la app; y (2) ninguna de las dos tenía una sola tarjeta, con el
      // contenido sobre el suelo de la pantalla, que es justo lo que la 016
      // arregló en cuatro pantallas y lo que hace que se lea como texto suelto.
      // Ninguno de los dos lo habría visto ninguna de las treinta pruebas de UI
      // que esta feature escribió, porque todas montan dentro de un
      // `SingleChildScrollView` que les presta el desplazamiento que les falta.

      //
      // **Y las seis de la 028 entraron encontrando TRES defectos de verdad**,
      // que es la tercera vez seguida que alimentar este banco paga: la pantalla
      // de inscribir, el vacío de las invitaciones pendientes y la de canjear
      // ponían su contenido **sobre el suelo de la pantalla, sin una sola
      // tarjeta** —exactamente lo que la 016 arregló en cuatro pantallas y lo
      // que la 022 volvió a encontrar en las suyas—. Ninguna prueba de UI de
      // esta feature lo habría visto, por lo mismo de siempre: montan el widget
      // suelto y nunca como se entrega.

      expect(
        pantallasDeLaApp().length,
        // **40 desde la 029**, que le dio CINCO: los cuatro avisos de la cita y
        // las dos formas de la lista de devoluciones. Y encontró lo de siempre:
        // la explicación repetida en cada tarjeta.
        40,
        reason:
            'si el banco crece, la tabla del encabezado de este archivo se '
            'queda vieja y hay que volver a medir antes de comparar',
      );
    });
  });
}

/// **A partir de la 016 el instrumento también juzga.**
///
/// Durante la fase 0 esto solo imprimía: era una sonda, y afirmar sobre números
/// que nadie había decidido todavía habría sido inventar un criterio. Ahora los
/// criterios existen —están en los contratos C1 y C4— y lo que medía el estado
/// mide el cumplimiento.
///
/// Se queda en el mismo archivo a propósito. Las medidas que destaparon el
/// problema y las que lo cierran son las mismas, y separarlas dejaría la tabla
/// del encabezado como una curiosidad histórica en vez de como el cerrojo de lo
/// que arregló.
void _juzgar(MedidaDePantalla medida, String modo) {
  // C4 — dos tamaños de cuerpo. Los títulos se cuentan aparte: son de lo que
  // la jerarquía está hecha.
  final deCuerpo =
      medida.tamanos.where((t) => !_sonTitulos.contains(t)).toSet().toList()
        ..sort();

  expect(
    deCuerpo.length,
    lessThanOrEqualTo(2),
    reason:
        '${medida.nombre} ($modo): ${deCuerpo.length} tamaños de cuerpo '
        '$deCuerpo. Antes de la 016 había pantallas con seis, y con seis nada '
        'es más grande porque todo es de un tamaño distinto',
  );

  // C1 — una pantalla con contenido lleva al menos una tarjeta.
  //
  // `hub — entrenador` es la excepción **medida**: el banco no pasa de su
  // spinner, así que su cero es del fixture y no de la pantalla. Está nombrado
  // aquí y no excluido en silencio, para que el día que el banco lo cargue de
  // verdad esta línea sobre y se vea.
  if (medida.nombre != 'hub — entrenador') {
    expect(
      medida.tarjetas,
      greaterThan(0),
      reason:
          '${medida.nombre} ($modo) no tiene ninguna tarjeta. Cuatro '
          'pantallas estaban así antes de la 016, y poner el contenido sobre '
          'el suelo de la pantalla es lo que la hace leerse como texto sobre '
          'un campo plano',
    );
  }
}

/// Los tamaños que son título, no cuerpo.
///
/// Se leen de `Tipografia` y no se escriben aquí: la escala es el sitio donde
/// se decide, y un número copiado aquí sería la segunda fuente de verdad que
/// este proyecto ya ha pagado siete veces.
final Set<double> _sonTitulos = <double>{
  Tipografia.tituloPantalla,
  Tipografia.tituloSeccion,
  Tipografia.tituloElemento,
};
