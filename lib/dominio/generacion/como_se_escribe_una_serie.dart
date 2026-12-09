/// Cómo se escribe una serie: en qué distancia y en cuántas repeticiones.
///
/// ## Lo que esto viene a quitar
///
/// El motor convertía unos metros en repeticiones probando 400, 200, 100, 50 y
/// 25, quedándose con la primera que dividiera exacto con doce repeticiones o
/// menos, y **emitiendo una sola repetición de todo** cuando ninguna encajaba.
/// De ahí salían las tres cosas que el recorrido del 2026-12-08 encontró con
/// 2 850 pruebas en verde:
///
/// ```
/// 650 O. KICK (A1)      ← un drill continuo de 650 metros
/// 11×50 Nado Libre (A2) ← once cincuentas
/// 575 Nado Libre (A2)   ← un 575 suelto
/// ```
///
/// Las suyas se leen así:
///
/// ```
/// 300 Nado Libre (A1)
/// 8×50 TEC E / 20"  →  2×ROLIDO · 2×ROLIDO CON 1 BRAZO · 2×MANO AL CIELO · 2×TOCANDO FRENTE
/// 6×100 Nado Libre A2 / 1'40"  +  2×50 Nado Espalda A1
/// ```
///
/// ## Tres reglas, no una, y son del entrenador (2026-12-08)
///
/// 1. **La serie principal sale de la prueba objetivo.** Modelar la prueba es
///    el paso 2 de la sección 4 y es suyo; la distancia en que se escribe el
///    trabajo central se sigue de ella. Sus sesiones de 800 Libre se escriben
///    en 100.
/// 2. **El trabajo técnico se escribe corto, siempre.** Un drill se hace en 25
///    o en 50; no existe un drill de 400. Eso no depende de la categoría más
///    que en el extremo: Iniciación trabaja en 25.
/// 3. **El resto sale de la categoría y lo estrecha la fase.** El volumen por
///    sesión dice qué sostiene —una Iniciación de 600 m no aguanta un 5×200,
///    un Alto Rendimiento de 5 500 no se escribe en cincuentas— y la
///    intensidad acorta: Acumulación tira a lo largo, Realización a lo corto.
///
/// Y cuando los metros de un bloque no caben en una serie limpia, **se parte
/// en compuesta, de mayor a menor**: `400 + 4×100 + 8×50`, que es su propio
/// ejemplo.
///
/// Pura y total: ni reloj, ni azar, ni red.
library;

import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Una serie escrita: tantas repeticiones de tanta distancia.
class SerieEscrita {
  const SerieEscrita(this.repeticiones, this.distancia);

  final int repeticiones;
  final int distancia;

  int get metros => repeticiones * distancia;

  @override
  String toString() =>
      repeticiones == 1 ? '$distancia' : '$repeticiones×$distancia';
}

/// Lo más largo que se admite en una sola repetición. Más allá deja de ser una
/// serie y pasa a ser un nado continuo, que se escribe de otra forma.
const int distanciaMaximaDeRepeticion = 400;

/// Y lo más que se repite una serie antes de partirla. Doce es lo que el motor
/// ya usaba; nadie escribe un 17×50.
const int repeticionesMaximas = 12;

/// Las distancias en que una categoría escribe su nado.
///
/// De mayor a menor, que es el orden en que se intentan. Sale del volumen por
/// sesión de la categoría: lo que una sesión de 600 m sostiene no es lo que
/// sostiene una de 5 500.
List<int> distanciasDeNado(Categoria categoria) => switch (categoria) {
  Categoria.iniciacion => const [50, 25],
  Categoria.tecnificacion => const [100, 50, 25],
  Categoria.precompetitivo => const [200, 100, 50, 25],
  Categoria.competitivo => const [400, 200, 100, 50],
  Categoria.altoRendimiento => const [400, 200, 100, 50],
};

