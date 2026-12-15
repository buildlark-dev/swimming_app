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

  group('lo firmado y lo entregado **también**, desde el 2026-12-15', () {
    // Este grupo decía lo contrario hasta su hallazgo 5. Afirmaba que un plan
    // aprobado no se borra porque lleva su firma, y que uno publicado es lo
    // que alguien está entrenando. Los dos motivos eran buenos y dejaban sin
    // salida justo los planes que él quería quitar.
    //
    // Él lo decidió advertido: se le dijo que puede dejar a una nadadora sin
    // el plan que estaba siguiendo, y lo eligió igual.

    test('un plan firmado se puede borrar', () {
      expect(plan(estado: EstadoPlan.aprobado).sePuedeBorrar, isTrue);
    });

    test('y uno entregado también', () {
      expect(plan(estado: EstadoPlan.publicado).sePuedeBorrar, isTrue);
    });

    test('**pero borrar no es editar**: lo firmado sigue sin modificarse', () {
      // El FR-025 de la feature 001 no es nuestro para derogarlo. Quitar un
      // plan entero deja un hueco que se ve; modificarlo por detrás deja una
      // firma sobre un contenido que ya no es el que se firmó.
      //
      // La regla de Firestore mantiene esa diferencia, y la prueba de reglas
      // de esta feature la fija. Aquí se fija que el dominio **sigue sabiendo**
      // que esos dos estados son inmutables, para que nadie lea el permiso de
      // borrado como permiso de edición.
      expect(EstadoPlan.aprobado.esInmutable, isTrue);
      expect(EstadoPlan.publicado.esInmutable, isTrue);
      expect(EstadoPlan.borrador.esInmutable, isFalse);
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

    test('y es el único motivo que queda, porque es el único que queda', () {
      // Hasta el 2026-12-15 esta prueba era el control de la de arriba: había
      // dos motivos para negarse —la firma y el macrociclo— y comprobaba que
      // no se diera el equivocado. Desde su hallazgo 5 solo queda uno, así que
      // lo que se fija ahora es que **se da ese**, y no una frase sobre firmas
      // que ya no niega nada.
      final dice = noSeBorra(plan(macrocicloId: 'macro-1'));

      expect(dice, contains('macrociclo'));
      expect(
        dice,
        isNot(contains('firma')),
        reason: 'la firma dejó de impedir el borrado: decirlo lo despista',
      );
    });
  });
}
