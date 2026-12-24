/// **El cerrojo de la no-grabación** (T029, FR-024, invariante I19).
///
/// La D3 decidió que un encuentro virtual NO necesita un alcance de
/// consentimiento nuevo, y todo su fundamento es que **no se graba nada**. Eso
/// convierte «no se graba nada» en una propiedad que hay que hacer cumplir, no
/// en una suposición que hoy resulta cierta: una grabación añadida mañana
/// retiraría en silencio el suelo donde la D3 se apoya, y ninguna familia se
/// habría enterado.
///
/// Por eso la lista de permitidos está **vacía a propósito**. No es que no se
/// haya rellenado: es que no hay ni un sitio donde una grabación de encuentro
/// pueda vivir.
///
/// ## Dónde acaba el alcance de este cerrojo, y lo dice él mismo
///
/// La D1 puso la sala en la herramienta del entrenador —su Meet, su Zoom—, que
/// tiene un botón de grabar que esta app no ve ni puede ver. **El producto
/// garantiza lo que hace ÉL, no lo que hace el entrenador.** Es el mismo límite
/// que la 019 reconoció por escrito para las dos cosas que viven fuera de este
/// repositorio: decirlo es más honesto que dar a entender una garantía que no se
/// tiene.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Lo que delataría una grabación del encuentro.
///
/// Se buscan en `lib/` y en `firebase/functions/src`, que es todo el código que
/// podría producir o guardar una.
const _loQueDelataUnaGrabacion = <String>[
  'grabarElEncuentro',
  'grabacionDelEncuentro',
  'grabacionEnVivo',
  'encuentroGrabado',
  'grabarLaLlamada',
];

/// **Vacía a propósito**: ningún archivo puede introducir una grabación.
const _dondeSePermite = <String>[];

Iterable<File> _todaLaFuente() sync* {
  for (final raiz in ['lib', 'firebase/functions/src']) {
    final d = Directory(raiz);
    if (!d.existsSync()) continue;
    for (final f in d.listSync(recursive: true)) {
      if (f is File && (f.path.endsWith('.dart') || f.path.endsWith('.ts'))) {
        yield f;
      }
    }
  }
}

void main() {
  group('el producto no graba ni guarda nada de un encuentro', () {
    test('ningún archivo introduce una grabación', () {
      // Se lee DENTRO de la prueba: `expect` fuera lanza
      // `OutsideTestException`.
      final fuentes = <String, String>{
        for (final f in _todaLaFuente()) f.path: f.readAsStringSync(),
      };

      // **Guarda anti-vacío.** Sin esto, un cambio en la forma del árbol deja
      // este cerrojo mirando nada y en verde, que es como falló el equivalente
      // de la 020.
      expect(
        fuentes.length,
        greaterThan(100),
        reason: 'solo se leyeron ${fuentes.length} archivos de fuente',
      );

      final encontradas = <String>[];
      for (final entrada in fuentes.entries) {
        if (_dondeSePermite.any(entrada.key.endsWith)) continue;
        // Los comentarios no cuentan: este propio proyecto explica por escrito
        // que no graba, y una afirmación que no excluya la prosa mediría la
        // prosa —el mordisco que ya se llevó la 019b—.
        final codigo = entrada.value
            .split('\n')
            .where((l) => !l.trimLeft().startsWith('//'))
            .join('\n');
        for (final senal in _loQueDelataUnaGrabacion) {
          if (codigo.contains(senal)) {
            encontradas.add('${entrada.key} → $senal');
          }
        }
      }

      expect(
        encontradas,
        isEmpty,
        reason:
            'se ha añadido una grabación del encuentro:\n  '
            '${encontradas.join('\n  ')}\n\n'
            'La D3 decidió que un encuentro virtual no necesita un alcance de '
            'consentimiento nuevo, y TODO su fundamento es que no se graba '
            'nada. Una grabación aquí retira ese fundamento sin que ninguna '
            'familia se entere: o se quita, o hay que volver a preguntarle a '
            'cada familia.\n\n'
            'LÍMITE DE ESTE CERROJO: la sala es el Meet o el Zoom del '
            'entrenador, que tiene un botón de grabar que esta app no ve. Lo '
            'que se garantiza es que EL PRODUCTO no guarda ninguna grabación. '
            'Lo que pase dentro de su sala es entre él y la familia.',
      );
    });

    test('la lista de permitidos está vacía, y eso es la afirmación', () {
      expect(
        _dondeSePermite,
        isEmpty,
        reason:
            'añadir una entrada aquí es decidir que el producto SÍ puede '
            'guardar algo de un encuentro, y eso reabre la D3',
      );
    });

    test('no hay ningún alcance de consentimiento para encuentros', () {
      // Si alguien añadiera uno, la D3 habría cambiado de sentido sin que su
      // razón escrita cambiara.
      final alcance = File(
        'lib/dominio/consentimiento/consentimiento.dart',
      ).readAsStringSync();
      expect(
        alcance,
        isNot(contains('encuentro')),
        reason:
            'la D3 decidió que no hace falta un alcance nuevo PORQUE no se '
            'graba nada; si aparece uno, el fundamento ya no es ese',
      );
    });
  });
}
