/// Los tramos sobreviven al viaje a Firestore y de vuelta.
///
/// Y, sobre todo, **lo guardado antes de esta feature se lee igual**. La clave
/// `tramos` es aditiva: si no está, la serie no tiene tramos, que es
/// exactamente lo que son todos los planes guardados antes del 2026-12-09. Así
/// nada hay que reescribir, y el mes de demostración sigue cumpliendo lo que la
/// 013 le prometió a la nadadora: que no cambia solo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';

import '../dominio/notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final analizador = Analizador(biblioteca: biblioteca);
  const renderizador = Renderizador();

  group('una compuesta va y vuelve entera', () {
    for (final linea in [
      '6x50 L (25 ROZAR SUPERFICIE + 25N)',
      '4x50 (25A3 + 25A1)',
      '4x50 (35N + 15A3)',
      '400 AL (75 Estilo − 25 UW)',
      '200 AL (25m Pn E FLECHA + 75 N)',
    ]) {
      test('«$linea»', () {
        final original = analizador.analizar(linea).series.single;
        final vuelta = serieDesdeJson(serieAJson(original), biblioteca);

        expect(vuelta.tramos, original.tramos);
        expect(vuelta.distancia, original.distancia);
        expect(vuelta.repeticiones, original.repeticiones);
        expect(vuelta.ciclosPorRepeticion, original.ciclosPorRepeticion);
        expect(renderizador.serie(vuelta), renderizador.serie(original));
      });
    }

    test('y cada campo del tramo llega, uno por uno', () {
      final original = analizador
          .analizar('200 AL (25m Pn E FLECHA + 75 N)')
          .series
          .single;
      final vuelta = serieDesdeJson(serieAJson(original), biblioteca);

      final tramo = vuelta.tramos.first;
      expect(tramo.distancia, 25);
      expect(tramo.modificadores, original.tramos.first.modificadores);
      expect(
        tramo.ejercicio?.nombreBase,
        original.tramos.first.ejercicio?.nombreBase,
      );
      expect(tramo.ejercicio?.estilo, original.tramos.first.ejercicio?.estilo);
      expect(vuelta.tramos.last.esNormal, isTrue);
    });
  });

  group('lo de antes se lee igual', () {
    test('una serie sin la clave tramos vuelve sin tramos', () {
      // Esto es literalmente un documento escrito antes del 2026-12-09.
      final comoAntes = <String, dynamic>{
        'repeticiones': 8,
        'distancia': 50,
        'implementos': <String>[],
        'modificadores': <String>[],
        'zona': 'A1',
        'origen': 'interpretado',
        'camposCorregidos': <String>[],
        'textoOriginal': '8x50 (A1)',
      };

      final serie = serieDesdeJson(comoAntes, biblioteca);

      expect(serie.tramos, isEmpty);
      expect(serie.metros, 400);
      expect(serie.ciclosPorRepeticion, 0);
      expect(renderizador.serie(serie), '8×50 (A1)');
    });

    test('y una serie simple no escribe la clave', () {
      // Si la escribiera vacía, cada plan ya guardado se marcaría como
      // cambiado la primera vez que se tocara.
      final serie = analizador.analizar('8x50 L (A1)').series.single;

      expect(serieAJson(serie).containsKey('tramos'), isFalse);
    });

    test('una compuesta sí la escribe', () {
      final serie = analizador.analizar('4x50 (25A3 + 25A1)').series.single;

      expect(serieAJson(serie)['tramos'], hasLength(2));
    });
  });
}
