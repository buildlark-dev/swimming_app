/// La técnica en UNA línea, con los nombres enumerados debajo.
///
/// **Es como él la escribe**, y se trajo aquí desde la lectura de la 014 porque
/// es presentación y el tema la reescribiría igual: `8×50 TEC A1`, y debajo los
/// cuatro ejercicios. El banco de la 016 enseñaba lo contrario —cuatro líneas
/// casi idénticas, `8×50 PUNTO MUERTO (A1)`, `8×50 TOCAR AXILA (A1)`...— y eso
/// es «demasiado texto» con una forma concreta: cuatro veces la misma cifra para
/// decir cuatro nombres.
///
/// **Se hace al LEER y no en el generador, y el motivo no es de estilo.**
/// Colapsar las cuatro series en el dominio perdería los nombres exactos de la
/// Biblioteca, y el FR-004 de la 002 los exige carácter por carácter: son lo que
/// la nadadora tiene que hacer en el agua. Así que el dominio conserva las
/// cuatro series y la pantalla muestra una línea. Es el invariante L5, y está
/// probado.
library;

import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';

/// Lo que a un ejercicio le toca dentro de una línea agrupada.
///
/// **Es la forma que él pidió**: `6x25 (2: O.KICK 2: Tec L 2: BAND)`. Sin
/// esto la línea enumeraba los nombres sin decir cuánto le toca a cada uno,
/// que es lo que hace falta para poder nadarla.
class RepartoDeLinea {
  const RepartoDeLinea({required this.nombre, required this.repeticiones});

  final String nombre;

  /// Las repeticiones de **su** serie, no las de la línea.
  final int repeticiones;
}

/// Una línea de la lectura: puede valer por una serie o por varias.
class LineaDeParte {
  const LineaDeParte({
    required this.series,
    required this.repeticiones,
    required this.distancia,
    required this.zona,
    required this.etiquetaTecnica,
    required this.nombres,
    required this.repartos,
    required this.metros,
  });

  /// Las series por las que esta línea vale, tal como están en la parte.
  ///
  /// **Para que una línea de una sola serie se siga escribiendo exactamente
  /// como hoy.** El renderizador de la 002 ya sabe escribir una serie con la
  /// notación del entrenador; lo que esta feature añade es qué hacer cuando
  /// hay cuatro iguales seguidas. Todo lo demás se queda igual, byte a byte,
  /// y eso es comprobable.
  final List<Serie> series;

  /// Las repeticiones que esta línea representa, **sumando toda la tirada**.
  ///
  /// **Esto decía `primera.repeticiones` y era falso.** Una línea que valía
  /// por tres series de `4×25` declaraba `4×25` y guardaba 300 metros: se
  /// contradecía a sí misma por construcción, y el comentario de [metros]
  /// documentaba la diferencia en vez de resolverla. Quien leyera `4×25` y
  /// nadara cuatro veinticincos nadaba un tercio de lo planificado, y su
  /// propia sesión se lo había dicho.
  ///
  /// **FR-001b, la invariante que impide que vuelva a pasar**:
  ///
  /// ```text
  /// repeticiones × distancia == metros
  /// ```
  ///
  /// Se cumple por construcción porque [_seJuntan] exige que todas las
  /// series de una tirada compartan repeticiones y distancia: para `n`
  /// series son `n × rep × dist` por los dos lados. Se escribe igual,
  /// porque los dos números ya se separaron una vez y nada se enteró en dos
  /// features.
  ///
  /// La prueba que lo guarda enfrenta los dos **entre sí**, nunca cada uno
  /// contra una cifra escrita a mano: un fixture con el número malo dentro
  /// pasa, y pasó.
  final int repeticiones;
  final int distancia;

  /// Nula cuando la serie no declara zona.
  final Zona? zona;

  /// La etiqueta de bloque técnico que **él** escribe: `TEC L`, `TEC E`...
  ///
  /// **Esto lo corregí a mitad de la 016, y era un error de verdad.** Escribí
  /// `8×50 TEC A1`, poniendo la zona donde su notación pone el estilo. El
  /// glosario de la 002 lo dice sin ambigüedad: `etiquetasTecnicas` mapea
  /// `TEC L` → Libre, `TEC E` → Espalda, y así. El roadmap citaba
  /// `8×50 TEC E` y yo leí esa E como una zona cuando es un estilo.
  ///
  /// `8×50 TEC A1` no es algo que él escriba, y una pantalla que inventa
  /// notación es peor que una pantalla con demasiado texto: la segunda se lee
  /// mal, la primera se lee bien y dice otra cosa.
  ///
  /// Nula cuando la tirada no tiene un estilo con etiqueta propia.
  final String? etiquetaTecnica;

