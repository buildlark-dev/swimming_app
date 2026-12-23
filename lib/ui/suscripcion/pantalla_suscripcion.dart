/// Su suscripción: qué tiene, qué le queda, y cómo se va (feature 020, US4).
///
/// **Cancelar está donde está suscribirse, y eso no es estética.** El FR-023
/// dice que cancelar no puede ser más difícil que suscribirse, y la forma de
/// que eso se pueda *contar* en vez de afirmar es que los dos controles vivan
/// en la misma pantalla, al mismo nivel. Una prueba cuenta los pasos hasta
/// cada uno y compara; con el cancelar escondido tras dos menús, la cuenta
/// sale distinta y la prueba se cae.
///
/// ## Lo que vencer NO hace
///
/// Vencer **cambia lo que se entrega, nunca lo que se conserva** (I5). Pasado
/// el final del periodo dejan de darse planes nuevos y nada más: su registro,
/// su historial, su exportación y sus vídeos dentro del plazo de la 019 siguen
/// exactamente donde estaban. Y en ninguna pantalla —ni la suya ni la de él—
/// dice que haya salido de una comunidad, porque nadie la sacó (FR-026).
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/componentes/boton.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/suscripcion/cuota_de_video.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_niveles.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class PantallaSuscripcion extends StatelessWidget {
  const PantallaSuscripcion({
    super.key,
    required this.suscripcion,
    required this.cuota,
    required this.ahora,
    this.plazasOcupadas,
    this.renuevaPor,
    this.alSuscribirse,
    this.alCancelar,
  });

  /// Nula si nunca se ha suscrito: entonces está en el nivel gratuito.
  final Suscripcion? suscripcion;

  final CuotaDelMes cuota;
  final DateTime ahora;
  final int? plazasOcupadas;

  /// Cuánto se le va a cobrar en la próxima renovación, si va a haber una.
  ///
  /// **Con el importe, siempre** (FR-024). Un aviso que dice que algo se va a
  /// cobrar sin decir cuánto obliga a ir a buscarlo, y quien no lo busque se
  /// entera por el banco.
  final int? renuevaPor;

  final void Function(ClaveDeNivel nivel, CicloDeCobro ciclo)? alSuscribirse;
  final VoidCallback? alCancelar;

  bool get _vencida {
    final suya = suscripcion;
    return suya != null && !suya.estaActiva(ahora);
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final suya = suscripcion;

    return Scaffold(
      appBar: AppBar(title: const Text('Tu suscripción')),
      body: AnchoDeLectura(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Espaciado.amplio),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (suya != null && !_vencida) ...[
                Tarjeta(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        key: const Key('nivel-actual'),
                        'Tienes ${niveles[suya.nivel]!.nombre}.',
                        style: texto.titleMedium,
                      ),
                      CuotaDeVideo(cuota: cuota),

                      // **El aviso de la renovación, con su importe.** Lo
                      // escribe la tarea programada porque nadie está presente
                      // cuando el dinero se mueve; un aviso que se calculara al
                      // abrir la app sería un cartel que ve quien ya estaba
                      // mirando.
                      if (renuevaPor != null && !suya.estaCancelada)
                        Padding(
                          padding: const EdgeInsets.only(top: Espaciado.corto),
                          child: Text(
                            key: const Key('aviso-de-renovacion'),
                            'El ${_dia(suya.termina)} se renueva por '
                            '${pesos(renuevaPor!)}.',
                            style: texto.bodyMedium,
                          ),
                        ),

                      if (suya.estaCancelada)
                        Padding(
                          padding: const EdgeInsets.only(top: Espaciado.corto),
                          child: Text(
                            key: const Key('cancelada-corre-hasta'),
                            // Lo que compró sigue siendo suyo hasta el final:
                            // en un plan anual cancelado en enero son once
                            // meses más, cada uno con su vídeo.
                            'Cancelada. Sigues teniendo '
                            '${niveles[suya.nivel]!.nombre} hasta el '
                            '${_dia(suya.termina)}.',
                            style: texto.bodyMedium,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Espaciado.normal),
              ],

              // **Vencida: solo lectura, y se dice qué sigue siendo suyo.**
              if (_vencida) ...[
                Tarjeta(
                  child: Text(
                    key: const Key('solo-lectura-por-vencimiento'),
                    // Ni una palabra sobre comunidades: nadie la sacó de la
                    // suya (FR-026). Y nada de lo suyo se borra, se acorta ni
                    // se esconde (FR-029).
                    'Tu periodo terminó el ${_dia(suscripcion!.termina)}. No '
                    'se generan planes nuevos. Todo lo que anotaste, tu '
                    'historial y tus vídeos siguen aquí, y puedes exportarlo '
                    'cuando quieras.',
                    style: texto.bodyMedium,
                  ),
                ),
                const SizedBox(height: Espaciado.normal),
              ],

              // Los niveles, al mismo nivel que el cancelar de abajo.
              ListaDeNiveles(
                ciclo: suya?.ciclo ?? CicloDeCobro.mensual,
                plazasOcupadas: plazasOcupadas,
                alSuscribirse: alSuscribirse,
              ),

              // **Aquí, y no detrás de un menú** (FR-023). La prueba cuenta los
              // pasos hasta este botón y hasta `suscribirse-$nivel` y compara.
              if (suya != null && !suya.estaCancelada && !_vencida) ...[
                const SizedBox(height: Espaciado.normal),
                BotonPrincipal(
                  clave: const Key('cancelar-suscripcion'),
                  etiqueta: 'Cancelar la suscripción',
                  alPulsar: alCancelar,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _dia(DateTime cuando) =>
    '${cuando.day}/${cuando.month}/${cuando.year}';
