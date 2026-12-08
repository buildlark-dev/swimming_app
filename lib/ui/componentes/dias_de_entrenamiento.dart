/// Los siete días de la semana, para marcar en cuáles entrena.
///
/// **Existe porque la tercera copia era demasiado.** La fila de siete chips y
/// los nombres cortos de los días estaban escritos a mano en la pantalla de
/// estructura del entrenador y en la de solicitud del nadador, con las mismas
/// claves y las mismas etiquetas; el hallazgo 10 del recorrido de la PWA pedía
/// una tercera en la pantalla del mes de prueba.
///
/// Las dos que ya existían usan [nombreCortoDelDia] desde aquí. La fila no la
/// comparten todavía: la del entrenador lleva su propia cabecera y la de
/// solicitud va dentro de un `Pregunta`, y unificarlas es trabajo de otro
/// cambio.
///
/// Las claves son `dia-N` con N de 1 a 7, como en las dos pantallas que ya
/// existían, para que adoptar este componente allí no rompa sus pruebas.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// El nombre corto del día, 1 = lunes (el mismo orden que `DateTime.weekday`).
String nombreCortoDelDia(int dia) => switch (dia) {
  1 => 'Lun',
  2 => 'Mar',
  3 => 'Mié',
  4 => 'Jue',
  5 => 'Vie',
  6 => 'Sáb',
  _ => 'Dom',
};

class DiasDeEntrenamiento extends StatelessWidget {
  const DiasDeEntrenamiento({
    super.key,
    required this.marcados,
    required this.alMarcar,
  });

  /// Los días marcados, 1 = lunes. No hace falta que vengan ordenados.
  final List<int> marcados;

  /// Qué hacer cuando toca uno: el día, y si queda marcado o desmarcado.
  final void Function(int dia, {required bool entrena}) alMarcar;

  @override
  Widget build(BuildContext context) {
    final suyos = marcados.toSet();

    return Wrap(
      spacing: Espaciado.corto,
      runSpacing: Espaciado.corto,
      children: [
        for (var dia = 1; dia <= 7; dia++)
          FilterChip(
            key: Key('dia-$dia'),
            label: Text(nombreCortoDelDia(dia)),
            selected: suyos.contains(dia),
            onSelected: (elegido) => alMarcar(dia, entrena: elegido),
          ),
      ],
    );
  }
}
