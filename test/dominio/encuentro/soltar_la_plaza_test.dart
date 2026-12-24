/// La ventana para soltar sin gastar el encuentro (T017, D2).
///
/// **El número sale de la fuente única y esta prueba lo LEE de ahí**, no lo
/// repite: una prueba que escribiera «12» pasaría a mentir el día que el
/// entrenador cambie el plazo, y el plazo se eligió precisamente para que
/// cambiarlo cueste una línea.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

import 'ayuda_encuentro.dart';

void main() {
  final empieza = DateTime(2026, 12, 30, 15);

  group('soltar la plaza', () {
    test('con más antelación que el plazo, conserva su encuentro', () async {
      final plaza = unaPlaza(empiezaEn: empieza);
      final resultado = await soltarLaPlaza(
        nadadorId: 'u-ana',
        plaza: plaza,
        plazas: PlazasDeMentira(),
        gastados: GastadosDeMentira(),
        ahora: empieza.subtract(
          Duration(hours: horasParaSoltarSinGastar + 1),
        ),
      );
      expect(resultado, isA<SeSoltoYConservaElEncuentro>());
    });

    test('justo en el plazo, todavía lo conserva', () async {
      final plaza = unaPlaza(empiezaEn: empieza);
      expect(
        await soltarLaPlaza(
          nadadorId: 'u-ana',
          plaza: plaza,
          plazas: PlazasDeMentira(),
          gastados: GastadosDeMentira(),
          ahora: empieza.subtract(Duration(hours: horasParaSoltarSinGastar)),
        ),
        isA<SeSoltoYConservaElEncuentro>(),
      );
    });

    test('un minuto pasado el plazo, lo gasta', () async {
      final plaza = unaPlaza(empiezaEn: empieza);
      expect(
        await soltarLaPlaza(
          nadadorId: 'u-ana',
          plaza: plaza,
          plazas: PlazasDeMentira(),
          gastados: GastadosDeMentira(),
          ahora: empieza.subtract(
            Duration(hours: horasParaSoltarSinGastar, minutes: -1),
          ),
        ),
        isA<SeSoltoYGastaElEncuentro>(),
      );
    });

    test('soltar a tiempo DEVUELVE el apunte', () async {
      final gastados = GastadosDeMentira();
      await soltarLaPlaza(
        nadadorId: 'u-ana',
        plaza: unaPlaza(empiezaEn: empieza),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        ahora: empieza.subtract(
          Duration(hours: horasParaSoltarSinGastar + 1),
        ),
      );
      expect(gastados.loQueSePidio, contains('devolver'));
    });

    test('soltar tarde NO devuelve el apunte: la media hora se perdió',
        () async {
      final gastados = GastadosDeMentira();
      await soltarLaPlaza(
        nadadorId: 'u-ana',
        plaza: unaPlaza(empiezaEn: empieza),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        ahora: empieza.subtract(const Duration(hours: 1)),
      );
      expect(gastados.loQueSePidio, isNot(contains('devolver')));
    });

    test('la plaza se suelta en los dos casos', () async {
      for (final cuando in [
        empieza.subtract(Duration(hours: horasParaSoltarSinGastar + 1)),
        empieza.subtract(const Duration(hours: 1)),
      ]) {
        final plazas = PlazasDeMentira();
        await soltarLaPlaza(
          nadadorId: 'u-ana',
          plaza: unaPlaza(empiezaEn: empieza),
          plazas: plazas,
          gastados: GastadosDeMentira(),
          ahora: cuando,
        );
        expect(
          plazas.loQueSePidio,
          contains('soltar'),
          reason: 'gastar o no el encuentro no cambia que la plaza se libera',
        );
      }
    });
  });

  group('el plazo no está escrito en ningún otro sitio', () {
    test('el dominio lo lee de la fuente única', () {
      // Una plaza que empieza justo dentro del plazo, calculado desde la
      // constante y no desde un número escrito aquí.
      final plaza = unaPlaza(empiezaEn: empieza);
      final justoDentro = empieza.subtract(
        Duration(hours: horasParaSoltarSinGastar),
      );
      expect(plaza.sePuedeSoltarSinGastar(justoDentro), isTrue);
      expect(
        plaza.sePuedeSoltarSinGastar(
          justoDentro.add(const Duration(minutes: 1)),
        ),
        isFalse,
      );
    });
  });
}
