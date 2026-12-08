/// Las tres progresiones: acumular, sostener, afinar.
///
/// **T038 y T039.** La regla no está en la metodología escrita —que tiene los
/// envolventes, el reparto técnico, el taper y las duraciones de Issurin, y ahí
/// se acaba—. Se leyó del `Macrociclo - Precompetitivo Agosto.xlsx`, donde
/// llevaba catorce semanas aplicada sin estar escrita, se le enseñó, y la dictó
/// el 2026-12-07.
///
/// | Fase | Volumen | Techo |
/// |---|---|---|
/// | Acumulación | sube, con una semana que recorta | sube |
/// | Transformación | se mantiene | se mantiene |
/// | Realización | baja (el taper) | se mantiene |
///
/// **Lo que parece un fallo y no lo es**: la semana que recorta en Acumulación
/// es la más dura del mesociclo, no la más blanda. Baja un 5% de volumen y es
/// la única que llega a A3.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/progresion_del_mesociclo.dart';

void main() {
  group('cada fase tiene la suya, y son tres reglas y no una', () {
    test('acumular, sostener, afinar', () {
      expect(
        progresionDe(FaseAtr.acumulacion).volumen,
        ComoSeMueveElVolumen.sube,
      );
      expect(
        progresionDe(FaseAtr.transformacion).volumen,
        ComoSeMueveElVolumen.seMantiene,
      );
      expect(
        progresionDe(FaseAtr.realizacion).volumen,
        ComoSeMueveElVolumen.baja,
      );
    });

    test('y el techo solo sube en Acumulación', () {
      expect(progresionDe(FaseAtr.acumulacion).elTechoSube, isTrue);
      expect(progresionDe(FaseAtr.transformacion).elTechoSube, isFalse);
      expect(progresionDe(FaseAtr.realizacion).elTechoSube, isFalse);
    });

    test('solo el taper puede bajar del rango de la categoría', () {
      // Sección 250 de la metodología, con esas palabras: el descenso es
      // deliberado y progresivo, y solo en Realización.
      expect(progresionDe(FaseAtr.realizacion).admiteBajarDelRango, isTrue);
      expect(progresionDe(FaseAtr.acumulacion).admiteBajarDelRango, isFalse);
      expect(progresionDe(FaseAtr.transformacion).admiteBajarDelRango, isFalse);
    });
  });

  group('Acumulación: tres arriba y la cuarta recorta', () {
    final acumulacion = progresionDe(FaseAtr.acumulacion);

    test('sube, sube, y la cuarta baja', () {
      final f = [for (var s = 1; s <= 4; s++) acumulacion.factorDeVolumen(s)];

      expect(f[1], greaterThan(f[0]), reason: 'la segunda no sube');
      expect(f[2], greaterThan(f[1]), reason: 'la tercera no sube');
      expect(f[3], lessThan(f[2]), reason: 'la cuarta no recorta');
    });

    test('la caída es un periodo, no «la última semana»', () {
      // Su Transformación de agosto corre cinco semanas y la quinta vuelve a
      // subir: 2100 · 2200 · 2200 · 2000 · 2200. La caída cae en la cuarta,
      // no al final.
      final f = [for (var s = 1; s <= 6; s++) acumulacion.factorDeVolumen(s)];

      expect(f[3], lessThan(f[2]), reason: 'la cuarta recorta');
      expect(f[4], greaterThan(f[3]), reason: 'la quinta vuelve a subir');
      expect(f[5], greaterThan(f[4]), reason: 'la sexta sigue subiendo');
    });

    test('el escalón es del 5% de la semana anterior, y es compuesto', () {
      // Lo compuesto es lo que hace que 1900 · 2000 · 2100 salgan como sus
      // números salen.
      expect(acumulacion.escalon, 5);
      expect(acumulacion.factorDeVolumen(1), 1);
      expect(acumulacion.factorDeVolumen(2), closeTo(1.05, 0.0001));
      expect(acumulacion.factorDeVolumen(3), closeTo(1.1025, 0.0001));
    });
  });

  group('Transformación: no se mueve', () {
    test('las seis semanas valen lo mismo', () {
      final transformacion = progresionDe(FaseAtr.transformacion);

      for (var s = 1; s <= 6; s++) {
        expect(
          transformacion.factorDeVolumen(s),
          1,
          reason: 'la semana $s se movió',
        );
      }
    });
  });

  group('Realización: baja y no rebota', () {
    test('cada semana por debajo de la anterior', () {
      final realizacion = progresionDe(FaseAtr.realizacion);

      var anterior = realizacion.factorDeVolumen(1);
      for (var s = 2; s <= 6; s++) {
        final actual = realizacion.factorDeVolumen(s);
        expect(
          actual,
          lessThan(anterior),
          reason: 'la semana $s no baja: el taper no tiene recortes ni rebotes',
        );
        anterior = actual;
      }
    });

    test('EL CONTROL: y Acumulación sí rebota', () {
      // Sin esto, lo de arriba pasaría con una función que bajara siempre, en
      // todas las fases.
      final acumulacion = progresionDe(FaseAtr.acumulacion);

      expect(
        acumulacion.factorDeVolumen(5),
        greaterThan(acumulacion.factorDeVolumen(4)),
      );
    });
  });
}
