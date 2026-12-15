/// **Una flexión suya encuentra su ejercicio, y lo que se guarda es el de la
/// Biblioteca.**
///
/// Hallazgo 6 de la tanda de correcciones. Escribía `25 Rozando superficie` y
/// la Biblioteca tiene `ROZAR SUPERFICIE`; la normalización solo arregla
/// mayúsculas y espacios, así que el tramo no resolvía.
///
/// Las dos mitades de este archivo son distintas y las dos hacen falta:
///
/// - que el sinónimo **resuelva**, que es la comodidad;
/// - que lo guardado sea el `nombreBase` de la Biblioteca y no lo que él
///   escribió, que es el FR-004 de la feature 002 y no es negociable. Si se
///   guardara su flexión, la Biblioteca dejaría de ser la fuente del nombre y
///   dos planes del mismo ejercicio no se podrían contar juntos.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/sinonimos.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  group('T037 — un sinónimo declarado resuelve', () {
    test('«Rozando superficie» encuentra ROZAR SUPERFICIE', () {
      final resultado = biblioteca.buscar('Rozando superficie');

      expect(resultado, isA<EjercicioEncontrado>());
      expect(
        (resultado as EjercicioEncontrado).ejercicio.nombreBase,
        'ROZAR SUPERFICIE',
        reason:
            'lo que se guarda es el nombre de la Biblioteca, no lo que él '
            'escribió (FR-004 de la 002)',
      );
    });

    test('da igual cómo lo escriba de mayúsculas', () {
      for (final comoLoEscribe in [
        'Rozando superficie',
        'ROZANDO SUPERFICIE',
        'rozando superficie',
        '  Rozando   Superficie  ',
      ]) {
        final resultado = biblioteca.buscar(comoLoEscribe);
        expect(
          resultado,
          isA<EjercicioEncontrado>(),
          reason: 'con «$comoLoEscribe»',
        );
      }
    });

    test('y el analizador lo reconoce como nombre conocido', () {
      // `conoceNombreBase` es lo que el analizador usa para distinguir «esto
      // parece un ejercicio mal escrito» de «esto no es un ejercicio». Si el
      // sinónimo resolviera en `buscar` pero no aquí, el analizador seguiría
      // reportándolo como fuera de la Biblioteca.
      expect(biblioteca.conoceNombreBase('Rozando superficie'), isTrue);
    });

    test('EL CONTROL: un nombre que no es sinónimo ni existe, no resuelve', () {
      // Sin esto, una tabla que devolviera cualquier cosa pasaría lo de
      // arriba. La regla de no invención sigue en pie: lo que no está, no está.
      expect(
        biblioteca.buscar('Rozandu superficie'),
        isA<EjercicioNoEncontrado>(),
      );
      expect(biblioteca.conoceNombreBase('Rozandu superficie'), isFalse);
    });

    test('y un nombre exacto de la Biblioteca no cambia de significado', () {
      // T044: la tabla se consulta **después** de que el nombre exacto falle,
      // nunca en su lugar. Al revés, añadir un sinónimo podría mover el
      // significado de un nombre que ya existía.
      final resultado = biblioteca.buscar('ROZAR SUPERFICIE');

      expect(resultado, isA<EjercicioEncontrado>());
      expect(
        (resultado as EjercicioEncontrado).ejercicio.nombreBase,
        'ROZAR SUPERFICIE',
      );
    });
  });

  group('T038 — un sinónimo que no resuelve es una mentira en los datos', () {
    test('todos los declarados apuntan a un ejercicio que existe', () {
      // **Esta es la prueba de carga del hallazgo.** Un sinónimo cuyo destino
      // no existe hace que el analizador diga «no está en la Biblioteca» de
      // algo que sí está, y eso es peor que no tener el sinónimo: el aviso
      // miente y nadie sabe por qué.
      for (final entrada in sinonimosDeEjercicios.entries) {
        expect(
          biblioteca.conoceNombreBase(entrada.value),
          isTrue,
          reason:
              'el sinónimo «${entrada.key}» apunta a «${entrada.value}», que '
              'no está en assets/biblioteca/ejercicios.json',
        );
      }
    });

    test('y la tabla no está vacía, o esto no mediría nada', () {
      expect(sinonimosDeEjercicios, isNotEmpty);
    });

    test('ninguna clave es ya un nombre de la Biblioteca', () {
      // Un sinónimo de algo que ya resuelve no se consultaría jamás —la tabla
      // va después— así que estaría ahí dando a entender que hace algo.
      for (final clave in sinonimosDeEjercicios.keys) {
        expect(
          biblioteca.conoceNombreBase(clave) &&
              sinonimoDe(clave) != clave.toUpperCase(),
          isTrue,
          reason:
              'ojo: «$clave» tiene que resolver por el sinónimo, no por ser ya '
              'un nombre base distinto',
        );
      }
    });
  });
}
