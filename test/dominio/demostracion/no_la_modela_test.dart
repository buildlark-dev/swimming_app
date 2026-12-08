/// El mes no la modela, y no hay dónde decir lo contrario.
///
/// **FR-013 y SC-006, y por qué merecen pruebas propias.** El principio IV
/// respalda este mes con una frase concreta: fijada la estructura, lo que
/// derive de ella no deja criterio que delegar. Pero los pasos 2 y 3 de la
/// metodología —modelar la prueba y modelar al nadador— siguen siendo del
/// entrenador, y él los dio **sobre la estructura, antes de que ella
/// existiera**.
///
/// Así que un mes de demostración no está modelado sobre ella, y la forma
/// honesta de garantizarlo no es acordarse de no hacerlo: es **no tener dónde**.
/// `armarElMes` no recibe ningún argumento que pueda convertirse en un modelo
/// suyo, y `MesDeDemostracion` no tiene campo donde guardarlo.
///
/// El control de todo esto: `EstructuraConfirmada` —la del macrociclo, que sí
/// lleva los dos modelos— y `EstructuraDeDemostracion` son **tipos distintos**,
/// y ninguno vale por el otro. Confundirlos es lo que haría falta para colar un
/// modelo aquí.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  MesDeDemostracion armar() =>
      (armarElMes(
                estructura: estructuraDePrueba(),
                nadadorId: 'n-ana',
                longitudPiscina: 25,
                empieza: DateTime(2026, 12, 7),
                diasQueEntrena: diasDePrueba(),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  group('el mes no tiene dónde guardar un modelo de ella', () {
    test('ni del nadador ni de la prueba', () {
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('modeloDelNadador')),
      );
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('modeloDeLaPrueba')),
      );
    });

    test('ni diagnóstico, ni lesiones, ni historial', () {
      // Lo que el motor sí acepta de un nadador con entrenador, y aquí no
      // llega: sin diagnóstico no se inventan errores, y sin lesiones no se
      // simula criterio clínico.
      for (final campo in [
        'diagnosticoTecnico',
        'lesiones',
        'historial',
        'marcas',
        'registros',
      ]) {
        expect(
          MesDeDemostracion.camposDeclarados,
          isNot(contains(campo)),
          reason: '`$campo` abriría la puerta a decir que es para ella',
        );
      }
    });

    test('tampoco la estructura: ni ahí hay modelos', () {
      expect(
        EstructuraDeDemostracion.camposDeclarados,
        isNot(contains('modeloDelNadador')),
      );
      expect(
        EstructuraDeDemostracion.camposDeclarados,
        isNot(contains('modeloDeLaPrueba')),
      );
    });

    test('y las listas de campos no pasan por vacías', () {
      // Sin esto, las tres de arriba pasarían sobre dos listas vacías.
      expect(
        MesDeDemostracion.camposDeclarados,
        containsAll(<String>['nadadorId', 'estructuraId', 'plan']),
      );
      expect(
        EstructuraDeDemostracion.camposDeclarados,
        containsAll(<String>['categoria', 'componenteAcentuado', 'titulo']),
      );
    });
  });

  group('lo único de ella que entra es su piscina', () {
    test('el plan se compuso con su longitud y con nada más suyo', () {
      final mes = armar();

      expect(mes.longitudPiscina, 25);
      // La prueba objetivo y el estilo vienen de la estructura, no de su ficha
      // (FR-009b): una desconocida no tiene ninguna de las dos.
      expect(mes.plan.pruebaObjetivo, '200 Libre');
      expect(mes.plan.estiloObjetivo, Estilo.libre);
      expect(mes.plan.categoria, Categoria.precompetitivo);
    });

    test('el plan es para su categoría, y así lo dice', () {
      // SC-006. Lo que se puede afirmar del plan es su categoría; lo que no se
      // puede afirmar es que esté hecho para ella.
      final mes = armar();

      expect(mes.plan.categoria, estructuraDePrueba().categoria);
      expect(mes.confirmadaPor, 'Sebastián Gallón');
    });
  });

  group('EL CONTROL: los dos tipos de estructura no se confunden', () {
    test('una estructura de demostración no es una `EstructuraConfirmada`', () {
      final demostracion = estructuraDePrueba();

      // ignore: unnecessary_type_check
      expect(demostracion is EstructuraConfirmada, isFalse);
      expect(demostracion, isNot(isA<EstructuraConfirmada>()));
    });

    test(
      'y la del macrociclo sí lleva los dos modelos, que es la diferencia',
      () {
        // Si este control fallara, el de arriba no diría nada: estaría
        // comprobando que dos tipos cualesquiera son distintos.
        final hoy = DateTime(2026, 12, 6);
        final propuesto = esqueletoParaMacrociclo(
          fechaDeCompetencia: hoy.add(const Duration(days: 98)),
          hoy: hoy,
          categoria: Categoria.precompetitivo,
        );

        final confirmada = EstructuraConfirmada(
          // **Los dos modelos, obligatorios y escritos por él.** Esa es la
          // diferencia: aquí los aporta el entrenador para *esta* nadadora, y
          // una estructura de demostración se firma antes de que exista nadie.
          modeloDeLaPrueba: '200 libre: umbral alto, viraje y salida.',
          modeloDelNadador: 'Crol dominante, pierde el agarre al fatigarse.',
          bloques: propuesto.bloques,
          confirmadaEn: hoy,
          diasPorSemana: const [1, 3, 5],
          duracionSesionMinutos: 90,
          longitudPiscina: 25,
        );

        expect(confirmada, isA<EstructuraConfirmada>());
        expect(confirmada.modeloDelNadador, isNotEmpty);
        expect(confirmada, isNot(isA<EstructuraDeDemostracion>()));
      },
    );
  });
}
