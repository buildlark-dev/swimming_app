/// Paso 3: con qué nivel entra.
///
/// **Lo encontró el recorrido del quickstart de la 013 (T073).** Nadie le
/// ponía nunca una categoría a una nadadora: el alta no la preguntaba, aceptar
/// a alguien en una comunidad escribe solo su pertenencia, y `perfil.ts` tenía
/// escrito desde la feature 006 que «lo que el entrenador aún decide es su
/// categoría» sobre un camino que no se construyó. Sin categoría no hay
/// catálogo, y la pantalla de la nadadora se quedaba en «Buscando qué te
/// podemos ofrecer» para siempre.
///
/// **No sustituye el juicio del entrenador** (principio IV). Esto es lo que
/// ella dice de sí misma para poder empezar sin conocer a nadie, que es
/// exactamente a quien sirve el mes de demostración. Cuando la acepte en su
/// comunidad, clasificarla vuelve a ser cosa suya.
///
/// **No se puede saltar**, al revés que el país. El país no decide nada; esto
/// decide qué plan recibe, así que un valor en blanco aquí es la pantalla
/// colgada de antes con otro nombre.
///
/// Cada opción se describe **como lo diría ella** y lleva al lado el dato de
/// la metodología —sesiones por semana y volumen—, para que lo que elija por
/// su cuenta se pueda contrastar con algo. Las dos cosas salen del enum
/// `Categoria`: tenerlas aquí sería una segunda descripción de lo mismo.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:provider/provider.dart';

class PasoCategoria extends StatelessWidget {
  const PasoCategoria({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EstadoAlta>();
    final elegida = estado.perfil.categoria;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Espaciado.corto,
      children: [
        Text(
          '¿Cómo nadas hoy?',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const Text(
          'Elige lo que más se te parezca. Es para saber qué plan ofrecerte, y '
          'tu entrenador podrá cambiarlo cuando te acepte.',
        ),
        const SizedBox(height: Espaciado.corto),
        for (final categoria in Categoria.values)
          _Opcion(
            categoria: categoria,
            elegida: categoria == elegida,
            alElegir: () => estado.elegirCategoria(categoria),
          ),
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.categoria,
    required this.elegida,
    required this.alElegir,
  });

  final Categoria categoria;
  final bool elegida;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Card(
      key: Key('alta-categoria-${categoria.name}'),
      margin: EdgeInsets.zero,
      color: elegida ? tema.colorScheme.primaryContainer : null,
      child: InkWell(
        onTap: alElegir,
        child: Padding(
          padding: const EdgeInsets.all(Espaciado.normal),
          child: Row(
            spacing: Espaciado.normal,
            children: [
              // El radio es la señal de que esto es **una** y no varias.
              Icon(
                elegida
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: elegida ? tema.colorScheme.primary : null,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(categoria.paraQuien, style: tema.textTheme.bodyLarge),
                    const SizedBox(height: Espaciado.corto),
                    Text(
                      '${categoria.nombre} · '
                      '${categoria.sesionesPorSemana} por semana · '
                      '${categoria.volumenPorSesion} por sesión',
                      style: tema.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
