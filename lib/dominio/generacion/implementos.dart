/// Qué implemento lleva una serie, en un solo sitio.
///
/// Hallazgo 10 de la tanda de correcciones: el generador no escribía ningún
/// implemento, aunque la sección 10 de la metodología los declara y su corpus
/// los usa en casi todas las sesiones. Lo único que escribía era
/// `Modificador.recuperacion`.
///
/// ## La decisión está en los datos, no aquí
///
/// Esto **no** deduce nada. Cada ejercicio de la Biblioteca lleva su
/// `implemento` porque el entrenador clasificó los setenta a mano el
/// 2026-12-12, y su marca es el implemento, no una familia de la que derivar
/// uno:
///
/// > «que yo marqué sólo patada no es que el ejercicio se haga sólo en patada
/// > sino que es para expresar que el ejercicio lleva Aletas»
///
/// Así que aquí no hay regla del 90 %: hay 31 ejercicios con aletas, 3 con
/// palas y 36 sin nada, decididos uno por uno. Lo que queda en este archivo son
/// las dos cosas que **sí** dependen del contexto y que un dato por ejercicio
/// no puede saber.
///
/// ## Lo primero: en pecho no van aletas
///
/// Su excepción, dicha por él. Y en el catálogo ya se cumple sola —`FLECHA`
/// lleva aletas en libre, espalda y mariposa y ninguno en pecho, puesto a
/// mano—, así que esta guarda solo puede dispararse cuando un ejercicio que la
/// Biblioteca archiva como **General** se nada en pecho. Es el único caso vivo,
/// y existe: cinco de los que llevan aletas son generales.
///
/// La guarda solo puede **quitar** un implemento, nunca poner uno. Una regla
/// que solo resta no puede inventar nada, y eso la hace segura de un modo que
/// una que sume no sería.
///
/// ## Lo segundo: en el bloque central no se pone nada
///
/// También su decisión, del 2026-12-09, preguntada y contestada: «Ninguno
/// automático: los pones tú». El bloque central es donde está el trabajo
/// principal de la sesión y donde el implemento cambia lo que se entrena, no
/// cómo se siente un ejercicio técnico. Ahí decide él.
library;

import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

/// El implemento que el generador escribe, o nulo si no escribe ninguno.
///
/// [estiloDeLaSerie] es el estilo **en el que se nada la serie**, no el que la
/// Biblioteca le asigna al ejercicio. Importa: para un ejercicio general, el
/// catálogo no dice en qué estilo se hace, y la excepción del pecho habla de
/// lo que se nada. Era la lectura que la spec tomó, y resultó ser la única con
/// la que la excepción se aplica alguna vez.
Implemento? implementoPara({
  required Ejercicio ejercicio,
  required Estilo estiloDeLaSerie,
  required TipoParte parte,
}) {
  // En el bloque central no se pone nada automáticamente.
  if (parte == TipoParte.central) return null;

  final declarado = ejercicio.implemento;
  if (declarado == null) return null;

  // En pecho no van aletas. Solo quita, nunca pone.
  if (declarado == Implemento.aletas && estiloDeLaSerie == Estilo.pecho) {
    return null;
  }

  return declarado;
}
