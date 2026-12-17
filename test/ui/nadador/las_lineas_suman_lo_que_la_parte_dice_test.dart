/// Las líneas de una parte suman lo que esa parte dice.
///
/// **Ésta es la prueba que justifica la feature 025, y tiene que fallar antes
/// de construir nada.** Es el hallazgo 2 de su recorrido del 2026-12-16, con
/// sus palabras: «la parte inicial dice: 250 m en total pero solo muestra 100 y
/// 2x25 y 3 ejercicios sueltos». Había sumado y le salía corto.
///
/// Medido el 2026-12-16, antes de tocar una línea de código:
///
/// | Parte | Declara | Sus líneas suman |
/// |---|---|---|
/// | Iniciación, inicial | 250 m | 150 m |
/// | Precompetitivo/Acumulación, inicial | 800 m | 500 m |
///
/// **La aritmética del dominio NO está rota**, y eso también se midió: los
/// metros de cada parte se derivan de `series.fold`, así que no pueden
/// discrepar de sus series. Lo que discrepa es el número que se pinta: una
/// línea que vale por tres series se queda con las repeticiones de la primera.
///
/// Si esta prueba pasa antes del arreglo, el defecto no está donde el plan dice
/// y hay que averiguar dónde antes de seguir (T003).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/ui/nadador/lineas_de_parte.dart';

import '../../dominio/notacion/ayuda_pruebas.dart';

void main() {
  for (final (nombre, categoria, fase) in casosQueGeneran) {
    test('$nombre: cada parte suma lo que declara', () {
      final sesion = sesionGenerada(categoria: categoria, fase: fase);

      // Primero que existe lo que vamos a mirar (la regla de la 017).
      expect(sesion.partes, isNotEmpty, reason: 'la sesión no tiene partes');

      for (final parte in sesion.partes) {
        final lineas = lineasDe(parte);
        expect(lineas, isNotEmpty, reason: '${parte.tipo.name} sin líneas');

        final loQueSePinta = lineas.fold(
          0,
          (suma, linea) => suma + linea.repeticiones * linea.distancia,
        );

        expect(
          loQueSePinta,
          parte.metros,
          reason:
              'La parte ${parte.tipo.name} declara ${parte.metros} m y sus '
              '${lineas.length} líneas dicen $loQueSePinta m. Quien la lea y '
              'la nade se queda corto por la diferencia.',
        );
      }
    });
  }
}
