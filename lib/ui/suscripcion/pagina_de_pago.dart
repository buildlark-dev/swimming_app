/// Lo que ve quien paga, de principio a fin.
///
/// **La pieza que une las otras.** `PantallaNiveles` existía y nada la montaba;
/// `pagarSuscripcion` existía y nadie la llamaba. Esto es lo que faltaba entre
/// las dos, y es el mismo arreglo que `PaginaDelAcudiente` hizo en la feature
/// 006 para el consentimiento.
///
/// El orden importa y es el del FR-003: **primero el precio entero, después
/// cualquier dato de pago**. Aquí ni siquiera se pide un dato de pago —la
/// tarjeta se escribe en el formulario de Wompi— así que lo único que pasa al
/// elegir un nivel es que se va allí, con el importe ya fijado y firmado por el
/// servidor.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/datos/suscripcion/ir_al_checkout.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/suscripcion/enlace_de_pago.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_niveles.dart';

class PaginaDePago extends StatefulWidget {
  const PaginaDePago({
    super.key,
    required this.token,
    required this.operaciones,
    this.plazasOcupadas,
    this.abrir = irAlCheckout,
  });

  final String token;

  /// Nulo si no hay servidor. Se dice, en vez de enseñar unos niveles que no
  /// llevan a ninguna parte.
  final OperacionesDelServidor? operaciones;

  final int? plazasOcupadas;

  /// Inyectable para que las pruebas vean a dónde se va **sin navegar**.
  final Future<void> Function(Uri destino) abrir;

  @override
  State<PaginaDePago> createState() => _PaginaDePagoState();
}

class _PaginaDePagoState extends State<PaginaDePago> {
  bool _yendo = false;
  PagoRechazado? _rechazo;

  Future<void> _pagar(ClaveDeNivel nivel, CicloDeCobro ciclo) async {
    final operaciones = widget.operaciones;
    if (operaciones == null || _yendo) return;

    setState(() {
      _yendo = true;
      _rechazo = null;
    });

    try {
      final datos = await operaciones.pagarSuscripcion(
        token: widget.token,
        nivel: nivel.enLaClave,
        ciclo: ciclo == CicloDeCobro.anual ? 'anual' : 'mensual',
      );
      await widget.abrir(datos.destino);
    } on PagoRechazado catch (e) {
      if (mounted) setState(() => _rechazo = e);
    } finally {
      if (mounted) setState(() => _yendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rechazo = _rechazo;
    if (rechazo != null) {
      // **Las tres clases se leen distinto**, que es para lo que viajan.
      return switch (rechazo.clase) {
        ClaseDeNegativa.cupoLleno => CupoLlenoAlPagar(mensaje: rechazo.mensaje),
        ClaseDeNegativa.enlaceInvalido => const EnlaceDePagoQueNoSirve(),
        ClaseDeNegativa.fallo => EnlaceDePagoQueNoSirve(
          mensaje: rechazo.mensaje,
        ),
      };
    }

    if (widget.operaciones == null) {
      return const EnlaceDePagoQueNoSirve(
        mensaje:
            'Ahora mismo no se puede conectar con el servidor. Vuelva a abrir '
            'este enlace en un momento: no se ha cobrado nada y el enlace '
            'sigue sirviendo.',
      );
    }

    return Stack(
      children: [
        PantallaNiveles(
          ciclo: CicloDeCobro.mensual,
          plazasOcupadas: widget.plazasOcupadas,
          // Mientras se va al formulario, los botones no responden: dos toques
          // seguidos serían dos referencias distintas para un solo pago.
          alSuscribirse: _yendo ? null : _pagar,
          // **Opcional, y dicho como opcional** (FR-005: ni casillas
          // premarcadas ni escasez inventada). Sin tarjeta guardada cada
          // periodo se paga a mano con un enlace nuevo, que es una elección
          // legítima y no un error que haya que empujar a corregir.
          alGuardarLaTarjeta: _yendo
              ? null
              : () => widget.abrir(
                  Uri.parse('/guardar-tarjeta.html')
                      .replace(queryParameters: {'t': widget.token}),
                ),
        ),
        // **El velo sale del tema y no de un color escrito aquí.** El cerrojo
        // V1 de la feature 016 lo cazó al primer intento: los colores viven en
        // `paleta.dart` y en ningún otro archivo de `lib/`.
        if (_yendo)
          ColoredBox(
            color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.2),
            child: const Center(
              child: CircularProgressIndicator(key: Key('yendo-a-pagar')),
            ),
          ),
      ],
    );
  }
}
