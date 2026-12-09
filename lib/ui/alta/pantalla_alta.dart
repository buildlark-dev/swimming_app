/// El alta, paso a paso.
///
/// **Un paso por pantalla, no un formulario de ocho campos** (FR-002). No es
/// una preferencia de estilo: quien se da de alta aquí puede tener nueve años y
/// estar de pie al borde de una piscina, y un formulario largo en un teléfono
/// es donde la gente abandona.
///
/// Volver atrás no borra nada, y cerrar la app a mitad tampoco (garantía A2).
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/componentes/margen_seguro.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/alta/paso_acudiente.dart';
import 'package:natacion_app/ui/alta/paso_categoria.dart';
import 'package:natacion_app/ui/alta/paso_comunidad.dart';
import 'package:natacion_app/ui/alta/paso_nacimiento.dart';
import 'package:natacion_app/ui/alta/paso_nombre.dart';
import 'package:natacion_app/ui/alta/paso_pais.dart';
import 'package:natacion_app/ui/alta/paso_terminos.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/boton.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:provider/provider.dart';

class PantallaAlta extends StatelessWidget {
  const PantallaAlta({super.key, required this.alTerminar, this.alEntrarIgual});

  /// Qué hacer cuando el alta acaba. Lo decide quien monta la pantalla.
  final void Function(ResultadoDelAlta) alTerminar;

  /// Dejar pasar aunque el perfil no se haya podido guardar.
  ///
  /// **Sin esto, un servidor caído deja a todo el mundo fuera de la app.** Y no
  /// de una pantalla: de la app entera, porque todas las cuentas creadas antes
  /// de esta feature tienen el perfil incompleto y pasan por aquí.
  ///
  /// Dejar pasar es seguro: sin fecha de nacimiento, el único sitio que decide
  /// la minoría de edad contesta **menor**, así que la puerta sigue cerrada y
  /// los datos se quedan en el dispositivo. Lo que se pierde es saber quién es,
  /// y eso se vuelve a preguntar la próxima vez.
  ///
  /// Es la misma lección del arranque sin Firebase del PR #5: lo que debe
  /// degradar, degrada.
  final VoidCallback? alEntrarIgual;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EstadoAlta>();

    return Scaffold(
      appBar: AppBar(
        title: Text(estado.pasoActual.titulo),
        leading: estado.esElPrimero
            ? null
            : IconButton(
                key: const Key('alta-volver'),
                icon: const Icon(Icons.arrow_back),
                onPressed: estado.retroceder,
              ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: estado.numeroDePaso / estado.totalDePasos,
          ),
        ),
      ),
      body: AnchoDeLectura(
        child: MargenSeguro(
          child: Padding(
            padding: const EdgeInsets.all(Espaciado.amplio),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Paso ${estado.numeroDePaso} de ${estado.totalDePasos}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: Espaciado.normal),

                // **Cada paso va dentro de una tarjeta** (016), y el «Paso N
                // de M» se queda fuera. Es la regla de su referencia: el
                // título de la sección fuera, lo que se rellena dentro. Aquí
                // además dice algo útil —un paso es una cosa que se completa—,
                // y los siete pasos lo heredan de un solo sitio en vez de que
                // cada uno se acuerde.
                Expanded(
                  child: SingleChildScrollView(
                    child: Tarjeta(
                      holgada: true,
                      child: switch (estado.pasoActual) {
                        PasoDelAlta.nombre => const PasoNombre(),
                        PasoDelAlta.nacimiento => const PasoNacimiento(),
                        PasoDelAlta.categoria => const PasoCategoria(),
                        PasoDelAlta.pais => const PasoPais(),
                        PasoDelAlta.terminos => const PasoTerminos(),
                        PasoDelAlta.acudiente => const PasoAcudiente(),
                        PasoDelAlta.comunidad => const PasoComunidad(),
                      },
                    ),
                  ),
                ),

                if (estado.fallo != null) ...[
                  const SizedBox(height: Espaciado.normal),
                  Aviso(
                    tono: TonoDeAviso.cuidado,
                    mensaje: estado.fallo!,
                    claveDelMensaje: const Key('alta-fallo'),
                    acciones: [
                      if (alEntrarIgual != null)
                        TextButton(
                          key: const Key('alta-entrar-igual'),
                          onPressed: alEntrarIgual,
                          child: const Text('Entrar de todos modos'),
                        ),
                    ],
                  ),
                ],

                const SizedBox(height: Espaciado.amplio),
                _Siguiente(estado: estado, alTerminar: alTerminar),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Siguiente extends StatelessWidget {
  const _Siguiente({required this.estado, required this.alTerminar});

  final EstadoAlta estado;
  final void Function(ResultadoDelAlta) alTerminar;

  @override
  Widget build(BuildContext context) {
    if (!estado.esElUltimo) {
      return BotonPrincipal(
        clave: const Key('alta-siguiente'),
        etiqueta: 'Continuar',
        alPulsar: estado.elPasoEstaListo ? estado.avanzar : null,
      );
    }

    return BotonPrincipal(
      clave: const Key('alta-terminar'),
      etiqueta: 'Terminar',
      trabajando: estado.enviando,
      alPulsar: estado.elPasoEstaListo
          ? () async {
              final resultado = await estado.terminar();
              if (resultado != null) alTerminar(resultado);
            }
          : null,
    );
  }
}
