/// La auditoría mide una semana contra el objetivo de esa semana.
///
/// **T045.** `CriterioIntensidadesFase` compara un `Plan` con el envolvente
/// publicado de su fase, y un plan generado **es una semana**. Mientras todas
/// las semanas de un mesociclo eran iguales, eso funcionaba.
///
/// Con la progresión no. Una primera semana correcta de Acumulación es A1-A2
/// pura —así son las suyas— así que su Z3 es 0% contra un envolvente que pide
/// 6-10%. El criterio empezaría a suspender semanas correctas, y **un criterio
/// que suspende trabajo bueno lo afloja el siguiente que se lo encuentra**:
/// así es como un control de verdad se convierte en un sello.
///
/// Lo que cambia es contra qué compara, no cuánto exige. Un plan que declara
/// dónde cae en su mesociclo se mide contra el objetivo de su semana; uno que
/// no lo declara —escrito a mano, o salido del editor— se sigue midiendo
/// contra el envolvente, exactamente como antes.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/auditoria/criterios.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  const criterio = CriterioIntensidadesFase();

  Plan semanaDe({int? semana, int? deCuantas}) {
    final resultado = Generador(biblioteca: biblioteca).generar(
      PeticionGeneracion(
        categoria: Categoria.precompetitivo,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        faseAtr: FaseAtr.acumulacion,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          DateTime(2026, 12, 7),
          DateTime(2026, 12, 9),
          DateTime(2026, 12, 11),
        ],
        longitudPiscina: 25,
        duracionSesionMinutos: 240,
        semanaDelMesociclo: semana,
        semanasDelMesociclo: deCuantas,
      ),
    );

    return (resultado as MicrocicloGenerado).plan;
  }

  group('una semana correcta no suspende por ser la primera', () {
    test('la primera de una Acumulación de cuatro cumple', () {
      final evaluado = criterio.evaluar(semanaDe(semana: 1, deCuantas: 4));

      expect(
        evaluado.cumple,
        isTrue,
        reason:
            'la primera semana de su Acumulación es A1-A2 pura a propósito, y '
            'el criterio la suspende: «${evaluado.observacion}»',
      );
    });

    test('y ninguna de las cuatro suspende', () {
      for (var semana = 1; semana <= 4; semana++) {
        final evaluado = criterio.evaluar(
          semanaDe(semana: semana, deCuantas: 4),
        );

        expect(
          evaluado.cumple,
          isTrue,
          reason: 'la semana $semana suspende: «${evaluado.observacion}»',
        );
      }
    });
  });

  group('EL CONTROL: sin posición declarada, el envolvente sigue mandando', () {
    test('un plan suelto se mide como se medía', () {
      // La mitad de la app que esta feature no toca: el editor y cualquier
      // plan escrito a mano. Si esto cambiara, se habría aflojado el criterio
      // para todos en lugar de precisar contra qué compara.
      final evaluado = criterio.evaluar(semanaDe());

      expect(evaluado.cumple, isTrue);
      expect(
        evaluado.observacion,
        isNotEmpty,
        reason: 'un criterio que no dice nada no está midiendo nada',
      );
    });

    test('y el criterio sigue sabiendo suspender', () {
      // Sin esto, lo de arriba pasaría con un criterio que aprobara todo. Un
      // plan de una categoría que usa ATR y sin fase declarada no cumple.
      final conFase = semanaDe();
      final sinFase = Plan(
        nombre: conFase.nombre,
        categoria: conFase.categoria,
        estiloObjetivo: conFase.estiloObjetivo,
        pruebaObjetivo: conFase.pruebaObjetivo,
        longitudPiscina: conFase.longitudPiscina,
        microciclos: conFase.microciclos,
        sesiones: conFase.sesiones,
      );

      expect(
        criterio.evaluar(sinFase).cumple,
        isFalse,
        reason: 'Precompetitivo usa ATR y el plan no declara fase',
      );
    });
  });
}
