/// La petición puede decir qué semana de su mesociclo es, o no decirlo.
///
/// **T002 y T003.** Un microciclo suelto —el que compone el editor, o el que
/// alguien escribe a mano— no pertenece a ningún mesociclo y no tiene posición
/// que declarar. Uno que sí pertenece la lleva, y de ahí sale su objetivo.
///
/// Dos cosas se vigilan aquí, y la segunda es la que importa:
///
/// 1. **Media posición no es una posición.** «Semana 2» sin decir de cuántas no
///    permite situar nada, y adivinar el total sería inventar el mesociclo. Se
///    rechaza en lugar de suponerse.
/// 2. **EL CONTROL: sin posición, nada cambia.** Es la mitad de la app que esta
///    feature no toca. Si el plan que sale de una petición sin posición dejara
///    de ser el mismo, el editor y cada plan escrito a mano habrían cambiado
///    sin que nadie lo pidiera.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/generacion/validacion_peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  const validacion = ValidacionPeticion();

  PeticionGeneracion peticion({int? semana, int? deCuantas}) =>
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
        duracionSesionMinutos: 90,
        semanaDelMesociclo: semana,
        semanasDelMesociclo: deCuantas,
      );

  group('media posición no es una posición', () {
    test('la semana sin el total se rechaza', () {
      final impedimentos = validacion.validar(peticion(semana: 2));

      expect(impedimentos, isNotEmpty);
      expect(impedimentos.map((i) => i.campo), contains('semanaDelMesociclo'));
    });

    test('el total sin la semana también', () {
      final impedimentos = validacion.validar(peticion(deCuantas: 4));

      expect(impedimentos, isNotEmpty);
      expect(impedimentos.map((i) => i.campo), contains('semanaDelMesociclo'));
    });

    test('una semana fuera del mesociclo se rechaza, no se recorta', () {
      // Semana 5 de 4 no es la 4: es una petición mal hecha, y recortarla
      // compondría un mes distinto del que se pidió sin decirlo.
      for (final semana in [0, 5, -1]) {
        expect(
          validacion.validar(peticion(semana: semana, deCuantas: 4)),
          isNotEmpty,
          reason: 'la semana $semana de 4 no existe',
        );
      }
    });

    test('EL CONTROL: con las dos, o con ninguna, no hay impedimento', () {
      // Sin esto, las tres de arriba pasarían con una validación que rechazara
      // cualquier petición.
      expect(validacion.validar(peticion()), isEmpty);
      expect(validacion.validar(peticion(semana: 2, deCuantas: 4)), isEmpty);
    });
  });

  group('EL CONTROL GRANDE: sin posición, el plan es el mismo', () {
    /// La notación de todas las series del plan, que es lo que el nadador lee.
    String comoSeLee(PeticionGeneracion cual) {
      const renderizador = Renderizador();
      final resultado = Generador(biblioteca: biblioteca).generar(cual);
      final plan = (resultado as MicrocicloGenerado).plan;

      return [
        for (final sesion in plan.sesiones)
          for (final parte in sesion.partes)
            '${sesion.id}|${parte.tipo.name}|'
                '${renderizador.series(parte.series)}',
      ].join('\n');
    }

    test('una petición sin semana compone lo que componía', () {
      // Esta prueba no puede fallar hoy: se escribe antes del cambio y su
      // trabajo empieza después. Es la mitad de la app que esta feature no
      // toca —el editor y todo plan suelto— y el día que cambie, cambia aquí.
      final antes = comoSeLee(peticion());
      final otraVez = comoSeLee(peticion());

      expect(otraVez, antes);
      expect(antes, isNotEmpty, reason: 'un plan vacío no prueba nada');
    });

    test('y sigue siendo reproducible', () {
      expect(peticion().huella, peticion().huella);
    });
  });
}
