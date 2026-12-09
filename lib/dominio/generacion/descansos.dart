/// Cuánto descansa entre repeticiones, cuando no hay velocidad crítica.
///
/// **Esto es un supuesto nuestro, declarado**, igual que
/// `ritmoMedioMetrosPorMinuto`. La metodología lo autoriza por su nombre: la
/// sección 151 dice que si una suposición menor es inevitable para avanzar
/// —«p. ej., formato de descansos»— se declara explícitamente como
/// `[SUPUESTO]` en la entrega. Lo que la metodología no da son los números.
///
/// La regla la dictó el entrenador el 2026-12-08: **poco descanso en baja
/// intensidad y más en alta**. Y se expresa como **fracción del tiempo
/// nadado**, no como una cifra de segundos, porque veinte segundos detrás de
/// un 50 y detrás de un 200 no son el mismo estímulo.
///
/// Su único ancla escrita es el `/ 20"` de las series técnicas. El resto de la
/// escala sube de ahí, y las cifras que salen para sus propias series se le
/// enseñan antes de darlas por buenas.
///
/// Vive en un solo sitio a propósito, para que pueda corregirlo de una vez.
library;

import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Lo que se descansa, como fracción del tiempo que dura la repetición.
///
/// Creciente con la intensidad, que es la regla que él dio. Explosivo lleva
/// descanso pasivo largo, y eso sí está en la metodología con esas palabras.
const Map<Zona, double> fraccionDeDescanso = {
  Zona.a1: 0.20,
  Zona.a2: 0.25,
  Zona.a3: 0.35,
  Zona.at: 0.50,
  Zona.resistenciaIntensiva: 1.00,
  Zona.velocidad: 2.00,
  Zona.explosivo: 3.00,
};

/// Lo que se le dice al entrenador dentro del plan cuando se usa.
const String descripcionDelSupuestoDeDescanso =
    'Los tiempos de salida de este plan se calcularon con un descanso '
    'estimado por zona, como fracción del tiempo nadado, porque no hay '
    'velocidad crítica medida de esta nadadora. No es una regla de la '
    'metodología: es una estimación nuestra, declarada, revisable en un solo '
    'lugar. Con dos marcas de 200 y 400 de su estilo, los tiempos salen '
    'calculados en lugar de estimados.';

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
