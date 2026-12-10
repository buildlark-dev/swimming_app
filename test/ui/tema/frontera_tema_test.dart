import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

/// Garantías V1 y V2 — el tema vive en un solo sitio.
///
/// `lib/ui/tema/paleta.dart` es el **único archivo del proyecto** autorizado a
/// contener un literal de color. Lo mismo para los tamaños de letra y los
/// espaciados en sus archivos.
///
/// **Esta prueba se escribió antes que la paleta, a propósito.** Escrita
/// antes, dice lo que queremos; escrita después, habría descrito lo que
/// saliera. Un cerrojo instalado al final encaja con lo que ya hay.
///
/// Por qué una prueba y no un lint: no existe uno que diga «este widget usa un
/// color literal en lugar del tema», y escribirlo seria una dependencia y una
/// pieza de infraestructura para lo que esto resuelve. Hay precedente en este
/// proyecto: la frontera del dominio del principio II se vigila igual desde la
/// feature 001, y ya cazó un `firebase_auth` colado en `main.dart`.
///
/// **Lo que esta prueba admite**: lee texto, no entiende Dart. Quien quiera
/// esquivarla puede. No es un cerrojo contra un adversario; es una red contra
/// el descuido, que es lo que de verdad pasa.
///
/// Contrato: `specs/005-tema-visual/contracts/sistema_visual.md`.
void main() {
  /// Archivo, línea y el texto que la delata.
  ({String archivo, int linea, String texto})? infraccionEn(
    File archivo,
    RegExp patron,
  ) {
    final lineas = archivo.readAsLinesSync();

    for (var i = 0; i < lineas.length; i++) {
      final linea = lineas[i];

      // Los comentarios documentan; no pintan nada.
      final limpia = linea.trimLeft();
      if (limpia.startsWith('//') || limpia.startsWith('///')) continue;

      if (patron.hasMatch(linea)) {
        return (
          archivo: archivo.path.replaceAll(r'\', '/'),
          linea: i + 1,
          texto: linea.trim(),
        );
      }
    }

    return null;
  }

  List<String> infraccionesCon({
    required RegExp patron,
    required List<String> permitidos,
  }) {
    final encontradas = <String>[];

    for (final entrada in Directory('lib').listSync(recursive: true)) {
      if (entrada is! File || !entrada.path.endsWith('.dart')) continue;

      final ruta = entrada.path.replaceAll(r'\', '/');
      if (permitidos.any(ruta.endsWith)) continue;

      // Generado por flutterfire: no se edita a mano y define el proyecto de
      // Firebase, no la apariencia.
      if (ruta.endsWith('lib/firebase_options.dart')) continue;

      final falta = infraccionEn(entrada, patron);
      if (falta != null) {
        encontradas.add('${falta.archivo}:${falta.linea} -> ${falta.texto}');
      }
    }

    return encontradas;
  }

  group('V1 — solo paleta.dart define colores', () {
    test('ningún otro archivo de lib/ contiene un literal de color', () {
      final infracciones = infraccionesCon(
        // Color(0x...), Colors.loQueSea, y los constructores con canales.
        patron: RegExp(
          r'Color\(0x|Colors\.[a-zA-Z]|Color\.fromARGB|Color\.fromRGBO',
        ),
        permitidos: const ['lib/ui/tema/paleta.dart'],
      );

      expect(
        infracciones,
        isEmpty,
        reason:
            'Un color escrito a mano es un color que no se adapta al modo '
            'oscuro, que nadie comprueba contra el contraste y que hay que '
            'buscar para cambiar. Pásalo a lib/ui/tema/paleta.dart.\n\n'
            '${infracciones.join('\n')}',
      );
    });
  });

  group('V2 — los tamaños y los espaciados tampoco se escriben a mano', () {
    test('ningún archivo de lib/ fija un tamaño de letra literal', () {
      final infracciones = infraccionesCon(
        patron: RegExp(r'fontSize:\s*[0-9]'),
        permitidos: const ['lib/ui/tema/tipografia.dart'],
      );

      expect(
        infracciones,
        isEmpty,
        reason:
            'El tamaño de letra sale de la escala tipográfica, que es lo '
            'que permite respetar el ajuste del sistema.\n\n'
            '${infracciones.join('\n')}',
      );
    });
  });

  group('la prueba no pasa por vacía', () {
    test(
      'lib/ tiene bastantes archivos como para que esto signifique algo',
      () {
        final archivos = Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .length;

        expect(
          archivos,
          greaterThan(50),
          reason:
              'Si lib/ estuviera casi vacío, no encontrar infracciones no '
              'demostraría nada',
        );
      },
    );

    test('el patrón de color caza lo que tiene que cazar', () {
      // Comprobación del propio patrón, para que la tarea T004 no dependa de
      // acordarse de hacerla a mano.
      final patron = RegExp(
        r'Color\(0x|Colors\.[a-zA-Z]|Color\.fromARGB|Color\.fromRGBO',
      );

      for (final delator in [
        'const Color(0xFF123456)',
        'color: Colors.red,',
        'Color.fromARGB(255, 1, 2, 3)',
        'Color.fromRGBO(1, 2, 3, 1)',
      ]) {
        expect(patron.hasMatch(delator), isTrue, reason: 'No cazó: $delator');
      }

      for (final inocente in [
        'final esquema = Theme.of(context).colorScheme;',
        'color: esquema.primary,',
        'Paleta.marinoProfundo',
      ]) {
        expect(
          patron.hasMatch(inocente),
          isFalse,
          reason: 'Falso positivo: $inocente',
        );
      }
    });
  });

  group('V7 — la escala de letra no deja huecos', () {
    /// **Un suelo que se puede esquivar no es un suelo.**
    ///
    /// `tipografia.dart` declara `menor = 13` y da la razón: «No baja de aquí
    /// [...] algunos de quienes leen esto tienen nueve años». Pero la escala
    /// construía ocho estilos y dejaba `labelSmall` sin definir, así que
    /// Material ponía el suyo —11 px— y dos pantallas lo pedían:
    /// `pantalla_plan.dart` y `lectura_de_un_nadador.dart`.
    ///
    /// Nadie escribió un número. Bastó pedir un estilo que la app nunca llenó.
    /// Por eso este cerrojo no mira las pantallas: mira **la escala**, y falla
    /// cuando queda un hueco por el que la próxima pantalla pueda colarse.
    ///
    /// Es el hermano del cerrojo de los literales de color, aplicado al tamaño:
    /// un sitio decide, y olvidarse de ese sitio es una prueba roja en vez de
    /// una sorpresa en una pantalla.
    ///
    /// Lo encontró medir las veintiuna pantallas del banco en la fase 0 de la
    /// 016. Es la séptima vez en el proyecto que una regla vive en un sitio y
    /// un camino no se enteró; aquí la segunda fuente era la escala por defecto
    /// del framework.
    ///
    /// **Y la primera versión de este cerrojo tenía el mismo defecto que
    /// perseguía.** La lista de ranuras la escribí a mano, y me dejé fuera
    /// `titleSmall`, que `CabeceraSeccion` recibe como estilo en cinco
    /// pantallas. Resultado: un 14 de Material en pantalla, invisible para un
    /// cerrojo escrito para encontrar exactamente eso.
    ///
    /// Así que la lista ya no se escribe: **se lee de `lib/`**. Pedir una
    /// ranura nueva sin darle valor en la escala es ahora una prueba roja, sin
    /// que nadie tenga que acordarse de ampliar esta lista.
    test(
      'todo estilo que la app usa tiene tamaño, y ninguno baja del suelo',
      () {
        final temas = <String, ThemeData>{
          'claro': Tema.claro(),
          'oscuro': Tema.oscuro(),
        };

        for (final tema in temas.entries) {
          final escala = tema.value.textTheme;

          // Los que la app usa de verdad, **leídos de `lib/`**. Los `display*`
          // no aparecen en ninguna pantalla y por eso no se exigen: no están
          // en la lista porque el código no los pide, no porque yo los haya
          // dejado fuera.
          final usadas = ranurasQueUsaLaApp();
          expect(
            usadas,
            contains('titleSmall'),
            reason:
                'Si `titleSmall` ya no se usa, bien; pero esta prueba se '
                'escribió porque se usaba y no tenía valor, así que conviene '
                'enterarse del cambio',
          );

          final todas = <String, TextStyle?>{
            'headlineSmall': escala.headlineSmall,
            'titleLarge': escala.titleLarge,
            'titleMedium': escala.titleMedium,
            'titleSmall': escala.titleSmall,
            'bodyLarge': escala.bodyLarge,
            'bodyMedium': escala.bodyMedium,
            'bodySmall': escala.bodySmall,
            'labelLarge': escala.labelLarge,
            'labelMedium': escala.labelMedium,
            'labelSmall': escala.labelSmall,
          };

          // Solo las que el código pide. Si una ranura no se usa, exigirle
          // valor sería pedir un número que nadie lee.
          final losQueSeUsan = Map<String, TextStyle?>.fromEntries(
            todas.entries.where((e) => usadas.contains(e.key)),
          );
          expect(
            losQueSeUsan,
            isNotEmpty,
            reason:
                'Si esto queda vacío, el lector de `lib/` dejó de encontrar '
                'ranuras y el cerrojo pasa por vacío',
          );

          for (final estilo in losQueSeUsan.entries) {
            expect(
              estilo.value?.fontSize,
              isNotNull,
              reason:
                  '${tema.key}: ${estilo.key} no lo define la app, así que lo '
                  'define Material y el suelo se esquiva con solo pedirlo',
            );
            expect(
              estilo.value!.fontSize,
              greaterThanOrEqualTo(Tipografia.menor),
              reason:
                  '${tema.key}: ${estilo.key} mide ${estilo.value!.fontSize}, '
                  'por debajo del suelo de ${Tipografia.menor}',
            );
          }
        }
      },
    );

    test('la prueba no pasa por vacía: de dónde salía el 11', () {
      // **Medido, no supuesto.** Un hueco en la escala de la app no aparece
      // como un número pequeño: aparece como `fontSize` nulo —
      // `ThemeData.light().textTheme.labelSmall?.fontSize` es nulo— y el número
      // lo pone `Typography` al resolver el tema. Ahí está el 11 que dos
      // pantallas renderizaban.
      //
      // Por eso el cerrojo de arriba exige `isNotNull` antes de comparar con el
      // suelo: comparar primero habría pasado en vacío sobre un nulo.
      final deMaterial = Typography.material2021().englishLike;

      expect(
        deMaterial.labelSmall!.fontSize,
        11.0,
        reason:
            'de aquí salía el 11 px de `plan` y de la lectura de una nadadora',
      );
      expect(
        deMaterial.labelSmall!.fontSize,
        lessThan(Tipografia.menor),
        reason:
            'si el framework subiera su propio labelSmall hasta el suelo, este '
            'cerrojo dejaría de poder fallar y habría que replantearlo',
      );
      expect(
        ThemeData.light().textTheme.labelSmall?.fontSize,
        isNull,
        reason:
            'así se ve un hueco desde la escala: nulo, no pequeño. Si esto '
            'cambia, el cerrojo de arriba está mirando lo que ya no es',
      );
    });
  });
}

/// Qué ranuras de `TextTheme` pide el código de verdad.
///
/// **Se lee de `lib/`, no se escribe a mano.** La primera versión del cerrojo
/// V7 llevaba la lista escrita y se dejó fuera `titleSmall`, que es exactamente
/// el defecto que el cerrojo busca. Una lista a mano caduca en silencio.
Set<String> ranurasQueUsaLaApp() {
  final ranuras = <String>{};
  // Las que Material ofrece. Solo se exigen las que aparezcan en `lib/`.
  const posibles = <String>[
    'displayLarge',
    'displayMedium',
    'displaySmall',
    'headlineLarge',
    'headlineMedium',
    'headlineSmall',
    'titleLarge',
    'titleMedium',
    'titleSmall',
    'bodyLarge',
    'bodyMedium',
    'bodySmall',
    'labelLarge',
    'labelMedium',
    'labelSmall',
  ];

  for (final archivo in Directory('lib').listSync(recursive: true)) {
    if (archivo is! File || !archivo.path.endsWith('.dart')) continue;
    // La escala misma no cuenta: ahí se *definen*, no se piden.
    if (archivo.path
        .replaceAll(r'\', '/')
        .endsWith('ui/tema/tipografia.dart')) {
      continue;
    }
    final fuente = archivo.readAsStringSync();
    for (final ranura in posibles) {
      if (fuente.contains('.$ranura')) ranuras.add(ranura);
    }
  }
  return ranuras;
}
