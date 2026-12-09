/// Una fila con su icono: qué es, qué hay dentro, y a dónde lleva.
///
/// **Era `FilaDeAjuste` y solo la usaba Ajustes. La 016 la generaliza porque
/// medir el banco dijo que esto ya era el patrón que él pedía.** De las
/// veintiuna pantallas, Ajustes es la única que mide **dos** tamaños de letra
/// —las demás llegan a seis— y la única con topes de ancho en todas sus
/// secciones. Es decir: la pantalla construida con esta fila es la que mejor
/// mide de la app, y lo era antes de que nadie se lo propusiera.
///
/// Y el tinte del cuadro ya estaba en el 12%, dentro del 10-15% que él describió
/// al mostrar su otra app. Ahora sale de `Espaciado.tinteDelAcento` en vez de estar
/// escrito aquí, para que «un poco menos de tinte» se cambie en un sitio.
///
/// **El entrenador pidió esta forma con una referencia a la vista** (hallazgo 3
/// de la PWA). Ajustes era una pila de secciones abiertas: todo a la vez, en
/// una columna larga que había que recorrer entera para encontrar una cosa. La
/// referencia es un índice —cada asunto en una línea, con su nombre y una
/// frase que dice qué hay dentro— y el contenido detrás.
///
/// Lo que la línea promete, la frase lo cumple: **el subtítulo nombra lo que de
/// verdad se va a encontrar**, no lo que la sección se llama. «Tu nombre, tu
/// fecha de nacimiento y tu país» dice más que «Datos personales», y es lo que
/// evita entrar a mirar.
///
/// El icono va sobre un cuadro tintado y no suelto: a este tamaño, un icono sin
/// fondo se pierde contra el texto de al lado, y lo que hace falta es poder
/// recorrer la columna de izquierda y parar en el que se busca.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class FilaConIcono extends StatelessWidget {
  const FilaConIcono({
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.alAbrir,
    this.tono,
    super.key,
  });

  final IconData icono;
  final String titulo;

  /// Qué se va a encontrar dentro, en sus palabras.
  final String descripcion;

  final VoidCallback alAbrir;

  /// Para lo que no es una opción más: borrar los datos, salir.
  ///
  /// **Nulo es lo normal.** Si todas las filas gritaran, ninguna lo haría.
  final Color? tono;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final color = tono ?? tema.colorScheme.primary;

    // **Su propio `Material`, y no el del `Scaffold` de arriba.** El
    // chapoteo de un `InkWell` necesita un `Material` encima, y dar por
    // hecho que alguien lo puso convierte al componente en algo que solo
    // funciona dentro de una pantalla concreta.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: alAbrir,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Espaciado.amplio,
            vertical: Espaciado.normal,
          ),
          child: Row(
            spacing: Espaciado.amplio,
            children: [
              Container(
                width: Espaciado.areaPulsableMinima,
                height: Espaciado.areaPulsableMinima,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: Espaciado.tinteDelAcento),
                  borderRadius: BorderRadius.circular(Espaciado.radioNormal),
                ),
                child: Icon(icono, color: color, size: Espaciado.iconoNormal),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: tema.textTheme.titleMedium?.copyWith(color: tono),
                    ),
                    const SizedBox(height: Espaciado.minimo),
                    Text(
                      descripcion,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              // Dice «esto lleva a otro sitio», que es lo que distingue una
              // fila de un interruptor.
              Icon(
                Icons.chevron_right,
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
