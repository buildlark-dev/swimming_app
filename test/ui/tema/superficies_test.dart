/// Las dos superficies: el suelo de la pantalla y la tarjeta que lleva algo.
///
/// **Esto es lo que la 005 no construyó.** Aquella feature decidió dónde viven
/// el color, la letra y el espaciado, y puso el cerrojo que prohíbe literales
/// de color fuera de `paleta.dart`. Lo que no dijo es cómo debe sentirse una
/// pantalla, y el resultado medible era que **había una sola superficie**: sin
/// figura y sin fondo, toda pantalla es texto sobre un campo plano. Él lo dijo
/// así: «casi todo es blanco y negro con demasiado texto».
///
/// Se mide sobre las veintiuna pantallas del banco y en los dos modos, porque
/// una regla que solo se comprueba en claro deja el modo oscuro a la suerte del
/// framework.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import 'ayuda_pantallas.dart';

void main() {
  final temas = <String, ThemeData>{
    'claro': Tema.claro(),
    'oscuro': Tema.oscuro(),
  };

  /// Monta una pantalla y deja que se asiente lo que pueda.
  Future<void> montar(
    WidgetTester tester,
    PantallaMedible pantalla,
    ThemeData tema,
  ) async {
    const tamano = Size(412, 915);
    tester.view.physicalSize = tamano;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: tamano),
        child: MaterialApp(theme: tema, home: pantalla.construir()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('C1 — las dos superficies existen y se distinguen', () {
    test('el tema declara un suelo y una tarjeta, y no son el mismo', () {
      for (final tema in temas.entries) {
        final esquema = tema.value.colorScheme;
        expect(
          esquema.surface,
          isNot(equals(esquema.surfaceContainerLow)),
          reason:
              '${tema.key}: el suelo de la pantalla y la tarjeta son el mismo '
              'color, así que no hay figura ni fondo y una tarjeta no se ve',
        );
      }
    });

    test('la tarjeta toma su color de la tarjeta del tema, no del suelo', () {
      for (final tema in temas.entries) {
        expect(
          tema.value.cardTheme.color,
          equals(tema.value.colorScheme.surfaceContainerLow),
          reason:
              '${tema.key}: `cardTheme` no usa la superficie de tarjeta, así '
              'que cada tarjeta decide por su cuenta de qué color es',
        );
      }
    });
  });

  group('C2 — la tarjeta tiene sombra y NO tiene borde', () {
    /// **Era lo contrario, y es el cambio que más se ve.**
    ///
    /// `cardTheme` tenía `elevation: 0` y un `BorderSide`, que es exactamente
    /// lo opuesto a lo que él describió: «sombra apenas perceptible [...] sin
    /// bordes». Un borde dibuja una línea más en una pantalla que él ya
    /// encontraba saturada; una sombra levanta el contenido del suelo.
    test('la elevación es la del tema y no es cero', () {
      for (final tema in temas.entries) {
        expect(
          tema.value.cardTheme.elevation,
          equals(Espaciado.elevacionDeTarjeta),
          reason: '${tema.key}: la tarjeta no toma su elevación del tema',
        );
        expect(
          tema.value.cardTheme.elevation,
          greaterThan(0),
          reason:
              '${tema.key}: sin elevación no hay sombra, y sin sombra la '
              'tarjeta no se separa del suelo',
        );
      }
    });

    test('ninguna tarjeta dibuja un borde', () {
      for (final tema in temas.entries) {
        final forma = tema.value.cardTheme.shape;
        expect(
          forma,
          isA<RoundedRectangleBorder>(),
          reason: '${tema.key}: la tarjeta no tiene forma redondeada del tema',
        );
        final borde = (forma! as RoundedRectangleBorder).side;
        expect(
          borde.style == BorderStyle.none || borde.width == 0,
          isTrue,
          reason:
              '${tema.key}: la tarjeta dibuja un borde de ${borde.width} px. '
              'Él pidió tarjetas sin bordes: un borde es una línea más en una '
              'pantalla que ya se leía saturada',
        );
      }
    });

    test('el radio sale del tema y está entre 16 y 20', () {
      for (final tema in temas.entries) {
        final forma = tema.value.cardTheme.shape! as RoundedRectangleBorder;
        final radio = (forma.borderRadius.resolve(TextDirection.ltr)).topLeft.x;
        expect(
          radio,
          equals(Espaciado.radioAmplio),
          reason: '${tema.key}: el radio de la tarjeta no sale de `Espaciado`',
        );
        // El rango que él describió al mostrar su otra app. `radioAmplio` ya
        // valía 16 antes de esta feature: no hubo que inventar un número.
        expect(
          radio,
          inInclusiveRange(16, 20),
          reason: '${tema.key}: radio $radio',
        );
      }
    });
  });

  group('C1 — y en las veintiuna pantallas de verdad', () {
    for (final pantalla in pantallasDeLaApp()) {
      for (final tema in temas.entries) {
        testWidgets('${pantalla.nombre} en ${tema.key}', (tester) async {
          await montar(tester, pantalla, tema.value);

          final esquema = tema.value.colorScheme;

          // El suelo: el `Scaffold` lo toma del esquema cuando nadie se lo
          // pisa. Las pantallas que son un panel dentro del hub no traen
          // `Scaffold` propio y heredan el de su anfitrión.
          final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold));
          for (final s in scaffolds) {
            if (s.backgroundColor == null) continue;
            expect(
              s.backgroundColor,
              equals(esquema.surface),
              reason:
                  '${pantalla.nombre} (${tema.key}): un `Scaffold` se pinta de '
                  'un color que no es el suelo del tema',
            );
          }

          // **Las tarjetas, por el color que REALMENTE se pinta.**
          //
          // La primera versión leía `Card.color` y se saltaba la tarjeta
          // cuando era nulo. Pero es nulo casi siempre, justo porque el
          // color sale del tema: el `if` se saltaba todas las tarjetas y el
          // bloque pasaba sin mirar nada. Lo destapó el control T023, que
          // igualó las dos superficies y solo puso una prueba en rojo de
          // cuarenta y siete.
          //
          // Así que se lee el `Material` que `Card` construye, donde el
          // color ya está resuelto. Es la diferencia entre comprobar lo que
          // alguien declaró y comprobar lo que se ve.
          final tarjetas = find.byType(Card);
          var miradas = 0;
          for (var k = 0; k < tarjetas.evaluate().length; k++) {
            final material = find.descendant(
              of: tarjetas.at(k),
              matching: find.byType(Material),
            );
            if (material.evaluate().isEmpty) continue;
            final pintado = tester.widget<Material>(material.first).color;
            if (pintado == null) continue;
            miradas++;

            expect(
              pintado,
              equals(esquema.surfaceContainerLow),
              reason:
                  '${pantalla.nombre} (${tema.key}): una tarjeta se pinta de '
                  'un color que no es la superficie de tarjeta del tema',
            );
            expect(
              pintado,
              isNot(equals(esquema.surface)),
              reason:
                  '${pantalla.nombre} (${tema.key}): la tarjeta es del mismo '
                  'color que el suelo, así que en esta pantalla no se ve',
            );
          }

          // Y que el bloque de arriba haya mirado algo. Cuatro pantallas no
          // tienen tarjeta —`hub — entrenador` porque el banco no pasa de su
          // spinner— y ahí cero es la verdad, no un hueco.
          if (pantalla.nombre != "hub — entrenador") {
            expect(
              miradas,
              greaterThan(0),
              reason:
                  '${pantalla.nombre} (${tema.key}): no se miró ninguna '
                  'tarjeta, así que esta pantalla pasa por vacía',
            );
          }
        });
      }
    }
  });

  comprobarElPatronDeFila();
}

