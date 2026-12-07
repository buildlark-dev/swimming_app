/// Lo que hay detrás de una fila del índice de Ajustes.
///
/// **Una sola pantalla para las ocho**, y no ocho pantallas que se parecen:
/// todas tienen título, vuelta y contenido, y el contenido ya existe —son los
/// widgets que la pantalla de Ajustes apilaba antes de que el índice llegara
/// (hallazgo 3 de la PWA)—. Duplicar el armazón ocho veces sería ocho sitios
/// donde el botón de volver puede dejar de estar.
///
/// **El título es el mismo texto de la fila.** Quien entra tiene que reconocer
/// dónde entró; si la fila dice «Mis datos» y la cabecera dice «Perfil», la
/// pantalla parece otra.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/margen_seguro.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class UnAjuste extends StatelessWidget {
  const UnAjuste({required this.titulo, required this.child, super.key});

  final String titulo;
  final Widget child;

  /// Lo abre, con su propia vuelta.
  static Future<void> abrir(
    BuildContext context, {
    required String titulo,
    required Widget child,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => UnAjuste(titulo: titulo, child: child),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(titulo)),
    body: MargenSeguro(
      child: ListView(
        padding: const EdgeInsets.all(Espaciado.amplio),
        children: [
          child,
          const SizedBox(height: Espaciado.generoso),
        ],
      ),
    ),
  );
}
