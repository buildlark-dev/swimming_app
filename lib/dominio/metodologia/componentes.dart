/// Qué mueve el componente acentuado de una semana, en un solo sitio.
///
/// Hallazgo 7 de la tanda de correcciones: en Iniciación y Tecnificación —las
/// dos categorías sin ATR— las tres propuestas del mes de demostración salían
/// **el mismo mes serie por serie**, con tres frases distintas encima. El
/// control de la feature 013 lo midió comparando la notación de las sesiones,
/// no los rótulos, y por eso se vio.
///
/// La causa estaba a la vista una vez medida: sin fase ATR, `calcularPresupuesto`
/// usaba un 50 % técnico fijo, y `componenteAcentuado` solo llegaba al
/// generador como **nombre del microciclo** y como texto del objetivo. Nunca
/// llegaba a componer la sesión, así que no podía diferenciar nada.
///
/// ## Qué decidió el entrenador, y qué no
///
/// Una fase ATR declara tres cosas —modelo TID, reparto de zonas y porcentaje
/// técnico—. Se le preguntó cuáles de las tres debía mover el componente, y el
/// 2026-12-12 eligió **solo el porcentaje técnico**: los tres meses comparten
/// el reparto de Acumulación, que es el que la literatura ancla para una
/// nadadora que empieza, y se diferencian en cuánto del mes es técnico.
///
/// Las cifras también son suyas, de la misma conversación: **60 / 50 / 40**,
/// la separación más estrecha de las tres que se le ofrecieron. Economía de
/// nado se queda en el 50 que Acumulación ya declara, y los otros dos se
/// apartan diez puntos a cada lado.
///
/// No se inventa nada aquí. Es el principio IV: modelar la prueba y modelar al
/// nadador son pasos suyos, y elegir qué significa «un mes de técnica» es uno
/// de ellos.
///
/// ## La auditoría no estorba
///
/// `criterios.dart` compara el porcentaje técnico real contra el de la fase, y
/// **sin fase ATR dice expresamente** «no hay porcentaje prescrito con el que
/// comparar» y da por cumplido. Así que mover esto no puede hacer que un plan
/// falle su propia auditoría. Se comprobó antes de tocar nada.
library;

import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// El porcentaje técnico que Acumulación prescribe, y el que se usa cuando el
/// componente no se reconoce.
///
/// **No es una constante suelta**: sale de la fase, para que el día que él
/// cambie Acumulación esto la siga en lugar de contradecirla.
int get porcentajeTecnicoPorDefecto => FaseAtr.acumulacion.porcentajeTecnico;

/// Lo que cada componente de Acumulación hace con el porcentaje técnico.
///
/// Las claves están normalizadas —minúsculas y sin tildes— porque el campo
/// «componente acentuado» es texto libre que él escribe a mano: en el corpus
/// aparece «Técnica de eficiencia», no «Técnica» a secas.
const Map<String, int> _porcentajePorComponente = {
  'tecnica': 60,
  'economia de nado': 50,
  'base aerobica': 40,
};

/// El porcentaje técnico de una semana sin fase ATR.
///
/// **Reconoce por prefijo, y ante la duda no cambia nada.** «Técnica de
/// eficiencia» es técnica; «ritmo competitivo» no es ninguno de los tres y se
/// queda en el de Acumulación. Es la lectura segura: un componente que él
/// escribió a mano y que la metodología no nombra no debería mover en
/// silencio lo que se nada.
int porcentajeTecnicoDe(String componenteAcentuado) {
  final buscado = _normalizar(componenteAcentuado);
  if (buscado.isEmpty) return porcentajeTecnicoPorDefecto;

  for (final MapEntry(key: nombre, value: porcentaje)
      in _porcentajePorComponente.entries) {
    if (buscado == nombre || buscado.startsWith('$nombre ')) return porcentaje;
  }
  return porcentajeTecnicoPorDefecto;
}

/// Los tres componentes que Acumulación nombra, como esto los reconoce.
///
/// Existe para que una prueba pueda comprobar que **los tres objetivos que la
/// fase publica están todos aquí**: si él renombra uno en `fases_atr.dart` y
/// esto no se entera, los tres meses vuelven a salir iguales en silencio, que
/// es exactamente como se escondió este hallazgo la primera vez.
Iterable<String> get componentesReconocidos => _porcentajePorComponente.keys;

/// Minúsculas, sin tildes y sin espacios de sobra.
String _normalizar(String texto) {
  const tildes = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  final buffer = StringBuffer();
  for (final letra in texto.trim().toLowerCase().split('')) {
    buffer.write(tildes[letra] ?? letra);
  }
  return buffer.toString();
}
