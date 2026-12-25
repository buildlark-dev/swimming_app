/// **La tabla de cuatro celdas de la 021** (T015).
///
/// El nivel incluye encuentro / no × el mes ya gastado / no. **Los dos ejes
/// varían en cada celda**: una prueba que solo mueve uno pasa sin medir nada, que
/// es la trampa que dejó hueca la T038 de la 025, la compuerta de la 026 en su
/// primer intento y el control 10 de la 027.
///
/// La celda que de verdad mide algo es la de abajo a la derecha.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

import 'ayuda_encuentro.dart';

Future<ResultadoDeReservar> intentar({
  required ClaveDeNivel nivel,
  required int yaGastados,
}) {
  final plaza = unaPlaza();
  return reservarUnEncuentro(
    nadadorId: 'n-ana',
    cuentaId: 'u-ana',
    plazaId: plaza.id,
    plaza: plaza,
    suscripcion: unaSuscripcion(nivel),
    plazas: PlazasDeMentira(),
    gastados: GastadosDeMentira(yaGastados: yaGastados),
    ahora: DateTime(2026, 12, 20),
  );
}

void main() {
  group('las tres puertas, en orden', () {
    test('incluye encuentro + mes sin gastar → reserva', () async {
      expect(
        await intentar(nivel: ClaveDeNivel.premium, yaGastados: 0),
        isA<SeReservoLaPlaza>(),
      );
    });

    test('incluye encuentro + mes gastado → se le dice que ya lo usó',
        () async {
      expect(
        await intentar(nivel: ClaveDeNivel.premium, yaGastados: 1),
        isA<YaGastoElEncuentroDelMes>(),
      );
    });

    test('no incluye encuentro + mes sin gastar → se le habla del NIVEL',
        () async {
      expect(
        await intentar(nivel: ClaveDeNivel.basico, yaGastados: 0),
        isA<SuNivelNoIncluyeEncuentro>(),
      );
    });

    /// **La celda que mide algo.**
    ///
    /// Quien no tiene ninguna de las dos cosas oye hablar del NIVEL, no de una
    /// cuota agotada, porque las puertas corren en orden. Decirle a una
    /// nadadora del nivel Básico que su mes está gastado implicaría que tenía
    /// uno que gastar, y no lo tenía: lo suyo no es una cuota agotada, es un
    /// nivel que no incluye encuentros.
    test('ni lo incluye ni le queda → el NIVEL gana, no la cuota', () async {
      final resultado = await intentar(
        nivel: ClaveDeNivel.basico,
        yaGastados: 9,
      );
      expect(resultado, isA<SuNivelNoIncluyeEncuentro>());
      expect(
        resultado,
        isNot(isA<YaGastoElEncuentroDelMes>()),
        reason:
            'decirle que el mes está gastado implicaría que tenía uno que '
            'gastar',
      );
    });

    test('con el nivel cerrado NO se llega siquiera a contar', () async {
      final gastados = GastadosDeMentira();
      final plaza = unaPlaza();
      await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.basico),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        ahora: DateTime(2026, 12, 20),
      );
      expect(
        gastados.loQueSePidio,
        isEmpty,
        reason: 'la primera negativa gana: negarse antes de hacer nada',
      );
    });

    test('sin suscripción se le habla del nivel, no de una cuota', () async {
      final plaza = unaPlaza();
      expect(
        await reservarUnEncuentro(
          nadadorId: 'n-ana',
          cuentaId: 'u-ana',
          plazaId: plaza.id,
          plaza: plaza,
          suscripcion: null,
          plazas: PlazasDeMentira(),
          gastados: GastadosDeMentira(),
          ahora: DateTime(2026, 12, 20),
        ),
        isA<SuNivelNoIncluyeEncuentro>(),
      );
    });

    /// **El par que más fácil se confunde**, y confundirlo miente en las dos
    /// direcciones: `sin-plaza-libre` dice que a ÉL no le queda nada, y
    /// `encuentro-ya-gastado` que a ELLA no le queda nada.
    test('si otra llegó primero, ella SIGUE teniendo su encuentro', () async {
      final plaza = unaPlaza();
      final resultado = await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.premium),
        plazas: PlazasDeMentira(dejaReservar: false),
        gastados: GastadosDeMentira(),
        ahora: DateTime(2026, 12, 20),
      );
      expect(resultado, isA<NoQuedaPlazaLibre>());
      expect(
        resultado,
        isNot(isA<YaGastoElEncuentroDelMes>()),
        reason: 'lo que falta es una plaza, no su encuentro',
      );
    });

    test('perder la carrera NO le gasta el mes', () async {
      final gastados = GastadosDeMentira();
      final plaza = unaPlaza();
      await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.premium),
        plazas: PlazasDeMentira(dejaReservar: false),
        gastados: gastados,
        ahora: DateTime(2026, 12, 20),
      );
      expect(
        gastados.loQueSePidio.where((q) => q.startsWith('anotar')),
        isEmpty,
        reason: 'el apunte va DESPUÉS de que la plaza quede sostenida',
      );
    });
  });
}
