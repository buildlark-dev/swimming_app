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
///
/// ## Lo tercero, y aquí sí se pone: `PN` pone aletas
///
/// Hasta el 2026-12-12 este archivo entero solo restaba, y lo decía con
/// orgullo. Ya no es verdad, y vale la pena decir por qué cambió.
///
/// Una serie puede volverse de **solo patada** por el modificador `PN`, sobre
/// un ejercicio que él marcó sin implemento. Ahí no hay marca que leer: el
/// dato por ejercicio no sabe que esa serie se va a nadar de patada. Se le
/// preguntó con tres salidas —no tocar nada, aletas salvo en pecho, o aletas
/// solo en el bloque inicial— y el 2026-12-12 eligió **aletas salvo en
/// pecho**.
///
/// Lo que pone es **solo un relleno**: si el ejercicio ya declara algo, manda
/// lo suyo. `PN` nunca reemplaza su marca, solo ocupa el hueco que su marca
/// dejó. Y las dos fronteras de antes siguen enteras: en pecho no, y en el
/// bloque central tampoco.
///
/// ### Esto hoy no cambia ningún plan generado
///
/// Y se sabe, porque se midió antes de escribirlo: **el generador nunca
/// escribe `PN`**. Escribe `Modificador.recuperacion` en el cierre y nada
/// más. Las series con patada son las que él teclea en el editor, y ésas no
/// pasan por aquí — ahí el implemento lo pone él en la notación y la app no
/// tiene por qué pisarlo.
///
/// Se le dijo eso antes de escribir una línea, y pidió escribirla igual: para
/// que el día que el generador produzca patada, la regla ya esté y sea la
/// suya en vez de la que a alguien le parezca. Un control en
/// `los_implementos_test.dart` falla el día que el generador empiece a
/// escribir `PN`, que es el día en que esto despierta.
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
  List<Modificador> modificadores = const [],
}) {
  // En el bloque central no se pone nada automáticamente. Antes que nada:
  // vale para lo declarado y para lo que `PN` pondría.
  if (parte == TipoParte.central) return null;

  // **Lo que él marcó manda.** `PN` solo rellena el hueco que su marca dejó.
  final declarado =
      ejercicio.implemento ??
      (modificadores.contains(Modificador.patada) ? Implemento.aletas : null);

  if (declarado == null) return null;

  // En pecho no van aletas, vengan de su marca o de `PN`.
  if (declarado == Implemento.aletas && estiloDeLaSerie == Estilo.pecho) {
    return null;
  }

  return declarado;
}
