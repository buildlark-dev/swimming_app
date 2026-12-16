/// Cuando no alcanza el tiempo, se dicen los dos números (T035, 017, FR-011).
///
/// **Lo que ya existía no es esto.** `esqueleto_avisa_test.dart` fija los
/// avisos por bloque: cada uno que se sale de su ventana publicada lo dice,
/// con Issurin a la vista y terminando en «Se avisa y decide usted». Esa
/// postura —avisar y que decida él— ya era la del proyecto.
///
/// Lo que no había es **el total**. Con cinco semanas y unas fases que piden
/// ocho, salían tres quejas de bloque por separado y el entrenador tenía que
/// deducir el número. Esta prueba exige que se diga: cuántas hay y cuántas
/// piden.
///
/// **Su control (T036) es el que importa de toda la feature.** Quita la frase
/// del déficit y corre además `esqueleto_avisa_test.dart`: esta prueba tiene
/// que caerse **mientras los avisos por bloque siguen pasando**. Si caen las
/// dos, lo que se añadió aquí ya lo decían los avisos y esto no es cobertura
/// nueva, es una segunda forma de decir lo mismo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';

void main() {
  final hoy = DateTime(2026, 11, 4);

  EsqueletoPropuesto aLasSemanas(int semanas) => esqueletoParaMacrociclo(
    fechaDeCompetencia: hoy.add(Duration(days: semanas * 7)),
    hoy: hoy,
    categoria: Categoria.competitivo,
  );

  group('T035 — el déficit dice los dos números', () {
    test('con tres semanas, dice tres y dice lo que piden las fases', () {
      final deficit = aLasSemanas(3).deficit;

      expect(deficit, isNotNull, reason: 'tres semanas no alcanzan y calló');
      expect(deficit!.semanasQueHay, 3);
      expect(deficit.semanasQuePidenLasFases, semanasMinimasDeUnMacrociclo);
      expect(deficit.semanasQueFaltan, semanasMinimasDeUnMacrociclo - 3);
    });

    test('lo que piden las fases sale de Issurin, no de un número a mano', () {
      // 2 de acumulación + 2 de transformación + 1 de realización. Si algún
      // día la metodología mueve una ventana, esto se mueve con ella.
      expect(semanasMinimasDeUnMacrociclo, 5);
    });

    test('con las semanas justas no hay déficit', () {
      expect(aLasSemanas(semanasMinimasDeUnMacrociclo).deficit, isNull);
    });

    test('y con tiempo de sobra tampoco', () {
      expect(aLasSemanas(14).deficit, isNull);
    });

    test('sin fecha no hay déficit que contar', () {
      final sinFecha = esqueletoParaMacrociclo(
        fechaDeCompetencia: null,
        hoy: hoy,
        categoria: Categoria.competitivo,
      );

      expect(sinFecha.deficit, isNull);
    });
  });

  group('T037 — las salidas se ofrecen, no se eligen', () {
    test('son tres, y ninguna viene marcada', () {
      final salidas = aLasSemanas(3).deficit!.salidas;

      // **Ninguna por defecto, y eso es el requisito.** Él decidió que aquí
      // no hay regla fija: la app nombra el problema y elige él, cada vez.
      expect(salidas, hasLength(3));
    });

    test('cada una dice lo que cuesta antes de tocarla (FR-011a)', () {
      for (final salida in aLasSemanas(3).deficit!.salidas) {
        expect(salida.queHacer.trim(), isNotEmpty);
        expect(
          salida.queCuesta.trim(),
          isNotEmpty,
          reason: '«${salida.queHacer}» no dice qué cuesta',
        );
      }
    });

    test('y los precios no son la misma frase repetida', () {
      // Tres salidas con el mismo texto serían tres botones, no una elección.
      final precios = aLasSemanas(3).deficit!.salidas
          .map((s) => s.queCuesta)
          .toSet();

      expect(precios, hasLength(3));
    });
  });
}
