/// Qué quiere decir una palabra de la sesión.
///
/// **El hallazgo 1 de su recorrido del 2026-12-16.** Sus palabras: «los nombres
/// de los ejercicios y las siglas de intensidades puede que una persona no las
/// entienda, no sabe qué significan. Aunque se explique cómo se hace no sabe
/// qué dice la palabra».
///
/// Lo que distingue es fino y es el centro de este archivo: la app ya explica
/// **cómo se hace** un ejercicio. Lo que no explica es **qué dice la palabra**.
/// Saber que `CAUCHO` se despliega a «Banda elástica» no le dice a nadie qué es
/// una banda elástica ni para qué se ata.
///
/// **No hay tabla nueva.** Cada familia de término ya tenía exactamente una
/// casa y ninguna palabra pertenece a dos, así que el FR-008 se cumple
/// enrutando y no fusionando:
///
/// | Familia | Dónde vive |
/// |---|---|
/// | intensidad | `Zona`, y **ya trae significado** (medido en la 025, T016) |
/// | ejercicio | `Biblioteca` |
/// | implemento | `Implemento` |
/// | modificador | `Modificador` |
/// | lo que él aclare | `Glosario`, en sus términos incorporados |
///
/// **Y la app no inventa ninguno.** Es el principio IV, y también la regla R3
/// que la feature 002 ya escribió en la cabecera del glosario: «un término
/// ausente del glosario y de la Biblioteca se trata como desconocido: se
/// pregunta, no se supone». El FR-006 es esa regla dicha para quien lee en vez
/// de para el analizador.
library;

import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';

/// De qué clase de palabra se trata.
enum FamiliaDeTermino {
  intensidad('intensidad'),
  ejercicio('ejercicio'),
  implemento('implemento'),
  modificador('modificador'),
  aclarado('término aclarado');

  const FamiliaDeTermino(this.nombre);

  final String nombre;
}

/// Lo que se sabe de una palabra. Tres respuestas y ninguna más.
sealed class SignificadoDeTermino {
  const SignificadoDeTermino();
}

/// La palabra tiene significado escrito.
class SignificadoEncontrado extends SignificadoDeTermino {
  const SignificadoEncontrado({
    required this.termino,
    required this.familia,
    required this.queEs,
    this.comoSeHace = '',
  });

  final String termino;
  final FamiliaDeTermino familia;

  /// Qué dice la palabra. **Esto es lo que faltaba.**
  final String queEs;

  /// Cómo se hace, cuando la casa de esa familia lo tenía.
  ///
  /// Vacío no es un fallo: va aparte porque son dos cosas distintas, y
  /// confundirlas es justo lo que él señaló.
  final String comoSeHace;
}

/// La palabra se reconoce, pero su significado no está escrito.
///
/// **Esto es lo que hace entregable la feature antes de que él escriba uno
/// solo.** Decirlo por su nombre es más de lo que hay hoy, donde preguntar no
/// se puede. Lo que esta clase NO hace nunca es componer una definición.
class SinSignificadoTodavia extends SignificadoDeTermino {
  const SinSignificadoTodavia({
    required this.termino,
    required this.familia,
    this.comoSeHace = '',
  });

  final String termino;
  final FamiliaDeTermino familia;

  /// Lo que sí se sabe, si algo. Se enseña **etiquetado como lo que es**, para
  /// que nadie lo lea como el significado que falta.
  final String comoSeHace;
}

/// El texto no es vocabulario: no hay nada que preguntar.
class NoEsUnTermino extends SignificadoDeTermino {
  const NoEsUnTermino(this.texto);

  final String texto;
}

/// Busca qué quiere decir una palabra, en su casa y en ninguna otra.
///
/// El orden importa poco porque ninguna palabra está en dos familias, pero las
/// aclaradas van primero: si él escribió algo sobre un término, eso manda.
SignificadoDeTermino significadoDe(
  String termino, {
  required Glosario glosario,
  required Biblioteca biblioteca,
}) {
  final limpio = termino.trim();
  if (limpio.isEmpty) return NoEsUnTermino(termino);

  // 1. Lo que él aclaró, que manda sobre todo lo demás.
  final aclarado = glosario.incorporado(limpio);
  if (aclarado != null) {
    return SignificadoEncontrado(
      termino: limpio,
      familia: FamiliaDeTermino.aclarado,
      queEs: aclarado.definicion,
    );
  }

  // 2. Las intensidades, que ya venían contestadas (T016).
  for (final zona in Zona.values) {
    if (zona.abreviatura.toUpperCase() == limpio.toUpperCase()) {
      return SignificadoEncontrado(
        termino: zona.abreviatura,
        familia: FamiliaDeTermino.intensidad,
        queEs: '${zona.nombre}. ${zona.descripcion}',
      );
    }
  }

  // 3. Los ejercicios: la Biblioteca tiene cómo se hacen, no qué dicen.
  final encontrado = biblioteca.buscar(limpio);
  if (encontrado is EjercicioEncontrado) {
    return SinSignificadoTodavia(
      termino: encontrado.ejercicio.nombre,
      familia: FamiliaDeTermino.ejercicio,
      comoSeHace: encontrado.ejercicio.descripcion,
    );
  }

  // **Un nombre que existe en varios estilos sigue siendo un ejercicio.**
  // `FLECHA` está en libre, espalda y mariposa, así que la Biblioteca lo
  // devuelve ambiguo. Para escribir un plan esa ambigüedad importa —la
  // 002 la rechaza a propósito—, pero para preguntar qué significa la
  // palabra no: la palabra es la misma en los tres. Tratarlo como
  // desconocido diría que no sabemos qué es, y sí lo sabemos.
  if (encontrado is EjercicioAmbiguo) {
    return SinSignificadoTodavia(
      termino: encontrado.nombreBase,
      familia: FamiliaDeTermino.ejercicio,
    );
  }

  // 4. Implementos y modificadores: solo tienen la etiqueta desplegada, que es
  //    exactamente lo que la spec dice que no basta.
  final implemento = glosario.implemento(limpio);
  if (implemento != null) {
    return SinSignificadoTodavia(
      termino: implemento.abreviatura,
      familia: FamiliaDeTermino.implemento,
      comoSeHace: implemento.nombre,
    );
  }

  final modificador = glosario.modificador(limpio);
  if (modificador != null) {
    return SinSignificadoTodavia(
      termino: modificador.abreviatura,
      familia: FamiliaDeTermino.modificador,
      comoSeHace: modificador.nombre,
    );
  }

  return NoEsUnTermino(limpio);
}

/// Las palabras que aparecen en una parte, sin repetir y en su orden.
///
/// **Se saca de las series y no del texto pintado.** Leer la pantalla para
/// saber qué palabras hay sería una segunda fuente: bastaría cambiar cómo se
/// escribe una línea para que un término dejara de poder preguntarse.
List<String> terminosDe(Parte parte) {
  final vistos = <String>{};
  final orden = <String>[];

  void anotar(String? termino) {
    if (termino == null || termino.trim().isEmpty) return;
    final clave = termino.trim().toUpperCase();
    if (vistos.add(clave)) orden.add(termino.trim());
  }

  for (final serie in parte.series) {
    anotar(serie.ejercicio?.nombreBase);
    anotar(serie.zona?.abreviatura);
    for (final implemento in serie.implementos) {
      anotar(implemento.abreviatura);
    }
    for (final modificador in serie.modificadores) {
      anotar(modificador.abreviatura);
    }
    for (final tramo in serie.tramos) {
      anotar(tramo.ejercicio?.nombreBase);
      anotar(tramo.zona?.abreviatura);
    }
  }

  return orden;
}
