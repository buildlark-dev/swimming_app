/// Genera las capturas de las veintiuna pantallas, en los dos modos y los dos
/// anchos.
///
/// **No es una prueba, es una herramienta**, y por eso vive aparte, lleva la
/// etiqueta `capturas` y se corre a mano con `--update-goldens`. No afirma
/// nada: dibuja. Lo que esta feature afirma sobre estas pantallas está en
/// `superficies_test.dart`, `jerarquia_test.dart` y
/// `el_color_significa_test.dart`.
///
/// **Carga Roboto y los iconos de Material de la caché de Flutter.** Sin ellos
/// un test dibuja bloques negros en vez de letras y cuadrados vacíos en vez de
/// iconos, y una captura ilegible no sirve para lo único que estas capturas
/// tienen que hacer: que él las mire. Roboto es además la fuente que la app usa
/// de verdad, así que la captura enseña lo que se ve.
///
///     flutter test test/capturas/capturas_test.dart --update-goldens --run-skipped
@Tags(['capturas'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/tema/tema.dart';

import '../ui/tema/ayuda_pantallas.dart';

/// Dónde guarda Flutter las fuentes que empaqueta con cada app.
///
/// Se deriva del ejecutable que está corriendo esta prueba —que vive en
/// `<flutter>/bin/cache/dart-sdk/bin/`— en vez de escribir una ruta de mi
/// máquina, que no funcionaría en la suya ni en CI.
Directory _fuentesDeFlutter() {
  var dir = File(Platform.resolvedExecutable).parent;
  // Sin `package:path`: añadir una dependencia por un `join` es justo lo
  // que el principio VII pide no hacer.
  bool esCache(String camino) =>
      camino.replaceAll(r'\', '/').split('/').last == 'cache';

  while (!esCache(dir.path) && dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  return Directory('${dir.path}/artifacts/material_fonts');
}

Future<void> _cargar(String familia, List<String> archivos) async {
  final dir = _fuentesDeFlutter();
  final cargador = FontLoader(familia);
  var encontradas = 0;

  for (final nombre in archivos) {
    final archivo = File('${dir.path}/$nombre');
    if (!archivo.existsSync()) continue;
    encontradas++;
    cargador.addFont(
      Future.value(ByteData.view(archivo.readAsBytesSync().buffer)),
    );
  }

  if (encontradas == 0) {
    throw StateError(
      'No encontré $familia en ${dir.path}. Sin fuente, estas capturas salen '
      'como bloques negros y no sirven para nada.',
    );
  }
  await cargador.load();
}

void main() {
  setUpAll(() async {
    await _cargar('Roboto', const [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
    ]);
    await _cargar('MaterialIcons', const ['materialicons-regular.otf']);
  });

  final modos = <String, ThemeData>{
    'claro': Tema.claro(),
    'oscuro': Tema.oscuro(),
  };
  final anchos = <String, Size>{
    'telefono': const Size(412, 915),
    'escritorio': const Size(1280, 900),
  };

  for (final pantalla in pantallasDeLaApp()) {
    for (final modo in modos.entries) {
      for (final ancho in anchos.entries) {
        testWidgets('${pantalla.nombre} · ${modo.key} · ${ancho.key}', (
          tester,
        ) async {
          tester.view.physicalSize = ancho.value;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(size: ancho.value),
              child: MaterialApp(
                theme: modo.value,
                debugShowCheckedModeBanner: false,
                home: pantalla.construir(),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));

          final limpio = pantalla.nombre
              .replaceAll(RegExp('[^a-zA-Z0-9]+'), '-')
              .replaceAll(RegExp('-+'), '-')
              .toLowerCase();

          await expectLater(
            find.byType(MaterialApp),
            // **Al lado del recorrido, no en `test/`.** Estas imágenes son
            // para que él las mire, y nadie busca una captura dentro de la
            // carpeta de pruebas.
            matchesGoldenFile(
              '../../docs/recorridos/2026-12-09-capturas/'
              '${modo.key}/$limpio-${ancho.key}.png',
            ),
          );
        });
      }
    }
  }
}
