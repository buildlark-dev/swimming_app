/// **Reproducción del hallazgo 3 del recorrido de 2026-12-15.**
///
/// Lo que él vio: una estructura de 14 semanas dio **13 microciclos y 39
/// sesiones** donde la aritmética dice 14 y 42, y el primer bloque de 8 semanas
/// con tres días marcados dio **21** donde debía dar 24.
///
/// **El caso del recorrido NO reproduce, y eso está medido.** A catorce semanas
/// exactas los bloques salen 56/28/14 —múltiplos de siete— así que `dias ~/ 7`
/// nunca trunca y salen 14 microciclos y 42 sesiones. Su estructura tenía que
/// ser otra.
///
/// **Dónde sí muerde, medido con un barrido de lapsos de 56 a 180 días: en 107
/// de los 125**, todos los que no caen en múltiplo de siete, porque acumulación
/// se queda con el resto (`las_semanas_que_sobran_test.dart` lo documenta) y un
/// bloque de 18 días daba 2 microciclos con 4 días pegados a la segunda.
///
/// El umbral de cuatro días es del entrenador, del 2026-12-24.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/macrociclo/derivar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

void main() {
  final hoy = DateTime(2026, 11, 4);
  // **Catorce semanas exactas**, que es el caso del recorrido.
  final competencia = hoy.add(const Duration(days: 14 * 7));

  Biblioteca biblioteca() => Biblioteca.desdeJson(
    jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  const ficha = Nadador(
    id: 'n-ana',
    nombre: 'Ana María Restrepo',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    diagnosticoTecnico: ['pierde el agarre al fatigarse'],
  );

  int diasDe(BloqueConfirmado b) => b.hasta.difference(b.desde).inDays + 1;

  test('DÓNDE se pierde la semana: los días de cada bloque', () {
    final propuesto = esqueletoParaMacrociclo(
      fechaDeCompetencia: competencia,
      hoy: hoy,
      categoria: Categoria.precompetitivo,
    );

    final informe = StringBuffer();
    var totalDias = 0;
    var semanasQueSaldrian = 0;
    for (final b in propuesto.bloques) {
      final dias = diasDe(b);
      totalDias += dias;
      final truncadas = dias ~/ 7;
      final exactas = (dias / 7).ceil();
      semanasQueSaldrian += truncadas < 1 ? 1 : truncadas;
      informe.writeln(
        '  ${b.fase}: $dias días -> $truncadas semanas '
        '(redondeando hacia arriba: $exactas)'
        '${truncadas < exactas ? "   <-- PIERDE ${exactas - truncadas}" : ""}',
      );
    }

    // Esto no falla: imprime lo medido para que la causa quede escrita.
    // ignore: avoid_print
    print(
      'Estructura de 14 semanas ($totalDias días en total):\n'
      '$informe'
      '  TOTAL: $semanasQueSaldrian microciclos donde las semanas son 14',
    );

    expect(propuesto.bloques, isNotEmpty);
  });

  test('la estructura de 14 semanas da 14 microciclos, no 13', () {
    final propuesto = esqueletoParaMacrociclo(
      fechaDeCompetencia: competencia,
      hoy: hoy,
      categoria: Categoria.precompetitivo,
    );

    final resultado = derivarMacrociclo(
      estructura: EstructuraConfirmada(
        modeloDeLaPrueba: '200 libre: umbral alto, viraje y salida.',
        modeloDelNadador: 'Crol dominante, pierde el agarre al fatigarse.',
        bloques: propuesto.bloques,
        confirmadaEn: hoy,
        diasPorSemana: const [1, 3, 5],
        duracionSesionMinutos: 90,
        longitudPiscina: 25,
      ),
      ficha: ficha,
      biblioteca: biblioteca(),
      versionMetodologia: '3.6.0',
      nombre: 'Hacia el Departamental',
      fechaDeCompetencia: competencia,
    );

    expect(
      resultado,
      isA<MacrocicloDerivado>(),
      reason: 'el motor no pudo derivar la estructura de 14 semanas',
    );
    final macrociclo = resultado as MacrocicloDerivado;

    // ignore: avoid_print
    print(
      'Microciclos: ${macrociclo.llamadasAlMotor} (la aritmética dice 14)',
    );
    expect(
      macrociclo.llamadasAlMotor,
      14,
      reason: 'se perdió un microciclo. Avisos: '
          '${macrociclo.avisos.join(" · ")}',
    );

    final microciclos = macrociclo.mesociclos
        .expand((m) => m.sesiones)
        .length;
    // ignore: avoid_print
    print('Sesiones derivadas: $microciclos (la aritmética dice 42)');

    expect(
      microciclos,
      42,
      reason: 'una semana del macrociclo no produjo sesión. Avisos de la '
          'derivación: ${macrociclo.avisos.join(" · ")}',
    );
  });

  group('el resto solo es semana si tiene con qué serlo', () {
    MacrocicloDerivado aLosDias(int dias) {
      final meta = hoy.add(Duration(days: dias));
      final propuesto = esqueletoParaMacrociclo(
        fechaDeCompetencia: meta,
        hoy: hoy,
        categoria: Categoria.precompetitivo,
      );
      final r = derivarMacrociclo(
        estructura: EstructuraConfirmada(
          modeloDeLaPrueba: '200 libre: umbral alto, viraje y salida.',
          modeloDelNadador: 'Crol dominante, pierde el agarre al fatigarse.',
          bloques: propuesto.bloques,
          confirmadaEn: hoy,
          diasPorSemana: const [1, 3, 5],
          duracionSesionMinutos: 90,
          longitudPiscina: 25,
        ),
        ficha: ficha,
        biblioteca: biblioteca(),
        versionMetodologia: '3.6.0',
        nombre: 'Hacia el Departamental',
        fechaDeCompetencia: meta,
      );
      expect(
        r,
        isA<MacrocicloDerivado>(),
        reason: 'el motor no pudo a $dias días: '
            '${r is DerivacionImposible ? "${r.enQueBloque} — ${r.impedimentos}" : ""}',
      );
      return r as MacrocicloDerivado;
    }

    test('un resto CON sus días marcados se vuelve microciclo propio', () {
      // 62 días: el resto de acumulación tiene los tres días marcados, así que
      // sostiene una semana. **Antes daba 8**: medido con el barrido de lapsos.
      final m = aLosDias(62);
      expect(
        m.llamadasAlMotor,
        9,
        reason: 'el resto tenía sus tres días marcados y aun así se absorbió: '
            'esa es la semana que el recorrido vio perderse',
      );
      expect(
        m.avisos.where((a) => a.contains('suelto')),
        isEmpty,
        reason: 'no se absorbió nada, así que no hay nada que avisar',
      );
    });

    test('un resto SIN sus días marcados se absorbe, Y SE DICE', () {
      // 59 días: el resto tiene días de calendario pero no los tres marcados.
      // Se absorbe —el volumen de una semana ahí no sería entrenable— pero ya
      // no en silencio, que es lo único que el recorrido echó en falta.
      final m = aLosDias(59);
      expect(m.llamadasAlMotor, 8);
      expect(
        m.avisos.where((a) => a.contains('días sueltos')),
        hasLength(1),
        reason: 'se absorbieron días y ningún aviso lo cuenta',
      );
    });

    test('el aviso dice CUÁNTOS días y de qué queda la semana', () {
      final m = aLosDias(59);
      final aviso = m.avisos.firstWhere((a) => a.contains('días sueltos'));
      // Carácter a carácter sobre lo que afirma.
      expect(aviso, contains('tenía 3 días sueltos'));
      expect(aviso, contains('queda de 10 días'));
      expect(aviso, contains('acumulación'));
      expect(aviso, contains('3 sesiones'));
    });

    test('con un solo día suelto el aviso va en singular', () {
      final m = aLosDias(57);
      final aviso = m.avisos.firstWhere((a) => a.contains('día suelto'));
      expect(aviso, contains('tenía 1 día suelto'));
      expect(aviso, contains('se sumó'));
      expect(aviso, contains('queda de 8 días'));
    });

    test('sin resto no hay aviso que dar', () {
      final m = aLosDias(14 * 7);
      expect(
        m.avisos.where((a) => a.contains('suelto')),
        isEmpty,
        reason: 'un aviso sobre días sueltos donde no sobra ninguno',
      );
    });

    test(
      'NINGÚN lapso deja al motor sin poder derivar, y este es el cerrojo',
      () {
        // **Esto es lo que impide volver a un umbral de días de calendario.**
        // Cuatro días naturales no garantizan tres marcados: a 60 días la última
        // ventana tenía cuatro de calendario y dos marcados, y el motor se
        // negaba con «Los días disponibles no alcanzan para la frecuencia».
        // Un umbral de calendario convierte una pérdida silenciosa en una
        // negativa dura, que es peor que el defecto que venía a arreglar.
        final imposibles = <String>[];
        // **El techo se para en 110 a propósito, y la razón está medida.**
        // De 111 días en adelante la derivación se niega, pero NO por días:
        // dice «El escalón de la semana 1 saca el volumen del rango de
        // Precompetitivo». Un bloque de diez semanas no se puede derivar **y eso
        // ya era así en main** —112 días son 70, diez semanas exactas—. Este
        // arreglo solo lo adelanta un día, porque el 111 pasa de nueve semanas a
        // diez. Es un defecto mayor que el que esta prueba cubre y va aparte.
        for (var dias = 56; dias <= 110; dias++) {
          final meta = hoy.add(Duration(days: dias));
          final propuesto = esqueletoParaMacrociclo(
            fechaDeCompetencia: meta,
            hoy: hoy,
            categoria: Categoria.precompetitivo,
          );
          final r = derivarMacrociclo(
            estructura: EstructuraConfirmada(
              modeloDeLaPrueba: 'x',
              modeloDelNadador: 'y',
              bloques: propuesto.bloques,
              confirmadaEn: hoy,
              diasPorSemana: const [1, 3, 5],
              duracionSesionMinutos: 90,
              longitudPiscina: 25,
            ),
            ficha: ficha,
            biblioteca: biblioteca(),
            versionMetodologia: '3.6.0',
            nombre: 'n',
            fechaDeCompetencia: meta,
          );
          if (r is! MacrocicloDerivado) imposibles.add('$dias días');
        }
        expect(
          imposibles,
          isEmpty,
          reason: 'hay lapsos POR DEBAJO DE 111 que el motor no puede derivar: '
              '${imposibles.join(", ")}. Un resto se volvió microciclo propio '
              'sin tener días marcados para sus sesiones',
        );
      },
    );
  });
}