  /// Los nombres de los ejercicios, en el orden en que él los escribió.
  ///
  /// **Vacía cuando la línea vale por una sola serie** (invariante L4): una
  /// serie ya era una línea, y ponerle una lista de un nombre debajo añadiría
  /// texto en una pantalla que se quejaba de tener demasiado.
  final List<String> nombres;

  /// Qué parte del conteo le toca a cada ejercicio, en su orden.
  ///
  /// **Vacía cuando la línea vale por una sola serie**, igual que [nombres]
  /// y por la misma razón (L4): una serie ya era una línea.
  final List<RepartoDeLinea> repartos;

  /// Los metros que esta línea representa.
  ///
  /// **Invariante L1**: es la suma de los metros de las series por las que
  /// vale. Una línea que diga otro número es peor que cuatro líneas, porque
  /// cuatro líneas al menos son ciertas.
  final int metros;

  /// Cuántas series se colapsaron en esta línea.
  int get seriesQueRepresenta => series.length;
}

/// De una parte a sus líneas. **Función pura: no toca la parte.**
///
/// Vive en `lib/ui/` porque es presentación, y la prueba de arquitectura de la
/// 001 la mantiene fuera de `lib/dominio/`.
List<LineaDeParte> lineasDe(Parte parte) {
  final lineas = <LineaDeParte>[];
  final series = parte.series;

  var i = 0;
  while (i < series.length) {
    final primera = series[i];

    // **Invariante L3: consecutivas, y con las tres cosas iguales.**
    //
    // Mismas repeticiones, misma distancia y misma zona. Cualquier otra cosa
    // diría una distancia que nadie nada: colapsar `8×50` con `8×100` tendría
    // que inventar un número para la línea.
    //
    // Y consecutivas en la parte, no «todas las que se parezcan»: reordenar las
    // series cambiaría el orden en que ella nada, que es una decisión del
    // entrenador y no de una pantalla.
    var j = i + 1;
    while (j < series.length && _seJuntan(primera, series[j])) {
      j++;
    }

    final tirada = series.sublist(i, j);
    final conNombre = tirada
        .map(_nombreDe)
        .where((n) => n != null)
        .cast<String>()
        .toList();

    lineas.add(
      LineaDeParte(
        series: tirada,
        // **El conteo combinado, no el de la primera.** Ver la invariante
        // FR-001b en el campo.
        repeticiones: tirada.length * primera.repeticiones,
        distancia: primera.distancia,
        zona: primera.zona,
        etiquetaTecnica: _etiquetaDe(primera),
        // **L4**: una sola serie no lleva lista. Y una tirada de varias solo
        // la lleva si todas tienen nombre: si falta uno, enumerar los demás
        // diría que esa repetición no tiene ejercicio, y no es verdad —es que
        // no lo sabemos—.
        nombres: tirada.length > 1 && conNombre.length == tirada.length
            ? conNombre
            : const <String>[],
        // **L4 otra vez**: los repartos existen solo donde hay varias y
        // todas tienen nombre, exactamente igual que [nombres].
        repartos: tirada.length > 1 && conNombre.length == tirada.length
            ? [
                for (final serie in tirada)
                  RepartoDeLinea(
                    nombre: _nombreDe(serie)!,
                    repeticiones: serie.repeticiones,
                  ),
              ]
            : const <RepartoDeLinea>[],
        // **L1**: la suma de verdad, no `repeticiones × distancia × cuántas`.
        metros: tirada.fold(0, (suma, serie) => suma + serie.metros),
      ),
    );

    i = j;
  }

  return lineas;
}

/// Dos series caben en la misma línea.
bool _seJuntan(Serie a, Serie b) =>
    a.repeticiones == b.repeticiones &&
    a.distancia == b.distancia &&
    a.zona == b.zona &&
    // Las dos tienen que ser técnicas: colapsar una técnica con un nado
    // completo escondería que una lleva ejercicio y la otra no.
    a.esTecnica &&
    b.esTecnica;

/// El nombre exacto con el que la serie nombra su ejercicio, si lo nombra.
String? _nombreDe(Serie serie) {
  final ejercicio = serie.ejercicio;
  if (ejercicio != null) return ejercicio.nombre;
  // Un bloque tecnico es un Estilo, no un nombre de ejercicio: es la etiqueta
  // del bloque (TEC L, TEC E). No se enumera, porque no nombra que hace ella
  // en cada repeticion.
  return null;
}

/// La etiqueta de bloque técnico de una serie, con la abreviatura del glosario.
///
/// Se busca **en el glosario**, al revés: es la fuente única de qué etiquetas
/// existen (sección 8 de la metodología), y escribir aquí un mapa paralelo sería
/// la segunda fuente de verdad que este proyecto ya ha pagado siete veces.
String? _etiquetaDe(Serie serie) {
  final estilo = serie.estilo;
  if (estilo == null) return null;

  for (final entrada in Glosario.etiquetasTecnicas.entries) {
    if (entrada.value == estilo) return entrada.key;
  }
  return null;
}
