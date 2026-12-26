/// **El aviso donde ella entra** (feature 029, D4, T041).
///
/// ## Por qué hay un segundo sitio, y por qué no es por la cita
///
/// La D4 no lo pidió porque la cita se viera mal: lo pidió porque la D1 y la D2
/// le dieron cosas que hay que **decirle** —un pago en camino, o una hora
/// perdida con una elección que hacer—, y **un aviso enterrado dentro de la
/// pantalla de la sesión del día no es un aviso**.
///
/// ## Y los dos sitios leen UNA sola fuente
///
/// Los cuatro estados salen del mismo `EstadoNadador` que lee el calendario
/// (FR-011), y **algo tiene que fallar si divergen**: un recorrido de fuente
/// cuenta los lectores del aviso y falla si aparece un segundo. Tener cuidado no
/// es un mecanismo — el defecto real de la 021 fueron dos capas poniéndose de
/// acuerdo a mano.
///
/// Las cuatro claves son **mutuamente excluyentes** y se afirman juntas por un
/// solo ayudante: presencia de una con ausencia de las otras tres.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';

class AvisoDeMiCita extends StatelessWidget {
  const AvisoDeMiCita({
    super.key,
    required this.tieneCita,
    required this.horaConPagoEnCamino,
    required this.horaQueSePerdio,
  });

  /// Si tiene una cita confirmada. **Confirmada**: una cita sin confirmar no
  /// debe existir (FR-012), así que aquí no hay ningún tercer estado.
  final bool tieneCita;

  final String? horaConPagoEnCamino;

  /// **Nunca se colapsa con «ya la tomó otra persona»**: esta dice que pagó y
  /// perdió la hora, y aquella que no se le ha cobrado nada.
  final String? horaQueSePerdio;

  @override
  Widget build(BuildContext context) {
    // **El orden es el de la urgencia**, y cada rama excluye a las demás.
    if (horaQueSePerdio != null) {
      return const Tarjeta(
        key: Key('aviso-hora-perdida'),
        child: Text(
          'Tu pago se quedó sin hora. Abajo puedes escoger otro horario con lo '
          'que ya pagaste, o pedir la devolución.',
        ),
      );
    }

    if (horaConPagoEnCamino != null) {
      return const Tarjeta(
        key: Key('aviso-pago-en-camino'),
        child: Text(
          'Tu pago de la sesión presencial va en camino. En cuanto se confirme '
          'verás tu cita aquí.',
        ),
      );
    }

    if (tieneCita) {
      return const Tarjeta(
        key: Key('aviso-de-mi-cita'),
        child: Text('Tienes una sesión presencial reservada.'),
      );
    }

    // **El vacío también es un estado y se dice.** Sin esto, «no hay avisos» y
    // «el aviso no se construyó» se verían iguales, que es el defecto que la
    // 022 arregló con la lectura fallida de las horas.
    return const Tarjeta(
      key: Key('sin-avisos-de-citas'),
      child: Text('No tienes ninguna sesión presencial pendiente.'),
    );
  }
}
