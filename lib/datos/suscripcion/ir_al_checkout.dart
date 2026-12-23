/// Llevar a quien paga al formulario de Wompi.
///
/// **Es un puerto con dos implementaciones, y no una dependencia nueva.** El
/// principio VII obliga a nombrar el problema concreto antes de añadir nada a
/// `pubspec.yaml`, y aquí no hay problema que lo justifique: quien paga llega
/// por un enlace de correo, es decir **ya está en un navegador**, así que lo que
/// hace falta es una navegación en la misma pestaña. Eso ya se puede con el
/// paquete `web`, que el proyecto ya trae, y es la misma forma que
/// `reinicio.dart` usó para recargar la página.
///
/// Fuera de la web no hay a dónde ir, dicho a propósito y no en silencio: el
/// día que esta app se publique en una tienda, el pago tendrá que abrir un
/// navegador desde dentro, y **eso sí será una dependencia que justificar**.
library;

export 'ir_al_checkout_nativo.dart'
    if (dart.library.js_interop) 'ir_al_checkout_web.dart';
