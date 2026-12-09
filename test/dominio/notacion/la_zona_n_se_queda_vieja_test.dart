/// La ventana que la investigación dejó escrita en vez de suponer cerrada.
///
/// `N` significa nado completo en la zona más suave que lleva la parte. Y la
/// zona más suave es propiedad de **la parte**, no de la serie, así que la
/// decisión 4 de la investigación guardó la zona resuelta dentro del tramo: la
/// alternativa era que cada contador de la app cargara con el contexto de la
/// parte para una sola clase de tramo.
///
/// **El coste no se escondió, se escribió**: si se edita una parte de forma que
/// su zona más suave cambie, por un camino que no vuelva a analizar la parte,
/// la zona guardada se queda vieja. Esta prueba abre esa ventana a mano y
/// comprueba qué dice el dato guardado, para que el día que alguien la cierre
/// —o la rompa— se note.
///
/// Los dos caminos que la cierran también están aquí: el editor vuelve a
/// analizar el texto de la parte entera, así que teclear en cualquier sitio de
/// esa parte la arregla.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';

import 'ayuda_pruebas.dart';

void main() {
  final analizador = Analizador(biblioteca: cargarBibliotecaReal());

  /// Lo que hace el editor: analiza el texto y resuelve los `N` con la parte
  /// entera delante.
  Parte analizar(String texto) => Parte(
    tipo: TipoParte.central,
    textoOriginal: texto,
    series: conLaZonaDeLosN(analizador.analizar(texto).series),
  );

  group('la zona de un N guardado', () {
    test('se resuelve a la más suave de la parte al analizarla', () {
      final parte = analizar('4x100 A2\n4x50 (25 A3 + 25N)');
      final compuesta = parte.series.last;
      final elN = compuesta.tramos.last;

      expect(elN.esNormal, isTrue);
      expect(
        elN.zona,
        Zona.a2,
        reason: 'la más suave que lleva la parte es A2, no A1',
      );
    });

    test('la más suave la pone la parte, no la serie', () {
      // Misma línea, otra vecindad: el N cambia de zona porque la parte cambió.
      final conA1 = analizar('400 A1\n4x50 (25 A3 + 25N)');
      expect(
        conA1.series.last.tramos.last.zona,
        Zona.a1,
        reason: 'con un A1 al lado, el N es A1',
      );
    });

    test('**LA VENTANA**: montar la parte a mano sin reanalizarla deja la '
        'zona vieja, y el contador se la cree', () {
      // Se analiza con A2 al lado, así que el N se resuelve a A2.
      final original = analizar('4x100 A2\n4x50 (25 A3 + 25N)');
      final compuesta = original.series.last;
      expect(compuesta.tramos.last.zona, Zona.a2);

      // Y ahora se cambia la vecindad **sin volver a analizar**: se arma una
      // parte nueva con un A1 dentro, reusando la serie tal cual. Ese es el
      // camino que la decisión 4 nombró.
      final conLaZonaVieja = Parte(
        tipo: TipoParte.central,
        textoOriginal: '400 A1\n4x50 (25 A3 + 25N)',
        series: [
          Serie(repeticiones: 1, distancia: 400, zona: Zona.a1),
          compuesta,
        ],
      );

      final elN = conLaZonaVieja.series.last.tramos.last;
      expect(
        elN.zona,
        Zona.a2,
        reason:
            'la zona más suave de esta parte ya es A1, pero el tramo sigue '
            'diciendo A2: **la ventana está abierta y esto es su medida**',
      );

      // Y lo que importa de verdad: el contador usa la zona guardada, así que
      // esos 100 m se cuentan en A2 cuando deberían contarse en A1.
      final porZona = <Zona?, int>{};
      for (final serie in conLaZonaVieja.series) {
        for (final aporte in serie.repartoPorZona) {
          porZona[aporte.zona] = (porZona[aporte.zona] ?? 0) + aporte.metros;
        }
      }
      expect(
        porZona[Zona.a2],
        100,
        reason: '4×25 del tramo N, contados en la zona que se guardó',
      );
      expect(
        porZona[Zona.a1],
        400,
        reason: 'y el A1 real son solo los 400, no los 500',
      );
    });

    test('y volver a analizar la parte la cierra', () {
      // El camino del editor: se reanaliza el texto de la parte entera.
      final reanalizada = analizar('400 A1\n4x50 (25 A3 + 25N)');
      expect(
        reanalizada.series.last.tramos.last.zona,
        Zona.a1,
        reason: 'teclear en cualquier sitio de la parte arregla la zona',
      );
    });

    test('un N sin ninguna zona en la parte se queda sin resolver, y no '
        'se inventa una', () {
      final parte = analizar('4x50 (25 Mariposa + 25N)');
      final elN = parte.series.last.tramos.last;

      expect(elN.esNormal, isTrue);
      expect(
        elN.zona,
        isNull,
        reason: 'la zona la asigna el entrenador: no se puede suponer',
      );
      expect(parte.series.last.tramos.first.estilo, Estilo.mariposa);
    });
  });
}