/// Las distancias del trabajo técnico. **Cortas siempre, y del largo de su
/// piscina.**
///
/// Un drill se hace en 25 o en 50 y se cuenta por repeticiones, no por metros
/// continuos: `8×50 TEC E`, nunca `650 O. KICK`.
///
/// Y la distancia la manda la piscina en la que nada, que él lo dijo el
/// 2026-12-09: «Si nada en piscina de 50m la técnica será de 50m, pero si nada
/// en piscina de 25m la técnica puede variar entre 2x25m y 25m».
///
/// **La razón es física antes que metodológica.** En una piscina de 50 metros no
/// hay pared a los 25: un drill de 25 ahí no se puede terminar, y escribirlo
/// sería escribir algo que no se puede nadar. Donde sí hace falta un drill corto
/// en piscina larga, se escribe como repetición compuesta —`25 drill + 25 N`—,
/// que es la otra mitad de esta feature y la razón de que él ligara las dos
/// cosas.
List<int> distanciasTecnicas(Categoria categoria, int longitudPiscina) =>
    longitudPiscina >= 50 ? const [50] : const [25];

/// Las distancias que quedan tras estrecharlas con la fase.
///
/// Acumulación tira a lo largo —es volumen—, Realización a lo corto —es
/// calidad—, y Transformación se queda en medio. Sin fase ATR no se estrecha:
/// las categorías que no la usan trabajan en aeróbico técnico y no tienen
/// progresión de intensidad que seguir.
List<int> distanciasPara(Categoria categoria, FaseAtr? fase) {
  final todas = distanciasDeNado(categoria);
  if (fase == null || todas.length < 3) return todas;

  return switch (fase) {
    // Lo largo: se cae la más corta.
    FaseAtr.acumulacion => todas.sublist(0, todas.length - 1),
    // Lo corto: se cae la más larga.
    FaseAtr.realizacion => todas.sublist(1),
    // En medio: se caen los dos extremos cuando hay de sobra.
    FaseAtr.transformacion =>
      todas.length >= 4 ? todas.sublist(1, todas.length - 1) : todas,
  };
}

/// La distancia en que se escribe la serie principal, de la prueba objetivo.
///
/// Un octavo de la prueba, ajustado a una distancia que la categoría escriba.
/// Sus sesiones de 800 Libre salen en 100, que es lo que sus hojas tienen en
/// Acumulación, Transformación y Realización.
///
/// Nula cuando la prueba no se puede leer: entonces manda la categoría, y no
/// se inventa una distancia a partir de un texto que no se entendió.
int? distanciaDeLaPrincipal(String pruebaObjetivo, Categoria categoria) {
  final laPrueba = _metrosDeLaPrueba(pruebaObjetivo);
  if (laPrueba == null) return null;

  final admisibles = distanciasDeNado(categoria);

  // Un octavo de la prueba, **nunca por debajo de 50**. Sus sesiones de 800
  // Libre salen en 100, que es lo que sus hojas tienen en las tres fases; un
  // 200 saldría en 25 por la cuenta sola, y una serie principal de veinticinco
  // metros no es una serie principal, es un sprint.
  final buscada = laPrueba ~/ 8;
  final minima = admisibles.contains(50) ? 50 : admisibles.last;
  final objetivo = buscada < minima ? minima : buscada;

  for (final distancia in admisibles) {
    if (distancia <= objetivo) return distancia;
  }
  return admisibles.last;
}

/// Los metros de la prueba objetivo, si se pueden leer. `800 Libre` → 800.
int? _metrosDeLaPrueba(String prueba) {
  final numero = RegExp(r'\d+').firstMatch(prueba.trim());
  if (numero == null) return null;

  final metros = int.tryParse(numero.group(0)!);
  if (metros == null || metros <= 0) return null;
  return metros;
}

/// Lo que se considera una serie que alguien escribiría.
///
/// Menos de cuatro repeticiones no es una serie, es un trozo; más de doce
/// nadie lo escribe. Entre esas dos se busca primero, y solo si no hay nada
/// ahí se acepta lo que quepa.
const int repeticionesMinimasDeUnaSerieLimpia = 4;

