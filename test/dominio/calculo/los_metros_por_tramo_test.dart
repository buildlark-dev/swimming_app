/// Los metros se cuentan por tramo, y la cuenta se hace a mano aquí al lado.
///
/// **El defecto que esto cierra, medido el 2026-12-09**: `metrosPorZona` hacía
/// `acumulado[serie.zona] += serie.metros`, una zona para todos los metros de
/// la serie. Con eso, un `4x50 (35N + 15A3)` salía como 200 m de A3 — **140 m
/// de nado suave contados como umbral**. Una distribución de fase calculada así
/// sobreinforma volumen duro, y eso se nota en las piernas de la nadadora, no
/// en la pantalla. Es el principio VIII.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/calculo/agregacion_plan.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final analizador = Analizador(biblioteca: biblioteca);

  AgregacionPlan agregarDe(List<Serie> series) {
    return AgregacionPlan(
      Plan(
        id: "p-tramos",
        nombre: "Prueba de tramos",
        categoria: Categoria.precompetitivo,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: "100 Libre",
        faseAtr: FaseAtr.acumulacion,
        microciclos: const [
          Microciclo(id: "m1", nombre: "uno", orden: 1, objetivo: "prueba"),
        ],
        sesiones: [
          Sesion(
            fecha: DateTime(2026, 12, 9),
            microcicloId: 'mc-1',
            objetivoTecnico: 'prueba',
            objetivoFisiologico: 'prueba',
            partes: [Parte(tipo: TipoParte.central, series: series)],
          ),
        ],
      ),
    );
  }

  group('la cuenta a mano y la de la app coinciden, exactamente', () {
    test('4x50 (25A3 + 25A1) son 100 de A3 y 100 de A1', () {
      // A mano: cuatro repeticiones × 25 m de cada zona = 100 y 100.
      final serie = analizador.analizar('4x50 (25A3 + 25A1)').series.single;
      final porZona = agregarDe([serie]).metrosPorZona;

      expect(porZona[Zona.a3], 100);
      expect(porZona[Zona.a1], 100);
      expect(porZona.values.fold(0, (a, b) => a + b), 200);
    });

    test('4x50 (35N + 15A3) son 60 de A3, no 200', () {
      // Aquí vivía el error peligroso: 140 m contados como umbral.
      final serie = analizador.analizar('4x50 (35N + 15A3)').series.single;
      final porZona = agregarDe([serie]).metrosPorZona;

      expect(porZona[Zona.a3], 60);
      expect(
        porZona[Zona.a3],
        isNot(200),
        reason: 'esto es exactamente lo que la app hacía antes',
      );
    });

    test('y los 140 restantes quedan sin zona, no repartidos a dedo', () {
      // Repartirlos por suposición falsearía la distribución.
      // `metrosSinZona` los delata, que es para lo que está.
      final serie = analizador.analizar('4x50 (35N + 15A3)').series.single;

      expect(agregarDe([serie]).metrosSinZona, 140);
    });

    // **Él confirmó esta lectura el 2026-12-09**, revisando el PR: «el 400 se
    // lee así como lo dices, está bien». Importa dejarlo escrito porque era una
    // suposición mía sobre su notación y no una regla que él hubiera dado: los
    // tramos suman 100 y la repetición mide 400, así que el patrón se repite
    // cuatro veces en vez de dejar 300 m colgando. Si alguien vuelve a dudarlo,
    // la respuesta ya está dada y no hay que volver a preguntársela.
    test('400 AL (75 Estilo − 25 UW) son 300 y 100, con cuatro ciclos', () {
      final serie = analizador
          .analizar('400 AL (75 Estilo − 25 UW)')
          .series
          .single
          .copiarCon(zona: Zona.a1);

      expect(agregarDe([serie]).metrosPorZona[Zona.a1], 400);
      expect(serie.ciclosPorRepeticion, 4);
    });

    test('mezclando compuestas y simples, el total sigue cuadrando', () {
      final series = [
        analizador.analizar('4x50 (25A3 + 25A1)').series.single,
        analizador.analizar('8x50 L (A1)').series.single,
        analizador.analizar('200 N (A2)').series.single,
      ];
      final agregacion = agregarDe(series);

      // A mano: 100 A3 + 100 A1 + 400 A1 + 200 A2 = 800.
      expect(agregacion.metrosPorZona[Zona.a3], 100);
      expect(agregacion.metrosPorZona[Zona.a1], 500);
      expect(agregacion.metrosPorZona[Zona.a2], 200);
      expect(agregacion.metros, 800);
    });
  });

  group('el porcentaje técnico también va por tramo', () {
    test('6x50 L (25 ROZAR SUPERFICIE + 25N) son 150 técnicos de 300', () {
      final serie = analizador
          .analizar('6x50 L (25 ROZAR SUPERFICIE + 25N)')
          .series
          .single;
      final agregacion = agregarDe([serie]);

      expect(agregacion.metros, 300);
      expect(agregacion.plan.metrosTecnicos, 150);
      expect(agregacion.porcentajeTecnico, 50);
    });

    test('una compuesta de puro nado no aporta metros técnicos', () {
      final serie = analizador.analizar('4x50 (25A3 + 25A1)').series.single;

      expect(agregarDe([serie]).plan.metrosTecnicos, 0);
    });

    test('y una serie simple con ejercicio sigue contando entera', () {
      final serie = analizador
          .analizar('8x50 ROZAR SUPERFICIE (A1)')
          .series
          .single;

      expect(agregarDe([serie]).plan.metrosTecnicos, 400);
    });
  });

  group('EL CONTROL', () {
    test('contar por serie en vez de por tramo da la cifra vieja', () {
      // Esto reproduce a mano lo que hacía `metrosPorZona` antes del
      // 2026-12-09. Si esta prueba y la de arriba dieran lo mismo, la
      // agregación no estaría leyendo el desglose.
      final serie = analizador.analizar('4x50 (35N + 15A3)').series.single;

      final comoAntes = <Zona?, int>{};
      comoAntes[serie.zona] = serie.metros;

      final comoAhora = agregarDe([serie]).metrosPorZona;

      expect(
        comoAntes.values.first,
        200,
        reason: 'la cuenta vieja cargaba los 200 m a una sola zona',
      );
      expect(
        comoAhora[Zona.a3],
        isNot(comoAntes[Zona.a3] ?? 200),
        reason: 'si coincidieran, la agregación seguiría leyendo serie.zona',
      );
    });

    test('la suma del desglose es siempre los metros de la serie', () {
      // Si un día alguien multiplica mal por los ciclos, esto lo caza antes de
      // que un plan reporte más metros de los que se nadan.
      for (final linea in [
        '6x50 L (25 ROZAR SUPERFICIE + 25N)',
        '4x50 (25A3 + 25A1)',
        '4x50 (35N + 15A3)',
        '400 AL (75 Estilo − 25 UW)',
        '200 AL (25m Pn E FLECHA + 75 N)',
        '8x50 L (A1)',
      ]) {
        final serie = analizador.analizar(linea).series.single;

        expect(
          serie.repartoPorZona
              .map((aporte) => aporte.metros)
              .fold(0, (a, b) => a + b),
          serie.metros,
          reason: linea,
        );
      }
    });

    test('y los metros técnicos nunca pasan de los metros', () {
      final serie = Serie(
        repeticiones: 4,
        distancia: 100,
        estilo: Estilo.libre,
        tramos: [
          Tramo(distancia: 25, zona: Zona.a1),
          Tramo(distancia: 75, esNormal: true),
        ],
      );

      expect(
        serie.repartoPorZona
            .map((a) => a.metrosTecnicos)
            .fold(0, (a, b) => a + b),
        lessThanOrEqualTo(serie.metros),
      );
    });
  });
}
