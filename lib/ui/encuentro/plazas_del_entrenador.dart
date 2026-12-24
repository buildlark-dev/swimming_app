/// La pantalla donde él ofrece las medias horas que tiene (021, US2).
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';

class PlazasDelEntrenador extends StatefulWidget {
  const PlazasDelEntrenador({
    super.key,
    required this.plazas,
    this.alOfrecer,
    this.alRetirar,
  });

  final List<PlazaDeEncuentro> plazas;
  final void Function(DateTime empiezaEn, String enlace)? alOfrecer;
  final void Function(String plazaId)? alRetirar;

  @override
  State<PlazasDelEntrenador> createState() => _PlazasDelEntrenadorState();
}

class _PlazasDelEntrenadorState extends State<PlazasDelEntrenador> {
  final _enlace = TextEditingController();
  bool _enlaceInvalido = false;

  @override
  void dispose() {
    _enlace.dispose();
    super.dispose();
  }

  void _ofrecer() {
    // La app comprueba la FORMA y nada más: que la sala exista está fuera del
    // alcance de cualquier prueba de este repositorio (D1).
    if (!tieneFormaDeEnlace(_enlace.text)) {
      setState(() => _enlaceInvalido = true);
      return;
    }
    setState(() => _enlaceInvalido = false);
    widget.alOfrecer?.call(DateTime.now(), _enlace.text.trim());
    _enlace.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('enlace-de-la-plaza'),
          controller: _enlace,
          decoration: const InputDecoration(
            labelText: 'Enlace de tu sala',
          ),
        ),
        if (_enlaceInvalido)
          const Text(
            'Una plaza sin enlace no se ofrece.',
            key: Key('plaza-sin-enlace'),
          ),
        TextButton(
          key: const Key('ofrecer-una-plaza'),
          onPressed: widget.alOfrecer == null ? null : _ofrecer,
          child: const Text('Ofrecer la plaza'),
        ),
        for (final plaza in widget.plazas) ...[
          // **FR-020: él ve el enlace que pegó, antes de que nadie reserve.**
          //
          // Existe porque la app no puede validar que la sala exista: la
          // comprobación que no se puede hacer se compensa con la mirada que
          // sí.
          Text(plaza.enlace, key: Key('ver-el-enlace-${plaza.id}')),
          if (plaza.reservadaPor != null)
            Text(
              'Reservada',
              key: Key('plaza-reservada-por-${plaza.id}'),
            ),
          TextButton(
            key: Key('retirar-la-plaza-${plaza.id}'),
            onPressed: widget.alRetirar == null
                ? null
                : () => widget.alRetirar!(plaza.id),
            child: const Text('Retirar'),
          ),
        ],
      ],
    );
  }
}