/// C7 — el patrón de fila vive en un sitio, no repetido a mano.
///
/// **Y lo que la 016 encontró es que no todas las filas pueden ser la misma
/// clase.** `FilaConIcono` pide `descripcion` como texto, y las filas de
/// `Análisis` y de `Perfiles` llevan debajo cosas compuestas que una cadena no
/// sabe decir. Ensanchar `descripcion` para aceptar cualquier widget dejaría
/// entrar cualquier cosa y el patrón dejaría de ser un patrón.
///
/// Así que lo que se comparte es **el cuadro**: el icono dentro del cuadrado
/// redondeado teñido, que es la parte que se ve. Esta prueba cuenta cuántas
/// veces se construye a mano, y la respuesta tiene que ser cero.
void comprobarElPatronDeFila() {
  group('C7 — el cuadro del icono no se construye a mano', () {
    test('ningún archivo pinta su propio cuadrado teñido', () {
      final aMano = <String>[];

      for (final archivo in Directory('lib/ui').listSync(recursive: true)) {
        if (archivo is! File || !archivo.path.endsWith('.dart')) continue;
        final ruta = archivo.path.replaceAll(r'\', '/');
        // El componente que ES el cuadro.
        if (ruta.endsWith('componentes/cuadro_de_icono.dart')) continue;
        // Donde se define no es donde se usa.
        if (ruta.endsWith('tema/espaciado.dart')) continue;

        final fuente = archivo.readAsStringSync();
        // El **uso**, no la palabra: un comentario que lo menciona no pinta
        // nada.
        if (fuente.contains('alpha: Espaciado.tinteDelAcento')) {
          aMano.add(ruta);
        }
      }

      expect(
        aMano,
        isEmpty,
        reason:
            'Estos archivos tiñen un fondo con `tinteDelAcento` por su cuenta '
            'en vez de usar `CuadroDeIcono`. El tinte vive en un sitio para '
            'que «un poco menos de tinte» se cambie una vez:\n'
            '${aMano.join('\n')}',
      );
    });

    test('y el cuadro existe de verdad, para que esto no pase por vacío', () {
      final cuadro = File('lib/ui/componentes/cuadro_de_icono.dart');
      expect(
        cuadro.existsSync(),
        isTrue,
        reason:
            'Si `CuadroDeIcono` desaparece, la prueba de arriba pasa sin que '
            'exista el sitio único que justifica prohibir los demás',
      );
      expect(
        cuadro.readAsStringSync(),
        contains('alpha: Espaciado.tinteDelAcento'),
        reason: 'El cuadro ya no usa el tinte: la regla de arriba no mide nada',
      );
    });
  });
}
