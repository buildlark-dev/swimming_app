/// Las semanas que ningún lapso ofrecido explica (T031, 017, FR-010).
///
/// La pantalla ofrece 8, 12, 14, 16, 20 o 24 semanas, o elegir el día. Cuando
/// él elige un día que no cae en ninguno de esos cupos —once semanas, por
/// ejemplo—, los bloques tienen que sumar once exactas y alguien tiene que
/// quedarse con la diferencia. **Él decidió que acumulación** (2026-12-14).
///
/// **Esto ya era así, y la prueba lo sabe.** `esqueleto_propuesto_test.dart`
/// tiene «Acumulación se queda con lo que sobre», pero lo mide a catorce
/// semanas, que **sí** es uno de los cupos. Repetir ese caso aquí sería una
/// segunda fuente del mismo hecho. Lo que no estaba cubierto es el lapso
/// intermedio, que es justo el caso del que habla FR-010.
///
/// Su control (T032) manda el resto a transformación: tiene que caerse esta y
/// **solo** esta. Si cae alguna más, este candado mide algo más ancho de lo
/// que dice y hay que estrecharlo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

void main() {
  final hoy = DateTime(2026, 11, 4);

  EsqueletoPropuesto aLasSemanas(int semanas) => esqueletoParaMacrociclo(
    fechaDeCompetencia: hoy.add(Duration(days: semanas * 7)),
    hoy: hoy,
    categoria: Categoria.competitivo,
  );

  int diasDe(BloqueConfirmado bloque) =>
      bloque.hasta.difference(bloque.desde).inDays + 1;

  group('T031 — once semanas: ningún cupo ofrecido las explica', () {
    test('los bloques suman las once exactas, sin sobrar ni faltar', () {
      final bloques = aLasSemanas(11).bloques;
      final total = bloques.fold(0, (suma, b) => suma + diasDe(b));

      // Hoy y la víspera incluidas: el día de competir no se entrena.
      expect(total, 11 * 7, reason: 'el esqueleto no llega a la competencia');
    });

    test('realización y transformación conservan su tope', () {
      final bloques = aLasSemanas(11).bloques;
      final porFase = {for (final b in bloques) b.fase: diasDe(b)};

      // Lo que la sección 12 cita no se toca: lo pegado a la competencia es lo
      // más específico y es lo último que debe ceder.
      expect(porFase[FaseAtr.realizacion], 14);
      expect(porFase[FaseAtr.transformacion], 28);
    });

    test('y acumulación carga con la diferencia', () {
      final bloques = aLasSemanas(11).bloques;
      final porFase = {for (final b in bloques) b.fase: diasDe(b)};

      expect(
        porFase[FaseAtr.acumulacion],
        11 * 7 - 14 - 28,
        reason: 'el resto se fue a otro bloque: no es lo que él decidió',
      );
    });

    test('también a trece, que tampoco es un cupo', () {
      // Un segundo lapso intermedio: una regla que solo valiera para once
      // sería una coincidencia con el número elegido.
      final bloques = aLasSemanas(13).bloques;
      final porFase = {for (final b in bloques) b.fase: diasDe(b)};

      expect(porFase[FaseAtr.realizacion], 14);
      expect(porFase[FaseAtr.transformacion], 28);
      expect(porFase[FaseAtr.acumulacion], 13 * 7 - 14 - 28);
    });

    test('y la razón del bloque lo dice en palabras', () {
      // No basta con que la aritmética sea la suya: tiene que poder leerlo sin
      // contar días. Es lo que FR-010 pide decir en pantalla.
      final acumulacion = aLasSemanas(11).bloques.firstWhere(
        (b) => b.fase == FaseAtr.acumulacion,
      );

      expect(acumulacion.porQue, contains('se queda con lo que no es'));
    });
  });
}
