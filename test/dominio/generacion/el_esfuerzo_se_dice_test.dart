/// El esfuerzo se dice, porque los ritmos no van a estar.
///
/// El entrenador lo cerró el 2026-12-09:
///
/// > Esos ritmos no estarán. Solo se trabajará con tiempos de descanso
/// > indicando el esfuerzo (subjetivo) al que se debe realizar el ejercicio.
///
/// Así que los cinco ritmos por categoría quedan **cerrados, no pendientes**,
/// y lo que la serie lleva sin velocidad crítica son dos cosas que no
/// necesitan saber a qué velocidad nada nadie: el descanso y el esfuerzo.
///
/// Lo que esto vigila es que el esfuerzo **salga de la metodología y no de una
/// escala inventada**: cada zona ya trae su banda de RPE, y es la misma escala
/// de 1 a 10 en la que ella contesta su sesión. Si fueran dos escalas
/// distintas, un 4 en la sesión y un 4 en su respuesta no querrían decir lo
/// mismo, y toda la auditoría de carga interna se apoya en que sí.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/esfuerzo_subjetivo.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

void main() {
  test('cada zona dice su esfuerzo, y ninguna se queda muda', () {
    for (final zona in Zona.values) {
      final esfuerzo = esfuerzoDe(zona);

      expect(esfuerzo.palabra, isNotEmpty, reason: zona.abreviatura);
      expect(esfuerzo.comoSeLee, contains('de 10'));
    }
  });

  test('el número es el de la metodología, no uno nuestro', () {
    // EL CONTROL de toda esta pieza: si el RPE se inventara aquí, la escala de
    // la sesión y la de su respuesta dejarían de ser la misma.
    for (final zona in Zona.values) {
      final esfuerzo = esfuerzoDe(zona);

      expect(esfuerzo.rpeMinimo, zona.rpeMinimo);
      expect(esfuerzo.rpeMaximo, zona.rpeMaximo);
    }
  });

  test('y la palabra sube con la zona, sin bajar nunca', () {
    // Cuatro palabras para siete zonas: entre «fuerte» y «muy fuerte» nadie
    // sabe en qué lado está, y el número que va detrás es el que afina. Lo que
    // no puede pasar es que una zona más dura se diga más suave.
    const orden = [
      'suave',
      'suave sostenido',
      'moderado',
      'fuerte',
      'muy fuerte',
      'máximo',
    ];

    var anterior = -1;
    for (final zona in [
      Zona.a1,
      Zona.a2,
      Zona.a3,
      Zona.at,
      Zona.resistenciaIntensiva,
      Zona.velocidad,
      Zona.explosivo,
    ]) {
      final donde = orden.indexOf(esfuerzoDe(zona).palabra);

      expect(donde, isNot(-1), reason: '${zona.abreviatura} dice algo raro');
      expect(
        donde,
        greaterThanOrEqualTo(anterior),
        reason: '${zona.abreviatura} se dice más suave que la zona anterior',
      );
      anterior = donde;
    }
  });

  test('una banda de un punto no se escribe como rango', () {
    // `1-1 de 10` no lo escribe nadie.
    const deUnPunto = EsfuerzoSubjetivo(
      palabra: 'suave',
      rpeMinimo: 2,
      rpeMaximo: 2,
    );

    expect(deUnPunto.comoSeLee, 'suave (2 de 10)');
  });
}