/// Escribe [metros] como una serie, o como varias de mayor a menor.
///
/// Garantías:
/// - lo escrito suma **exactamente** [metros]. El volumen es el nivel 3 de la
///   escala de precedencia y no cede: la primera versión de esta función
///   devolvía vacío cuando un resto no encajaba, y el microciclo perdía metros
///   en silencio. Doce pruebas lo cazaron a la vez;
/// - ninguna serie pasa de [repeticionesMaximas];
/// - ninguna repetición pasa de [distanciaMaximaDeRepeticion];
/// - las series salen de mayor a menor, que es como él escribe una compuesta.
///
/// Para que sumar exacto sea siempre posible, la longitud de la piscina entra
/// como última distancia admisible: todo lo que el motor reparte viene
/// cuantizado a ella, así que cualquier resto se puede escribir.
List<SerieEscrita> comoSeEscribe({
  required int metros,
  required List<int> distancias,
  required int unidad,
  bool cerradoSiCabe = false,
  bool repeticionesPares = false,
}) {
  if (metros <= 0) return const [];

  // **Un nado continuo se escribe cerrado.** Lo pidió el entrenador el
  // 2026-12-09, con su propio ejemplo:
  //
  // > Si al inicio es 300 de Crol suave se escriben los 300 cerrados y no
  // > 6x50 o 5x50 y en otra línea 3x25. […] El generador puede poner un 400
  // > solo y marcar la intensidad de ese 400.
  //
  // Y es lo contrario de lo que esta función hacía: buscaba repeticiones
  // siempre, así que una apertura de 325 salía `5×50 + 3×25`, dos líneas para
  // un rato de nado seguido. `325` es una sola instrucción y se lee de un
  // golpe.
  //
  // No vale para todo, y por eso es una opción y no la regla: un drill se hace
  // en 25 o en 50 y un `300 O. KICK` es el `650 O. KICK` del recorrido otra
  // vez; y la serie principal son sus `6×100`, que es donde está el estímulo.
  // El techo de 400 sigue en pie: por encima de eso ya no es una línea, es un
  // bloque.
  if (cerradoSiCabe &&
      metros <= distanciaMaximaDeRepeticion &&
      metros % unidad == 0) {
    return List.unmodifiable([SerieEscrita(1, metros)]);
  }

  final admisibles = <int>{
    for (final distancia in distancias)
      if (distancia % unidad == 0 && distancia <= distanciaMaximaDeRepeticion)
        distancia,
    // El último recurso, para que el resto siempre se pueda escribir.
    unidad,
  }.toList()..sort((a, b) => b.compareTo(a));

  final escritas = <SerieEscrita>[];
  var pendientes = metros;

  while (pendientes > 0) {
    final elegida = _laQueMejorEscribe(
      pendientes,
      admisibles,
      pares: repeticionesPares,
    );
    final caben = pendientes ~/ elegida;
    var repeticiones = caben > repeticionesMaximas
        ? repeticionesMaximas
        : caben;

    // **Par, salvo que no quede más remedio.** Lo que sobra se escribe en la
    // vuelta siguiente, y si lo que sobra es un número impar de largos no hay
    // decomposición par posible: entonces sale impar, porque perder metros
    // sería peor y el volumen es el nivel 3 de la escala de precedencia.
    if (repeticionesPares && repeticiones > 2 && repeticiones.isOdd) {
      repeticiones -= 1;
    }

    escritas.add(SerieEscrita(repeticiones, elegida));
    pendientes -= repeticiones * elegida;
  }

  return List.unmodifiable(_sinRestosDeUna(escritas, pares: repeticionesPares));
}

