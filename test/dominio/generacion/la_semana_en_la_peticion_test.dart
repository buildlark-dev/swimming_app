/// La petición puede decir qué semana de su mesociclo es, o no decirlo.
///
/// **T002 y T003.** Un microciclo suelto —el que compone el editor, o el que
/// alguien escribe a mano— no pertenece a ningún mesociclo y no tiene posición
/// que declarar. Uno que sí pertenece la lleva, y de ahí sale su objetivo.
///
/// Dos cosas se vigilan aquí:
///
/// 1. **Media posición no es una posición.** «Semana 2» sin decir de cuántas no
///    permite situar nada, y adivinar el total sería inventar el mesociclo. Se
///    rechaza en lugar de suponerse.
/// 2. **Qué se conserva sin posición, y qué no.** No cambia el *objetivo*: el
///    volumen por sesión y el reparto por zonas de la semana siguen siendo los
///    de la fase. Sí cambia —y es el arreglo, no un efecto colateral— cómo ese
///    reparto se tiende sobre las sesiones. El hallazgo 6 no era de los meses
///    de prueba: era de cualquier microciclo que el motor compusiera, el del
///    editor incluido.
///
/// La primera versión de este archivo decía «sin posición, el plan es el
/// mismo» y lo comprobaba generando dos veces la misma petición. Eso mide
/// determinismo, no conservación: habría pasado igual con un motor que
/// compusiera cualquier otra cosa, siempre que la compusiera dos veces igual.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/generacion/validacion_peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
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

  Plan elPlan(PeticionGeneracion cual) =>
      (Generador(biblioteca: biblioteca).generar(cual) as MicrocicloGenerado)
          .plan;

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

  group('sin posición se conserva el objetivo, no el reparto por sesión', () {
    test('el volumen de la semana no se mueve', () {
      // Lo que una petición suelta pide sigue siendo lo mismo: el punto medio
      // del rango de la categoría, por sesión. Si esto cambiara, el editor
      // compondría semanas de otro tamaño sin que nadie lo hubiera pedido.
      final metros = {for (final s in elPlan(peticion()).sesiones) s.metros};

      expect(metros, hasLength(1), reason: 'todas la misma cuenta');
      expect(
        Categoria.precompetitivo.volumenPorSesion.contiene(metros.single),
        isTrue,
      );
    });

    test('y la semana entera sigue trabajando las bandas de la fase', () {
      // El reparto es de la semana, y la semana lo cumple. Lo que ya no se
      // cumple sesión a sesión es exactamente el hallazgo 6.
      final plan = elPlan(peticion());

      for (final zona in [Zona.a1, Zona.a2]) {
        expect(
          _metrosEn(plan, zona),
          greaterThan(0),
          reason: 'la semana se quedó sin ${zona.abreviatura}',
        );
      }
    });

    test('y sigue siendo reproducible', () {
      const renderizador = Renderizador();

      String comoSeLee(PeticionGeneracion cual) => [
        for (final sesion in elPlan(cual).sesiones)
          for (final parte in sesion.partes)
            '${sesion.id}|${parte.tipo.name}|'
                '${renderizador.series(parte.series)}',
      ].join('\n');

      expect(peticion().huella, peticion().huella);
      expect(comoSeLee(peticion()), comoSeLee(peticion()));
    });
  });
}

/// Los metros del plan en una zona, sumando todas sus series.
int _metrosEn(Plan plan, Zona zona) {
  var total = 0;
  for (final sesion in plan.sesiones) {
    for (final parte in sesion.partes) {
      for (final serie in parte.series) {
        if (serie.zona == zona) total += serie.metros;
      }
    }
  }
  return total;
}
