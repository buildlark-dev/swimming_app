/// Los tramos se leen, se escriben y vuelven iguales.
///
/// Las filas de aquí son el contrato
/// `specs/015-composite-repetition/contracts/notacion-tramos.md`, y cada una
/// salió de una línea que el entrenador escribe de verdad: sus tres del
/// 2026-12-09 y las de su corpus.
///
/// **Lo que la app hacía antes, medido el 2026-12-09**, es lo que estas pruebas
/// impiden que vuelva:
///
/// | Él escribía | La app guardaba |
/// |---|---|
/// | `6x50 L (25 ROZAR SUPERFICIE + 25N)` | `6×50 Nado Libre`, sin ejercicio y sin aviso |
/// | `4x50 (25A3 + 25A1)` | A3 para los 200 m |
/// | `4x50 (35N + 15A3)` | A3 para los 200 m — 140 m de nado suave contados como umbral |
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import 'ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final analizador = Analizador(biblioteca: biblioteca);
  const renderizador = Renderizador();

  group('lee sus tres líneas del 2026-12-09', () {
    test('6x50 L (25 ROZAR SUPERFICIE + 25N): la transferencia', () {
      final serie = analizador
          .analizar('6x50 L (25 ROZAR SUPERFICIE + 25N)')
          .series
          .single;

      expect(serie.repeticiones, 6);
      expect(serie.distancia, 50);
      expect(serie.estilo, Estilo.libre);
      expect(serie.tramos, hasLength(2));

      // El ejercicio va primero, que es lo que la hace transferencia.
      expect(serie.tramos.first.distancia, 25);
      expect(serie.tramos.first.ejercicio?.nombreBase, 'ROZAR SUPERFICIE');
      expect(serie.tramos.last.distancia, 25);
      expect(serie.tramos.last.esNormal, isTrue);
      expect(serie.tramos.last.ejercicio, isNull);
    });

    test('4x50 (25A3 + 25A1): el final fuerte', () {
      final serie = analizador.analizar('4x50 (25A3 + 25A1)').series.single;

      expect(serie.tramos.map((t) => t.zona), [Zona.a3, Zona.a1]);
      expect(serie.tramos.map((t) => t.distancia), [25, 25]);
    });

    test('4x50 (35N + 15A3): el reparto es en metros, no en mitades', () {
      final serie = analizador.analizar('4x50 (35N + 15A3)').series.single;

      expect(serie.tramos.first.distancia, 35);
      expect(serie.tramos.first.esNormal, isTrue);
      expect(serie.tramos.last.distancia, 15);
      expect(serie.tramos.last.zona, Zona.a3);
    });
  });

  group('lee las de su corpus, que son las que corrigieron el modelo', () {
    test('400 AL (75 Estilo − 25 UW): el patrón cabe cuatro veces', () {
      // 400 = 4×100. Exigir que los tramos sumaran la distancia habría
      // rechazado esta línea suya.
      final serie = analizador
          .analizar('400 AL (75 Estilo − 25 UW)')
          .series
          .single;

      expect(serie.distancia, 400);
      expect(serie.tramos, hasLength(2));
      expect(serie.ciclosPorRepeticion, 4);
      expect(serie.implementos, contains(Implemento.aletas));

      // «Estilo» es su CI, y no estaba en el glosario.
      expect(serie.tramos.first.estilo, Estilo.combinado);
      expect(serie.tramos.last.modificadores, [Modificador.subacuatico]);
    });

    test('400 AL (75 Estilo − 25 UW): y los metros salen 300 y 100', () {
      final serie = analizador
          .analizar('400 AL (75 Estilo − 25 UW)')
          .series
          .single;
      final reparto = serie.repartoPorZona;

      expect(reparto.first.metros, 300);
      expect(reparto.last.metros, 100);
      expect(serie.metros, 400);
    });

    test('200 AL (25m Pn E FLECHA + 75 N): la m es la unidad', () {
      // Sin eso, la `m` de «25m» se leía como Mariposa y el tramo volvía de
      // otro estilo.
      final serie = analizador
          .analizar('200 AL (25m Pn E FLECHA + 75 N)')
          .series
          .single;

      expect(serie.tramos, hasLength(2));
      expect(serie.tramos.first.distancia, 25);
      expect(serie.tramos.first.modificadores, contains(Modificador.patada));

      // Y el ejercicio se busca con el estilo del tramo: FLECHA existe en los
      // cuatro, y la `E` de al lado tiene la respuesta.
      expect(serie.tramos.first.ejercicio?.estilo, Estilo.espalda);
      expect(serie.ciclosPorRepeticion, 2);
    });

    test('8x50 (1L 1Estilo 1>4) NO es una lista de tramos', () {
      // Lleva tres números y no son metros: son largos de una rotación. Pedir
      // solo un número era demasiado laxo, y esta línea suya empezó a reportar
      // un ejercicio llamado «L Estilo >».
      final resultado = analizador.analizar('8x50 (1L 1Estilo 1>4)');

      expect(resultado.series.single.tramos, isEmpty);
      expect(resultado.pendientes, isEmpty);
    });
  });

  group('lo que ya se leía sigue leyéndose igual', () {
    test('200 N (A1): un paréntesis con una zona dentro sigue siendo zona', () {
      final serie = analizador.analizar('200 N (A1)').series.single;

      expect(serie.zona, Zona.a1);
      expect(serie.tramos, isEmpty);
    });

    test('6x50 L (A2) tampoco cambió', () {
      final serie = analizador.analizar('6x50 L (A2)').series.single;

      expect(serie.zona, Zona.a2);
      expect(serie.estilo, Estilo.libre);
      expect(serie.tramos, isEmpty);
    });

    test('4x50 (50N): un tramo único es la forma simple', () {
      final resultado = analizador.analizar('4x50 (50N)');

      expect(resultado.series.single.tramos, isEmpty);
      expect(resultado.pendientes, isEmpty);
    });
  });

  group('y lo que no se puede leer se reporta, no se traga', () {
    test('4x50 (25A3 + 20A1): 45 no cabe en 50', () {
      final resultado = analizador.analizar('4x50 (25A3 + 20A1)');

      expect(resultado.series.single.tramos, isEmpty);
      expect(resultado.pendientes, hasLength(1));
      expect(resultado.pendientes.single.detalle, contains('45'));
      expect(resultado.pendientes.single.detalle, contains('50'));
    });

    test('un paréntesis sin cerrar se reporta', () {
      final resultado = analizador.analizar('4x50 (25A3 + ');

      expect(resultado.pendientes, isNotEmpty);
      expect(resultado.pendientes.first.detalle, contains('falta cerrar'));
    });

    test('y no deja que su contenido se cuele como zona de la serie', () {
      // Una línea mal escrita no puede acabar cambiando el plan en silencio.
      final resultado = analizador.analizar('4x50 (25A3 + ');

      expect(resultado.series.single.zona, isNull);
    });

    test('un ejercicio fuera de la Biblioteca, EN MAYÚSCULAS', () {
      final resultado = analizador.analizar('4x50 (25 NO EXISTE + 25N)');

      expect(resultado.pendientes, isNotEmpty);
      expect(resultado.series.single.tramos, isEmpty);
    });

    test('y en minúsculas también, que es lo que antes se perdía', () {
      // **Este es el defecto que el analizador de tramos no heredó.** La
      // comprobación de palabras sospechosas de la 002 solo miraba tokens
      // enteramente en mayúsculas, así que `Rozando superficie` desaparecía
      // sin aviso y `ROZANDO SUPERFICIE` sí se reportaba.
      //
      // El ejemplo pasó a `Rozandu` en la feature 018: `Rozando superficie`
      // ya resuelve, porque esa feature lo declaró sinónimo de
      // `ROZAR SUPERFICIE`. Lo que esta prueba quería decir sigue intacto, y
      // ahora lo dice con un ejemplo que de verdad no se entiende.
      final resultado = analizador.analizar(
        '4x50 (25 Rozandu superficie + 25N)',
      );

      expect(
        resultado.pendientes,
        isNotEmpty,
        reason: 'en minúsculas se perdía sin avisar',
      );
    });

    test('un implemento dentro de un tramo se reporta, y dice por qué', () {
      // No es que `AL` no exista: es que un tramo todavía no lo lleva. Decir
      // que no está en la Biblioteca sería mentir sobre su notación.
      final resultado = analizador.analizar('4x50 (25 AL + 25N)');

      expect(resultado.pendientes, isNotEmpty);
      expect(resultado.pendientes.first.detalle, contains('implementos'));
    });
  });

  group('el viaje redondo: leer, escribir y leer devuelve lo mismo', () {
    for (final linea in [
      '6x50 L (25 ROZAR SUPERFICIE + 25N)',
      '4x50 (25A3 + 25A1)',
      '4x50 (35N + 15A3)',
      '4x100 (25A3 + 25A1 + 50N)',
      '400 AL (75 Estilo − 25 UW)',
      '200 AL (25m Pn E FLECHA + 75 N)',
      '200 N (A1)',
      '6x50 L (A2)',
    ]) {
      test('«$linea»', () {
        final primera = analizador.analizar(linea).series.single;
        final escrita = renderizador.serie(primera);
        final segunda = analizador.analizar(escrita).series.single;

        expect(segunda.repeticiones, primera.repeticiones);
        expect(segunda.distancia, primera.distancia);
        expect(segunda.tramos, primera.tramos);
        expect(segunda.ciclosPorRepeticion, primera.ciclosPorRepeticion);
        expect(
          renderizador.serie(segunda),
          escrita,
          reason: 'escribir dos veces tiene que dar lo mismo',
        );
      });
    }
  });

  group('cómo se escribe', () {
    test('un tramo escrito N se escribe N, no la zona a la que resolvió', () {
      // Eso es lo que hace que el viaje redondo devuelva SU línea y no la
      // nuestra.
      final serie = analizador.analizar('4x50 (35N + 15A3)').series.single;
      final conZona = serie.copiarCon(
        tramos: [
          serie.tramos.first.copiarCon(zona: Zona.a1),
          serie.tramos.last,
        ],
      );

      expect(renderizador.serie(conZona), contains('35N'));
      expect(renderizador.serie(conZona), isNot(contains('35A1')));
    });

    test('una compuesta no escribe además la zona de la serie', () {
      // Sus metros ya llevan la zona dentro de cada tramo; escribir las dos
      // cosas diría dos cifras distintas sobre los mismos metros.
      final serie = analizador
          .analizar('4x50 (25A3 + 25A1)')
          .series
          .single
          .copiarCon(zona: Zona.a2);

      final escrita = renderizador.serie(serie);

      expect(escrita, '4×50 (25A3 + 25A1)');
      expect(escrita, isNot(contains('(A2)')));
    });

    test('una serie sin tramos se escribe exactamente como antes', () {
      expect(
        renderizador.serie(
          analizador.analizar('8x50 L (A1) / 1\'30"').series.single,
        ),
        '8×50 Nado Libre (A1) / 1\'30"',
      );
    });
  });
}
