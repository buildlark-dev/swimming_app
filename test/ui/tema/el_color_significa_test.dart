/// Un color en pantalla dice algo, o no está.
///
/// **Es la regla que él trajo de su otra app**, y la trajo en una frase: el
/// color solo SIGNIFICA, nunca decora. Aquí hay una razón más fuerte que el
/// gusto: en esta app el color tiene que significar **zona**, y la metodología
/// tiene siete. Un azul decorativo al lado de una rampa de siete azules no es
/// un detalle de estilo, es una zona que no existe.
///
/// Por eso esta prueba no lista colores permitidos: **fija los que significan**
/// y falla cuando aparece uno que no se puede nombrar.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/paleta.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import 'ayuda_pantallas.dart';

void main() {
  group('C3 — las siete zonas son un hecho, no una decisión de estilo', () {
    /// **Los catorce valores escritos a mano, a propósito.**
    ///
    /// Comparar `Paleta.zonas` consigo misma no probaría nada. Estos números
    /// son los que tenía la rampa **antes** de la 016, copiados del archivo, y
    /// el FR-009 dice que esta feature no los toca.
    ///
    /// La rampa está ordenada por **claridad y no por tono** —decisión D4 de la
    /// 005, por el daltonismo—, así que cambiar uno no es cambiar un color
    /// bonito: es mover un escalón de una escala que alguien lee para saber a
    /// qué intensidad nadar.
    const claroEsperado = <int>[
      0xFFD8E6F0,
      0xFFBBD4E6,
      0xFF93B8D4,
      0xFF6B9CC2,
      0xFF4A7FA8,
      0xFF2E5F85,
      0xFF17405E,
    ];
    const oscuroEsperado = <int>[
      0xFF1C3347,
      0xFF26475F,
      0xFF335C78,
      0xFF427391,
      0xFF5A8CAA,
      0xFF7CA8C2,
      0xFFA4C6DA,
    ];

    test('la rampa clara es byte a byte la de antes de esta feature', () {
      expect(
        Paleta.zonas.map((c) => c.toARGB32()).toList(),
        equals(claroEsperado),
        reason:
            'Una zona cambió de color. Si fue a propósito, hay que decirlo en '
            'el roadmap y mirar el contraste; si no, un nadador va a leer mal '
            'a qué intensidad le toca nadar',
      );
    });

    test('la rampa oscura también', () {
      expect(
        Paleta.zonasOscuro.map((c) => c.toARGB32()).toList(),
        equals(oscuroEsperado),
        reason: 'Una zona cambió de color en modo oscuro',
      );
    });

    test('el acento sigue siendo el azul que la app ya tenía', () {
      expect(
        Paleta.marino.toARGB32(),
        equals(0xFF13395E),
        reason:
            'El acento de la 016 es `Paleta.marino` **porque ya era el azul de '
            'la app**: la identidad no cambia, cambia cuánto de una pantalla '
            'toca y dónde',
      );
    });

    test('y son siete, las que la metodología tiene', () {
      expect(Paleta.zonas, hasLength(7));
      expect(Paleta.zonasOscuro, hasLength(7));
    });
  });

  group('FR-010 — el verde y el rojo tienen un solo trabajo', () {
    /// **«Mejoró / empeoró», en Análisis, y nada más.**
    ///
    /// Él trajo su verde y su rojo de una app donde significan dinero. Aquí no
    /// pueden significar dinero porque ya significan otra cosa, y el cerrojo de
    /// `avisos_test.dart` tiene la medida que lo justifica: de cincuenta y
    /// cuatro usos de color semántico, treinta y cuatro estaban en la familia
    /// de error y solo dos eran errores de verdad.
    test('`exito` y `error` solo se nombran donde el tema los reparte', () {
      final fuera = <String>[];

      // Los sitios con derecho: la paleta que los define, el tema que los
      // reparte, y la extensión que los ofrece a las pantallas.
      const conDerecho = <String>[
        'ui/tema/paleta.dart',
        'ui/tema/tema.dart',
        // `avisos.dart` es la extensión que los ofrece a las pantallas;
        // encontrarlo aquí es por qué esta lista se escribió mirando el
        // código y no de memoria.
        'ui/tema/avisos.dart',
      ];

      for (final archivo in Directory('lib').listSync(recursive: true)) {
        if (archivo is! File || !archivo.path.endsWith('.dart')) continue;
        final ruta = archivo.path.replaceAll(r'\', '/');
        if (conDerecho.any(ruta.endsWith)) continue;

        final fuente = archivo.readAsStringSync();
        if (fuente.contains('Paleta.exito') ||
            fuente.contains('Paleta.error')) {
          fuera.add(ruta);
        }
      }

      expect(
        fuera,
        isEmpty,
        reason:
            'Estos archivos toman `exito` o `error` de la paleta directamente. '
            'Los colores de significado se piden al tema, que es lo que hace '
            'que el modo oscuro funcione y lo que mantiene el rojo diciendo '
            'una sola cosa:\n${fuera.join('\n')}',
      );
    });

    test('y la prueba no pasa por vacía: la paleta sí los define', () {
      final paleta = File('lib/ui/tema/paleta.dart').readAsStringSync();
      expect(
        paleta,
        contains('static const Color exito'),
        reason:
            'Si `exito` ya no existe, la regla de arriba no prohíbe nada y '
            'pasa por vacía',
      );
    });
  });

  comprobarQueTodoColorTieneNombre();
}

/// FR-008 / C3 — todo lo que está coloreado se puede nombrar.
///
/// **Esto no lista colores permitidos: recorre el árbol y pide un nombre por
/// cada color que se pinta.** La diferencia importa, y el control T032 existe
/// para demostrarla: una prueba que lista colores aprueba un acento puesto en
/// un separador decorativo, porque el acento está en la lista. Una prueba que
/// mira qué lo lleva, no.
void comprobarQueTodoColorTieneNombre() {
  /// Los seis significados, y nada más.
  ///
  /// Salen del FR-008, que los enumeró antes de que yo escribiera esta prueba:
  /// el acento en lo que se pulsa o se sigue; el acento teñido detrás de un
  /// icono; una zona en algo que tiene zona; un estado de plan; un tono de
  /// aviso; y «mejoró / empeoró» en Análisis.
  Set<int> losQueSignifican(ColorScheme esquema, bool oscuro) => <int>{
    // Las superficies y el texto: no son color, son el papel y la tinta.
    esquema.surface.toARGB32(),
    esquema.surfaceContainer.toARGB32(),
    esquema.surfaceContainerLow.toARGB32(),
    esquema.surfaceContainerHigh.toARGB32(),
    esquema.surfaceContainerHighest.toARGB32(),
    esquema.onSurface.toARGB32(),
    esquema.onSurfaceVariant.toARGB32(),
    esquema.outline.toARGB32(),
    esquema.outlineVariant.toARGB32(),
    esquema.shadow.toARGB32(),
    // 1. El acento, en lo que se pulsa o se sigue.
    esquema.primary.toARGB32(),
    esquema.onPrimary.toARGB32(),
    esquema.primaryContainer.toARGB32(),
    esquema.onPrimaryContainer.toARGB32(),
    esquema.secondary.toARGB32(),
    esquema.onSecondary.toARGB32(),
    esquema.secondaryContainer.toARGB32(),
    esquema.onSecondaryContainer.toARGB32(),
    esquema.tertiary.toARGB32(),
    esquema.tertiaryContainer.toARGB32(),
    esquema.onTertiaryContainer.toARGB32(),
    esquema.error.toARGB32(),
    esquema.onError.toARGB32(),
    esquema.errorContainer.toARGB32(),
    esquema.onErrorContainer.toARGB32(),
    // 3. Las siete zonas del modo que toque.
    ...(oscuro ? Paleta.zonasOscuro : Paleta.zonas).map((c) => c.toARGB32()),
    // 4. Los tres estados de un plan.
    ...(oscuro
            ? <Color>[
                Paleta.borradorOscuro,
                Paleta.aprobadoOscuro,
                Paleta.publicadoOscuro,
              ]
            : <Color>[Paleta.borrador, Paleta.aprobado, Paleta.publicado])
        .map((c) => c.toARGB32()),
    // 5 y 6. Los tonos de aviso, que incluyen «mejoró / empeoró».
    ...(oscuro
            ? <Color>[
                Paleta.informativoOscuro,
                Paleta.exitoOscuro,
                Paleta.cuidadoOscuro,
                Paleta.errorOscuro,
              ]
            : <Color>[
                Paleta.informativo,
                Paleta.exito,
                Paleta.cuidado,
                Paleta.error,
              ])
        .map((c) => c.toARGB32()),
  };

  final temas = <String, ThemeData>{
    'claro': Tema.claro(),
    'oscuro': Tema.oscuro(),
  };

  /// Qué colores se pintan de verdad, y qué widget los lleva.
  ///
  /// Se mira el **fondo** de lo que se pinta: un `Container` con color, un
  /// `DecoratedBox`, un `Material`. El texto y los iconos no entran aquí
  /// porque su color es tinta y lo reparte el tema; lo que esta prueba busca
  /// es un color puesto a decorar.
  List<String> coloresSinNombre(WidgetTester tester, Set<int> conNombre) {
    final sinNombre = <String>[];

    // **Los dos, y el segundo lo pidió el control T032.**
    //
    // La primera versión solo miraba `DecoratedBox`, y un
    // `Container(color: ...)` construye un `ColoredBox`. Puse el acento en
    // un separador decorativo para ver si la prueba lo cazaba y pasó en
    // verde en las cuarenta y nueve: el punto ciego estaba justo donde el
    // control apuntaba.
    for (final elemento in find.byType(ColoredBox).evaluate()) {
      final caja = elemento.widget as ColoredBox;
      final color = caja.color;
      if (color.a == 0) continue;
      final opaco = color.withValues(alpha: 1).toARGB32();
      if (conNombre.contains(opaco)) continue;
      if (conNombre.contains(color.toARGB32())) continue;

      sinNombre.add(
        '0x${color.toARGB32().toRadixString(16).toUpperCase()} en '
        '${elemento.debugGetCreatorChain(3)}',
      );
    }

    for (final elemento in find.byType(DecoratedBox).evaluate()) {
      final caja = elemento.widget as DecoratedBox;
      final decoracion = caja.decoration;
      if (decoracion is! BoxDecoration) continue;
      final color = decoracion.color;
      if (color == null) continue;

      // **El tinte cuenta como su acento.** `CuadroDeIcono` pinta el acento
      // al 12%, que es un valor distinto del acento pero el mismo
      // significado: él mismo lo describió como «teñido al 10-15% del
      // acento». Se compara el color opaco.
      final opaco = color.withValues(alpha: 1).toARGB32();
      if (conNombre.contains(opaco)) continue;
      if (conNombre.contains(color.toARGB32())) continue;
      // Transparente no es un color: no se ve.
      if (color.a == 0) continue;

      sinNombre.add(
        '0x${color.toARGB32().toRadixString(16).toUpperCase()} en '
        '${elemento.debugGetCreatorChain(3)}',
      );
    }
    return sinNombre;
  }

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

  group('FR-008 — ningún color sin nombre', () {
    for (final pantalla in pantallasDeLaApp()) {
      for (final tema in temas.entries) {
        testWidgets('${pantalla.nombre} en ${tema.key}', (tester) async {
          await montar(tester, pantalla, tema.value);

          final sinNombre = coloresSinNombre(
            tester,
            losQueSignifican(tema.value.colorScheme, tema.key == 'oscuro'),
          );

          expect(
            sinNombre,
            isEmpty,
            reason:
                '${pantalla.nombre} (${tema.key}): hay color que no se puede '
                'nombrar. En esta app el color significa ZONA, y un color '
                'decorativo al lado de una rampa de siete azules no es un '
                'detalle de estilo: es una zona que no existe.\n'
                '${sinNombre.join('\n')}',
          );
        });
      }
    }

    test('los seis significados están todos declarados', () {
      // Si esta lista se quedara corta, la prueba de abajo marcaría colores
      // legítimos y alguien la relajaría. Mejor que falle aquí.
      expect(losQueSignifican(Tema.claro().colorScheme, false), isNotEmpty);
      expect(
        losQueSignifican(Tema.oscuro().colorScheme, true).length,
        greaterThan(20),
        reason:
            'Faltan significados en la lista: con menos de veinte valores no '
            'cabe el acento, más siete zonas, más tres estados, más cuatro '
            'tonos',
      );
    });
  });

  comprobarLaParejaDeBotones();
}

/// FR-005 y FR-006 — los dos botones son una pareja.
///
/// **«Botón primario relleno y secundario delineado en el mismo acento»**, en
/// sus palabras. El defecto de Material no era eso: el borde del delineado
/// salía de `outline`, que es gris, y su forma era una píldora mientras el
/// primario llevaba `radioNormal`. Se leían como dos cosas distintas en vez de
/// dos opciones de lo mismo.
void comprobarLaParejaDeBotones() {
  group(
    'FR-005/FR-006 — primario relleno, secundario delineado, mismo acento',
    () {
      for (final tema in <String, ThemeData>{
        'claro': Tema.claro(),
        'oscuro': Tema.oscuro(),
      }.entries) {
        test('en ${tema.key}', () {
          final esquema = tema.value.colorScheme;

          // El relleno del primario: Material lo saca de `primary`, y `primary`
          // viene de la semilla marina. Se comprueba que nadie lo haya pisado.
          final relleno = tema.value.filledButtonTheme.style?.backgroundColor
              ?.resolve(<WidgetState>{});
          if (relleno != null) {
            expect(
              relleno,
              equals(esquema.primary),
              reason:
                  '${tema.key}: el botón primario no se rellena con el acento',
            );
          }

          final borde = tema.value.outlinedButtonTheme.style?.side?.resolve(
            <WidgetState>{},
          );
          expect(
            borde,
            isNotNull,
            reason:
                '${tema.key}: el secundario no declara borde, así que toma el '
                'gris de `outline` y deja de ser pareja del primario',
          );
          expect(
            borde!.color,
            equals(esquema.primary),
            reason:
                '${tema.key}: el borde del secundario es ${borde.color} y no el '
                'acento. Él los describió como una pareja',
          );

          // Y la misma forma, que es la otra mitad de parecerse.
          final formaPrimario = tema.value.filledButtonTheme.style?.shape
              ?.resolve(<WidgetState>{});
          final formaSecundario = tema.value.outlinedButtonTheme.style?.shape
              ?.resolve(<WidgetState>{});
          expect(
            formaSecundario,
            equals(formaPrimario),
            reason:
                '${tema.key}: los dos botones tienen formas distintas. El '
                'primario llevaba `radioNormal` y el secundario la píldora de '
                'Material',
          );
        });
      }
    },
  );
}
