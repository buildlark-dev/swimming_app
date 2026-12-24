/// Pedirle a una familia permiso para grabar a su hija.
///
/// **Esto es lo que hacía que ninguna familia hubiera autorizado nunca el
/// vídeo.** La feature 004 modeló `Alcance.video` por adelantado, la 019 escribió
/// el mecanismo para pedirlo, y ninguna pantalla lo llamaba: el comentario que la
/// propia 019 dejó en el hub lo dice, «lo que no existía era alguien que lo
/// pidiera».
///
/// La forma es la del control de pago de la 020, y la razón de copiarla es que
/// funcionó: vive en la ficha de la nadadora, pide la dirección porque la 004
/// decidió que el canal viaja con cada petición y no se guarda, y dice qué va a
/// recibir la familia antes de mandar nada.
///
/// **Es una petición aparte de la del pago** (D3). Pedir dinero y pedir permiso
/// para filmar a una menor no son la misma petición y no llegan como una sola.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/ui/componentes/campo.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// El control de la ficha de una nadadora.
class PedirElAlcanceDeVideo extends StatefulWidget {
  const PedirElAlcanceDeVideo({
    super.key,
    required this.quien,
    required this.alPedir,
  });

  final Nadador quien;

  /// Qué hacer con la dirección. Nulo no llega aquí: la ficha no pinta este
  /// control cuando no hay a dónde mandar (H12, prohibido el señuelo apagado).
  final Future<ResultadoDePedirElAlcance> Function(String canal) alPedir;

  @override
  State<PedirElAlcanceDeVideo> createState() => _PedirElAlcanceDeVideoState();
}

class _PedirElAlcanceDeVideoState extends State<PedirElAlcanceDeVideo> {
  final _canal = TextEditingController();
  bool _pidiendo = false;
  ResultadoDePedirElAlcance? _comoAcabo;

  @override
  void dispose() {
    _canal.dispose();
    super.dispose();
  }

  bool get _sePuedePedir => !_pidiendo && _canal.text.trim().contains('@');

  Future<void> _pedir() async {
    if (!_sePuedePedir) return;
    setState(() => _pidiendo = true);
    final como = await widget.alPedir(_canal.text.trim());
    if (!mounted) return;
    setState(() {
      _pidiendo = false;
      _comoAcabo = como;
      if (como is SePidioElAlcance) _canal.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.quien.id ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Campo(
          key: Key('correo-para-el-alcance-$id'),
          etiqueta: 'Correo del acudiente',
          controlador: _canal,
          pista: 'acudiente@correo.com',
          // **No se premarca nada y no se da por hecho nada.** Se le dice qué
          // se le va a pedir, porque un consentimiento que no se entiende no es
          // verificable aunque esté fechado.
          ayuda:
              'Recibirá un enlace para autorizar —o no— que se grabe y se '
              'guarde el entrenamiento de su hija. Lo que ya haya autorizado '
              'antes no cambia.',
          alCambiar: (_) => setState(() {}),
        ),
        const SizedBox(height: Espaciado.corto),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: Key('pedir-alcance-de-video-$id'),
            onPressed: _sePuedePedir ? _pedir : null,
            icon: const Icon(Icons.videocam_outlined),
            label: const Text('Pedir permiso para grabarla'),
          ),
        ),
        if (_comoAcabo case final como?) ...[
          const SizedBox(height: Espaciado.corto),
          Text(
            key: Key(
              como is SePidioElAlcance
                  ? 'alcance-de-video-pedido-$id'
                  : 'alcance-de-video-no-se-pidio-$id',
            ),
            switch (como) {
              SePidioElAlcance() =>
                'Pedido. Hasta que su familia lo autorice no se puede guardar '
                    'ningún vídeo suyo.',
              SinCanalAQuienPedir() =>
                'Falta la dirección del acudiente. No se ha mandado nada.',
              YaSeEstaPidiendo() =>
                'Ya hay una petición en vuelo. No se ha mandado una segunda.',
              NoSeLePudoPedir() =>
                'No se pudo mandar la petición. No se ha mandado nada. '
                    'Inténtelo otra vez en un momento.',
            },
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
