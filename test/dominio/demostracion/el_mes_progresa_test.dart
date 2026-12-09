/// El mes de prueba progresa, y hereda la regla sin tener una propia.
///
/// **T048.** Hasta la feature 014 sus cuatro microciclos se distinguían por sus
/// fechas y por nada más, y `armar_el_mes.dart` explicaba por qué: inventar ahí
/// una progresión semanal sería escribir metodología que el motor no tenía. Lo
/// decía además con el futuro escrito: «si la metodología llega a decir cómo
/// progresan cuatro microciclos de un mesociclo, eso entra en el motor y este
/// mes lo hereda sin tocar nada de aquí».
///
/// Eso es lo que pasó.
///
/// **Lo que esta prueba vigila más que nada**: que la cuarta semana no salga
/// como la más fácil de las cuatro. Recorta volumen y es la única que llega a
/// A3 — se recorta el trabajo acumulativo para poder meter el estímulo más
/// intenso sin sumarlo encima del anterior. Si sale blanda, la regla se
/// implementó del revés.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  MesDeDemostracion elMes({Categoria categoria = Categoria.precompetitivo}) =>
      (armarElMes(
                estructura: estructuraDePrueba(categoria: categoria),
                nadadorId: 'n-ana',
                longitudPiscina: 25,
                empieza: DateTime(2026, 12, 7),
                diasQueEntrena: diasDePrueba(categoria),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  /// Las sesiones de cada microciclo del mes, en orden.
  List<List<Sesion>> porSemana(MesDeDemostracion mes) => [
    for (final microciclo in mes.plan.microciclos)
      [
        for (final sesion in mes.plan.sesiones)
          if (sesion.microcicloId == microciclo.id) sesion,
      ],
  ];

  group('las cuatro semanas ya no son la misma semana', () {
    test('el volumen sube tres y recorta en la cuarta', () {
      final semanas = porSemana(elMes());
      expect(semanas, hasLength(4));

      final volumen = [
        for (final sesiones in semanas)
          sesiones.fold(0, (a, s) => a + s.metros),
      ];

      expect(volumen[1], greaterThan(volumen[0]), reason: 'la 2ª no sube');
      expect(volumen[2], greaterThan(volumen[1]), reason: 'la 3ª no sube');
      expect(volumen[3], lessThan(volumen[2]), reason: 'la 4ª no recorta');
    });

    test('y la cuarta es la única que llega a A3', () {
      // **Es la más dura del mes, no la más blanda.** Si sale al revés, la
      // regla se implementó del revés.
      final semanas = porSemana(elMes());

      final conA3 = [
        for (final (i, sesiones) in semanas.indexed)
          if (_bandasDe(sesiones).contains(Zona.a3)) i,
      ];

      expect(
        conA3,
        [3],
        reason:
            'A3 aparece en las semanas $conA3; en su Acumulación aparece solo '
            'en la cuarta',
      );
    });

    test('y en una sola sesión de esa semana', () {
      final cuarta = porSemana(elMes())[3];

      final conA3 = cuarta.where((s) => _bandasDe([s]).contains(Zona.a3));

      expect(
        conA3,
        hasLength(1),
        reason: 'su A3 cae en una sola sesión del microciclo',
      );
    });

    test('ni un metro de AT ni de Máx en todo el mes', () {
      // Sus cuatro semanas de Acumulación no tienen ninguno, y el envolvente
      // de la fase nombra los dos.
      final todas = [for (final s in porSemana(elMes())) ...s];

      expect(
        _bandasDe(todas).intersection({
          Zona.at,
          Zona.resistenciaIntensiva,
          Zona.velocidad,
          Zona.explosivo,
        }),
        isEmpty,
      );
    });
  });

  group('EL CONTROL: el mes sigue siendo lo que era', () {
    test('doce sesiones, y reproducible', () {
      final uno = elMes();
      final dos = elMes();

      expect(uno.plan.sesiones, hasLength(12));
      expect(
        [for (final s in uno.plan.sesiones) '${s.id}:${s.metros}'],
        [for (final s in dos.plan.sesiones) '${s.id}:${s.metros}'],
        reason: 'dos meses de la misma petición salieron distintos',
      );
    });

    test('y cada sesión cabe en el rango de su categoría', () {
      for (final sesion in elMes().plan.sesiones) {
        expect(
          Categoria.precompetitivo.volumenPorSesion.contiene(sesion.metros),
          isTrue,
          reason: 'la sesión ${sesion.id} tiene ${sesion.metros} m',
        );
      }
    });
  });
}

Set<Zona> _bandasDe(List<Sesion> sesiones) => {
  for (final sesion in sesiones)
    for (final parte in sesion.partes)
      for (final serie in parte.series)
        if (serie.zona != null) serie.zona!,
};
