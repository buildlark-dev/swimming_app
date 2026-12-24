/// **Ninguna llave que pueda cobrar llega al cliente** (FR-010, FR-011).
///
/// El cerrojo más barato de la feature y el que más caro saldría si faltara.
/// Wompi tiene tres secretos distintos y solo uno es publicable:
///
/// - la **llave pública** tokeniza una tarjeta en el lado de Wompi y no cobra
///   nada: puede viajar, y de hecho tiene que viajar;
/// - la **llave privada** crea fuentes de pago y transacciones: con ella se
///   cobra;
/// - el **secreto de eventos** firma los webhooks: con él se forja un pago.
///
/// Las dos últimas se quedan en el servidor, y ni siquiera ahí escritas: son
/// secretos de despliegue y no hay un solo valor en este repositorio.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Lo que no puede aparecer en nada que se sirva al cliente.
const loQueNoViaja = <String>[
  'WOMPI_PRIVATE_KEY',
  'WOMPI_EVENTS_SECRET',
  'prv_test_',
  'prv_prod_',
  'test_events_',
  'prod_events_',
  'test_integrity_',
  'prod_integrity_',
];

void main() {
  test('CONTROL: el buscador caza una llave plantada', () {
    // Sin esto, el archivo pasaría con una lista mal escrita y nadie lo sabría
    // hasta que hubiera una llave de verdad servida al mundo.
    const plantado = "const clave = 'prv_test_abc123';";
    expect(
      loQueNoViaja.any(plantado.contains),
      isTrue,
      reason: 'el buscador no caza una llave privada evidente',
    );
  });

  test('nada de lo que se sirve al cliente nombra una llave que cobra', () {
    // `lib/` y `web/` son lo que acaba en el dispositivo o en el navegador.
    final servido = <File>[
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      if (Directory('web').existsSync())
        ...Directory('web').listSync(recursive: true).whereType<File>(),
      File('pubspec.yaml'),
    ].where((f) => f.existsSync()).toList();

    expect(
      servido.length,
      greaterThan(100),
      reason: 'el cerrojo no está leyendo lo que se sirve: no mide nada',
    );

    final encontradas = <String>[];
    for (final archivo in servido) {
      final String contenido;
      try {
        contenido = archivo.readAsStringSync();
      } on FileSystemException {
        continue; // Un binario; no es donde vive una llave de texto.
      }
      for (final prohibida in loQueNoViaja) {
        if (contenido.contains(prohibida)) {
          encontradas.add('${archivo.path.replaceAll(r'\', '/')}: $prohibida');
        }
      }
    }

    expect(
      encontradas,
      isEmpty,
      reason: 'algo que se sirve al cliente nombra una llave que cobra: '
          '${encontradas.join('; ')}',
    );
  });

  test('ni hay un solo valor de secreto en todo el repositorio', () {
    // Los secretos se declaran por nombre con `defineSecret` y se inyectan al
    // desplegar. Que el nombre aparezca en el servidor es correcto; que
    // aparezca un **valor** no lo es en ninguna parte.
    final servidor = Directory('firebase/functions/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.ts'))
        .toList();
    expect(servidor, isNotEmpty);

    final valores = <String>[];
    for (final archivo in [
      ...servidor,
      File('firebase/firestore.rules'),
      File('firebase/storage.rules'),
      File('firebase.json'),
    ].where((f) => f.existsSync())) {
      final contenido = archivo.readAsStringSync();
      // Un prefijo seguido de algo: el nombre de la variable de entorno no
      // lleva prefijo, así que esto solo caza valores.
      for (final prefijo in [
        'prv_test_',
        'prv_prod_',
        'test_events_',
        'prod_events_',
        'pub_prod_',
      ]) {
        if (contenido.contains(prefijo)) {
          valores.add('${archivo.path.replaceAll(r'\', '/')}: $prefijo');
        }
      }
    }

    expect(
      valores,
      isEmpty,
      reason: 'hay un valor de secreto escrito en el repositorio: '
          '${valores.join('; ')}',
    );
  });

  test('el callable de pago solo devuelve la llave pública', () {
    // Lo que el servidor contesta al cliente, leído de su código. La llave
    // pública es la única de las tres que puede cruzar, y lo que el cliente
    // hace con ella es abrir el formulario de Wompi.
    final codigo = File('firebase/functions/src/suscripcion.ts')
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .where((l) => !l.trimLeft().startsWith('*'))
        .where((l) => !l.trimLeft().startsWith('/*'))
        .join('\n');

    // El bloque del callable, desde su declaración hasta el final del archivo
    // sería demasiado ancho; se acota al cuerpo del `return`.
    final desde = codigo.indexOf('export const pagarSuscripcion');
    expect(desde, greaterThan(0), reason: 'no se encontró el callable');
    final hasta = codigo.indexOf('export interface EventoDeWompi');
    expect(hasta, greaterThan(desde), reason: 'no se encontró el final');
    final cuerpo = codigo.substring(desde, hasta);

    expect(cuerpo, contains('LLAVE_PUBLICA_WOMPI.value()'));
    expect(
      cuerpo,
      isNot(contains('LLAVE_PRIVADA_WOMPI.value()')),
      reason: 'el callable devuelve o usa la llave privada',
    );
    expect(
      cuerpo,
      isNot(contains('SECRETO_DE_EVENTOS_WOMPI.value()')),
      reason: 'el callable toca el secreto de eventos',
    );
  });
}
