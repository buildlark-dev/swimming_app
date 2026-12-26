/// **Las devoluciones que él debe** (feature 029, FR-015c, T058).
///
/// La D2 metió a una persona en este camino a propósito: **no hay devolución
/// automática**. La app le avisa, la familia elige entre otro horario o pedir
/// la devolución, y **él devuelve a mano por la pasarela**, fuera de la app.
///
/// Así que lo que esta lista hace es lo único que una app puede hacer aquí:
/// **que la petición le llegue y se le quede delante hasta que la cierre**. Su
/// marca de resuelta ausente es el mecanismo, y la SC-005b convierte quedarse
/// sin resolver en fallo, no en un borde silencioso.
///
/// **No enseña ningún destino de pago porque no existe ninguno** (FR-015e,
/// FR-017a): la devolución va al mismo método que pagó, que la transacción ya
/// nombra. Lo que enseña es **qué pago**, que es lo que él necesita para
/// encontrarlo en la consola.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';

class DevolucionesPendientes extends StatelessWidget {
  const DevolucionesPendientes({
    super.key,
    required this.peticiones,
    this.alMarcarResuelta,
  });

  final List<PeticionDeDevolucion> peticiones;

  /// Cerrar una que ya resolvió a mano. **Nulo sin servidor**: un botón que no
  /// puede terminar lo que empieza no se enseña (H12).
  final void Function(String peticionId)? alMarcarResuelta;

  @override
  Widget build(BuildContext context) {
    if (peticiones.isEmpty) {
      return const Tarjeta(
        key: Key('sin-devoluciones-pendientes'),
        child: Text('No tienes devoluciones por hacer.'),
      );
    }

    return Column(
      key: const Key('devoluciones-pendientes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final peticion in peticiones)
          Tarjeta(
            key: Key('devolucion-de-${peticion.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // **Qué pago, y nada más de la familia.** Ni nombre, ni lugar,
                // ni identificador: ni aquí ni en ningún registro (FR-032).
                Text('Pago ${peticion.referencia}'),
                const SizedBox(height: 4),
                const Text(
                  'Se quedó sin hora. La devolución se hace en la pasarela, al '
                  'mismo método con el que se pagó.',
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: Key('marcar-devolucion-resuelta-${peticion.id}'),
                  onPressed: alMarcarResuelta == null
                      ? null
                      : () => alMarcarResuelta!(peticion.id),
                  child: const Text('Ya la devolví'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
