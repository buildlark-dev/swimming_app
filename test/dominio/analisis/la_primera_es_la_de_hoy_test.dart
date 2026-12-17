/// LA COMPUERTA de la feature 026 (FR-001, SC-001, SC-002).
///
/// **Escrita antes de tocar una línea de producción, y tiene que fallar.** Los
/// números van escritos por adelantado para que nadie los ajuste después:
/// con el orden vivo —descendente por fecha desde la feature 010— la sesión de
/// hoy sale **4 de 7** en el caso pequeño, **42 de 42** el día uno de un
/// macrociclo derivado y **36 de 42** dos semanas dentro.
///
/// Si esta prueba pasa antes del arreglo, el defecto no está donde la fase 0
/// dice que está: hay que parar y averiguar dónde, no seguir.
///
/// **Se afirma sobre la secuencia de identificadores**, nunca sobre lo que está
/// pintado: la ventana de 800×600 de flutter_test no construye lo que queda bajo
/// el pliegue, y esta feature va justamente de qué queda arriba.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/analisis/lectura_del_nadador.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/derivar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import 'dobles_de_analisis.dart';

void main() {
  final hoy = DateTime(2026, 12, 17);

  /// El caso pequeño: pasado, hoy, futuro y una sin fecha.
  Plan elCasoPequeno() => mesociclo(
    id: 'plan-1',
    sesiones: [
      sesionDe(id: 'hace-dos-semanas', fecha: DateTime(2026, 12, 3)),
      sesionDe(id: 'hace-una-semana', fecha: DateTime(2026, 12, 10)),
      sesionDe(id: 'hoy', fecha: hoy),
      sesionDe(id: 'dentro-de-tres-dias', fecha: DateTime(2026, 12, 20)),
      sesionDe(id: 'dentro-de-un-mes', fecha: DateTime(2027, 1, 17)),
      sesionDe(id: 'dentro-de-tres-meses', fecha: DateTime(2027, 3, 17)),
      sesionDe(id: 'sin-fecha', fecha: null),
    ],
  );

  Future<List<Sesion>> sesionesLeidas(
    List<Plan> mesociclos,
    DateTime cuando,
  ) async {
    final lectura = await leerAlNadador(
      nadador: ana(),
      mesociclos: mesociclos,
      registros: RegistrosDeMentira(),
      planes: PlanesDeMentira(mesociclos),
      hoy: cuando,
    );
    return [for (final r in lectura.respuestas) r.sesion];
  }

  Future<List<String>> idsLeidos(List<Plan> mesociclos, DateTime cuando) async {
    final sesiones = await sesionesLeidas(mesociclos, cuando);

    // **Sin red de seguridad no hay prueba.** Las sesiones derivadas de un
    // macrociclo NO llevan identificador, y la primera versión de esta
    // compuerta las comparaba por `id ?? '(sin id)'`: eso igualaba las 42 y la
    // afirmación pasaba sobre nada. Es la tercera trampa de tasks.md, y cayó
    // aquí. Donde se compara por identificador, hay que exigir que lo haya.
    final ids = [for (final s in sesiones) s.id];
    expect(
      ids.whereType<String>().toSet(),
      hasLength(ids.length),
      reason:
          'comparar por identificador solo vale si cada sesión trae el suyo y '
          'es distinto; si no, se compara el mismo valor consigo mismo',
    );

    return [for (final id in ids) id!];
  }

  /// Dónde cae la sesión de [dia], contando por fecha y no por identificador.
  Future<(int, int)> posicionDeLaDeHoy(
    List<Plan> mesociclos,
    DateTime dia,
  ) async {
    final sesiones = await sesionesLeidas(mesociclos, dia);
    final fechas = [for (final s in sesiones) s.fecha];
    final donde = fechas.indexWhere(
      (f) => f != null && _soloFecha(f) == _soloFecha(dia),
    );
    return (donde + 1, sesiones.length);
  }

  group('la primera sesión que Análisis presenta', () {
    test('es la de hoy, en el caso pequeño', () async {
      final plan = elCasoPequeno();

      // Regla de la 017: primero afirmar que el caso existe.
      expect(
        plan.sesiones.where((s) => s.fecha == hoy),
        hasLength(1),
        reason: 'el caso tiene que traer una sesión de hoy para poder mirarla',
      );

      final ids = await idsLeidos([plan], hoy);

      expect(
        ids.first,
        'hoy',
        reason:
            'con el orden vivo la de hoy sale la 4 de 7, detrás de las tres '
            'futuras: eso es lo que esta compuerta tiene que delatar',
      );
    });

    test('es la de hoy el día uno de un macrociclo derivado', () async {
      final mesociclos = _macrocicloDerivado();
      final primerDia = _primeraFecha(mesociclos);

      expect(
        mesociclos.expand((m) => m.sesiones).where((s) => s.fecha != null),
        hasLength(42),
        reason:
            'la fase 0 midió 42 sesiones, todas con fecha; si esto cambia, la '
            'medición de la que cuelgan los números de abajo ya no vale',
      );

      final (donde, cuantas) = await posicionDeLaDeHoy(mesociclos, primerDia);

      expect(
        donde,
        greaterThan(0),
        reason: 'el día uno tiene sesión, así que tiene que estar en la lista',
      );
      expect(
        donde,
        1,
        reason:
            'el día uno la sesión de hoy es la fila $donde de $cuantas con el '
            'orden vivo: medida en 42 de 42, la última de la pantalla',
      );
    });

    test('es la de hoy dos semanas dentro del macrociclo', () async {
      final mesociclos = _macrocicloDerivado();
      final dosSemanas = _primeraFecha(
        mesociclos,
      ).add(const Duration(days: 14));

      final (donde, cuantas) = await posicionDeLaDeHoy(mesociclos, dosSemanas);

      expect(
        donde,
        greaterThan(0),
        reason: 'hace falta que ese día tenga sesión para poder exigirla',
      );
      expect(
        donde,
        1,
        reason:
            'dos semanas dentro la de hoy es la $donde de $cuantas: medida '
            'en 36 de 42',
      );
    });
  });
}

