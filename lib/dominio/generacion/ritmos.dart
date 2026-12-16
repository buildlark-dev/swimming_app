/// Estimación de cuánto tiempo lleva nadar un volumen.
///
/// **Esto es un supuesto nuestro, no una regla del entrenador.** Su metodología
/// no declara ritmos medios por categoría, y para saber si 2.000 m caben en 60
/// minutos hace falta alguno. Vive en un solo lugar a propósito, para que él
/// pueda corregirlo de una vez cuando lo contraste con la realidad de su grupo.
///
/// Decisión D8 de `research.md`. Cuando un plan se genera apoyándose en esta
/// estimación, el hecho queda marcado como supuesto dentro del plan.
///
/// ## Lo contrastó, y la tabla estaba a la mitad (2026-12-15)
///
/// Eso de «revisable cuando él lo contraste con la realidad de su grupo» se
/// cumplió. Su hallazgo 3 fue que Precompetitivo rechazaba sesiones de 60
/// minutos, y al mirarlo dijo: **«El supuesto de 25/min está mal, más bien
/// debería poner 50/min, está más cercano a la realidad.»**
///
/// Y una cosa más, que es la que cambia cómo hay que leer estos números:
///
/// > «Las sesiones llevan ese tiempo de nado efectivo, lo demás es el tiempo de
/// > explicación.»
///
/// **Estos minutos son de NADO EFECTIVO, no de sesión completa.** Una sesión de
/// 60 minutos declarados en Precompetitivo son 36 de nado y 24 de explicación,
/// corrección y descanso entre series. Por eso un volumen que «no cabe» en los
/// minutos declarados casi nunca es un impedimento: es un reparto distinto del
/// mismo rato.
library;

import 'package:natacion_app/dominio/metodologia/categorias.dart';

/// Ritmo medio estimado, en metros por minuto de **nado efectivo**.
///
/// ## La tabla que él confirmó, las cinco
///
/// | Categoría | Antes | Ahora | Por 100 m |
/// |---|---|---|---|
/// | Iniciación | 15 | 25 | 4:00 |
/// | Tecnificación | 18 | 35 | 2:51 |
/// | Precompetitivo | 25 | **50** | 2:00 |
/// | Competitivo | 33 | 65 | 1:32 |
/// | Alto Rendimiento | 40 | 75 | 1:20 |
///
/// Su frase daba dos lecturas —«50 para Precompetitivo» y «50 de media»— y esta
/// tabla cumple las dos: Precompetitivo queda en 50 exacto, y la media de las
/// cinco es 50 exacto. Él las revisó una por una y dijo: «La propuesta de los
/// m/min encaja muy bien.»
///
/// Se descartó doblarlo todo (30/36/50/66/80) porque se rompe por los dos
/// extremos: 30 m/min en Iniciación es 3:20 por 100 para quien está aprendiendo
/// a respirar, y 80 en Alto Rendimiento es 1:15 sostenido durante hora y
/// cuarto, que es ritmo de competencia y no de entrenamiento.
///
/// Siguen siendo valores conservadores, y el motivo no ha cambiado: es peor
/// generar un plan que no cabe en la sesión que avisar de uno que sí habría
/// cabido, porque lo primero el entrenador lo descubre en la piscina y lo
/// segundo en la pantalla.
const Map<Categoria, int> ritmoMedioMetrosPorMinuto = {
  Categoria.iniciacion: 25,
  Categoria.tecnificacion: 35,
  Categoria.precompetitivo: 50,
  Categoria.competitivo: 65,
  Categoria.altoRendimiento: 75,
};

/// Cuánto más lento se nada en piscina de 50 m que en una de 25.
///
/// ## Por qué la piscina larga pide MÁS minutos, no menos
///
/// Él pidió que la longitud entrara en la cuenta, con un valor conservador que
/// yo decidiera. **Va en contra de lo que buscaba y hay que decirlo:** en
/// piscina de 25 hay el doble de virajes, y cada viraje es un impulso de pared
/// que empuja más rápido que la brazada. Así que la corta es la rápida, y meter
/// la longitud hace que 50 m pida más tiempo para el mismo volumen.
///
/// El 2% es nuestro supuesto, elegido corto a propósito. Sobre los 36 minutos
/// de nado de una sesión precompetitiva de 1.800 m son 43 segundos: no es lo
/// que le desbloquea los 60 minutos. Eso lo desbloquea que el volumen mínimo
/// avise en vez de impedir.
const double penalizacionPiscinaLarga = 0.02;

/// Descripción del supuesto, para mostrarla junto al plan.
const String descripcionDelSupuesto =
    'La comprobación de que el volumen cabe en la duración de sesión usa un '
    'ritmo medio estimado por categoría, en minutos de nado efectivo. No es '
    'una regla de la metodología: es una estimación conservadora nuestra, '
    'revisable en un solo lugar.';

class EstimacionDuracion {
  const EstimacionDuracion(this.categoria, {this.longitudPiscina = 25});

  final Categoria categoria;

  /// La longitud de la piscina, en metros. 25 por defecto, que es la de él.
  final int longitudPiscina;

  int get ritmoMetrosPorMinuto => ritmoMedioMetrosPorMinuto[categoria] ?? 50;

  /// El ritmo ya ajustado por la piscina.
  ///
  /// Se redondea hacia abajo para no prometer más de lo que cabe, que es la
  /// misma dirección conservadora del resto del archivo.
  int get ritmoAjustado {
    if (longitudPiscina < 50) return ritmoMetrosPorMinuto;
    return (ritmoMetrosPorMinuto * (1 - penalizacionPiscinaLarga)).floor();
  }

  /// Minutos estimados de **nado efectivo** para nadar [metros].
  int minutosPara(int metros) => (metros / ritmoAjustado).ceil();

  /// Metros que caben, como máximo, en [minutos] de nado efectivo.
  int metrosEn(int minutos) => minutos * ritmoAjustado;

  bool cabe(int metros, int minutos) => minutosPara(metros) <= minutos;
}
