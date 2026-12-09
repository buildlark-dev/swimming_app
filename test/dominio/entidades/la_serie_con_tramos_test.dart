/// La serie compuesta: sus invariantes, y el desglose que tiene que leer todo
/// el que cuente metros.
///
/// **S1 es la invariante en la que descansa la feature entera.** Si se puede
/// romper, `metros` miente: la cabecera dice una distancia y los tramos nadan
/// otra. Por eso la comprobación está en el cuerpo del constructor y no en un
/// `assert`, que desaparece al compilar en release — y por eso `Serie` dejó de
/// ser `const`.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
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

  /// `6x50 L (25 ROZAR SUPERFICIE + 25N)`, su línea de transferencia.
  Serie laTransferencia() => Serie(
    repeticiones: 6,
    distancia: 50,
    estilo: Estilo.libre,
    zona: Zona.a2,
    tramos: [
      Tramo(distancia: 25, ejercicio: rozar),
      Tramo(distancia: 25, esNormal: true, zona: Zona.a1),
    ],
  );

  /// `4x50 (25A3 + 25A1)`, su final de parte inicial.
  Serie elFinalFuerte() => Serie(
    repeticiones: 4,
    distancia: 50,
    tramos: [
      Tramo(distancia: 25, zona: Zona.a3),
      Tramo(distancia: 25, zona: Zona.a1),
    ],
  );

  group('S1: los tramos suman la distancia, exactamente', () {
    test('25 + 25 dentro de un 50 vale', () {
      expect(elFinalFuerte().tramos, hasLength(2));
    });

    test('35 + 15 dentro de un 50 también: el reparto es en metros', () {
      // `35N + 15A3` no es una mitad, y eso es deliberado. Nada obliga a que
      // un tramo sea múltiplo del largo de la piscina.
      final serie = Serie(
        repeticiones: 4,
        distancia: 50,
        tramos: [
          Tramo(distancia: 35, esNormal: true),
          Tramo(distancia: 15, zona: Zona.a3),
        ],
      );

      expect(serie.metros, 200);
    });

    test('25 + 20 dentro de un 50 se rechaza', () {
      expect(
        () => Serie(
          repeticiones: 4,
          distancia: 50,
          tramos: [
            Tramo(distancia: 25, zona: Zona.a3),
            Tramo(distancia: 20, zona: Zona.a1),
          ],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('y el mensaje dice las dos cifras, no solo que falla', () {
      expect(
        () => Serie(
          distancia: 50,
          tramos: [Tramo(distancia: 25), Tramo(distancia: 20)],
        ),
        throwsA(predicate((e) => '$e'.contains('45') && '$e'.contains('50'))),
      );
    });

    test('pasarse tampoco vale', () {
      expect(
        () => Serie(
          distancia: 50,
          tramos: [Tramo(distancia: 30), Tramo(distancia: 30)],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('tres tramos que suman también valen', () {
      // Él decidió el 2026-12-09 que cualquier número de tramos que sume.
      final serie = Serie(
        repeticiones: 4,
        distancia: 100,
        tramos: [
          Tramo(distancia: 25),
          Tramo(distancia: 25),
          Tramo(distancia: 50, esNormal: true),
        ],
      );

      expect(serie.tramos, hasLength(3));
      expect(serie.metros, 400);
    });
  });

  group('S2: un tramo único es la forma simple', () {
    test('un solo tramo se rechaza', () {
      // `4x50 (50N)` es `4x50 N`. Guardarlo como compuesta obligaría a todo
      // lector a distinguir dos formas que significan lo mismo.
      expect(
        () => Serie(
          distancia: 50,
          tramos: [Tramo(distancia: 50, esNormal: true)],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('S3: metros no cambia con los tramos', () {
    test('siguen siendo repeticiones por distancia', () {
      expect(laTransferencia().metros, 300);
      expect(elFinalFuerte().metros, 200);
    });

    test('los tramos reparten ese número, nunca le suman', () {
      final serie = laTransferencia();
      final repartido = serie.repartoPorZona
          .map((a) => a.metros)
          .fold(0, (a, b) => a + b);

      expect(repartido, serie.metros);
    });
  });

  group('S4: el orden es el orden en que se nada', () {
    test('la técnica va primero, que es lo que la hace transferencia', () {
      final serie = laTransferencia();

      expect(serie.tramos.first.esTecnica, isTrue);
      expect(serie.tramos.last.esNormal, isTrue);
    });
  });

  group('el desglose por zona', () {
    test('sin tramos devuelve una entrada: lo de siempre', () {
      final serie = Serie(repeticiones: 8, distancia: 50, zona: Zona.a1);
      final reparto = serie.repartoPorZona;

      expect(reparto, hasLength(1));
      expect(reparto.single.zona, Zona.a1);
      expect(reparto.single.metros, 400);
      expect(reparto.single.metrosTecnicos, 0);
    });

    test('sin tramos y con ejercicio, los metros son técnicos', () {
      final serie = Serie(
        repeticiones: 8,
        distancia: 50,
        zona: Zona.a1,
        ejercicio: rozar,
      );

      expect(serie.repartoPorZona.single.metrosTecnicos, 400);
    });

    test('4x50 (25A3 + 25A1) son 100 de A3 y 100 de A1, no 200 de una', () {
      // La cuenta a mano: cuatro repeticiones, 25 m de cada zona en cada una.
      final reparto = elFinalFuerte().repartoPorZona;

      expect(reparto, hasLength(2));
      expect(reparto.first.zona, Zona.a3);
      expect(reparto.first.metros, 100);
      expect(reparto.last.zona, Zona.a1);
      expect(reparto.last.metros, 100);
    });

    test(
      '6x50 L (25 ROZAR SUPERFICIE + 25N) son 150 técnicos y 150 de nado',
      () {
        final reparto = laTransferencia().repartoPorZona;

        expect(reparto.first.metrosTecnicos, 150);
        expect(reparto.last.metrosTecnicos, 0);
        expect(reparto.map((a) => a.metros).fold(0, (a, b) => a + b), 300);
      },
    );

    test('un tramo sin zona propia cae en la zona de la serie', () {
      final serie = Serie(
        repeticiones: 4,
        distancia: 50,
        zona: Zona.a2,
        tramos: [
          Tramo(distancia: 25, ejercicio: rozar),
          Tramo(distancia: 25, zona: Zona.a3),
        ],
      );
      final reparto = serie.repartoPorZona;

      expect(reparto.first.zona, Zona.a2, reason: 'hereda la de la serie');
      expect(reparto.last.zona, Zona.a3);
    });

    test('y si la serie tampoco tiene zona, el tramo se queda sin ella', () {
      // No se reparte por suposición: `metrosSinZona` los delata.
      final serie = Serie(
        distancia: 50,
        tramos: [
          Tramo(distancia: 25),
          Tramo(distancia: 25, zona: Zona.a1),
        ],
      );

      expect(serie.repartoPorZona.first.zona, isNull);
    });
  });

  group('esTecnica sigue siendo una etiqueta útil', () {
    test('una compuesta con un tramo técnico cuenta como técnica', () {
      // La pantalla lo usa como etiqueta. El porcentaje no sale de aquí.
      expect(laTransferencia().esTecnica, isTrue);
    });

    test('una compuesta de puro nado, no', () {
      expect(elFinalFuerte().esTecnica, isFalse);
    });
  });

  group('copiarCon arrastra los tramos', () {
    test('y los sigue validando', () {
      final serie = elFinalFuerte();

      expect(serie.copiarCon(repeticiones: 8).tramos, hasLength(2));
      expect(serie.copiarCon(repeticiones: 8).metros, 400);

      // Cambiar la distancia sin cambiar los tramos rompe S1, y se rechaza.
      expect(
        () => serie.copiarCon(distancia: 100),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('la forma simple no cambió en nada', () {
    test('una serie sin tramos es exactamente lo que era', () {
      final serie = Serie(
        repeticiones: 8,
        distancia: 50,
        zona: Zona.a1,
        estilo: Estilo.libre,
      );

      expect(serie.tramos, isEmpty);
      expect(serie.esCompuesta, isFalse);
      expect(serie.metros, 400);
      expect(serie.esTecnica, isFalse);
    });
  });
}
