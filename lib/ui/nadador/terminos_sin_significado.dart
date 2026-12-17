/// Las palabras que todavía no tienen significado escrito.
///
/// **Convierte el hueco en una lista que él puede ir llenando**, en vez de
/// algo que una nadadora descubre. La US2 ya es honesta sin esto —contesta por
/// su nombre y no inventa—, pero honesta y permanente no es lo mismo que
/// honesta y en curso.
///
/// Es el precedente de la 018, cuyo hallazgo 10 se quedó parado en que él
/// clasificara unos setenta ejercicios: lo que faltaba no era su trabajo, era
/// saber cuál era.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/notacion/significado_de_un_termino.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// De unas sesiones a las palabras suyas que esperan significado.
///
/// **Función pura y en el mismo orden en que aparecen.** Ordenarlas alfabética
/// o por frecuencia sería una decisión de prioridad, y la prioridad es suya.
List<String> terminosSinSignificado(
  List<Sesion> sesiones, {
  required Vocabulario vocabulario,
}) {
  final vistos = <String>{};
  final esperando = <String>[];

  for (final sesion in sesiones) {
    for (final parte in sesion.partes) {
      for (final termino in terminosDe(parte)) {
        final respuesta = significadoDe(
          termino,
          glosario: vocabulario.glosario,
          biblioteca: vocabulario.biblioteca,
        );
        if (respuesta is! SinSignificadoTodavia) continue;
        if (vistos.add(respuesta.termino.toUpperCase())) {
          esperando.add(respuesta.termino);
        }
      }
    }
  }

  return esperando;
}

/// La lista, para él.
class TerminosSinSignificado extends StatelessWidget {
  const TerminosSinSignificado({
    super.key,
    required this.sesiones,
    required this.vocabulario,
  });

  final List<Sesion> sesiones;
  final Vocabulario vocabulario;

  @override
  Widget build(BuildContext context) {
    final esperando = terminosSinSignificado(
      sesiones,
      vocabulario: vocabulario,
    );

    // **Una lista vacía y una lectura fallida se ven igual**, y este proyecto
    // ya pagó por esa confusión: el FR-008 de la 024 existe por eso. Así que
    // cuando no falta ninguna se dice, no se enseña un hueco.
    if (esperando.isEmpty) {
      return const Aviso(
        key: Key('todos-los-terminos-explicados'),
        tono: TonoDeAviso.exito,
        titulo: 'Todas las palabras están explicadas',
        mensaje:
            'Ninguna palabra de estas sesiones se queda sin significado '
            'cuando alguien pregunta.',
      );
    }

    return Tarjeta(
      key: const Key('terminos-sin-significado'),
      child: Padding(
        padding: const EdgeInsets.all(Espaciado.normal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Palabras sin significado escrito',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: Espaciado.corto),
            Text(
              'Aparecen en las sesiones y, si alguien pregunta qué quieren '
              'decir, la app contesta que todavía no lo sabe. Escribirlas es '
              'suyo: la app no las inventa.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: Espaciado.normal),
            for (final termino in esperando)
              ListTile(
                key: Key('termino-sin-significado-$termino'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.help_outline),
                title: Text(termino),
              ),
          ],
        ),
      ),
    );
  }
}
