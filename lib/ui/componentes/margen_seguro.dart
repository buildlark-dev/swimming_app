/// Como `SafeArea`, pero con un mínimo propio.
///
/// **Lo encontró el recorrido de la PWA (hallazgo 1).** `SafeArea` reserva lo
/// que el sistema pide: en un teléfono, la barra de estado y la de gestos; en
/// un navegador, **nada**, porque no hay muesca ni reloj que esquivar. Así que
/// en la PWA la franja de sesión y el título quedaban pegados al borde de la
/// ventana, y el HUB al de abajo.
///
/// No era un descuido de una pantalla: ninguna de las seis que usan `SafeArea`
/// tenía aire en web. Por eso esto es un componente y no un relleno suelto —si
/// fuera lo segundo, la séptima pantalla volvería a nacer pegada.
///
/// **Lo que el sistema pida, o el mínimo, lo que sea mayor.** Sumar el mínimo
/// al hueco del sistema dejaría en un teléfono una franja vacía bajo la barra
/// de estado, que es el defecto contrario y se ve igual de mal.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class MargenSeguro extends StatelessWidget {
  const MargenSeguro({
    required this.child,
    this.abajo = true,
    this.minimo = Espaciado.corto,
    super.key,
  });

  final Widget child;

  /// Falso cuando algo de debajo ya se encarga, como `NavigationBar`.
  final bool abajo;

  /// El aire que se garantiza aunque el sistema no pida ninguno.
  final double minimo;

  @override
  Widget build(BuildContext context) {
    final sistema = MediaQuery.paddingOf(context);

    return Padding(
      padding: EdgeInsets.only(
        top: math.max(sistema.top, minimo),
        left: sistema.left,
        right: sistema.right,
        bottom: abajo ? math.max(sistema.bottom, minimo) : 0,
      ),
      // Igual que `SafeArea`: lo ya reservado se quita del `MediaQuery` para
      // que un hijo que también lo mire no lo cuente dos veces.
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeLeft: true,
        removeRight: true,
        removeBottom: abajo,
        child: child,
      ),
    );
  }
}
