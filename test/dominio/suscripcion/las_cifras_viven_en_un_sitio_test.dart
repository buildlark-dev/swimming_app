/// **I1: las cifras de un nivel no son literales en ningún otro sitio.**
///
/// El cerrojo de la fuente única de verdad. Lee el código en vez de razonar
/// sobre él, que es la única forma que ha funcionado en este proyecto: el
/// control 2 de la 019 lo cazó donde un argumento no habría cazado nada.
///
/// ## Lo que este cerrojo NO alcanza, dicho por él mismo
///
/// Las cuotas son `1` y `3`. Buscar esos números en `lib/` casaría con media
/// app y no mediría nada, así que **este cerrojo no los vigila**: lo hacen las
/// pruebas de comportamiento, cambiando la cifra en la fuente y encontrando el
/// cambio en todas las pantallas (SC-002), y su contraparte, quitando la
/// fuente y no encontrando ninguna cifra en pie (SC-008). Un guardián que
/// admite su punto ciego vale más que uno que insinúa una cobertura que no
/// tiene, y es la forma que la T055 de la 019 tomó y funcionó.
///
/// El cupo tampoco se puede buscar a secas: **`50` es también una distancia de
/// piscina** y aparece por todas partes con razón. Así que se vigila `50` solo
/// en las líneas que además hablan de cupo, plaza o premium, que es donde una
/// copia del cupo tendría sentido.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

/// La casa legítima de todas estas cifras.
const laFuente = 'lib/dominio/suscripcion/niveles.dart';

/// Los precios, tal como se escriben en el código y tal como se leen.
///
/// Salen de la propia fuente, no copiados: si alguien cambia un precio, este
/// cerrojo vigila el precio nuevo sin que nadie lo actualice. Copiarlos aquí
/// habría creado la segunda casa que el cerrojo existe para impedir.
List<String> preciosEscritos() => [
  for (final nivel in niveles.values)
    if (nivel.precioAlMes > 0) ...[
      nivel.precioAlMes.toString(),
      nivel.precioAlAno.toString(),
      pesos(nivel.precioAlMes),
      pesos(nivel.precioAlAno),
    ],
];

List<File> dartDeLib() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => f.path.replaceAll(r'\', '/') != laFuente)
    .toList();

void main() {
  test('CONTROL: el buscador caza una copia plantada', () {
    // Sin esto, el archivo entero pasaría con un buscador mal escrito y nadie
    // se enteraría hasta que hubiera una copia de verdad. Es la trampa que la
    // 026 pagó: un cerrojo que no casa nada se lee igual que un código limpio.
    final plantado = 'const int precioDelBasico = 39900;';
    expect(
      preciosEscritos().any((p) => plantado.contains(p)),
      isTrue,
      reason: 'el buscador de precios no caza una copia evidente',
    );
    final plantadoConPuntos = 'Text(\'Básico: \$39.900 al mes\')';
    expect(
      preciosEscritos().any((p) => plantadoConPuntos.contains(p)),
      isTrue,
      reason: 'el buscador no caza un precio ya formateado en un widget',
    );
  });

  test('ningún precio es literal fuera de la fuente única', () {
    final archivos = dartDeLib();
    expect(
      archivos.length,
      greaterThan(100),
      reason: 'el cerrojo no está leyendo lib/: no mide nada',
    );

    final precios = preciosEscritos();
    expect(precios, isNotEmpty, reason: 'no hay precios que vigilar');

    final copias = <String>[];
    for (final archivo in archivos) {
      final fuente = archivo.readAsStringSync();
      for (final precio in precios) {
        if (fuente.contains(precio)) {
          copias.add('${archivo.path.replaceAll(r'\', '/')}: «$precio»');
        }
      }
    }

    expect(
      copias,
      isEmpty,
      reason:
          'un precio está escrito fuera de la fuente única: '
          '${copias.join('; ')}',
    );
  });

  test('el cupo de Premium está escrito exactamente una vez', () {
    final plazas = niveles[ClaveDeNivel.premium]!.plazas;
    expect(plazas, isNotNull, reason: 'Premium tiene cupo');
    final cupo = plazas.toString();

    // Dónde tendría sentido una copia del cupo: una línea que hable de cupo,
    // plaza o premium. Buscar el número suelto casaría con cada 50 metros de
    // piscina del proyecto y no distinguiría nada.
    final sospechosas = RegExp('cupo|plaza|premium', caseSensitive: false);

    final copias = <String>[];
    void revisar(String ruta) {
      final archivo = File(ruta);
      if (!archivo.existsSync()) return;
      final lineas = archivo.readAsLinesSync();
      for (var i = 0; i < lineas.length; i++) {
        final linea = lineas[i];
        if (linea.contains(cupo) && sospechosas.hasMatch(linea)) {
          copias.add('$ruta:${i + 1}: ${linea.trim()}');
        }
      }
    }

    for (final archivo in dartDeLib()) {
      revisar(archivo.path.replaceAll(r'\', '/'));
    }
    // Y donde más caro saldría: una regla o una función que lo decidiera por
    // su cuenta, lejos de la fuente que el entrenador cambia.
    revisar('firebase/firestore.rules');
    for (final archivo in Directory('firebase/functions/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.ts'))
        // **`niveles.generado.ts` sí lleva las cifras, y a propósito.** El
        // servidor las necesita —decide cuánto cobrar y si queda plaza, y
        // ninguna de las dos cosas puede venir del cliente, que podría mandar
        // un precio de un peso—, y Dart no se puede importar desde
        // TypeScript. Así que ese archivo se **genera** de la fuente única y
        // no se escribe: es una derivación, como `microciclosDeUnMes` lo es
        // de la duración del mes, y una derivación no tiene cifras propias
        // con las que discrepar.
        //
        // Que de verdad esté derivado no se da por hecho aquí: lo comprueba
        // `firebase/functions/test/niveles_derivados.test.js`, que vuelve a
        // generarlo y compara. Cambiar un precio en el Dart sin regenerar
        // pone esa suite en rojo. Las dos mitades del cerrojo viven cada una
        // donde se puede ejecutar.
        .where((f) => !f.path.endsWith('niveles.generado.ts'))) {
      revisar(archivo.path.replaceAll(r'\', '/'));
    }

    expect(
      copias,
      isEmpty,
      reason:
          'el cupo está escrito fuera de la fuente única, así que bajarlo '
          'costaría más de una línea: ${copias.join('; ')}',
    );
  });
}
