/// Categorías de nadador y sus parámetros de control.
///
/// Fuente normativa: sección 11 de `docs/metodologia/PROMPT_MAESTRO_V3.4.md`.
/// Los rangos son metros **por sesión**; la frecuencia es sesiones por semana.
library;

/// Rango cerrado de metros admitido en una sesión.
class RangoVolumen {
  const RangoVolumen(this.minimo, this.maximo);

  final int minimo;
  final int maximo;

  /// Ambos extremos son válidos: 1800 y 2200 están dentro de 1800-2200.
  bool contiene(int metros) => metros >= minimo && metros <= maximo;

  /// Metros que sobran o faltan respecto al rango. Cero si está dentro.
  ///
  /// Negativo cuando queda por debajo del mínimo, positivo cuando excede el
  /// máximo. Sirve para que el aviso diga la diferencia exacta.
  int desviacion(int metros) {
    if (metros < minimo) return metros - minimo;
    if (metros > maximo) return metros - maximo;
    return 0;
  }

  @override
  String toString() => '$minimo-$maximo m';
}

/// Las cinco categorías de la metodología.
enum Categoria {
  iniciacion(
    nombre: 'Iniciación',
    paraQuien: 'Estoy aprendiendo a nadar, o vuelvo después de mucho tiempo.',
    volumenPorSesion: RangoVolumen(500, 800),
    sesionesPorSemana: 2,
    usaAtr: false,
  ),
  tecnificacion(
    nombre: 'Tecnificación',
    paraQuien: 'Me defiendo en el agua y quiero nadar mejor.',
    volumenPorSesion: RangoVolumen(800, 1000),
    sesionesPorSemana: 2,
    usaAtr: false,
  ),
  precompetitivo(
    nombre: 'Precompetitivo',
    paraQuien: 'Entreno varias veces por semana y he competido alguna vez.',
    volumenPorSesion: RangoVolumen(1800, 2200),
    sesionesPorSemana: 3,
    usaAtr: true,
  ),
  competitivo(
    nombre: 'Competitivo',
    paraQuien: 'Compito en serio y entreno casi todos los días.',
    volumenPorSesion: RangoVolumen(4000, 5000),
    sesionesPorSemana: 5,
    usaAtr: true,
  ),
  altoRendimiento(
    nombre: 'Alto Rendimiento',
    paraQuien:
        'La natación es lo primero: doble sesión y calendario de competencias.',
    volumenPorSesion: RangoVolumen(5000, 6000),
    sesionesPorSemana: 10,
    usaAtr: true,
  );

  const Categoria({
    required this.nombre,
    required this.paraQuien,
    required this.volumenPorSesion,
    required this.sesionesPorSemana,
    required this.usaAtr,
  });

  final String nombre;

  /// Cómo lo diría ella, para poder elegir sin saber qué significa
  /// «Precompetitivo».
  ///
  /// **El recorrido del quickstart de la 013 (T073) encontró que nadie le
  /// pone nunca una categoría a una nadadora**: el alta no la preguntaba, y
  /// `perfil.ts` tenía escrito que «lo que el entrenador aún decide es su
  /// categoría» sobre un camino que no se construyó. Sin categoría no hay
  /// catálogo, y sin catálogo el mes de demostración no se le ofrece a nadie.
  ///
  /// Así que la elige ella al darse de alta, que es el único momento en que
  /// no hay entrenador que pueda ponerla — y el mes de demostración existe
  /// precisamente para quien no lo tiene. **No sustituye su juicio**
  /// (principio IV): cuando la acepte en su comunidad, la clasificación
  /// vuelve a ser suya.
  ///
  /// Va aquí, junto al volumen y las sesiones, porque es un dato **de la
  /// categoría**: tenerlo en la pantalla sería una segunda descripción de lo
  /// mismo, y dos descripciones de lo mismo acaban discrepando.
  final String paraQuien;
  final RangoVolumen volumenPorSesion;
  final int sesionesPorSemana;

  /// Iniciación y Tecnificación no usan el modelo ATR (sección 11).
  final bool usaAtr;

  /// Tecnificación tiene una regla propia de alternancia de estilos en
  /// programas de dos meses: sesión 1 de Pecho, sesión 2 de Mariposa.
  bool get tieneAlternanciaObligatoria => this == Categoria.tecnificacion;

  /// Busca una categoría por cómo se escribe, **en sus dos escrituras**.
  ///
  /// ## Por qué acepta dos (hallazgos 9 y 1-b de su recorrido del 2026-12-15)
  ///
  /// La misma categoría se guardaba de dos maneras y aquí solo se buscaba una:
  ///
  /// - El alta la manda al servidor como el **nombre del enum**
  ///   —`estado_alta.dart` manda `categoria.name`, `perfil.ts` lo escribe—, y
  ///   la siembra del emulador hace lo mismo.
  /// - El Dart la escribe como el **nombre que se muestra**
  ///   —`serializacion.dart` escribe `categoria.nombre`—.
  ///
  /// Aquí se comparaba solo contra `nombre`, así que `iniciacion`,
  /// `tecnificacion` y `altoRendimiento` volvían nulas. `precompetitivo` y
  /// `competitivo` sobrevivían **por casualidad de cómo se escriben**, que es
  /// lo que hizo que ninguna prueba lo cazara: cualquiera hecha con una de
  /// esas dos pasaba.
  ///
  /// Para él eso era una nadadora dada de alta correctamente a la que la app
  /// le decía «tu entrenador debe completar tu categoría».
  ///
  /// ## Esto es un camino de migración, no una tolerancia permanente
  ///
  /// Aceptar dos escrituras **al leer** cura cada ficha existente en cuanto se
  /// lee, sin reescribir datos y sin que él vuelva a teclear nada. Escribir
  /// dos es lo que causó esto, y por eso lo que escribe se unifica aparte. El
  /// día que no quede ningún dato con la escritura vieja, esta mitad sobra.
  static Categoria? porNombre(String nombre) {
    final buscado = nombre.trim().toLowerCase();
    for (final categoria in Categoria.values) {
      if (categoria.nombre.toLowerCase() == buscado) return categoria;
      if (categoria.name.toLowerCase() == buscado) return categoria;
    }
    return null;
  }
}
