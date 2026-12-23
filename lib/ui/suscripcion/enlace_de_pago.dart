/// La puerta por la que entra quien paga.
///
/// **Misma forma, mismo defecto arreglado.** La feature 006 escribió
/// `enlace_del_acudiente.dart` porque la feature 004 había dejado la cadena de
/// consentimiento construida y desenchufada: el formulario existía, el servidor
/// sabía emitir el enlace, y nada entendía el enlace al llegar. La 020 repitió
/// exactamente eso con el pago —`iniciarElPago` leía solicitudes que nada
/// creaba— y esta es la otra mitad.
///
/// Lo que la hace distinta del resto de la app es lo mismo que allí:
///
/// **No exige haber entrado.** Quien paga suele ser un acudiente sin cuenta, y
/// no se va a crear una para pagar. Por eso el mecanismo es un token de un solo
/// uso y no una sesión.
///
/// **Se atiende antes que nada.** Mandar a un padre a «entra a tu
/// entrenamiento» sería mandarlo a otra app.
library;

import 'package:flutter/material.dart';

/// El token que viene en el enlace de pago, si viene.
///
/// El servidor envía `/suscripcion?t=…`. Se lee del navegador igual que el del
/// consentimiento: no hace falta una librería de rutas para leer un parámetro,
/// y meter una sería pagar mucho por eso (principio VII).
String? tokenDeLaSuscripcion([Uri? desde]) {
  final url = desde ?? Uri.base;

  // Las tres formas, como en el del consentimiento: camino, camino con barra, y
  // fragmento para una PWA servida desde una subcarpeta.
  final esDeSuscripcion =
      url.path.endsWith('/suscripcion') ||
      url.path.endsWith('/suscripcion/') ||
      url.fragment.startsWith('/suscripcion');

  if (!esDeSuscripcion) return null;

  // **El token puede venir dentro del fragmento, y ahí `queryParameters` está
  // vacío.** En `https://…/#/suscripcion?t=abc` el `?t=abc` es parte del
  // fragmento, no de la consulta de la URL, así que preguntarle a `Uri` por sus
  // parámetros devuelve nada. Se mira en los dos sitios.
  //
  // Lo encontró la primera prueba que se escribió de esto. **El enlace del
  // consentimiento tiene este mismo defecto** —comprueba el fragmento y luego
  // lee `queryParameters`— y está anotado para el entrenador: no se toca aquí
  // porque es código de una feature fusionada y merece su propio arreglo.
  final deLaConsulta = url.queryParameters['t']?.trim();
  if (deLaConsulta != null && deLaConsulta.isNotEmpty) return deLaConsulta;

  final interrogante = url.fragment.indexOf('?');
  if (interrogante < 0) return null;
  final delFragmento = Uri.splitQueryString(
    url.fragment.substring(interrogante + 1),
  )['t']?.trim();
  return (delFragmento == null || delFragmento.isEmpty) ? null : delFragmento;
}

/// Lo que ve quien llega con un enlace que ya no sirve.
///
/// **No se dice cuál de los tres motivos fue** —no coincide, venció, ya se
/// usó—, por la misma razón que en el consentimiento: distinguirlos le diría a
/// quien prueba enlaces cuáles existieron. El servidor tampoco los distingue.
class EnlaceDePagoQueNoSirve extends StatelessWidget {
  const EnlaceDePagoQueNoSirve({super.key, this.mensaje});

  final String? mensaje;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suscripción')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.link_off, size: 40),
              const SizedBox(height: 12),
              Text(
                key: const Key('enlace-de-pago-no-sirve'),
                'Este enlace ya no sirve',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                mensaje ??
                    'Puede que haya vencido o que ya se haya usado. Pídale al '
                        'entrenador que le envíe uno nuevo.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // **Siempre, pase lo que pase.** Lo escribió primero el mensaje
              // por omisión, así que un mensaje propio se la llevaba por
              // delante: en un fallo genérico el acudiente se quedaba sin
              // saber lo único que de verdad necesita saber. Lo encontró la
              // prueba que lo afirma sobre TODAS las negativas y no solo sobre
              // la de por omisión.
              const Text(
                key: Key('no-se-cobro-nada'),
                'No se ha cobrado nada.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo que ve cuando el cupo del nivel que eligió se acabó.
///
/// **Un mensaje propio, no un fallo genérico** (contrato de la 020). Que no
/// queden plazas y que algo se haya roto son respuestas distintas, y juntarlas
/// le diría que la app falla cuando la verdad es que el cupo está lleno.
class CupoLlenoAlPagar extends StatelessWidget {
  const CupoLlenoAlPagar({super.key, required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suscripción')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.group_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(
                key: const Key('cupo-lleno-al-pagar'),
                mensaje,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text(
                'El enlace sigue sirviendo: puede elegir otro nivel, o esperar '
                'a que se libere una plaza. No se ha cobrado nada.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