/// Quita los restos de una sola repetición, pidiéndole prestado a la serie
/// anterior.
///
/// `7×50 + 25` no es una compuesta: es una serie con un trozo pegado detrás.
/// Se reescribe como `6×50 + 3×25`, que es la misma distancia y sí se lee.
/// Cuando no hay de dónde prestar, el resto se queda: perder metros sería
/// peor, y el volumen es el nivel 3 de la escala de precedencia.
List<SerieEscrita> _sinRestosDeUna(
  List<SerieEscrita> escritas, {
  bool pares = false,
}) {
  if (escritas.length < 2) return escritas;

  final arregladas = [...escritas];

  for (var i = arregladas.length - 1; i > 0; i--) {
    final resto = arregladas[i];
    if (resto.repeticiones != 1) continue;

    final anterior = arregladas[i - 1];
    if (anterior.repeticiones <= 1) continue;

    // Misma distancia: se juntan, si caben.
    if (anterior.distancia == resto.distancia) {
      final juntas = anterior.repeticiones + resto.repeticiones;
      if (juntas <= repeticionesMaximas) {
        arregladas[i - 1] = SerieEscrita(juntas, anterior.distancia);
        arregladas.removeAt(i);
      }
      continue;
    }

    if (anterior.distancia < resto.distancia) continue;

    final juntos = anterior.distancia + resto.metros;
    if (juntos % resto.distancia != 0) continue;

    final nuevas = juntos ~/ resto.distancia;
    if (nuevas > repeticionesMaximas) continue;

    // **El préstamo no puede deshacer lo par.** Con la regla de pares puesta,
    // `6×50 + 25` se convertía aquí en `5×50 + 3×25`: dos cuentas impares
    // donde antes había una serie par y un largo suelto. La razón de los pares
    // es terminar en el extremo de sus cosas, y este préstamo la rompía.
    if (pares && (nuevas.isOdd || (anterior.repeticiones - 1).isOdd)) {
      continue;
    }

    arregladas[i - 1] = SerieEscrita(
      anterior.repeticiones - 1,
      anterior.distancia,
    );
    arregladas[i] = SerieEscrita(nuevas, resto.distancia);
  }

  return arregladas;
}

/// La distancia con la que se escribe el siguiente trozo.
///
/// Primero la más larga que dé una serie limpia —entre cuatro y doce
/// repeticiones—; si ninguna la da, la más larga que quepa. Así `1 100 m` en
/// `[200, 100, 50]` sale `5×200 + 100`, y no `12×50 + 10×50`.
int _laQueMejorEscribe(
  int pendientes,
  List<int> admisibles, {
  bool pares = false,
}) {
  // **Primero la que sale par y exacta.** El entrenador lo pidió el 2026-12-09
  // con su razón: «si se nada en piscina de 50 m los nadadores ubican sus cosas
  // en un solo extremo, entonces siempre deberían terminar ahí». Un `7×50` los
  // deja en el otro lado. Así que `350` se escribe `6×50 + 2×25` y no `7×50`.
  //
  // Dos repeticiones ya son una serie cuando el número es par —su `8×50 TEC E`
  // son cuatro ejercicios de dos cada uno—, así que aquí el mínimo baja de
  // cuatro a dos.
  if (pares) {
    for (final distancia in admisibles) {
      if (distancia > pendientes) continue;

      final caben = pendientes ~/ distancia;
      if (caben.isEven &&
          caben >= 2 &&
          caben <= repeticionesMaximas &&
          pendientes % distancia == 0) {
        return distancia;
      }
    }

    for (final distancia in admisibles) {
      if (distancia > pendientes) continue;

      final caben = pendientes ~/ distancia;
      final deLasPares = caben > repeticionesMaximas
          ? repeticionesMaximas
          : caben - (caben.isOdd ? 1 : 0);
      if (deLasPares >= 2) return distancia;
    }
  }

  for (final distancia in admisibles) {
    if (distancia > pendientes) continue;

    final caben = pendientes ~/ distancia;
    if (caben >= repeticionesMinimasDeUnaSerieLimpia &&
        caben <= repeticionesMaximas) {
      return distancia;
    }
  }

  // **Después, la más larga que divida exacto.** Antes se pasaba de aquí a la
  // más larga que cupiera, y un resto de 75 con `[50, 25]` salía `50 + 25`:
  // dos líneas del mismo ejercicio partidas por dónde cayó el corte. `3×25` es
  // la misma distancia y es una sola instrucción.
  for (final distancia in admisibles) {
    if (distancia > pendientes) continue;

    if (pendientes % distancia == 0 &&
        pendientes ~/ distancia <= repeticionesMaximas) {
      return distancia;
    }
  }

  for (final distancia in admisibles) {
    if (distancia <= pendientes) return distancia;
  }

  return admisibles.last;
}

/// Las bandas donde una repetición impar sí se escribe.
///
/// El entrenador lo dijo el 2026-12-09: «En velocidades es más común encontrar
/// 1x50 o 3x50». En aeróbico y en Acumulación las series salen pares, porque
/// en piscina de 50 un número impar deja al nadador en el extremo contrario al
/// de sus cosas; un sprint suelto no tiene ese problema porque se vuelve
/// andando y el descanso es largo.
const Set<Zona> bandasQueAdmitenImpares = {
  Zona.resistenciaIntensiva,
  Zona.velocidad,
  Zona.explosivo,
};

