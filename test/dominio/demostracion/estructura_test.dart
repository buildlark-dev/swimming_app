/// Lo que el entrenador confirma, y lo que el motor no le deja confirmar.
///
/// **Esta prueba se escribió antes del tipo** (principio III). Fija dos cosas
/// que el motor ya decidía y que el modelo de datos de la feature tenía al
/// revés, y que se encontraron leyendo `validacion_peticion.dart` en lugar de
/// suponiéndolas:
///
/// 1. **La fase ATR no es opcional: es obligatoria exactamente donde la
///    categoría usa ATR.** `ValidacionPeticion` añade un impedimento tanto si
///    hay fase donde no se usa como si **falta** donde sí. FR-008b decía que
///    una estructura «MAY also carry a phase»; el motor no admite ese «may».
/// 2. **El estilo y la prueba objetivo los trae la estructura, no ella.** Una
///    desconocida que acaba de instalar la app tiene `estiloObjetivo` nulo y
///    `pruebaObjetivo` vacía, y el motor rechaza una petición sin prueba
///    objetivo. Si salieran de su perfil, dos nadadoras que eligen la misma
///    estructura recibirían planes distintos, que es justo lo que FR-015
///    acota a la longitud de piscina.
///
/// El control negativo de todo esto es el par: no basta comprobar que se
/// rechaza una fase prohibida, porque ese rechazo también lo da un
/// constructor que rechace todo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

