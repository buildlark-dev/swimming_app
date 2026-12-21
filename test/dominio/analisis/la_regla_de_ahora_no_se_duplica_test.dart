/// FR-003 y SC-004: «cuál es la sesión de ahora» se decide en un solo sitio.
///
/// **Esta prueba existe porque medir dijo que hacía falta.** El control 2 de la
/// feature 026 sustituyó la llamada a la regla compartida por una comparación de
/// fechas escrita dentro de la lectura, y **no se cayó ni una de 2328 pruebas**:
/// la copia hacía exactamente lo mismo, así que ninguna prueba de comportamiento
/// podía distinguirlas.
///
/// Y ahí está el punto: **una copia que hoy acierta sigue siendo una copia**. El
/// defecto que pagó el recorrido de la feature 009 no fue que una de las dos
/// reglas estuviera mal el primer día; fue que había dos y con el tiempo
/// dijeron cosas distintas, y el Home acabó diciendo «Hoy no hay sesión» un día
/// que sí tenía. Lo que el FR-003 pide no es un comportamiento: es que no haya
/// dos sitios. Eso se vigila leyendo el código, no ejecutándolo.
///
/// Hay precedente en este proyecto para un cerrojo así: la frontera del dominio
/// del principio II desde la feature 001, que cazó un `firebase_auth` colado en
/// `main.dart`, y la garantía V1 del tema, que cazó un `Colors.transparent` de
/// esta misma feature.
///
/// **Lo que esta prueba admite**: lee texto, no entiende Dart. Quien quiera
/// esquivarla puede. No es un cerrojo contra un adversario; es una red contra el
/// descuido, que es lo que de verdad pasa.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const laRegla = 'lib/dominio/calculo/sesion_del_dia.dart';
  const laLectura = 'lib/dominio/analisis/lectura_del_nadador.dart';

  test('la lectura del entrenador pregunta a la regla compartida', () {
    final fuente = File(laLectura).readAsStringSync();

    expect(
      fuente,
      contains("import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';"),
      reason: 'si no la importa, no la está usando',
    );
    expect(
      fuente,
      contains('queTocaDeEstas('),
      reason:
          'quién encabeza la lista lo contesta la regla compartida. Una '
          'comparación de fechas escrita aquí sería la segunda regla que el '
          'FR-003 prohíbe, y ninguna prueba de comportamiento la delataría',
    );
  });

  test('nadie más construye las respuestas de esa regla', () {
    final culpables = <String>[];

    for (final entrada in Directory('lib').listSync(recursive: true)) {
      if (entrada is! File || !entrada.path.endsWith('.dart')) continue;

      final ruta = entrada.path.replaceAll(r'\', '/');
      if (ruta.endsWith('sesion_del_dia.dart')) continue;

      final fuente = entrada.readAsStringSync();

      // **`return` y no el nombre a secas.** El primer intento buscaba
      // `SesionDeHoy(` y marcó cuatro sitios legítimos: un `switch` destructura
      // con la misma sintaxis con la que se construye, y esta prueba lee texto
      // y no entiende Dart. Quien LEE la respuesta la nombra; quien la DECIDE
      // la devuelve.
      // `SinSesionesPorDelante` no entra en la lista, y es la segunda cosa que
      // medir enseñó: `estado_nadador.dart` la devuelve cuando el nadador no
      // tiene plan, y eso no es elegir una sesión — es que no hay ninguna que
      // elegir. Las dos que quedan sí exigen haber escogido una.
      for (final respuesta in ['return SesionDeHoy(', 'return SinSesionHoy(']) {
        if (fuente.contains(respuesta)) {
          culpables.add('$ruta -> $respuesta');
        }
      }
    }

    expect(
      culpables,
      isEmpty,
      reason:
          'las tres respuestas de «qué toca hoy» las construye su regla y nadie '
          'más. Construir una fuera es decidir fuera.\n'
          '${culpables.join('\n')}',
    );
  });

  test('y la regla sigue teniendo una sola casa', () {
    expect(
      File(laRegla).existsSync(),
      isTrue,
      reason: 'la prueba de arriba no vale de nada si la regla se movió',
    );

    final otras = <String>[];
    for (final entrada in Directory('lib').listSync(recursive: true)) {
      if (entrada is! File || !entrada.path.endsWith('.dart')) continue;
      final ruta = entrada.path.replaceAll(r'\', '/');
      if (ruta == laRegla) continue;
      if (entrada.readAsStringSync().contains('QueTocaHoy queTocaDeEstas')) {
        otras.add(ruta);
      }
    }

    expect(otras, isEmpty, reason: 'una regla, una casa: ${otras.join(', ')}');
  });
}
