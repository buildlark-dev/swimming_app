/// En la web, el formulario de Wompi se abre en la misma pestaña.
///
/// **La misma pestaña y no una nueva**: Wompi vuelve a donde se le diga cuando
/// termina, y una pestaña nueva dejaría al acudiente mirando la vieja, que
/// sigue enseñando los niveles como si no hubiera pasado nada.
library;

import 'package:web/web.dart' as web;

Future<void> irAlCheckout(Uri destino) async {
  web.window.location.href = destino.toString();
}
