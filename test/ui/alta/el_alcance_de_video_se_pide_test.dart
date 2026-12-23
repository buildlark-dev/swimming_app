// La compuerta de la feature 019, mitad del consentimiento (T010).
//
// ## Dónde está de verdad el hueco, medido antes de escribir la prueba
//
// La tarea decía poner esta mitad en `firebase/`, contra el servidor. Midiendo
// salió que **ahí no está el defecto**, así que la prueba se mudó y esto queda
// escrito para que nadie la devuelva a su sitio original creyendo que mejora.
//
// Leído en `firebase/functions/src/consentimiento.ts`: `emitirSolicitud` hace
// `const pedidos = alcances ?? ['datosDeEntrenamiento']`, valida contra
// `ALCANCES = ['datosDeEntrenamiento', 'video']`, rechaza un alcance
// desconocido sin resolverlo al más parecido, y escribe `alcances: pedidos` en
// la solicitud. **El servidor ya sabe registrar `video`.** Una prueba de
// servidor pediría el alcance, lo vería registrado y pasaría en verde sobre una
// app donde nadie lo pide jamás.
//
// El hueco entero está del lado del cliente: `pedirConsentimiento` en
// `lib/datos/servidor/operaciones.dart` tiene `Set<Alcance> alcances = const
// {Alcance.datosDeEntrenamiento}` por omisión, y el **único** sitio de toda la
// app que pide un consentimiento —`lib/ui/alta/estado_alta.dart`— no pasa
// `alcances`. Así que cae al valor por omisión, y por eso ninguna familia ha
// consentido nunca el alcance `video`.
//
// ## Por qué esta prueba lee el código fuente
//
// Porque lo que hay que afirmar es una **ausencia en toda la app**, y una
// ausencia no se demuestra montando una pantalla: montando se demuestra lo que
// esa pantalla hace. Es el mismo método del cerrojo de la 026
// (`test/dominio/analisis/la_regla_de_ahora_no_se_duplica_test.dart`) y de la
// frontera del dominio de la 001.
//
// ## La predicción, escrita antes de correrla
//
// Falla afirmando que **ningún** archivo de `lib/` pide `Alcance.video`. Es un
// fallo sobre su afirmación, no sobre algo que no compile: el enum existe desde
// la feature 004 y el parámetro existe desde entonces.
//
// Si PASA antes del cambio, alguien ya lo pedía y la premisa de la spec está
// mal: parar, averiguar dónde, y escribirlo en research.md antes de tocar
// producción.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('alguien en la app pide el alcance de vídeo', () {
    final piden = <String>[];
    final leidos = <String>[];

    for (final entidad in Directory('lib').listSync(recursive: true)) {
      if (entidad is! File || !entidad.path.endsWith('.dart')) continue;
      leidos.add(entidad.path);
      final fuente = entidad.readAsStringSync();
      // Se busca el valor del enum, no la palabra «video»: la palabra aparece
      // en comentarios y en nombres de clase, y una prueba que la contara
      // pasaría sobre una app que solo habla de vídeo sin pedirlo nunca.
      if (fuente.contains('Alcance.video')) piden.add(entidad.path);
    }

    // Primero: que de verdad se haya leído algo. Una prueba que recorre cero
    // archivos y concluye que no hay nada pasa en vacío, que es la trampa que
    // la 025, la 026 y la 027 pagaron cada una a su manera.
    expect(
      leidos.length,
      greaterThan(100),
      reason: 'el recorrido no leyó lib/: la afirmación de abajo no mide nada',
    );

    expect(
      piden,
      isNotEmpty,
      reason:
          'Ningún archivo de lib/ pide Alcance.video, así que el único sitio '
          'que pide consentimiento cae al valor por omisión y ninguna familia '
          'ha consentido nunca el vídeo (FR-001)',
    );
  });
}
