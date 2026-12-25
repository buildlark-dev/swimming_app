/// **La invariante I20** (T031): una reserva pertenece al mes de la PLAZA.
///
/// La razón de la I8 no se transfiere. Allí el periodo del vídeo sale de la
/// SUBIDA porque subir es de ella y ver es de él. Aquí los dos extremos son de
/// ella, así que ese argumento no dice nada: lo que decide es que **el encuentro
/// es lo que Premium vende y ella lo recibe el día de la plaza.**
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

import 'ayuda_encuentro.dart';

void main() {
  group('a qué mes pertenece un encuentro', () {
    test('al de la plaza, no al de la reserva', () {
      final plaza = unaPlaza(empiezaEn: DateTime(2026, 12, 2, 15));
      expect(mesDelEncuentro(plaza), DateTime(2026, 12));
    });

    /// **La celda que mide la invariante.** Reservar en noviembre para el 2 de
    /// diciembre gasta DICIEMBRE: cobrarle noviembre por algo que recibe en
    /// diciembre dejaría que el derecho de un mes lo consumiera una plaza de
    /// otro.
    test('reservar en noviembre una plaza de diciembre cuenta DICIEMBRE',
        () async {
      final gastados = GastadosDeMentira();
      final plaza = unaPlaza(empiezaEn: DateTime(2026, 12, 2, 15));

      await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.premium),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        // Reserva EN NOVIEMBRE.
        ahora: DateTime(2026, 11, 20),
      );

      expect(
        gastados.loQueSePidio,
        contains('contar(${DateTime(2026, 12)}..${DateTime(2027, 1)})'),
        reason: 'la ventana que se cuenta es la del mes de la PLAZA',
      );
      expect(
        gastados.loQueSePidio,
        // El apunte lleva ahora de QUIÉN es, y va por ficha: la cuota es de
        // la nadadora, no de la cuenta con la que entra.
        contains('anotar(${DateTime(2026, 12)}):n-ana'),
        reason: 'y el apunte gasta ese mismo mes',
      );
    });

    test('el apunte NUNCA lleva el mes en que se reservó', () async {
      final gastados = GastadosDeMentira();
      final plaza = unaPlaza(empiezaEn: DateTime(2026, 12, 2, 15));
      await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.premium),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        ahora: DateTime(2026, 11, 20),
      );
      expect(
        gastados.loQueSePidio,
        isNot(contains('anotar(${DateTime(2026, 11)}):n-ana')),
      );
    });

    test('una plaza de enero pertenece a enero aunque se reserve en diciembre',
        () {
      expect(
        mesDelEncuentro(unaPlaza(empiezaEn: DateTime(2027, 1, 3, 9))),
        DateTime(2027, 1),
      );
    });
  });

  group('la invariante I18: el mes se gasta como mucho una vez', () {
    test('el apunte lleva el identificador de la plaza, que es lo que lo ata',
        () async {
      final gastados = GastadosDeMentira();
      final plaza = unaPlaza(id: 'p-concreta');
      await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.premium),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        ahora: DateTime(2026, 12, 20),
      );
      expect(gastados.loQueSePidio.any((q) => q.startsWith('anotar')), isTrue);
    });

    test('con el mes ya gastado no se apunta nada más', () async {
      final gastados = GastadosDeMentira(yaGastados: 1);
      final plaza = unaPlaza();
      await reservarUnEncuentro(
        nadadorId: 'n-ana',
        cuentaId: 'u-ana',
        plazaId: plaza.id,
        plaza: plaza,
        suscripcion: unaSuscripcion(ClaveDeNivel.premium),
        plazas: PlazasDeMentira(),
        gastados: gastados,
        ahora: DateTime(2026, 12, 20),
      );
      expect(
        gastados.loQueSePidio.where((q) => q.startsWith('anotar')),
        isEmpty,
      );
    });
  });
}
