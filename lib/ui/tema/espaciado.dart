/// Separaciones, radios y medidas mínimas.
///
/// Una escala corta a propósito. Si hay dieciséis separaciones posibles, cada
/// pantalla elige una distinta y el ritmo se pierde; con seis, el ritmo es uno.
library;

abstract final class Espaciado {
  /// Entre elementos muy pegados: un icono y su texto.
  static const double minimo = 4;

  /// Entre líneas de un mismo bloque.
  static const double corto = 8;

  /// El de siempre. Entre elementos de una lista, dentro de una tarjeta.
  static const double normal = 12;

  /// Margen de pantalla, y entre bloques distintos.
  static const double amplio = 16;

  /// Entre secciones.
  static const double seccion = 24;

  /// Separación grande: antes de una acción final, o en un estado vacío.
  static const double generoso = 32;

  // --- Radios ---------------------------------------------------------

  static const double radioCorto = 8;
  static const double radioNormal = 12;
  static const double radioAmplio = 16;

  // --- Lo que se toca --------------------------------------------------

  /// Tamaño mínimo de un área pulsable.
  ///
  /// Vive aquí porque es una medida, y es **48 y no 44** por quién usa esto:
  /// un dedo mojado al borde de la piscina, y a veces el de un niño de nueve
  /// años con un teléfono pequeño. El icono puede ser más chico; el área que
  /// responde, no (FR-006).
  static const double areaPulsableMinima = 48;

  /// Altura mínima de un campo de formulario.
  static const double alturaCampoMinima = 52;

  /// Lo que se ve del borde cuando una fila sigue más allá de la pantalla.
  ///
  /// Lo usa `BarraDesplazable`. Es ancho suficiente para que el degradado se
  /// lea como «hay más» y estrecho para no tapar una etiqueta entera: a 24,
  /// de «Demostración» se ven las diez primeras letras.
  static const double bordeQueSigue = 24;

  // --- Iconos ----------------------------------------------------------
  //
  // Tres tamaños y no doce. Están aquí y no en los componentes porque son
  // medidas: cuando un componente necesitó el tamaño de su icono, lo que
  // faltaba era el token, no el número suelto.
  //
  // El tamaño del icono **no es el del área que responde**: un icono de 18
  // sigue teniendo 48 de área pulsable, y eso lo pone el tema.

  /// Un icono que acompaña a una línea de texto.
  static const double iconoEnLinea = 18;

  /// Un icono de acción, el de un botón o una barra.
  static const double iconoNormal = 24;

  /// El icono de un estado vacío, que es la figura de la pantalla.
  static const double iconoGrande = 40;

  // --- La 016: una sola anchura y una sola sombra ---------------------

  /// Hasta dónde crece el contenido antes de centrarse.
  ///
  /// **Sus capturas son un teléfono, pero la PWA también corre en escritorio.**
  /// Medido el 2026-12-09: de las veintiuna pantallas del banco, **dieciséis no
  /// tenían ningún comportamiento al sobrar ancho** —una columna de texto de
  /// lado a lado de un monitor, que es lo menos legible que puede hacer una
  /// página—. Y las cinco que sí lo tenían usaban tres números distintos: 420 en
  /// acceso, 640 en la confirmación del acudiente, y siete restricciones suyas
  /// en Ajustes.
  ///
  /// 640 es el que él ya había aceptado para leer un texto largo, así que es el
  /// que manda ahora para todas.
  static const double anchoDeLectura = 640;

  /// La sombra «apenas perceptible» que él pidió, como un número.
  ///
  /// **Antes de la 016 las tarjetas tenían borde y cero sombra**, que es
  /// exactamente lo contrario. «Apenas» tiene que ser un número y vivir en un
  /// sitio, porque es un número que él va a pedir cambiar.
  static const double elevacionDeTarjeta = 1;

  /// El acento al 12%, para el cuadro que lleva un icono.
  ///
  /// **El 12 no lo elegí yo.** La fila de Ajustes ya lo usaba desde el hallazgo
  /// 3 de la PWA, y cae dentro del 10-15% que él describió al mostrar su otra
  /// app. Vive aquí y no en la paleta porque **es una opacidad, no un color**:
  /// la garantía V3 prohíbe que un componente conozca la paleta, y con razón —
  /// los colores se leen del tema, que es lo que hace que el modo oscuro
  /// funcione sin tocar un componente—. Una fracción no es un color.
  static const double tinteDelAcento = 0.12;
}
