/// **I25: ningún lugar que no sea la piscina fija se guarda más allá de su
/// propia reserva.**
///
/// Molde: el cerrojo de no-grabación de la 021. Como aquel, **su mensaje de
/// fallo dice DÓNDE ACABA SU ALCANCE**: esto lee la fuente de este repositorio y
/// no puede ver lo que una función de servidor escriba fuera de ella, ni lo que
/// un documento de Firestore acumule por otra vía. Un cerrojo que no nombra su
/// límite invita a confiar en él más de lo que aguanta.
///
/// **Se mide AÑADIENDO, no quitando**: contra un código con un solo campo de
/// lugar, quitar la comprobación pasaría EN VACÍO. El control 11 añade un
/// segundo campo de lugar a una entidad y comprueba que esto se cae. Mismo
/// movimiento con que la 019b midió su cerrojo de la segunda ruta de subida.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _sinComentarios(File archivo) => archivo
    .readAsLinesSync()
    .where((l) {
      final t = l.trimLeft();
      return !t.startsWith('//') && !t.startsWith('*') && !t.startsWith('/*');
    })
    .join('\n');

String _nombre(File archivo) =>
    archivo.path.replaceAll(r'\', '/').split('/').last;

void main() {
  test('un lugar vive en la reserva y en ningún sitio más', () {
    final fuentes = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    expect(
      fuentes.length,
      greaterThan(100),
      reason: 'no se recorrió lib/: con pocos archivos esto pasaría en vacío',
    );

    // Los sitios donde un lugar SÍ puede vivir: la hora que lo ofrece y la cita
    // que lo copió al comprarse. Ambos mueren con su reserva.
    const dondeSiPuede = <String>{'cita.dart'};

    final culpables = <String>[];
    for (final archivo in fuentes) {
      // **Nombre ENTERO del archivo**, nunca `endsWith`: la compuerta de la 021
      // acusó al archivo equivocado porque `pantalla_niveles.dart` también
      // termina en `niveles.dart`.
      final nombre = _nombre(archivo);
      if (dondeSiPuede.contains(nombre)) continue;

      final fuente = _sinComentarios(archivo);
      // Un campo de lugar declarado en una entidad: `final String lugar` o
      // `String? direccion`, con cualquier nulabilidad.
      final declara = RegExp(
        r'final\s+String\??\s+(lugar|direccion|direccionDeCasa)\b',
      );
      if (declara.hasMatch(fuente)) culpables.add(nombre);
    }

    expect(
      culpables,
      isEmpty,
      reason:
          'un lugar se declara fuera de la reserva, en: ${culpables.join(', ')}. '
          'Dónde va a estar una menor a una hora dada es un dato personal de '
          'los sensibles, y acumularlo es lo que la I25 impide: la siguiente '
          'cita vuelve a preguntarlo.\n\n'
          'ALCANCE DE ESTE CERROJO: lee la fuente Dart de este repositorio. '
          'NO ve lo que una función de servidor escriba, ni lo que un documento '
          'de Firestore acumule por otra vía, ni un lugar que llegue en un '
          'campo con otro nombre. Para esos hay reglas, no este cerrojo.',
    );
  });
}
