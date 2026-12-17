/// Qué quiere decir una palabra, y qué pasa cuando nadie lo ha escrito.
///
/// **La prueba que importa es la del hueco honesto.** Una feature que solo
/// sirve después de que él escriba setenta definiciones no se puede entregar:
/// la 018 se quedó bloqueada así. Aquí se afirma que con el glosario vacío
/// preguntar ya sirve, y que lo que la app contesta entonces no es una
/// definición compuesta sino el término dicho por su nombre (FR-006, y la regla
/// R3 que la 002 ya escribió para el analizador).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/dominio/notacion/significado_de_un_termino.dart';

import 'ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  SignificadoDeTermino buscar(String termino, {Glosario? glosario}) =>
      significadoDe(
        termino,
        glosario: glosario ?? Glosario(),
        biblioteca: biblioteca,
      );

  group('con el glosario vacío, que es como se entrega', () {
    test('una intensidad ya viene contestada', () {
      // Medido en T016: las siete zonas traen nombre Y descripción, y eso es
      // un significado, no una etiqueta desplegada. Él no escribe ninguna.
      final r = buscar('A1');
      expect(r, isA<SignificadoEncontrado>());
      final e = r as SignificadoEncontrado;
      expect(e.familia, FamiliaDeTermino.intensidad);
      expect(e.queEs, contains('regenerativo'));
      expect(e.queEs, contains('Técnica y drills'));
    });

    test('las siete intensidades, sin que falte ninguna', () {
      for (final abreviatura in const [
        'A1',
        'A2',
        'A3',
        'AT',
        'Máx',
        'Velocidad',
        'Exp',
      ]) {
        expect(
          buscar(abreviatura),
          isA<SignificadoEncontrado>(),
          reason: 'la intensidad $abreviatura se quedó sin contestar',
        );
      }
    });

    test('un implemento se reconoce y dice que no está explicado', () {
      final r = buscar('CAUCHO');
      expect(r, isA<SinSignificadoTodavia>());
      final s = r as SinSignificadoTodavia;
      expect(s.termino, 'CAUCHO');
      expect(s.familia, FamiliaDeTermino.implemento);
      // Lo que sí se sabe va aparte y etiquetado: «Banda elástica» es la
      // etiqueta desplegada, y la spec dice que eso no es el significado.
      expect(s.comoSeHace, 'Banda elástica');
    });

    test('un modificador, igual', () {
      final r = buscar('UW');
      expect(r, isA<SinSignificadoTodavia>());
      expect(
        (r as SinSignificadoTodavia).familia,
        FamiliaDeTermino.modificador,
      );
    });

    test('un ejercicio trae cómo se hace, NO qué dice la palabra', () {
      // Es la distinción exacta que él señaló: «aunque se explique cómo se
      // hace no sabe qué dice la palabra». Se usa un nombre que existe en
      // un solo estilo, para que la Biblioteca lo devuelva sin ambigüedad
      // y venga con su descripción.
      final deUnSoloEstilo = biblioteca.todos.firstWhere(
        (e) => !e.requiereDesambiguacion && e.descripcion.isNotEmpty,
      );
      final r = buscar(deUnSoloEstilo.nombreBase);
      expect(r, isA<SinSignificadoTodavia>());
      final s = r as SinSignificadoTodavia;
      expect(s.familia, FamiliaDeTermino.ejercicio);
      expect(s.comoSeHace, isNotEmpty);
    });

    test('un nombre que está en varios estilos sigue siendo ejercicio', () {
      // `FLECHA` vive en libre, espalda y mariposa. Para escribir un plan
      // esa ambigüedad importa; para preguntar qué significa la palabra,
      // no: es la misma palabra en los tres.
      final r = buscar('FLECHA');
      expect(r, isA<SinSignificadoTodavia>());
      expect((r as SinSignificadoTodavia).familia, FamiliaDeTermino.ejercicio);
    });

    test('lo que no es vocabulario no tiene nada que preguntar', () {
      expect(buscar('zzz-no-existe'), isA<NoEsUnTermino>());
      expect(buscar('   '), isA<NoEsUnTermino>());
    });
  });

  group('la app NO compone significados', () {
    test('un término sin aclarar nunca devuelve SignificadoEncontrado', () {
      // **El control del principio IV.** Si esto se cayera, la app estaría
      // inventando metodología.
      for (final termino in const ['CAUCHO', 'UW', 'FLECHA', 'AL', 'PN']) {
        final r = buscar(termino);
        expect(
          r,
          isNot(isA<SignificadoEncontrado>()),
          reason:
              '«$termino» volvió con un significado que nadie escribió. '
              'Una definición inventada por la app es metodología inventada '
              'por la app, y el principio IV lo prohíbe.',
        );
      }
    });
  });

  group('lo que él aclara, manda', () {
    // **Fixture de prueba, no metodología.** Esta definición existe solo
    // dentro de esta prueba; no se empaqueta ni se le enseña a nadie.
    final glosario = Glosario(
      incorporados: [
        TerminoGlosario(
          termino: 'CAUCHO',
          definicion: 'definición de prueba',
          fechaIncorporacion: DateTime(2026, 12, 17),
        ),
      ],
    );

    test('aparece como aclarado y con lo que él escribió', () {
      final r = buscar('CAUCHO', glosario: glosario);
      expect(r, isA<SignificadoEncontrado>());
      final e = r as SignificadoEncontrado;
      expect(e.familia, FamiliaDeTermino.aclarado);
      expect(e.queEs, 'definición de prueba');
    });

    test('da igual cómo se escriba', () {
      expect(
        buscar('caucho', glosario: glosario),
        isA<SignificadoEncontrado>(),
      );
      expect(
        buscar('  Caucho ', glosario: glosario),
        isA<SignificadoEncontrado>(),
      );
    });

    test('y no se contagia a los demás términos', () {
      expect(buscar('UW', glosario: glosario), isA<SinSignificadoTodavia>());
    });
  });
}
