/// La cifra que es el sujeto de una pantalla, con su etiqueta encima.
///
/// **Esto es lo que faltaba para que el ojo tuviera dónde caer.** Él lo dijo en
/// tres frases el 2026-12-09: el estilo no es agradable, casi todo es blanco y
/// negro con demasiado texto, y se lee saturado. Medir las veintiuna pantallas
/// del banco dijo que las tres son una sola cosa: **la app tiene paleta y no
/// tiene jerarquía**. Con seis tamaños de letra en una pantalla nada es más
/// grande, porque todo es de un tamaño distinto.
///
/// La forma viene de su otra app: el número manda y la etiqueta es pequeña y
/// gris **encima**, no debajo. Encima porque se lee antes de la cifra —dice qué
/// se está mirando— y luego el ojo cae en el número y se queda.
///
/// **Las cifras son tabulares**, como en el resto de la app: `800 m` o `1'40"`
/// es una instrucción de entrenamiento, y una cifra mal leída cambia lo que la
/// nadadora hace en el agua.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

class CifraProtagonista extends StatelessWidget {
  const CifraProtagonista({
    required this.etiqueta,
    required this.cifra,
    this.alPie,
    super.key,
  });

  /// Qué se está mirando. Pequeña y gris, encima de la cifra.
  final String etiqueta;

  /// El número, ya escrito con su unidad: `2.075 m`, `47%`.
  final String cifra;

  /// Una línea de contexto debajo, cuando la cifra sola no se explica.
  ///
  /// **Nulo es lo normal.** Si toda cifra llevara una explicación, la pantalla
  /// volvería a ser la pila de texto que él no quiere leer.
  final String? alPie;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Espaciado.minimo,
      children: [
        Text(
          etiqueta,
          style: texto.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
        ),
        Text(
          cifra,
          // El tamaño más grande de la escala, y tabular: la cifra es el sujeto.
          style: Tipografia.notacion(texto.headlineSmall ?? const TextStyle()),
        ),
        if (alPie != null)
          Text(
            alPie!,
            style: texto.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
          ),
      ],
    );
  }
}
