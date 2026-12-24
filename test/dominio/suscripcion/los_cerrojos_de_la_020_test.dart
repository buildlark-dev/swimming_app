/// Los hechos de esta feature que tienen que seguir siendo verdad.
///
/// **Cerrojos que leen el código, no argumentos sobre él.** Es lo único que ha
/// funcionado en este proyecto: el control 2 de la 019 cazó lo que un
/// razonamiento no habría cazado, y su control 11 demostró lo contrario —una
/// distinción escrita, comentada y arrastrada durante nueve features sin que
/// una sola prueba la ejercitara—.
///
/// Cada uno lleva su propia guarda contra el vacío, porque un cerrojo que no
/// encuentra nada se lee igual que un código limpio.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String sinComentarios(String ruta) => File(ruta)
    .readAsLinesSync()
    .where((l) => !l.trimLeft().startsWith('//'))
    .where((l) => !l.trimLeft().startsWith('///'))
    .where((l) => !l.trimLeft().startsWith('*'))
    .where((l) => !l.trimLeft().startsWith('/*'))
    .join('\n');

void main() {
  test('ninguna regla deja a un cliente escribir lo que otorga un nivel', () {
    // La escritura más valiosa del sistema. Quien pudiera hacerla se pondría
    // `premium` en su propio documento y la app se lo entregaría.
    final reglas = File('firebase/firestore.rules').readAsStringSync();
    expect(
      reglas.length,
      greaterThan(5000),
      reason: 'no se leyeron las reglas: no mide nada',
    );

    final bloque = reglas.substring(
      reglas.indexOf('match /suscripciones/{nadadorId}'),
      reglas.indexOf('match /mesesGastados'),
    );
    expect(
      bloque.length,
      greaterThan(200),
      reason: 'no se encontró el bloque de suscripciones',
    );

    final codigo = bloque
        .split('\n')
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');

    // Las cuatro escrituras, negadas una a una. Negarlas con un `write` de
    // golpe se lee igual pero deja de contarse en el diff cuando alguien
    // levanta una sola.
    for (final escritura in ['create', 'update', 'delete']) {
      expect(
        codigo,
        contains('allow $escritura: if false;'),
        reason: 'la suscripción admite $escritura desde un cliente',
      );
    }
    expect(
      codigo,
      isNot(contains('allow write:')),
      reason: 'las escrituras están negadas en bloque: levantar una sola '
          'dejaría de verse',
    );

    // Y el cupo tampoco: bajarlo a cero abriría plazas que no existen.
    final cupo = reglas.substring(reglas.indexOf('match /cupos/{nivel}'));
    for (final escritura in ['create', 'update', 'delete']) {
      expect(cupo, contains('allow $escritura: if false;'));
    }
  });

  test('la suscripción no nombra comunidadId en ninguna parte', () {
    // I2. La pertenencia tiene una sola casa, en `nadadores/{id}`, y es de la
    // feature 012. Copiarla aquí obligaría a barrer esta colección cada vez
    // que alguien entra o sale de una comunidad, y a que las dos copias
    // estuvieran de acuerdo para siempre.
    final escritor = sinComentarios('firebase/functions/src/suscripcion.ts');
    expect(escritor.length, greaterThan(2000));
    expect(
      escritor,
      isNot(contains('comunidadId')),
      reason: 'el servidor escribe comunidadId en la suscripción',
    );

    final entidad = sinComentarios('lib/dominio/suscripcion/suscripcion.dart');
    expect(entidad.length, greaterThan(500));
    expect(entidad, isNot(contains('comunidadId')));
  });

  test('FR-032: ni un precio, nivel o cupo en un registro', () {
    // Lo que se registra de un cobro es qué pasó, nunca cuánto ni de quién.
    // Un registro con el importe al lado de una nadadora es el expediente
    // económico de una menor en un sitio que nadie pensó como tal.
    final codigo = sinComentarios('firebase/functions/src/suscripcion.ts');

    final registros = RegExp(r'logger\.\w+\(([^;]*?)\);', dotAll: true)
        .allMatches(codigo)
        .map((m) => m.group(1)!)
        .toList();

    expect(
      registros,
      isNotEmpty,
      reason: 'no se encontró ni un registro: el cerrojo no mide nada',
    );

    for (final registro in registros) {
      for (final prohibido in [
        'centavos',
        'precioAlMes',
        'precioAlAno',
        'nadadorId',
        'nivel',
        'plazas',
        'fuenteDePago',
      ]) {
        expect(
          registro,
          isNot(contains(prohibido)),
          reason: 'un registro lleva «$prohibido»: $registro',
        );
      }
    }
  });

  test('el cliente no habla con Wompi en ninguna parte', () {
    // FR-010. Lo que el cliente hace es pedirle al servidor dónde pagar; a
    // Wompi lo llama el servidor, con la llave que no viaja.
    final deLib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(deLib.length, greaterThan(100));

    final hablan = <String>[];
    for (final archivo in deLib) {
      final codigo = archivo
          .readAsLinesSync()
          .where((l) => !l.trimLeft().startsWith('//'))
          .where((l) => !l.trimLeft().startsWith('///'))
          .join('\n');
      if (codigo.contains('wompi.co') || codigo.contains('payment_source')) {
        hablan.add(archivo.path.replaceAll(r'\', '/'));
      }
    }
    expect(
      hablan,
      isEmpty,
      reason: 'algo del cliente habla con Wompi: ${hablan.join(', ')}',
    );
  });

  test('LO QUE ESTA FEATURE NO PUEDE PROBAR, y lo dice al fallar', () {
    // **Un guardián que admite su punto ciego vale más que uno que insinúa una
    // cobertura que no tiene.** Es la forma que tomó la T055 de la 019 y
    // funcionó: en vez de pasar en silencio, esta prueba obliga a que lo que
    // no se puede probar aquí esté escrito donde se lea.
    //
    // Dos cosas, y ninguna es un descuido:
    //
    // 1. **Que una fuente de pago guardada se pueda cobrar OTRA VEZ.** Wompi
    //    publica tarjetas de prueba para transacciones sueltas y **ningún
    //    flujo de tarjeta en archivo**, así que el camino de la renovación no
    //    se puede recorrer de extremo a extremo contra su sandbox. Lo que sí
    //    está probado es todo lo demás: que la tarea encuentra a quién cobrar,
    //    con cuánto, y que no cobra a quien canceló.
    //
    // 2. **Que la tarea programada corra a tiempo en producción.** Nada de
    //    este repositorio puede afirmar que algo corrió en producción.
    //
    // Las dos se difieren al recorrido común de las 019–022, y esta prueba
    // falla si ese registro desaparece.
    final doc = File(
      'docs/metodologia/2026-12-23-lo-que-el-cobro-no-puede-probar.md',
    );
    expect(
      doc.existsSync(),
      isTrue,
      reason: 'NO SE PUEDE PROBAR AQUÍ que una fuente de pago guardada se '
          'cobre otra vez (Wompi no publica flujo de tarjeta en archivo) ni '
          'que la tarea programada corra a tiempo en producción. Las dos '
          'tienen que quedar escritas en '
          'docs/metodologia/2026-12-23-lo-que-el-cobro-no-puede-probar.md y '
          'ese archivo no está.',
    );

    final texto = doc.readAsStringSync();
    expect(
      texto,
      contains('tarjeta en archivo'),
      reason: 'el documento no nombra el primer punto ciego',
    );
    expect(
      texto,
      contains('recorrido'),
      reason: 'el documento no dice a dónde se difieren',
    );
    expect(
      texto.length,
      greaterThan(800),
      reason: 'el documento está, pero no dice nada',
    );
  });
}
