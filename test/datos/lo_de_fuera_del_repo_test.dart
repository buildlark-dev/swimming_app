// Lo que la feature 019 necesita y NO vive en este repositorio (T055).
//
// ## Qué puede y qué no puede este guardián
//
// **Puede**: comprobar que el plazo de retención está declarado en un solo
// sitio del código, y que el documento que explica los dos pasos de consola
// sigue existiendo y nombra el mismo número.
//
// **NO puede**: alcanzar el bucket ni la consola de Firebase. No sabe si la
// regla de ciclo de vida está puesta, ni si el permiso de IAM está concedido.
// Las dos cosas pueden faltar con esta prueba en verde, y entonces: sin la
// primera, los vídeos vencidos ocupan sitio para siempre; sin la segunda,
// **toda** petición de vídeo falla en producción mientras la suite de reglas
// pasa contra el emulador, que no necesita ese permiso.
//
// Eso está dicho aquí y en el mensaje de fallo a propósito. Un guardián que
// admite su punto ciego vale más que uno que insinúa una cobertura que no
// tiene; la comprobación de verdad se difiere al recorrido común de las
// features 019 a 022.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/video/video.dart';

const _elDocumento = 'docs/metodologia/2026-12-22-lo-que-vive-fuera-del-repo.md';

void main() {
  test('el plazo está declarado, con un número', () {
    expect(
      diasQueSeGuardaUnVideo,
      greaterThan(0),
      reason:
          'el principio V exige que TODO vídeo tenga plazo de retención '
          'declarado. Sin número no hay promesa que cumplir',
    );
  });

  test('el plazo del vídeo vive en un solo sitio del código', () {
    // Si apareciera un segundo plazo de retención DE VÍDEO, habría dos
    // respuestas a «¿cuánto tiempo lo guardáis?».
    //
    // **Este matcher se acotó en su primera pasada, y por la razón de la
    // T054.** Empezó buscando cualquier `Duration(days: NN)` en `lib/` y
    // marcó cuatro archivos inocentes: la vigencia de una petición, la
    // ventana del análisis, el largo de una estructura de macrociclo. Ninguno
    // es un plazo de vídeo. Un cerrojo que marca lo que no vigila se acaba
    // desactivando, así que mira solo donde el vídeo vive.
    final otras = <String>[];
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      // **Sin las líneas de comentario.** Este cerrojo las medía: lo destapó
      // un comentario de la 022 que escribía `Duration(days: 60)` dentro de su
      // propia prosa explicando por qué esa cifra NO va en un widget, y el
      // cerrojo lo marcó como si fuera código. Es la misma lección que la 021
      // pagó con su prueba de «no usa runTransaction», que falló sobre su
      // propia explicación de por qué no la usa, y por eso en este proyecto
      // toda travesía de fuente quita primero `//`, `///` y `*`.
      final texto = e
          .readAsLinesSync()
          .where((l) {
            final s = l.trimLeft();
            return !s.startsWith("//") &&
                !s.startsWith("*") &&
                !s.startsWith("/*");
          })
          .join("\n");

      final hablaDeVideo =
          texto.toLowerCase().contains('video') ||
          texto.toLowerCase().contains('vídeo');
      if (!hablaDeVideo) continue;
      if (texto.contains('diasQueSeGuardaUnVideo')) continue;

      if (RegExp(r'Duration\(days:\s*\d+\)').hasMatch(texto)) {
        otras.add(e.path);
      }
    }

    expect(
      otras,
      isEmpty,
      reason:
          'estos archivos declaran un plazo en días sin pasar por '
          '`diasQueSeGuardaUnVideo`: $otras. Dos plazos es el defecto '
          'recurrente de este proyecto —un hecho con dos casas—',
    );
  });

  test('el documento de los dos pasos de consola sigue ahí', () {
    final doc = File(_elDocumento);
    expect(
      doc.existsSync(),
      isTrue,
      reason:
          'falta $_elDocumento. Sin él, los dos pasos que esta feature '
          'necesita fuera del repositorio no están escritos en ninguna parte, '
          'y NINGUNA prueba los comprueba',
    );

    final texto = doc.readAsStringSync();

    // Que nombre las dos cosas, no una.
    expect(texto, contains('ciclo de vida'));
    expect(texto, contains('IAM'));

    // **Y que el número case con el del código.** Si alguien cambiara el
    // plazo en Dart y no aquí, la regla del bucket quedaría descuadrada y
    // nadie se enteraría hasta que un vídeo durase de más o de menos.
    expect(
      texto,
      contains('$diasQueSeGuardaUnVideo'),
      reason:
          'el documento no menciona $diasQueSeGuardaUnVideo días: el plazo '
          'del código y el que hay que poner en el bucket se separaron',
    );
  });

  test('ESTE GUARDIÁN NO ALCANZA EL BUCKET, y lo dice', () {
    // Esta prueba no comprueba nada: existe para que su nombre salga en la
    // salida de `flutter test` y nadie lea esta suite como cobertura de las
    // dos configuraciones.
    //
    // Se afirma sobre algo cierto para que no sea una prueba vacía, y lo que
    // se afirma es justamente el límite.
    const loQueNoSePuedeComprobarDesdeAqui = [
      'si la regla de ciclo de vida del bucket está puesta',
      'si el permiso de IAM de Firebase Rules Firestore Service Agent está '
          'concedido',
    ];

    expect(
      loQueNoSePuedeComprobarDesdeAqui,
      hasLength(2),
      reason:
          'quedan DOS cosas fuera del alcance de toda prueba de este '
          'repositorio. Sin la primera, los vídeos vencidos ocupan sitio para '
          'siempre. Sin la segunda, TODA petición de vídeo falla en '
          'producción mientras la suite de reglas pasa en verde contra el '
          'emulador, que no necesita ese permiso. Se comprueban a mano, en el '
          'recorrido común de las features 019 a 022',
    );
  });
}
