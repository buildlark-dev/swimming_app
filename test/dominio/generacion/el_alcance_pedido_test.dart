/// Qué alcance se está pidiendo: unos días o el macrociclo entero (T003, 017).
///
/// **Escrito antes de tocar `peticion.dart`.** Es el campo del que cuelga toda
/// la feature: lo que decide a dónde va la petición, no cómo se ve un widget.
/// Por eso vive en el dominio y no en el estado de una pantalla — un indicador
/// solo de pantalla sería invisible para cualquier prueba que ejercite el
/// dominio.
///
/// **Lo que de verdad protege este archivo** no es que el campo exista, sino
/// que *no decir nada siga significando lo de siempre*. Una petición escrita
/// antes de la 017 no menciona el alcance, y tiene que seguir produciendo
/// exactamente el mismo plan. Su control (T006) pone el macrociclo de valor por
/// defecto y mide cuántas pruebas ya escritas se caen.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';

PeticionGeneracion peticion({AlcancePedido alcance = AlcancePedido.unosDias}) => PeticionGeneracion(
  categoria: Categoria.competitivo,
  estiloObjetivo: Estilo.libre,
  pruebaObjetivo: '100',
  faseAtr: FaseAtr.acumulacion,
  componenteAcentuado: 'Técnica',
  diasDisponibles: List.generate(
    3,
    (i) => DateTime(2026, 3, 2).add(Duration(days: i)),
  ),
  longitudPiscina: 25,
  duracionSesionMinutos: 90,
  alcance: alcance,
);

void main() {
  group('T003 — el alcance que se pide', () {
    test('no decir nada es pedir los días, que es lo de siempre', () {
      // **Construida a mano y sin el ayudante, a propósito.** El ayudante tiene
      // su propio valor por defecto, así que pasar por él mediría el ayudante y
      // no la petición: la prueba seguiría verde aunque el defecto de verdad
      // cambiara. Aquí se omite el argumento de verdad.
      final sinDecirlo = PeticionGeneracion(
        categoria: Categoria.competitivo,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '100',
        faseAtr: FaseAtr.acumulacion,
        componenteAcentuado: 'Técnica',
        diasDisponibles: [DateTime(2026, 3, 2)],
        longitudPiscina: 25,
        duracionSesionMinutos: 90,
      );

      expect(sinDecirlo.alcance, AlcancePedido.unosDias);
    });

    test('se puede pedir el macrociclo entero', () {
      expect(
        peticion(alcance: AlcancePedido.macrociclo).alcance,
        AlcancePedido.macrociclo,
      );
    });

    test('y no hay un tercer alcance', () {
      // Las semanas NO son un alcance. Se deciden en la pantalla de estructura,
      // que es donde ya viven: un número de semanas aquí sería una segunda
      // fuente de la misma verdad (FR-001, data-model).
      expect(AlcancePedido.values, hasLength(2));
    });

    test('pedir el macrociclo no toca los días disponibles', () {
      // Los días siguen diciendo qué días de la semana entrena, que es dato
      // que el macrociclo también necesita: `EstructuraConfirmada` los recibe
      // como `diasPorSemana`. Pedir el macrociclo no los borra.
      final p = peticion(alcance: AlcancePedido.macrociclo);
      expect(p.diasDisponibles, hasLength(3));
    });
  });
}