/// Qué parte del A1 de la parte inicial se nada antes de tocar técnica.
///
/// **Sale de su propia hoja.** Su sesión de 1975 m abre con `300 Nado Libre
/// (A1)` sobre una parte inicial de unos 800: cuatro décimas. Él eligió que la
/// apertura fuera proporcional al volumen y no una cifra fija, así que lo que
/// se guarda es la proporción y no el 300.
const double fraccionDeApertura = 0.4;

/// Reparte los metros técnicos de un bloque entre [cuantos] ejercicios.
///
/// **Esto es lo que quita la fragmentación de la técnica.** Antes el bloque
/// entero se escribía de una vez y los trozos que salían se iban repartiendo
/// entre los drills, así que un bloque de 775 m salía
///
/// ```
/// 12×50 O. KICK (A1)
/// 7×25 BAND (A1)
/// ```
///
/// dos ejercicios de los cuatro elegidos, uno de ellos doce repeticiones
/// seguidas y el otro un resto. La suya se escribe al contrario:
///
/// ```
/// 8×50 TEC E / 20"  →  2×ROLIDO · 2×ROLIDO CON 1 BRAZO · 2×MANO AL CIELO · 2×TOCANDO FRENTE
/// ```
///
/// **cuatro ejercicios con la misma cuenta cada uno.** Así que el reparto va
/// primero y la escritura después: a cada ejercicio le toca su trozo, y cada
/// trozo se escribe entero. De 775 entre cuatro salen 200, 200, 200 y 175, que
/// se escriben `4×50`, `4×50`, `4×50` y `7×25`.
///
/// Devuelve una lista por ejercicio, en el mismo orden. Suma exactamente
/// [metros]: lo que no reparte igual se lo queda el primero, porque el volumen
/// es el nivel 3 de la escala de precedencia y no cede.
List<List<SerieEscrita>> comoSeRepartenLosDrills({
  required int metros,
  required List<int> distancias,
  required int unidad,
  required int cuantos,
  bool repeticionesPares = false,
}) {
  if (metros <= 0 || cuantos <= 0) return const [];

  // En unidades de piscina, para que ningún trozo salga a medio largo.
  final unidades = metros ~/ unidad;
  if (unidades <= 0) return const [];

  // **A cada ejercicio, una serie que se lea.** Un trozo que no da para cuatro
  // repeticiones sale como  suelto, y tres de esos seguidos son la
  // fragmentación otra vez. Si no alcanza para cuatro a cada uno, se usan
  // menos ejercicios y no trozos más finos.
  final minimo = repeticionesPares ? 2 : repeticionesMinimasDeUnaSerieLimpia;
  final caben = unidades ~/ minimo;
  final entre = caben < cuantos ? caben : cuantos;
  if (entre <= 1) {
    return [
      comoSeEscribe(
        metros: metros,
        distancias: distancias,
        unidad: unidad,
        repeticionesPares: repeticionesPares,
      ),
    ];
  }

  // **Cuando las series van pares, los trozos se reparten de dos en dos.**
  // Un trozo de un número impar de largos no tiene forma par: salía
  // `2×50 + 25` y el 25 suelto era la fragmentación otra vez. Repartiendo
  // parejas, el único que puede quedar impar es el primero, que se lleva el
  // largo que sobra.
  final porLotes = repeticionesPares ? 2 : 1;
  final lotes = unidades ~/ porLotes;
  final suelto = unidades % porLotes;

  final enLotes = lotes ~/ entre;
  final sobran = lotes % entre;

  return List.unmodifiable([
    for (var i = 0; i < entre; i++)
      comoSeEscribe(
        metros:
            ((enLotes + (i < sobran ? 1 : 0)) * porLotes +
                (i == 0 ? suelto : 0)) *
            unidad,
        distancias: distancias,
        unidad: unidad,
        repeticionesPares: repeticionesPares,
      ),
  ]);
}
