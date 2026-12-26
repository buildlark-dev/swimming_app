/// **El conjunto B, afirmado junto por UN SOLO ayudante** (feature 029, T042).
///
/// Los cuatro avisos de `AvisoDeMiCita` son **mutuamente excluyentes**: se
/// afirma presencia de uno con **ausencia de los otros tres**, en un solo sitio.
///
/// `sin-avisos-de-citas` entra en el conjunto por la misma razón que los demás:
/// «no hay avisos» y «el aviso no se construyó» se verían iguales sin él, que es
/// el defecto que la 022 arregló con la lectura fallida de las horas.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los cuatro del conjunto B, en un sitio.
const avisosDeCitas = <String>[
  'aviso-de-mi-cita',
  'aviso-pago-en-camino',
  'aviso-hora-perdida',
  'sin-avisos-de-citas',
];

Finder porClaveDeAviso(String clave) => find.byWidgetPredicate(
      (w) {
        final k = w.key;
        return k is ValueKey<String> && k.value == clave;
      },
      description: 'clave «$clave»',
    );

/// **Este y NINGUNO de los otros tres.**
void soloEsteAviso(String clave) {
  expect(
    avisosDeCitas.contains(clave),
    isTrue,
    reason: '«$clave» no es del conjunto B: un aviso fuera de la lista no se '
        'excluye con nada',
  );
  expect(porClaveDeAviso(clave), findsOneWidget, reason: 'falta «$clave»');
  for (final otro in avisosDeCitas) {
    if (otro == clave) continue;
    expect(
      porClaveDeAviso(otro),
      findsNothing,
      reason: 'con «$clave» presente, «$otro» también salió: los cuatro avisos '
          'son mutuamente excluyentes y dos a la vez mienten',
    );
  }
}
