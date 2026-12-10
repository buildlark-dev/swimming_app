/// Hasta dónde crece el contenido antes de centrarse.
///
/// **Sus capturas de referencia son un teléfono, pero la PWA también corre en
/// escritorio**, y eso él lo usa: planifica en el computador. Medir las
/// veintiuna pantallas del banco el 2026-12-09 dijo que **dieciséis no tenían
/// ningún comportamiento al sobrar ancho** —una columna de texto de lado a lado
/// de un monitor, que es lo menos legible que puede hacer una página—.
///
/// Las cinco que sí lo tenían usaban **tres números distintos**: 420 en acceso,
/// 640 en la confirmación del acudiente, y siete restricciones propias en
/// Ajustes. Tres pantallas habían resuelto el problema cada una por su cuenta,
/// que es la señal de que faltaba un valor con nombre.
///
/// Lo que sobra muestra el suelo de la pantalla, y eso es lo que hace que la
/// columna centrada se lea como una decisión y no como un diseño que no llegó a
/// llenar el ancho.
///
/// Él lo eligió así frente a una rejilla o a dos paneles: con dieciséis
/// pantallas sin ningún comportamiento, lo correcto más barato gana a lo más
/// sofisticado.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class AnchoDeLectura extends StatelessWidget {
  const AnchoDeLectura({required this.child, this.maximo, super.key});

  final Widget child;

  /// Para lo que de verdad necesita otra anchura.
  ///
  /// **Nulo es lo normal y hay que justificar lo demás.** El punto de un valor
  /// con nombre es que no vuelvan a haber tres; un formulario de una sola
  /// columna puede querer menos, pero quien lo pida tiene que escribir por qué.
  final double? maximo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maximo ?? Espaciado.anchoDeLectura,
        ),
        child: child,
      ),
    );
  }
}
