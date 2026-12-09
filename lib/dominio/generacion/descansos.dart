/// Cuánto descansa entre repeticiones, y qué se le dice cuando no se sabe más.
///
/// **Esto es un supuesto nuestro, declarado**, igual que
/// `ritmoMedioMetrosPorMinuto`. La metodología lo autoriza por su nombre: la
/// sección 151 dice que si una suposición menor es inevitable para avanzar
/// —«p. ej., formato de descansos»— se declara explícitamente como
/// `[SUPUESTO]` en la entrega. Lo que la metodología no da son los números.
///
/// La regla la dictó el entrenador el 2026-12-08: **poco descanso en baja
/// intensidad y más en alta**. Y la cerró el mismo día con la razón de fondo:
///
/// > El A2 de la hoja es específico para unos cuantos, pero cada deportista
/// > debe tener su propio A2 […] acá estamos hablando de una persona.
///
/// De ahí salen **dos caminos que no se mezclan**:
///
/// 1. **Con velocidad crítica medida** —su 200 y su 400 del estilo, sección
///    9— cada repetición lleva su **tiempo de salida**, calculado: el tiempo
///    nadado a su porcentaje de la zona más la fracción de descanso. Es suyo,
///    y es el único honesto para una persona.
/// 2. **Sin ella** no hay salida que escribir, porque escribirla exigiría
///    suponer a qué velocidad nada, y eso es justo lo que él dice que no se
///    puede suponer. Lo que sí se puede dar es **el descanso entre
///    repeticiones**, que depende de la intensidad del ejercicio y no de su
///    velocidad: treinta segundos de pausa son treinta segundos para quien
///    nada rápido y para quien nada despacio. Y con ellos va la invitación al
///    test, porque el descanso es lo de mientras y no el destino.
///
/// La fracción y el descanso suelto son la misma escala vista de dos maneras,
/// y viven en un solo sitio a propósito, para que él pueda corregirlos de una
/// vez. Su único ancla escrita es el `/ 20"` de las series técnicas.
library;

import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Lo que se descansa, como fracción del tiempo que dura la repetición.
///
/// Solo sirve con velocidad crítica medida, porque sin ella no hay tiempo
/// nadado del que sacar una fracción. Creciente con la intensidad, que es la
/// regla que él dio. Explosivo lleva descanso pasivo largo, y eso sí está en
/// la metodología con esas palabras.
const Map<Zona, double> fraccionDeDescanso = {
  Zona.a1: 0.20,
  Zona.a2: 0.25,
  Zona.a3: 0.35,
  Zona.at: 0.50,
  Zona.resistenciaIntensiva: 1.00,
  Zona.velocidad: 2.00,
  Zona.explosivo: 3.00,
};

/// Lo que se descansa en segundos, cuando no hay velocidad crítica.
///
/// **No es la fracción disfrazada.** Es la misma escala —sube con la
/// intensidad, igual que la fracción— pero expresada de la única manera que no
/// necesita saber a qué velocidad nada: segundos de reloj. Están en múltiplos
/// de cinco porque así se escriben.
///
/// El `20"` de A2 es su propia cifra, la de sus series técnicas, y es el ancla
/// de la que sube y baja todo lo demás.
const Map<Zona, Duration> descansoSugeridoPorZona = {
  Zona.a1: Duration(seconds: 15),
  Zona.a2: Duration(seconds: 20),
  Zona.a3: Duration(seconds: 30),
  Zona.at: Duration(seconds: 45),
  Zona.resistenciaIntensiva: Duration(seconds: 90),
  Zona.velocidad: Duration(seconds: 120),
  Zona.explosivo: Duration(minutes: 3),
};

/// El descanso que se le sugiere a una serie, o nulo.
///
/// **Derivado, nunca guardado y nunca escrito en la notación.** Se calcula
/// para mostrarlo, igual que `ExplicacionDeParte`: la notación del entrenador
/// es suya y añadirle un campo que él no escribe la cambiaría.
///
/// Nulo en dos casos, y los dos son correctos:
///
/// - **La serie ya lleva tiempo de salida.** Entonces el descanso va dentro de
///   ese tiempo y sugerirlo aparte sería contarlo dos veces.
/// - **La serie no tiene zona.** Sin intensidad no hay nada de lo que
///   depender, y la regla del entrenador depende de la intensidad.
Duration? descansoSugeridoDe(Serie serie) {
  if (serie.tiempoSalida != null) return null;

  final zona = _zonaQueManda(serie);
  if (zona == null) return null;

  return descansoSugeridoPorZona[zona];
}

/// La zona de la que depende el descanso de la serie.
///
/// **Un descanso por repetición, no por tramo** (FR-016): la transferencia
/// funciona porque no hay pausa entre las dos mitades, así que lo que decide
/// cuánto se para es el tramo **más duro**. En `4x50 (25A3 + 25A1)` se descansa
/// de los 25 de A3, no de los suaves; descansar lo del A1 dejaría a la nadadora
/// entrando al siguiente 50 sin recuperarse de lo de verdad.
Zona? _zonaQueManda(Serie serie) {
  if (serie.tramos.isEmpty) return serie.zona;

  Zona? laMasDura;
  for (final aporte in serie.repartoPorZona) {
    final zona = aporte.zona;
    if (zona == null) continue;
    if (laMasDura == null ||
        ordenDeZonas.indexOf(zona) > ordenDeZonas.indexOf(laMasDura)) {
      laMasDura = zona;
    }
  }
  return laMasDura;
}

/// Lo que se le dice al entrenador dentro del plan cuando se usa el camino sin
/// velocidad crítica.
///
/// Dice las tres cosas: que no hay salidas, por qué, y cómo se consiguen. Lo
/// último es lo que convierte el supuesto en algo que caduca.
const String descripcionDelSupuestoDeDescanso =
    'Las series de este plan salen sin tiempo de salida, y con un descanso '
    'sugerido por zona en su lugar. El motivo es que no hay velocidad crítica '
    'medida de esta nadadora: cada deportista tiene su propio A2, y escribir '
    'una salida exigiría suponer a qué velocidad nada. El descanso sí depende '
    'solo de la intensidad del ejercicio, no de su velocidad, y es una '
    'estimación nuestra declarada, revisable en un solo lugar. Con dos marcas '
    'suyas, un 200 y un 400 máximos de su estilo, los tiempos de salida salen '
    'calculados y este supuesto desaparece.';

/// La invitación al test, en las palabras que ella lee.
///
/// Es un test de la metodología —sección 9—, no un invento nuestro, y es el
/// único camino desde «sin tiempos» hasta «tus tiempos».
const String invitacionAlTest =
    'Cada serie lleva el descanso que le toca y el esfuerzo al que se hace: '
    'eso no depende de tu velocidad. Si quieres además tiempos de salida, '
    'necesito dos marcas tuyas: un 200 y un 400 al máximo de tu estilo. Con '
    'esas dos salen los ritmos de cada zona, y son tuyos.';

/// El tiempo de salida de una repetición: lo que se nada más lo que se
/// descansa, redondeado a cinco segundos.
///
/// Cinco segundos porque es como se escriben: `/ 1'40"`, `/ 20"`, `/ 2'40"`.
/// Un `/ 1'37"` no lo escribe nadie.
Duration tiempoDeSalida({required double segundosNadando, required Zona zona}) {
  final fraccion = fraccionDeDescanso[zona] ?? 0.25;
  final total = segundosNadando * (1 + fraccion);
  final enCincos = (total / 5).ceil() * 5;

  return Duration(seconds: enCincos);
}
