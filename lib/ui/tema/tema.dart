/// El tema de la app, en claro y en oscuro.
///
/// Arma los dos `ThemeData` a partir de los tokens. Ninguna pantalla decide
/// nada: todas leen de aquí.
///
/// El esquema se **deriva** de una semilla marina en lugar de escribirse color
/// a color. Material calcula entonces las treinta y tantas variantes de forma
/// armónica, y lo que queda escrito a mano son solo los colores que él no
/// tiene: los cuatro tonos de aviso, las siete zonas y los tres estados.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/tema/paleta.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

abstract final class Tema {
  static ThemeData claro() => _construir(Brightness.light);

  static ThemeData oscuro() => _construir(Brightness.dark);

  static ThemeData _construir(Brightness brillo) {
    final esClaro = brillo == Brightness.light;

    final esquema = ColorScheme.fromSeed(
      seedColor: Paleta.marino,
      brightness: brillo,
      // El rojo de error sale de la paleta, no de lo que Material derive: es
      // uno de los cuatro tonos y tiene que ser el mismo en los dos sitios.
      error: esClaro ? Paleta.error : Paleta.errorOscuro,
      // **Las dos superficies de la 016, y por lo mismo que el error.** La
      // relación entre el suelo de la pantalla y la tarjeta que lleva el
      // contenido es una decisión de esta app, no de lo que Material derive de
      // la semilla: «apenas se distingue» y «se distingue apenas» son la misma
      // frase y valores distintos, y es él quien va a pedir mover ese valor.
      surface: esClaro
          ? Paleta.superficieDePagina
          : Paleta.superficieDePaginaOscuro,
      surfaceContainerLow: esClaro
          ? Paleta.superficieDeTarjeta
          : Paleta.superficieDeTarjetaOscuro,
    );

    final texto = Tipografia.escala(esquema);

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      textTheme: texto,

      // Los colores que Material no tiene y esta app sí necesita.
      extensions: <ThemeExtension<dynamic>>[
        esClaro ? ColoresDelDominio.claro() : ColoresDelDominio.oscuro(),
      ],

      // --- Lo que se toca ---------------------------------------------
      //
      // Los tamaños mínimos se fijan aquí para que ninguna pantalla tenga que
      // acordarse. Un dedo mojado no acierta un objetivo pequeño.
      materialTapTargetSize: MaterialTapTargetSize.padded,

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, Espaciado.areaPulsableMinima),
          textStyle: texto.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Espaciado.radioNormal),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, Espaciado.areaPulsableMinima),
          textStyle: texto.labelLarge,
        ),
      ),

      // **El secundario se delinea en el MISMO acento que rellena al
      // primario** (FR-006). Era el defecto de Material: el borde salía de
      // `outline`, que es gris, y la forma era una píldora mientras el
      // primario llevaba `radioNormal`. Dos botones que son pareja no se
      // parecían en nada salvo el texto.
      //
      // Él lo describió como una pareja —«botón primario relleno y secundario
      // delineado en el mismo acento»—, y eso es lo que hace que se lean como
      // dos opciones de lo mismo en vez de dos cosas distintas.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, Espaciado.areaPulsableMinima),
          textStyle: texto.labelLarge,
          side: BorderSide(color: esquema.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Espaciado.radioNormal),
          ),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            Espaciado.areaPulsableMinima,
            Espaciado.areaPulsableMinima,
          ),
        ),
      ),

      // --- Superficies -------------------------------------------------
      // **La tarjeta: sombra apenas perceptible y sin bordes.**
      //
      // Tenía `elevation: 0` y un `BorderSide`, que es exactamente lo contrario
      // de lo que él pidió. Un borde dibuja una línea alrededor del contenido;
      // una sombra lo levanta del fondo. La primera suma un trazo más a una
      // pantalla que ya le parecía saturada, la segunda crea la figura que
      // faltaba.
      //
      // Y el radio no es nuevo: `radioAmplio` ya era 16, dentro del 16-20 que
      // él describió.
      cardTheme: CardThemeData(
        elevation: Espaciado.elevacionDeTarjeta,
        margin: EdgeInsets.zero,
        color: esquema.surfaceContainerLow,
        shadowColor: esquema.shadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Espaciado.radioAmplio),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // **La ayuda de un campo cabe entera.**
        //
        // Por omisión es de una línea, y el recorrido en el Pixel 7 encontró
        // cinco cortadas a mitad de frase en una sola pantalla: «Da nombre al
        // microciclo. Cambiarlo cambia el plan…», «Al menos 35: con menos, el
        // volumen mínimo d…». Una ayuda que se corta antes de decir por qué
        // es peor que no tenerla: ocupa sitio y no explica nada.
        //
        // Va en el tema y no campo a campo porque el defecto tampoco era de
        // un campo: era de todos.
        helperMaxLines: 4,
        errorMaxLines: 3,
        fillColor: esquema.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Espaciado.radioNormal),
        ),
        // **Sin `contentPadding` propio, y sin `constraints` de altura.**
        //
        // Ponerlos hacía desbordar los desplegables por 27 píxeles: un campo
        // con relleno extra deja menos sitio a su contenido, y el texto de
        // una categoría más su flecha ya no cabían. Lo cazaron ocho pruebas de
        // las features anteriores, que es justo para lo que está la garantía
        // V13.
        //
        // La altura cómoda de un campo la da el relleno por omisión de
        // Material, que ya supera el mínimo que pide `Espaciado`.
      ),

      listTileTheme: const ListTileThemeData(
        minVerticalPadding: Espaciado.normal,
      ),

      dividerTheme: DividerThemeData(
        color: esquema.outlineVariant,
        space: Espaciado.amplio,
      ),

      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: esquema.surface,
        foregroundColor: esquema.onSurface,
        titleTextStyle: texto.titleLarge,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: esquema.surfaceContainer,
        labelTextStyle: WidgetStatePropertyAll(texto.labelMedium),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Espaciado.radioNormal),
        ),
      ),
    );
  }
}
