/// El tramo: una parte de una repetición, nadada sin parar antes de la
/// siguiente.
///
/// Las dos invariantes que lleva son pequeñas y las dos tienen una razón que no
/// es estética. T1, porque un tramo de cero metros haría que la suma de la
/// serie cuadrara por accidente. T2, porque `N` significa nado completo y
/// nombrar un ejercicio a la vez obligaría al renderizador a elegir cuál de las
/// dos cosas escribir.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

void main() {
  final rozar = Ejercicio(
    nombre: 'ROZAR SUPERFICIE',
    nombreBase: 'ROZAR SUPERFICIE',
    estilo: Estilo.libre,
    descripcion: 'Rozar la superficie durante el recobro.',
    errorQueCorrige: 'recobro bajo',
    requiereDesambiguacion: false,
  );

  group('el caso típico', () {
    test('un tramo de técnica y un tramo de nado', () {
      final tecnico = Tramo(distancia: 25, ejercicio: rozar);
      final nado = Tramo(distancia: 25, esNormal: true);

      expect(tecnico.distancia, 25);
      expect(tecnico.esTecnica, isTrue);
      expect(nado.esTecnica, isFalse);
      expect(nado.esNormal, isTrue);
    });

    test('un tramo con su propia zona, y otro que hereda la de la serie', () {
      expect(Tramo(distancia: 15, zona: Zona.a3).zona, Zona.a3);

      // Zona nula no significa «sin zona»: significa «la de la serie»
      // (FR-005). Quien cuenta metros hace esa sustitución.
      expect(Tramo(distancia: 35, esNormal: true).zona, isNull);
    });
  });

  group('T1: un tramo mide más de cero metros', () {
    test('cero no es un tramo', () {
      expect(() => Tramo(distancia: 0), throwsA(isA<ArgumentError>()));
    });

    test('y un negativo haría cuadrar la suma por accidente', () {
      // Sin esta guarda, `(75A1 + -25A3)` sumaría 50 y pasaría S1.
      expect(() => Tramo(distancia: -25), throwsA(isA<ArgumentError>()));
    });

    test('EL CONTROL: un metro sí se admite', () {
      // Si la guarda estuviera mal escrita y rechazara todo, esta prueba lo
      // dice. Una guarda que rechaza siempre no es una guarda.
      expect(Tramo(distancia: 1).distancia, 1);
    });
  });

  group('T2: un tramo escrito N es nado completo', () {
    test('no puede llevar un ejercicio a la vez', () {
      expect(
        () => Tramo(distancia: 25, esNormal: true, ejercicio: rozar),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('y el mensaje nombra el ejercicio, para que se vea cuál sobra', () {
      expect(
        () => Tramo(distancia: 25, esNormal: true, ejercicio: rozar),
        throwsA(
          predicate(
            (e) => e is ArgumentError && '$e'.contains('ROZAR SUPERFICIE'),
          ),
        ),
      );
    });

    test('EL CONTROL: cada cosa por separado sí vale', () {
      expect(Tramo(distancia: 25, esNormal: true).esNormal, isTrue);
      expect(Tramo(distancia: 25, ejercicio: rozar).esTecnica, isTrue);
    });
  });

  group('un tramo no es una serie', () {
    test('no tiene repeticiones ni tiempo de salida', () {
      // No es una prueba de comportamiento: es una prueba de forma. Si alguien
      // le añade `repeticiones` a un tramo, un `4x50 (2x25N + 25A3)` pasa a
      // ser legal y nadie sabe cuántos metros son.
      final tramo = Tramo(distancia: 25);

      expect(tramo.toString(), isNot(contains('x')));
      expect(Tramo(distancia: 25, zona: Zona.a1).toString(), '25 (A1)');
    });
  });

  group('igualdad', () {
    test('dos tramos iguales son iguales, y uno distinto no', () {
      expect(
        Tramo(distancia: 25, zona: Zona.a1),
        Tramo(distancia: 25, zona: Zona.a1),
      );
      expect(
        Tramo(distancia: 25, zona: Zona.a1),
        isNot(Tramo(distancia: 25, zona: Zona.a2)),
      );
      expect(Tramo(distancia: 25, esNormal: true), isNot(Tramo(distancia: 25)));
    });

    test('el texto original no cambia la identidad del tramo', () {
      // Él puede escribir `25N` o `25 N`; es el mismo tramo.
      expect(
        Tramo(distancia: 25, esNormal: true, textoOriginal: '25N'),
        Tramo(distancia: 25, esNormal: true, textoOriginal: '25 N'),
      );
    });
  });
}
