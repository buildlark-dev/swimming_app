/// Leer los mesociclos de un macrociclo, **diciendo cuáles no se pudieron
/// leer**.
///
/// ## Por qué existe este archivo
///
/// Hasta la feature 024, el HUB leía los mesociclos así:
///
/// ```dart
/// for (final id in macrociclo.mesociclos) {
///   final plan = await planes.obtener(id);
///   if (plan != null) mesociclos.add(plan);
/// }
/// ```
///
/// **Un mesociclo que no se podía leer desaparecía del macrociclo.** Uno de
/// cuatro se enseñaba como tres, numerados del uno al tres, sin que faltara
/// nada en pantalla. Eso no es esconder un fallo: es dar una respuesta
/// verosímil y falsa, que es peor, porque un hueco se nota y una respuesta
/// completa y equivocada no.
///
/// Y una línea antes:
///
/// ```dart
/// if (macrociclo == null) return;
/// ```
///
/// El macrociclo entero no se podía leer y **el botón no hacía nada**: una
/// pulsación indistinguible de una que no registró.
///
/// El FR-008 de esta feature dice que «no hay ninguna» y «no se pudieron leer»
/// son afirmaciones distintas y que la pantalla tiene que distinguirlas. Este
/// archivo es de dónde saca la diferencia.
///
/// ## Lo que NO hace
///
/// **No cambia cómo se lee.** Leer un plan por su identificador, con sus
/// sesiones, es lo que la feature 023 arregló como A1, y está bien. Lo único
/// que cambia aquí es qué pasa cuando esa lectura falla.
library;

import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

/// Los mesociclos de un macrociclo, y las posiciones que no se pudieron leer.
class MesociclosLeidos {
  const MesociclosLeidos({required this.leidos, required this.noSeLeyeron});

  /// Los que sí, en el orden del macrociclo.
  final List<Plan> leidos;

  /// Las **posiciones** dentro de `Macrociclo.mesociclos` que fallaron.
  ///
  /// Posiciones y no identificadores: es lo que la pantalla necesita para
  /// decir «el segundo de los cuatro» sin nombrar un documento que el
  /// entrenador no ve.
  final Set<int> noSeLeyeron;

  /// Si alguno falló. Lo que la pantalla usa para no callárselo.
  bool get hayAlgunoSinLeer => noSeLeyeron.isNotEmpty;
}

/// Lee los mesociclos uno a uno y **no se traga ningún fallo**.
///
/// Un identificador que no devuelve plan, y uno cuya lectura revienta, cuentan
/// los dos como «no se pudo leer»: desde fuera son lo mismo —el mesociclo que
/// el macrociclo señala no está delante— y tratarlos distinto daría dos
/// mensajes para un solo hecho.
Future<MesociclosLeidos> leerLosMesociclos({
  required Macrociclo macrociclo,
  required RepositorioPlanes planes,
}) async {
  final leidos = <Plan>[];
  final fallaron = <int>{};

  for (var i = 0; i < macrociclo.mesociclos.length; i++) {
    try {
      final plan = await planes.obtener(macrociclo.mesociclos[i]);
      if (plan == null) {
        fallaron.add(i);
      } else {
        leidos.add(plan);
      }
    } on Object {
      // **Cualquier fallo, no solo `FalloDeDatos`.** El cliente de Firestore
      // lanza lo que le parece, y el recorrido de la 018 ya se encontró un
      // `TypeError` donde se esperaba otra cosa. Lo que importa aquí no es qué
      // falló, es que este mesociclo no está.
      fallaron.add(i);
    }
  }

  return MesociclosLeidos(leidos: leidos, noSeLeyeron: fallaron);
}
