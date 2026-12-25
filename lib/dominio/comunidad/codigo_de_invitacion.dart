/// La forma de un código de invitación (feature 028, D2).
///
/// ## Qué hay aquí y qué NO
///
/// Aquí está la **forma** y su validación. **El valor lo genera el servidor**, y
/// eso no es un detalle de reparto: un código que elige el cliente es un código
/// que el cliente puede adivinar para otra persona.
///
/// ## Un código no identifica a nadie hasta que se canjea (FR-009b)
///
/// Por eso no se deriva del id de la ficha ni de nada suyo. Es un secreto
/// aleatorio que el documento guarda; quien lo tiene en la mano no puede saber
/// de quién es. Eso es lo que permite que el canal por defecto **no guarde
/// ningún dato de contacto de ella**.
///
/// ## El coste, escrito
///
/// Un código es al portador. Quien lo tenga puede canjearlo, así que uno leído
/// en voz alta a la familia equivocada inscribe a la persona equivocada. Es una
/// propiedad aceptada de entregar algo en mano, está en los casos límite de la
/// spec, y el recorrido del código es donde se comprueba a mano en vez de
/// darla por supuesta.
library;

/// Cuántos caracteres tiene. Bastante para que no se adivine, corto para
/// leerlo en voz alta al borde de una piscina.
const int largoDelCodigo = 10;

/// **Sin vocales ni caracteres que se confundan al dictarlo**: ni `O`/`0`, ni
/// `I`/`1`/`L`. Quitar las vocales también evita que salga una palabra por
/// casualidad.
const String alfabetoDelCodigo = 'BCDFGHJKMNPQRSTVWXYZ23456789';

/// Si un código tiene la forma que debe. **No dice si existe**: eso lo
/// responde el servidor, y la diferencia importa, porque una respuesta de
/// «no es válido» a un código bien formado pero caducado mentiría (FR-010c).
bool tieneFormaDeCodigo(String candidato) {
  if (candidato.length != largoDelCodigo) return false;
  for (final c in candidato.split('')) {
    if (!alfabetoDelCodigo.contains(c)) return false;
  }
  return true;
}

/// Lo que se teclea se compara en mayúsculas, sin espacios y **sin guiones**:
/// dictar un código y escribirlo a mano son dos sitios donde se cuela un
/// espacio, un guion o una minúscula, y ninguno de los tres es un error de la
/// persona.
///
/// **El guion está aquí por la FR-010c.** Diez caracteres dictados se escriben
/// agrupados —`BCDF-GHJK-MN`—, y negar esa forma le diría «no tiene forma de
/// código» a alguien que recibió el código bien, que es justo la respuesta
/// equivocada que esa exigencia prohíbe.
String comoSeTecleo(String crudo) =>
    crudo.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
