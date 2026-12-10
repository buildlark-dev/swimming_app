/// Un icono dentro de un cuadrado redondeado, teñido del color que significa.
///
/// **Es la parte visible del patrón de fila que él describió**, y vive aparte
/// porque la 016 encontró que no todas las filas de la app pueden usar
/// `FilaConIcono`.
///
/// `FilaConIcono` pide `descripcion` como texto, y las filas de `Análisis` y de
/// `Perfiles` llevan debajo cosas compuestas —la marca de una molestia, la lista
/// de lo que falta por llenar— que una cadena no sabe decir. Ensanchar
/// `descripcion` para que acepte cualquier widget dejaría entrar cualquier cosa
/// y el patrón dejaría de ser un patrón.
///
/// Así que lo que se comparte es el cuadro, no la fila. Las dos se ven iguales
/// —que es lo que él pidió— y cada una sigue diciendo lo que tiene que decir.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class CuadroDeIcono extends StatelessWidget {
  const CuadroDeIcono({required this.icono, this.tono, super.key});

  final IconData icono;

  /// El color que significa. Nulo = el acento del tema.
  final Color? tono;

  @override
  Widget build(BuildContext context) {
    final color = tono ?? Theme.of(context).colorScheme.primary;

    return Container(
      width: Espaciado.areaPulsableMinima,
      height: Espaciado.areaPulsableMinima,
      decoration: BoxDecoration(
        color: color.withValues(alpha: Espaciado.tinteDelAcento),
        borderRadius: BorderRadius.circular(Espaciado.radioNormal),
      ),
      child: Icon(icono, color: color, size: Espaciado.iconoNormal),
    );
  }
}
