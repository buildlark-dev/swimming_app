/// A qué esfuerzo se hace el ejercicio, dicho en palabras.
///
/// **Esto es lo que sustituye a los tiempos de salida que no se pueden dar.**
///
/// El entrenador cerró el asunto el 2026-12-09, y lo cerró en los dos
/// sentidos:
///
/// > Esos ritmos no estarán. Solo se trabajará con tiempos de descanso
/// > indicando el esfuerzo (subjetivo) al que se debe realizar el ejercicio.
///
/// Así que los cinco ritmos por categoría que harían falta para calcular una
/// salida sin velocidad crítica **no van a existir**, y la pregunta queda
/// cerrada en lugar de pendiente. Lo que la serie lleva en su lugar son dos
/// cosas que no necesitan saber a qué velocidad nada nadie: **el descanso
/// entre repeticiones** y **el esfuerzo al que se hace**.
///
/// El esfuerzo no se inventa aquí: cada zona de la metodología ya trae su
/// `rpeMinimo` y su `rpeMaximo` en la escala de 1 a 10, y es la misma escala en
/// la que ella contesta su sesión. Lo único que esto añade es la palabra, para
/// que un 2 de 10 no haya que interpretarlo.
///
/// Pura, derivada y nunca guardada, igual que `ExplicacionDeParte`.
library;

import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// El esfuerzo de una zona: la palabra y el número con el que ella responde.
class EsfuerzoSubjetivo {
  const EsfuerzoSubjetivo({
    required this.palabra,
    required this.rpeMinimo,
    required this.rpeMaximo,
  });

  /// Cómo se dice: `suave`, `moderado`, `fuerte`, `máximo`.
  final String palabra;

  final int rpeMinimo;
  final int rpeMaximo;

  /// `suave (2-4 de 10)`, o `suave (2 de 10)` cuando la banda es de un punto.
  String get comoSeLee => rpeMinimo == rpeMaximo
      ? '$palabra ($rpeMinimo de 10)'
      : '$palabra ($rpeMinimo-$rpeMaximo de 10)';

  @override
  String toString() => comoSeLee;
}

/// La palabra de cada zona.
///
/// Siete zonas y cuatro palabras: más palabras no distinguirían nada —entre
/// «fuerte» y «muy fuerte» nadie sabe en qué lado está— y el número que va
/// detrás es el que afina. Las palabras salen de la descripción que la propia
/// metodología le da a cada zona, no de una escala inventada aparte.
const Map<Zona, String> _palabraDeLaZona = {
  Zona.a1: 'suave',
  Zona.a2: 'suave sostenido',
  Zona.a3: 'moderado',
  Zona.at: 'fuerte',
  Zona.resistenciaIntensiva: 'muy fuerte',
  Zona.velocidad: 'máximo',
  Zona.explosivo: 'máximo',
};

/// El esfuerzo al que se hace una serie de esta zona.
EsfuerzoSubjetivo esfuerzoDe(Zona zona) => EsfuerzoSubjetivo(
  palabra: _palabraDeLaZona[zona] ?? 'moderado',
  rpeMinimo: zona.rpeMinimo,
  rpeMaximo: zona.rpeMaximo,
);
