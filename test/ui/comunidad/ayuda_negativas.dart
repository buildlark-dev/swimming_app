/// **Las cinco negativas, afirmadas juntas por un solo ayudante**
/// (feature 028, T034).
///
/// ## Por qué un solo ayudante y no cinco afirmaciones sueltas
///
/// Son **mutuamente excluyentes**: solo una puede estar en pantalla a la vez.
/// Afirmar la presencia de una sin afirmar la ausencia de las otras deja pasar
/// el caso en que aparecen dos, que es lo que el recorrido del 2026-12-24
/// encontró de verdad —claves duplicadas tumbando la pantalla entera—.
///
/// Y por eso va en **un** ayudante: cinco afirmaciones repetidas en cada prueba
/// es cinco sitios donde olvidarse de una. Es la forma de la 022.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Las cinco, en orden. Añadir una sexta aquí la mete en **todas** las pruebas
/// que usan el ayudante, que es el punto.
const negativas = <String>[
  'invitacion-caducada',
  'invitacion-retirada',
  'invitacion-no-encontrada',
  'ya-perteneces-a-otra',
  'sin-invitaciones-pendientes',
];

/// Afirma que está **esta** y **ninguna de las otras cuatro**.
///
/// Pasar `null` afirma que no hay ninguna, que es lo que tiene que pasar cuando
/// nada ha fallado.
void soloEstaNegativa(String? cual) {
  if (cual != null) {
    expect(
      negativas.contains(cual),
      isTrue,
      reason:
          '«$cual» no está en la lista de negativas; o se escribió mal o '
          'hay una clave nueva que esta lista no conoce',
    );
    // **Primero que existe lo que se va a mirar** (017).
    expect(
      find.byKey(Key(cual)),
      findsOneWidget,
      reason: 'falta la negativa que esta prueba espera: $cual',
    );
  }

  for (final otra in negativas) {
    if (otra == cual) continue;
    expect(
      find.byKey(Key(otra)),
      findsNothing,
      reason:
          'sobra «$otra»: las cinco negativas son mutuamente excluyentes, '
          'y dos a la vez es lo que tumbó una pantalla entera el 2026-12-24',
    );
  }
}

/// Las dos que **nunca** se colapsan en un mensaje (FR-015).
///
/// Son cosas distintas que faltan: una manda al entrenador a ella, la otra a su
/// acudiente. Confundirlas es la misma clase de error que el par
/// `hora-ya-reservada` / `hora-pasada` de la 022, que mentía en las dos
/// direcciones.
void faltaLoQueFalta({
  required bool laAceptacion,
  required bool elConsentimiento,
}) {
  expect(
    find.byKey(const Key('falta-que-acepte')),
    laAceptacion ? findsOneWidget : findsNothing,
  );
  expect(
    find.byKey(const Key('falta-el-consentimiento')),
    elConsentimiento ? findsOneWidget : findsNothing,
  );
}