/// Un macrociclo derivado de verdad, por el camino de
/// `test/dominio/macrociclo/derivacion_determinista_test.dart`.
List<Plan> _macrocicloDerivado() {
  final arranque = DateTime(2026, 11, 4);
  final competencia = arranque.add(const Duration(days: 98));

  final biblioteca = Biblioteca.desdeJson(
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

  final propuesto = esqueletoParaMacrociclo(
    fechaDeCompetencia: competencia,
    hoy: arranque,
    categoria: Categoria.precompetitivo,
  );

  final resultado = derivarMacrociclo(
    estructura: EstructuraConfirmada(
      modeloDeLaPrueba: '200 libre: umbral alto, viraje y salida.',
      modeloDelNadador: 'Crol dominante, pierde el agarre al fatigarse.',
      bloques: propuesto.bloques,
      confirmadaEn: arranque,
      diasPorSemana: const [1, 3, 5],
      duracionSesionMinutos: 90,
      longitudPiscina: 25,
    ),
    ficha: ficha,
    biblioteca: biblioteca,
    versionMetodologia: '3.6.0',
    nombre: 'Hacia el Departamental',
    fechaDeCompetencia: competencia,
  );

  if (resultado is DerivacionImposible) {
    fail('no se pudo derivar en ${resultado.enQueBloque}');
  }

  return (resultado as MacrocicloDerivado).mesociclos;
}

DateTime _primeraFecha(List<Plan> mesociclos) {
  final fechas = <DateTime>[
    for (final m in mesociclos)
      for (final s in m.sesiones)
        if (s.fecha != null) _soloFecha(s.fecha!),
  ]..sort();
  return fechas.first;
}

DateTime _soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);
