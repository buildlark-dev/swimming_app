/// La velocidad crítica de una nadadora, estimada de sus propias marcas.
///
/// **No hay campo nuevo.** `Nadador.marcas` ya guarda distancia, estilo,
/// tiempo y fecha, y la sección 9 dice cómo se estima: dos esfuerzos máximos,
/// de 200 y 400 m del estilo. Es un compromiso de viabilidad declarado —un
/// modelo de dos parámetros válido pediría de 3 a 7 esfuerzos— pero está
/// validado como fiable en todos los estilos con CV < 4% (Scott 2024; Dekerle
/// 2010; Ginn 1993).
///
/// **Es específica por estilo.** La velocidad crítica de alguien en pecho no
/// dice nada de su libre, así que se estima por estilo y se devuelve nula
/// cuando faltan las marcas de ese estilo. Nula es «no se sabe», nunca una
/// aproximación: de ahí sale el otro camino, el de los descansos.
///
/// Una desconocida con mes de prueba no tiene marcas de nada, así que siempre
/// va por el otro. Eso no es un respaldo: es su caso.
library;

import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

/// Las dos distancias con las que la sección 9 la estima.
const int distanciaCortaDeLaPrueba = 200;
const int distanciaLargaDeLaPrueba = 400;

/// La velocidad crítica en metros por segundo, o nula si no se puede estimar.
///
/// `CS = (d₂ − d₁) / (t₂ − t₁)`: la pendiente de la recta distancia-tiempo
/// entre los dos esfuerzos. Es la definición, no una aproximación nuestra.
double? velocidadCriticaDe(Nadador nadador, Estilo estilo) {
  final corta = _laMarcaDe(nadador, estilo, distanciaCortaDeLaPrueba);
  final larga = _laMarcaDe(nadador, estilo, distanciaLargaDeLaPrueba);

  if (corta == null || larga == null) return null;

  final segundos =
      larga.tiempo.inMilliseconds / 1000 - corta.tiempo.inMilliseconds / 1000;

  // Una 400 más rápida que una 200 no es una marca: es un dato mal tomado. Se
  // devuelve nulo en lugar de una velocidad negativa o infinita.
  if (segundos <= 0) return null;

  return (distanciaLargaDeLaPrueba - distanciaCortaDeLaPrueba) / segundos;
}

/// El ritmo por 100 que esa velocidad crítica da, en segundos.
double? ritmoPor100De(Nadador nadador, Estilo estilo) {
  final cs = velocidadCriticaDe(nadador, estilo);
  return cs == null || cs <= 0 ? null : 100 / cs;
}

/// La marca más reciente de esa distancia y ese estilo.
///
/// La más reciente y no la mejor: lo que interesa es dónde está hoy, y una
/// marca de hace dos años describe a otra nadadora.
Marca? _laMarcaDe(Nadador nadador, Estilo estilo, int distancia) {
  Marca? mejor;

  for (final marca in nadador.marcas) {
    if (marca.distancia != distancia || marca.estilo != estilo) continue;
    if (mejor == null || marca.fecha.isAfter(mejor.fecha)) mejor = marca;
  }

  return mejor;
}
