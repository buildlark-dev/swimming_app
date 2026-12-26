/// **El conjunto A, afirmado junto por UN SOLO ayudante** (feature 029, T030).
///
/// Las cuatro situaciones de una hora pagada son **mutuamente excluyentes**, y
/// por eso se afirma presencia de una **con ausencia de las otras tres** en un
/// solo sitio: ninguna prueba las escribe a mano, para que no se pueda olvidar
/// una al afirmar la exclusión.
///
/// Es la forma de la 022, la que cazó el fallo de claves duplicadas que vio el
/// recorrido.
///
/// ## El par que NUNCA se colapsa, y por qué importa tanto
///
/// `la-hora-se-perdio-$horaId` dice que **pagó y perdió la hora**;
/// `espacio-ya-tomado-$horaId` dice que **no ha pagado nada** y escoja otra.
/// Confundirlas le dice a una familia que perdió dinero cuando no, o que no
/// cuando sí. Es la misma clase de error que el par
/// `hora-ya-reservada`/`hora-pasada` de la 022, que mentía **en las dos
/// direcciones**.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Las cuatro del conjunto A, en un sitio.
const estadosDeLaHora = <String>[
  'pago-en-camino',
  'la-hora-se-perdio',
  'espacio-ya-tomado',
  'cita-confirmada',
];

/// Casa la clave tal cual **o con el id pegado detrás**.
///
/// Las de una hora llevan su id —`pago-en-camino-h7`— desde que dos horas en el
/// mismo estado dieron dos hijos con la misma clave y Flutter tiró la pantalla
/// entera con «Duplicate keys found».
Finder porClaveDeEstado(String clave) => find.byWidgetPredicate(
      (w) {
        final k = w.key;
        return k is ValueKey<String> &&
            (k.value == clave || k.value.startsWith('$clave-'));
      },
      description: 'clave «$clave» (o «$clave-<id>»)',
    );

/// **Esta y NINGUNA de las otras tres.**
void soloEsteEstadoDeLaHora(String clave) {
  expect(
    estadosDeLaHora.contains(clave),
    isTrue,
    reason: '«$clave» no es del conjunto A: si es un estado nuevo, se añade '
        'arriba, porque un estado fuera de la lista no se excluye con nada',
  );
  expect(porClaveDeEstado(clave), findsOneWidget, reason: 'falta «$clave»');
  for (final otra in estadosDeLaHora) {
    if (otra == clave) continue;
    expect(
      porClaveDeEstado(otra),
      findsNothing,
      reason: 'con «$clave» presente, «$otra» también salió: los cuatro '
          'estados son mutuamente excluyentes y dos a la vez mienten. Y si el '
          'par la-hora-se-perdio / espacio-ya-tomado sale junto, le está '
          'diciendo a una familia que perdió dinero y que no lo perdió a la vez',
    );
  }
}
