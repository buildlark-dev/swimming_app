/// Pedirle a una familia que pague la suscripción.
///
/// **Esto es lo que faltaba para que la pasarela sirviera de algo.** El
/// servidor sabía emitir la solicitud desde el primer día —`emitirSolicitudDePago`,
/// solo para el entrenador— pero ninguna pantalla la llamaba, así que no había
/// forma de cobrarle a nadie sin escribir en Firestore a mano. Es el defecto
/// recurrente de este proyecto: algo construido que llega solo a uno de sus dos
/// extremos. La 019 lo hizo con el vídeo y la 020 con el pago.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/ui/componentes/campo.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// Cómo acabó el intento de mandar el enlace.
///
/// Sellado y no un `bool`, por lo mismo que lo está el resto de la app: «no se
/// pudo» y «no había a quién» piden cosas distintas de quien lo lee.
sealed class ResultadoDePedirElPago {
  const ResultadoDePedirElPago();
}

/// Salió. El acudiente tiene el enlace en su correo.
class SeMandoElEnlace extends ResultadoDePedirElPago {
  const SeMandoElEnlace();
}

/// No se pudo mandar. **No se ha cobrado nada**, que es lo único que importa.
class NoSeMandoElEnlace extends ResultadoDePedirElPago {
  const NoSeMandoElEnlace();
}

/// El control de la ficha de una nadadora.
///
/// Pregunta la dirección antes de mandar nada: el servidor no guarda el correo
/// del acudiente —la feature 004 decidió que el canal viaja con cada petición y
/// no se almacena—, así que no hay de dónde sacarlo.
class PedirElPago extends StatefulWidget {
  const PedirElPago({super.key, required this.quien, required this.alPedir});

  final Nadador quien;

  /// Qué hacer con la dirección. Nulo no llega aquí: la ficha no pinta este
  /// control cuando no hay a dónde mandar (H12 — un control deshabilitado como
  /// señuelo está prohibido desde la 007).
  final Future<ResultadoDePedirElPago> Function(String canal) alPedir;

  @override
  State<PedirElPago> createState() => _PedirElPagoState();
}

class _PedirElPagoState extends State<PedirElPago> {
  final _canal = TextEditingController();
  bool _mandando = false;
  ResultadoDePedirElPago? _comoAcabo;

  @override
  void dispose() {
    _canal.dispose();
    super.dispose();
  }

  /// Sin dirección no se manda. Se mira aquí y no solo en el servidor para no
  /// gastar una llamada en algo que ya se sabe.
  bool get _sePuedeMandar =>
      !_mandando && _canal.text.trim().contains('@');

  Future<void> _mandar() async {
    if (!_sePuedeMandar) return;
    setState(() => _mandando = true);
    final como = await widget.alPedir(_canal.text.trim());
    if (!mounted) return;
    setState(() {
      _mandando = false;
      _comoAcabo = como;
      if (como is SeMandoElEnlace) _canal.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.quien.id ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Campo(
          key: Key('correo-del-acudiente-$id'),
          etiqueta: 'Correo del acudiente',
          controlador: _canal,
          pista: 'acudiente@correo.com',
          ayuda:
              'Recibirá un enlace para ver los niveles con su precio completo '
              'y elegir. El enlace sirve una sola vez.',
          alCambiar: (_) => setState(() {}),
        ),
        const SizedBox(height: Espaciado.corto),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: Key('pedir-el-pago-$id'),
            // **Se apaga en vuelo y no desaparece.** Aquí sí: el control que se
            // va a mitad de un toque deja al entrenador sin saber si mandó algo.
            onPressed: _sePuedeMandar ? _mandar : null,
            icon: const Icon(Icons.mail_outline),
            label: const Text('Mandarle el enlace de pago'),
          ),
        ),
        // Lo que pasó, dicho donde se tocó. Las dos frases dicen que no se ha
        // cobrado nada, porque es lo primero que se pregunta quien ve un error
        // en algo que habla de dinero.
        if (_comoAcabo case final como?) ...[
          const SizedBox(height: Espaciado.corto),
          Text(
            key: Key(
              como is SeMandoElEnlace
                  ? 'enlace-de-pago-mandado-$id'
                  : 'enlace-de-pago-no-se-mando-$id',
            ),
            switch (como) {
              SeMandoElEnlace() =>
                'Enlace mandado. Todavía no se ha cobrado nada: se cobra '
                    'cuando su familia elija un nivel y pague.',
              NoSeMandoElEnlace() =>
                'No se pudo mandar el enlace. No se ha cobrado nada. '
                    'Inténtelo otra vez en un momento.',
            },
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
