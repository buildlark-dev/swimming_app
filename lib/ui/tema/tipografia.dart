/// La escala de texto.
///
/// Construida sobre la fuente del sistema (decisión D2). **No se descarga
/// ninguna**: `google_fonts` baja los tipos en tiempo de ejecución, y esta app
/// promete que leer el plan nunca requiere red. Una app que necesita internet
/// para mostrar bien su texto a pie de piscina contradice justo la restricción
/// que la feature 003 existe para cumplir.
///
/// Cuesta que la app no se vea idéntica en Android y en iOS. Es aceptable: lo
/// que se exige es que **se lea**, no que sea idéntica.
///
/// **Cada nivel lleva declarado para qué es.** Un nivel sin uso declarado es
/// un nivel que alguien usará para otra cosa, y en un mes hay nueve tamaños.
library;

import 'package:flutter/material.dart';

abstract final class Tipografia {
  /// Títulos de pantalla. Uno por pantalla.
  static const double tituloPantalla = 22;

  /// Cabeceras de sección dentro de una pantalla.
  static const double tituloSeccion = 18;

  /// Títulos de tarjeta y de elemento de lista.
  static const double tituloElemento = 16;

  /// El texto normal. Lo que más se lee.
  static const double cuerpo = 15;

  /// Texto secundario: subtítulos, descripciones, ayudas de campo.
  ///
  /// **Era 14 y ahora es el cuerpo.** La 016 midió las veintiuna pantallas y
  /// encontró cinco con cinco tamaños de letra y dos con seis. Él lo había
  /// dicho con otras palabras —«se lee saturado»— y la causa mecánica es ésta:
  /// la escala tenía cuatro tamaños de cuerpo (16, 15, 14, 13) y una pantalla
  /// que usa tres ranuras enseña tres tamaños, sin que nadie lo decida.
  ///
  /// Dos tamaños de cuerpo, que es lo que él pidió: **15 para lo que se lee y
  /// 13 gris para lo que acompaña**. Lo secundario se distingue por el color y
  /// por el peso, no por un punto de diferencia que nadie ve pero que rompe la
  /// jerarquía igual.
  ///
  /// La constante se queda con su nombre porque dice para qué sirve, y así el
  /// día que vuelva a separarse hay un sitio donde hacerlo.
  static const double apoyo = cuerpo;

  /// Etiquetas de botón y de pestaña.
  ///
  /// También era 14. Un botón es lo que se pulsa, y su etiqueta no tiene por
  /// qué ser más pequeña que el texto que la rodea.
  static const double etiqueta = cuerpo;

  /// Lo más pequeño que esta app admite.
  ///
  /// **No baja de aquí.** Los seis `fontSize: 12` y `fontSize: 11` que había
  /// repartidos por las pantallas llegaban a ser incómodos al sol, y algunos
  /// de quienes leen esto tienen nueve años.
  static const double menor = 13;

  /// La escala completa, para el tema.
  ///
  /// `height` generoso a propósito: el texto respira y se lee mejor con la
  /// pantalla mojada y en movimiento.
  static TextTheme escala(ColorScheme esquema) {
    TextStyle estilo(double tamano, FontWeight peso, {double altura = 1.35}) =>
        TextStyle(
          fontSize: tamano,
          fontWeight: peso,
          height: altura,
          color: esquema.onSurface,
        );

    return TextTheme(
      headlineSmall: estilo(tituloPantalla, FontWeight.w600, altura: 1.25),
      titleLarge: estilo(tituloSeccion, FontWeight.w600, altura: 1.3),
      titleMedium: estilo(tituloElemento, FontWeight.w600),
      // **`titleSmall` faltaba, y se usaba.** Lo encontró la 016 persiguiendo
      // un 14 que aparecía en cinco pantallas y no salía de esta escala:
      // `CabeceraSeccion` lo recibe como estilo en varias pantallas, y sin
      // valor aquí tomaba el 14 de `Typography.material2021()`.
      //
      // Es el **segundo** agujero de este tipo en la misma feature —el primero
      // fue `labelSmall`, que ponía un 11—. Dos ranuras usadas sin valor propio
      // dejaban dos tamaños en pantalla que nadie había elegido, y la causa de
      // «se lee saturado» era en parte esto.
      //
      // Va al tamaño del cuerpo con peso fuerte: un subtítulo de sección se
      // distingue por el peso, no por un punto de tamaño.
      titleSmall: estilo(cuerpo, FontWeight.w600),
      bodyLarge: estilo(cuerpo, FontWeight.w400, altura: 1.45),
      bodyMedium: estilo(apoyo, FontWeight.w400, altura: 1.45),
      bodySmall: estilo(
        menor,
        FontWeight.w400,
      ).copyWith(color: esquema.onSurfaceVariant),
      labelLarge: estilo(etiqueta, FontWeight.w600, altura: 1.2),
      labelMedium: estilo(menor, FontWeight.w600, altura: 1.2),
      // **`labelSmall` tiene que estar aquí, y faltaba.**
      //
      // Sin definirlo, Material pone el suyo: 11 px. Y entonces el suelo que
      // este archivo declara dos pantallas más arriba —«No baja de aquí [...]
      // algunos de quienes leen esto tienen nueve años»— se podía esquivar sin
      // escribir un número, solo pidiendo un estilo que la app nunca llenó.
      // `pantalla_plan.dart` y `lectura_de_un_nadador.dart` lo pedían, y las dos
      // renderizaban a 11 px.
      //
      // Lo encontró medir las veintiuna pantallas del banco en la fase 0 de la
      // 016, no leer el código. Y es la séptima vez en el proyecto que aparece
      // la misma forma: una regla en un sitio y un camino que no se enteró. Aquí
      // la segunda fuente era la escala por defecto del framework.
      //
      // `frontera_tema_test.dart` falla desde ahora si queda un hueco.
      labelSmall: estilo(menor, FontWeight.w500, altura: 1.2),
    );
  }

  /// Cifras de ancho fijo, para donde se muestran series.
  ///
  /// `4x100 / 1'40"` es una **instrucción de entrenamiento**. Con cifras de
  /// ancho variable las columnas bailan, y leer mal una cifra cambia lo que el
  /// nadador hace en el agua (FR-008).
  static const List<FontFeature> cifrasTabulares = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Estilo para notación del entrenador: series, tiempos, distancias.
  static TextStyle notacion(TextStyle base) =>
      base.copyWith(fontFeatures: cifrasTabulares);
}
