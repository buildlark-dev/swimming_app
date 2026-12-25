/// **Sus invitaciones pendientes, con la fecha de cada una** (feature 028,
/// FR-010).
///
/// ## La fecha no es decoración, y por eso está en el contrato
///
/// Caducar es **silencioso** (D4): a nadie se le avisa, ni a ella ni a él. El
/// coste está aceptado y escrito, y esta lista es su mitigación: la fecha en
/// que emitió cada una es lo único que le dice que una se está quedando rancia,
/// mirándola.
///
/// ## Lo que NO trae
///
/// Nada de ella. Ni nombre que él no supiera ya, ni la dirección a la que se
/// mandó, ni si la abrió: él no puede leer nada suyo antes de que acepte
/// (FR-009). Trae a qué ficha apunta —que es trabajo suyo— y cuándo la emitió.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class InvitacionesPendientes extends StatelessWidget {
  const InvitacionesPendientes({
    super.key,
    required this.invitaciones,
    required this.nombrePorFicha,
    required this.alRetirar,
  });

  final List<Invitacion> invitaciones;

  /// Cómo se llama la ficha a la que apunta cada una. **Lo que él escribió al
  /// crearla**, no un identificador: reconoce a quién invitó por su nombre.
  final String Function(String fichaId) nombrePorFicha;

  final void Function(String fichaId) alRetirar;

  @override
  Widget build(BuildContext context) {
    if (invitaciones.isEmpty) {
      // Sobre una tarjeta, como todo lo demas desde la 016: un vacio suelto
      // sobre el suelo de la pantalla se lee como que algo falto, y aqui no
      // falta nada.
      return const Padding(
        key: Key('sin-invitaciones-pendientes'),
        padding: EdgeInsets.all(Espaciado.amplio),
        child: Tarjeta(child: Text('No tienes invitaciones esperando.')),
      );
    }

    return Column(
      key: const Key('invitaciones-pendientes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final invitacion in invitaciones)
          Padding(
            key: Key('invitacion-${invitacion.fichaId}'),
            padding: const EdgeInsets.only(bottom: Espaciado.corto),
            child: Tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    nombrePorFicha(invitacion.fichaId),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: Espaciado.minimo),
                  Text(
                    key: Key('emitida-el-${invitacion.fichaId}'),
                    'Invitada el ${_comoSeLee(invitacion.emitidaEn)}',
                  ),
                  const SizedBox(height: Espaciado.corto),
                  OutlinedButton(
                    key: Key('retirar-invitacion-${invitacion.fichaId}'),
                    onPressed: () => alRetirar(invitacion.fichaId),
                    child: const Text('Retirar la invitación'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Un día, como se lee en Colombia. **Sin hora**: lo que importa es cuánto
  /// lleva esperando, no a qué minuto se emitió.
  String _comoSeLee(DateTime cuando) {
    final dia = cuando.day.toString().padLeft(2, '0');
    final mes = cuando.month.toString().padLeft(2, '0');
    return '$dia/$mes/${cuando.year}';
  }
}
