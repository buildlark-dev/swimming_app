/// La pantalla donde ella reserva el encuentro del mes (021, US1).
///
/// Las claves son contrato y se usan literales. Los controles se buscan por
/// clave o por tipo y nunca por su texto.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

/// Lo que la pantalla necesita saber y poder hacer.
class ReservarUnEncuentro extends StatelessWidget {
  const ReservarUnEncuentro({
    super.key,
    required this.plazas,
    required this.miReserva,
    required this.negativa,
    this.alReservar,
    this.alSoltar,
    this.alAbrir,
  });

  /// Las plazas libres que puede elegir.
  final List<PlazaDeEncuentro> plazas;

  /// La que ya sostiene, si sostiene alguna.
  final PlazaDeEncuentro? miReserva;

  /// Por qué no puede reservar, o nulo si puede.
  final ResultadoDeReservar? negativa;

  final void Function(String plazaId)? alReservar;
  final void Function(String plazaId)? alSoltar;
  final void Function(String enlace)? alAbrir;

  @override
  Widget build(BuildContext context) {
    final reserva = miReserva;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reserva != null) ..._suReserva(context, reserva),
        if (reserva == null) ..._loQuePuedeHacer(context),
      ],
    );
  }

  List<Widget> _suReserva(BuildContext context, PlazaDeEncuentro reserva) => [
    Text(
      'Tu encuentro: ${_cuando(reserva.empiezaEn)}',
      key: Key('mi-encuentro-${reserva.id}'),
    ),
    TextButton(
      key: Key('abrir-el-encuentro-${reserva.id}'),
      onPressed: alAbrir == null ? null : () => alAbrir!(reserva.enlace),
      child: const Text('Entrar al encuentro'),
    ),
    TextButton(
      key: Key('soltar-la-plaza-${reserva.id}'),
      onPressed: alSoltar == null ? null : () => alSoltar!(reserva.id),
      child: const Text('Soltar la plaza'),
    ),
  ];

  List<Widget> _loQuePuedeHacer(BuildContext context) {
    final cual = negativa;

    // **Las cinco negativas son mutuamente excluyentes**: una sola se pinta, y
    // cuando hay una no se pinta la lista. `sin-plaza-libre` y
    // `encuentro-ya-gastado` son el par que más fácil se confunde, y
    // confundirlas miente en las dos direcciones: una dice que a ella no le
    // queda nada, la otra que a él no le queda nada.
    if (cual is SuNivelNoIncluyeEncuentro) {
      return const [
        Text(
          'El encuentro virtual viene con Premium.',
          key: Key('encuentro-no-incluido'),
        ),
      ];
    }
    if (cual is YaGastoElEncuentroDelMes) {
      return [
        Text(
          'Ya usaste tu encuentro de este mes. '
          'El próximo empieza el ${_cuando(cual.proximoMes)}.',
          key: const Key('encuentro-ya-gastado'),
        ),
      ];
    }
    if (cual is SuSuscripcionVencio) {
      return const [
        Text(
          'Tu suscripción terminó. Todo lo tuyo sigue aquí.',
          key: Key('encuentro-suscripcion-vencida'),
        ),
      ];
    }
    if (cual is NoSePudoReservar) {
      return const [
        Text(
          'No se pudo reservar. No quedó nada apartado.',
          key: Key('encuentro-no-se-pudo-reservar'),
        ),
      ];
    }
    if (cual is NoQuedaPlazaLibre) {
      return const [
        Text(
          'No quedan plazas este mes. Tu encuentro sigue disponible.',
          key: Key('sin-plaza-libre'),
        ),
      ];
    }

    if (plazas.isEmpty) {
      return const [
        Text(
          'Todavía no hay encuentros abiertos.',
          key: Key('sin-encuentros-todavia'),
        ),
      ];
    }

    return [
      // **Los dos avisos van AQUÍ, donde reserva y antes de que reserve.**
      //
      // Una regla que una familia conoce solo cuando ya le costó algo es el
      // patrón que el principio VI prohíbe. Y ninguno de los dos lleva el
      // número escrito: el plazo sale de la fuente única.
      const Text(
        'El producto no guarda ninguna grabación del encuentro.',
        key: Key('aviso-de-no-grabacion'),
      ),
      Text(
        'Si no puedes venir, suelta la plaza con al menos '
        '$horasParaSoltarSinGastar horas de antelación y no gastas tu '
        'encuentro del mes.',
        key: const Key('aviso-de-ausencia'),
      ),
      Column(
        key: const Key('plazas-de-encuentro'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final plaza in plazas)
            // **El botón se QUITA y no se deshabilita** cuando ya no puede
            // reservar: un señuelo apagado está prohibido desde la 007 (H12), y
            // aquí invitaría a una pulsación que la regla siempre negaría.
            TextButton(
              key: Key('reservar-la-plaza-${plaza.id}'),
              onPressed: alReservar == null
                  ? null
                  : () => alReservar!(plaza.id),
              child: Text('Reservar ${_cuando(plaza.empiezaEn)}'),
            ),
        ],
      ),
    ];
  }

  /// La fecha en el vocabulario visible, sin literal de duración.
  String _cuando(DateTime cuando) =>
      '${cuando.day}/${cuando.month} a las '
      '${cuando.hour.toString().padLeft(2, '0')}:'
      '${cuando.minute.toString().padLeft(2, '0')}';
}
