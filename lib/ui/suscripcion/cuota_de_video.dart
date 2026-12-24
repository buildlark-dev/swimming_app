/// Cuántos vídeos le quedan este mes (feature 020, US3).
///
/// **Tres estados y no dos**, y el tercero es el que se olvida: tener cuota y
/// que quede, tener cuota y que se haya acabado, y **no tener cuota**. A una
/// nadadora del nivel gratuito no se le dice que se le acabó el mes —no tiene
/// mes que acabarse—: se le dice qué incluye un nivel de pago, que es una
/// invitación y no una negativa.
///
/// Las dos marcas de cuota son **excluyentes**: `cuota-del-mes` y
/// `cuota-del-mes-agotada` nunca se enseñan juntas, y una prueba lo afirma
/// mirando la presencia de una con la ausencia de la otra, porque afirmarlas
/// por separado pasa justo por encima del caso que importa.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class CuotaDeVideo extends StatelessWidget {
  const CuotaDeVideo({super.key, required this.cuota});

  final CuotaDelMes cuota;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;

    // **Donde no hay nada que decir no hay marca** (FR-021). Ni un hueco, ni un
    // «0 de 0»: nada.
    if (!cuota.tieneCuota) return const SizedBox.shrink();

    if (cuota.seAgoto) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Espaciado.corto),
        child: Text(
          key: const Key('cuota-del-mes-agotada'),
          // **Con cuándo vuelve.** Decirle «se te acabó» sin decirle cuándo
          // empieza el siguiente la deja sin saber si son dos días o treinta
          // (FR-020). Y no es un error, así que no se le enseña como tal.
          'Ya usaste tus ${cuota.incluidos} vídeos de este mes. El siguiente '
          'empieza el ${_dia(cuota.proximoMes)}.',
          style: texto.bodyMedium,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espaciado.corto),
      child: Text(
        key: const Key('cuota-del-mes'),
        'Te quedan ${cuota.quedan} de ${cuota.incluidos} vídeos este mes.',
        style: texto.bodyMedium,
      ),
    );
  }
}

/// Una fecha como se lee, sin depender de la configuración del dispositivo.
String _dia(DateTime cuando) =>
    '${cuando.day}/${cuando.month}/${cuando.year}';
