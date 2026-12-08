/// Qué plan se puede borrar, y por qué los demás no.
///
/// **Hallazgo 2 del recorrido de la PWA.** El generador deja borradores en `Ver
/// Plan` y no había por dónde quitarlos, así que la lista crecía con planes que
/// él no iba a firmar nunca.
///
/// La condición vive en el dominio y no en la pantalla, por dos razones:
///
/// 1. La pantalla no es el único camino. El repositorio la vuelve a comprobar
///    contra lo guardado, y la regla de Firestore la comprueba por su lado.
/// 2. Es una propiedad de un plan, no de una lista: se puede probar sin pintar
///    nada.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

void main() {
  Plan plan({EstadoPlan estado = EstadoPlan.borrador, String? macrocicloId}) =>
      Plan(
        id: 'p1',
        nombre: 'Microciclo de base',
        categoria: Categoria.precompetitivo,
        estiloObjetivo: Estilo.libre,
        estado: estado,
        versionMetodologia: '3.6.0',
        macrocicloId: macrocicloId,
      );

  group('un borrador suelto sí', () {
    test('y es el caso que el hallazgo 2 pedía', () {
      expect(plan().sePuedeBorrar, isTrue);
    });
  });

  group('lo firmado y lo entregado no', () {
    test('un plan aprobado lleva su firma', () {
      // Principio IV: la firma es lo que no se delega, y borrarla la borra.
      expect(plan(estado: EstadoPlan.aprobado).sePuedeBorrar, isFalse);
    });

    test('un plan publicado es lo que alguien está entrenando', () {
      expect(plan(estado: EstadoPlan.publicado).sePuedeBorrar, isFalse);
    });

    test('y la regla de Firestore dice lo mismo', () {
      // `allow delete: if esEntrenador() && !planExistenteEsInmutable()`, desde
      // la feature 001. Si estas dos se separaran, la pantalla ofrecería algo
      // que el servidor va a negar.
      for (final estado in EstadoPlan.values) {
        expect(
          plan(estado: estado).sePuedeBorrar,
          !estado.esInmutable,
          reason: '${estado.nombre} no coincide con la regla del servidor',
        );
      }
    });
  });

  group('un mesociclo de un macrociclo tampoco', () {
    test('aunque esté en borrador', () {
      // El macrociclo guarda los identificadores de sus mesociclos: borrar uno
      // desde la lista de planes lo dejaría apuntando a un plan que no existe,
      // y nada fallaría hasta que alguien lo abriera.
      expect(plan(macrocicloId: 'macro-1').sePuedeBorrar, isFalse);
    });

    test('y se dice que se quita desde su macrociclo', () {
      expect(noSeBorra(plan(macrocicloId: 'macro-1')), contains('macrociclo'));
    });

    test('mientras que lo firmado se explica por su firma', () {
      // EL CONTROL de la de arriba: una frase única pasaría las dos.
      final dice = noSeBorra(plan(estado: EstadoPlan.aprobado));

      expect(dice, contains('firma'));
      expect(
        dice,
        isNot(contains('macrociclo')),
        reason: 'decirle el motivo equivocado lo manda a buscar donde no es',
      );
    });
  });
}
