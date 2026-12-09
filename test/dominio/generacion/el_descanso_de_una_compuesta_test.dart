/// Una repetición compuesta descansa una vez, y de lo más duro que lleva.
///
/// **Un descanso por repetición, no por tramo** (FR-016). La transferencia
/// funciona porque no hay pausa entre las dos mitades: meterle un descanso en
/// medio la convertiría en dos series, que es exactamente lo que esta feature
/// existe para no hacer.
///
/// Y la zona que manda es la **más dura**. En `4x50 (25A3 + 25A1)` se descansa
/// de los 25 de A3; descansar lo del A1 dejaría a la nadadora entrando al
/// siguiente 50 sin recuperarse de lo de verdad.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/generacion/descansos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final analizador = Analizador(biblioteca: cargarBibliotecaReal());

  group('la zona que manda es la más dura del patrón', () {
    test('4x50 (25A3 + 25A1) descansa lo de A3', () {
      final serie = analizador.analizar('4x50 (25A3 + 25A1)').series.single;

      expect(descansoSugeridoDe(serie), descansoSugeridoPorZona[Zona.a3]);
    });

    test('y da igual el orden en que los escriba', () {
      final alReves = analizador.analizar('4x50 (25A1 + 25A3)').series.single;

      expect(descansoSugeridoDe(alReves), descansoSugeridoPorZona[Zona.a3]);
    });

    test('4x50 (35N + 15A3): el N suave no baja el descanso', () {
      final serie = Serie(
        repeticiones: 4,
        distancia: 50,
        tramos: [
          Tramo(distancia: 35, esNormal: true, zona: Zona.a1),
          Tramo(distancia: 15, zona: Zona.a3),
        ],
      );

      expect(descansoSugeridoDe(serie), descansoSugeridoPorZona[Zona.a3]);
    });

    test('EL CONTROL: tomar la primera zona daría el descanso suave', () {
      // Si alguien cambiara «la más dura» por «la primera», esto lo caza.
      final serie = analizador.analizar('4x50 (25A1 + 25A3)').series.single;

      expect(
        descansoSugeridoDe(serie),
        isNot(descansoSugeridoPorZona[Zona.a1]),
        reason: 'el primer tramo es A1 y el descanso no puede ser el de A1',
      );
    });
  });

  group('lo que no cambió', () {
    test('una serie simple descansa de su zona, como siempre', () {
      final serie = analizador.analizar('8x50 L (A2)').series.single;

      expect(descansoSugeridoDe(serie), descansoSugeridoPorZona[Zona.a2]);
    });

    test('con tiempo de salida no se sugiere descanso, ni en compuestas', () {
      // Iría dentro del tiempo de salida y se contaría dos veces.
      final serie = analizador
          .analizar('4x50 (25A3 + 25A1) / 1\'30"')
          .series
          .single;

      expect(serie.tramos, hasLength(2));
      expect(descansoSugeridoDe(serie), isNull);
    });

    test('una compuesta sin ninguna zona no sugiere nada', () {
      // Sin intensidad no hay de qué depender, y adivinarla sería inventar.
      final serie = Serie(
        repeticiones: 4,
        distancia: 50,
        tramos: [Tramo(distancia: 25), Tramo(distancia: 25, esNormal: true)],
      );

      expect(descansoSugeridoDe(serie), isNull);
    });
  });
}
