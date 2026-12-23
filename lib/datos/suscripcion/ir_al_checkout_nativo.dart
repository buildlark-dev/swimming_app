/// Fuera de la web todavía no hay a dónde ir, **y se dice en vez de callarlo**.
///
/// El camino del pago es hoy el de un acudiente que recibe un correo y abre un
/// enlace, así que vive en un navegador por naturaleza. Cuando la app se
/// publique en una tienda y alguien quiera pagar desde dentro, hará falta abrir
/// un navegador externo, y entonces habrá que justificar la dependencia
/// nombrando ese problema concreto (principio VII).
///
/// Lanza en lugar de no hacer nada: un pago que no lleva a ninguna parte y no
/// avisa es peor que uno que falla.
library;

Future<void> irAlCheckout(Uri destino) async {
  throw UnsupportedError(
    'El pago todavía solo funciona en la web. Abra el enlace que recibió por '
    'correo en un navegador.',
  );
}
