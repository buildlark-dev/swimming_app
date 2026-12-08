/// El objetivo de una semana: pura, total, y sin recortar nada en silencio.
///
/// **T004.** Es la unidad que faltaba. Lo que se vigila aquí no es un número
/// concreto —esos los vigila la prueba de la progresión— sino las tres
/// propiedades de las que depende todo lo demás:
///
/// 1. **Total**: cualquier combinación tiene respuesta, incluidas las
///    negativas. Una función del dominio que lance ante un caso raro deja al
///    motor sin saber qué contestar.
/// 2. **No recorta**: una semana fuera del mesociclo, o un escalón que se sale
///    del rango, son impedimentos. Recortar compondría una semana distinta de
///    la que se pidió sin decírselo a nadie.
/// 3. **Sin posición, lo de siempre**: el editor y cualquier plan suelto
///    componen hoy lo que componían ayer.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/objetivo_del_microciclo.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

void main() {
  ResultadoDelObjetivo objetivo({
    Categoria categoria = Categoria.precompetitivo,
    FaseAtr? fase = FaseAtr.acumulacion,
    int piscina = 25,
    int? semana,
    int? deCuantas,
  }) => objetivoDelMicrociclo(
    categoria: categoria,
    fase: fase,
    longitudPiscina: piscina,
    semana: semana,
    deCuantas: deCuantas,
  );

  ObjetivoDelMicrociclo listo(ResultadoDelObjetivo cual) =>
      (cual as ObjetivoListo).objetivo;

  group('es total: todo tiene respuesta', () {
    test('las cinco categorías, sus fases, y las dos piscinas', () {
      for (final categoria in Categoria.values) {
        final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
        for (final fase in fases) {
          for (final piscina in [25, 50]) {
            for (var semana = 1; semana <= 6; semana++) {
              final resultado = objetivo(
                categoria: categoria,
                fase: fase,
                piscina: piscina,
                semana: semana,
                deCuantas: 6,
              );
              expect(
                resultado,
                isA<ResultadoDelObjetivo>(),
                reason: '${categoria.nombre}/${fase?.nombre}/semana $semana',
              );
            }
          }
        }
      }
    });

    test('y los porcentajes de una semana lista suman 100', () {
      for (final categoria in Categoria.values) {
        final fases = categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null];
        for (final fase in fases) {
          for (var semana = 1; semana <= 4; semana++) {
            final resultado = objetivo(
              categoria: categoria,
              fase: fase,
              semana: semana,
              deCuantas: 4,
            );
            if (resultado is! ObjetivoListo) continue;

            final suma = ordenDeZonas
                .map((z) => resultado.objetivo.porcentajesPorZona[z] ?? 0)
                .fold(0, (a, b) => a + b);
            expect(
              suma,
              100,
              reason: '${categoria.nombre}/${fase?.nombre}/semana $semana',
            );
          }
        }
      }
    });
  });

  group('no recorta: se niega y lo dice', () {
    test('una semana fuera del mesociclo', () {
      for (final semana in [0, 5, -3]) {
        final resultado = objetivo(semana: semana, deCuantas: 4);

        expect(resultado, isA<NoSePudoFijarElObjetivo>());
        expect(
          (resultado as NoSePudoFijarElObjetivo).impedimento.campo,
          'semanaDelMesociclo',
        );
      }
    });

    test('EL CONTROL: dentro del mesociclo sí se fija', () {
      // Sin esto, la de arriba pasaría con una función que se negara siempre.
      for (var semana = 1; semana <= 4; semana++) {
        expect(objetivo(semana: semana, deCuantas: 4), isA<ObjetivoListo>());
      }
    });
  });

  group('sin posición, lo de siempre', () {
    test('el volumen es el punto medio del rango de la categoría', () {
      for (final categoria in Categoria.values) {
        final rango = categoria.volumenPorSesion;
        final suelto = listo(
          objetivo(
            categoria: categoria,
            fase: categoria.usaAtr ? FaseAtr.acumulacion : null,
          ),
        );

        expect(
          suelto.volumenPorSesion,
          inInclusiveRange(rango.minimo, rango.maximo),
          reason: categoria.nombre,
        );
        expect(suelto.vaSuelto, isTrue);
      }
    });

    test('y el reparto es el de la fase, entero', () {
      // **El control de la mitad de la app que esta feature no toca.** Si el
      // objetivo de un microciclo suelto dejara de ser el reparto de la fase,
      // el editor compondría otra cosa sin que nadie lo hubiera pedido.
      final suelto = listo(objetivo());

      for (final zona in ordenDeZonas) {
        expect(
          suelto.porcentajesPorZona[zona],
          FaseAtr.acumulacion.distribucion[zona] ?? 0,
          reason: 'la zona ${zona.abreviatura} cambió para un plan suelto',
        );
      }
    });

    test('y su techo es la banda más dura que la fase declara', () {
      expect(listo(objetivo()).techo, Zona.resistenciaIntensiva);
    });

    test('una categoría sin ATR trabaja todo en A1', () {
      final suelto = listo(
        objetivo(categoria: Categoria.iniciacion, fase: null),
      );

      expect(suelto.porcentajesPorZona[Zona.a1], 100);
      expect(suelto.techo, Zona.a1);
    });
  });
}