void main() {
  final confirmadaEn = DateTime(2026, 12, 6, 9);

  EstructuraDeDemostracion construir({
    Categoria categoria = Categoria.precompetitivo,
    FaseAtr? faseAtr = FaseAtr.acumulacion,
    String componenteAcentuado = 'Base aerobia',
    String titulo = 'Un mes de base',
    String paraQueSirve = 'Para construir fondo antes de apretar.',
    Estilo estiloObjetivo = Estilo.libre,
    String pruebaObjetivo = '200 Libre',
    int? diasPorSemana,
    int duracionSesionMinutos = 90,
  }) => EstructuraDeDemostracion(
    id: 'e-1',
    categoria: categoria,
    componenteAcentuado: componenteAcentuado,
    faseAtr: faseAtr,
    titulo: titulo,
    paraQueSirve: paraQueSirve,
    estiloObjetivo: estiloObjetivo,
    pruebaObjetivo: pruebaObjetivo,
    diasPorSemana: diasPorSemana ?? categoria.sesionesPorSemana,
    duracionSesionMinutos: duracionSesionMinutos,
    confirmadaPor: 'Sebastián Gallón',
    confirmadaEn: confirmadaEn,
    version: 1,
    vigente: true,
    versionMetodologia: '3.6.0',
  );

  group('la fase ATR: obligatoria donde se usa, prohibida donde no', () {
    test('precompetitivo CON fase se acepta', () {
      // **El control.** Sin esta prueba, las dos de abajo pasarían con un
      // constructor que rechazara cualquier estructura.
      final estructura = construir(
        categoria: Categoria.precompetitivo,
        faseAtr: FaseAtr.acumulacion,
      );

      expect(estructura.faseAtr, FaseAtr.acumulacion);
      expect(estructura.categoria.usaAtr, isTrue);
    });

    test('precompetitivo SIN fase se rechaza', () {
      // El motor añade un impedimento `datoFaltante` en este caso, así que una
      // estructura así no podría generar nada: no debe poder existir.
      expect(
        () => construir(categoria: Categoria.precompetitivo, faseAtr: null),
        throwsA(isA<AssertionError>()),
      );
    });

    test('iniciacion SIN fase se acepta', () {
      final estructura = construir(
        categoria: Categoria.iniciacion,
        faseAtr: null,
        componenteAcentuado: 'Técnica',
        duracionSesionMinutos: 45,
      );

      expect(estructura.faseAtr, isNull);
      expect(estructura.categoria.usaAtr, isFalse);
    });

    test('iniciacion CON fase se rechaza', () {
      expect(
        () => construir(
          categoria: Categoria.iniciacion,
          faseAtr: FaseAtr.acumulacion,
          duracionSesionMinutos: 45,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('tecnificacion tampoco admite fase', () {
      expect(
        () => construir(
          categoria: Categoria.tecnificacion,
          faseAtr: FaseAtr.transformacion,
          duracionSesionMinutos: 50,
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('los textos que ella lee no pueden estar vacíos', () {
    test('el componente acentuado es obligatorio', () {
      // Es el eje que distingue las tres (FR-008). Una estructura sin él no se
      // distingue de otra, y el motor además lo exige.
      expect(
        () => construir(componenteAcentuado: '   '),
        throwsA(isA<AssertionError>()),
      );
    });

    test('el título es obligatorio', () {
      expect(() => construir(titulo: ''), throwsA(isA<AssertionError>()));
    });

    test('el texto para ella es obligatorio', () {
      // FR-007: tiene que poder saber para qué sirve y en qué se diferencia
      // antes de elegir. Sin texto, las tres son tres botones iguales.
      expect(
        () => construir(paraQueSirve: ''),
        throwsA(isA<AssertionError>()),
      );
    });

    test('la prueba objetivo es obligatoria, y la trae la estructura', () {
      // Una desconocida no la tiene. Si saliera de su perfil, el motor
      // rechazaría la generación por `pruebaObjetivo` vacía.
      expect(
        () => construir(pruebaObjetivo: ''),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('lo que el motor va a exigir después', () {
    test('la frecuencia es la que publica la metodología de su categoría', () {
      // FR-016. No se reduce en silencio por ser gratis.
      for (final categoria in Categoria.values) {
        final estructura = construir(
          categoria: categoria,
          faseAtr: categoria.usaAtr ? FaseAtr.acumulacion : null,
          componenteAcentuado: 'Base aerobia',
          duracionSesionMinutos: 240,
        );

        expect(
          estructura.diasPorSemana,
          categoria.sesionesPorSemana,
          reason: 'en ${categoria.nombre}',
        );
      }
    });

    test('una frecuencia distinta de la publicada se rechaza', () {
      expect(
        () => construir(
          categoria: Categoria.competitivo,
          diasPorSemana: 2,
          duracionSesionMinutos: 240,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('la duración tiene que alcanzar para el mínimo de la categoría', () {
      // `_duracion` de `ValidacionPeticion`: alto rendimiento pide 5000 m por
      // sesión, que no caben en 30 minutos. Confirmar una estructura así sería
      // confirmar algo que no puede generar nada.
      expect(
        () => construir(
          categoria: Categoria.altoRendimiento,
          duracionSesionMinutos: 30,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('acentuar velocidad en Acumulación se rechaza', () {
      // `_componente`: Acumulación no asigna volumen a velocidad, así que
      // acentuarla es incoherente. El motor lo rechazaría al generar; aquí se
      // rechaza al confirmar, que es donde él lo puede corregir.
      expect(
        () => construir(
          categoria: Categoria.competitivo,
          faseAtr: FaseAtr.acumulacion,
          componenteAcentuado: 'Velocidad',
          duracionSesionMinutos: 240,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('acentuar velocidad en Realización se acepta', () {
      // **El control de la anterior.** Si el rechazo fuera «velocidad nunca»,
      // esta prueba fallaría y el motor estaría siendo mal copiado.
      final estructura = construir(
        categoria: Categoria.competitivo,
        faseAtr: FaseAtr.realizacion,
        componenteAcentuado: 'Velocidad',
        duracionSesionMinutos: 240,
      );

      expect(estructura.componenteAcentuado, 'Velocidad');
    });
  });

  group('el linaje de versiones', () {
    test('la versión 1 no tiene anterior', () {
      expect(construir().version, 1);
      expect(construir().versionAnterior, isNull);
    });

    test('una versión mayor que 1 exige la anterior', () {
      // Sin el apuntador, el mes que ella ya tiene no se puede atar a la
      // versión exacta que recibió, y FR-006 se queda sin linaje.
      expect(
        () => EstructuraDeDemostracion(
          id: 'e-2',
          categoria: Categoria.precompetitivo,
          componenteAcentuado: 'Base aerobia',
          faseAtr: FaseAtr.acumulacion,
          titulo: 'Un mes de base',
          paraQueSirve: 'Para construir fondo.',
          estiloObjetivo: Estilo.libre,
          pruebaObjetivo: '200 Libre',
          diasPorSemana: 3,
          duracionSesionMinutos: 90,
          confirmadaPor: 'Sebastián Gallón',
          confirmadaEn: confirmadaEn,
          version: 2,
          vigente: true,
          versionMetodologia: '3.6.0',
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('lo que NUNCA lleva', () {
    test('no hay modelo de la prueba ni modelo del nadador', () {
      // FR-013 y decisión 2 de la spec. Los pasos 2 y 3 de la sección 4 son
      // suyos, y una estructura confirmada antes de que ella existiera no
      // puede contener un modelo de ella.
      //
      // Se comprueba sobre la lista de campos declarada por el propio tipo,
      // porque una prueba que solo mire el constructor no vería un campo
      // añadido más tarde con valor por omisión.
      expect(
        EstructuraDeDemostracion.camposDeclarados,
        isNot(contains('modeloDeLaPrueba')),
      );
      expect(
        EstructuraDeDemostracion.camposDeclarados,
        isNot(contains('modeloDelNadador')),
      );
    });

    test('y la lista de campos no pasa por vacía', () {
      // Sin esto, las dos aserciones de arriba pasarían sobre una lista vacía.
      expect(
        EstructuraDeDemostracion.camposDeclarados,
        containsAll(<String>['componenteAcentuado', 'confirmadaPor']),
      );
    });
  });
}
