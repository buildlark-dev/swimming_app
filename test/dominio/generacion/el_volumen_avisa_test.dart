/// US5 de la 023 — el volumen avisa en vez de impedir (su hallazgo 3).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > Como entrenador: al generar un plan debe ser más flexible para aprobar
/// > cuando se trata de duración por minutos y distancia de piscina. Esto hay
/// > que corregirlo ya que para Precompetitivo no acepta sesiones de 60 min y
/// > solo está contando solicitudes de 25m de piscina. Hace el cálculo que
/// > mínimo deben ser 75min y esto no encaja con la realidad.
///
/// Recordaba 75 y eran 72 —1.800 m a 25 m/min— pero el defecto era el que
/// decía. Su decisión, textual: «Avisar, y que usted decida».
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/generacion/validacion_peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  PeticionGeneracion peticionDe({
    int minutos = 60,
    int piscina = 25,
    Categoria categoria = Categoria.precompetitivo,
  }) => PeticionGeneracion(
    categoria: categoria,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    faseAtr: FaseAtr.acumulacion,
    componenteAcentuado: 'Técnica de eficiencia',
    diasDisponibles: [
      DateTime(2026, 3, 2),
      DateTime(2026, 3, 4),
      DateTime(2026, 3, 6),
    ],
    longitudPiscina: piscina,
    duracionSesionMinutos: minutos,
  );

  group('T056 — una sesión de 60 minutos en Precompetitivo se genera', () {
    test('y eso es exactamente lo que él no podía hacer', () {
      final generador = Generador(biblioteca: cargarBibliotecaReal());
      final resultado = generador.generar(peticionDe());

      expect(
        resultado,
        isA<MicrocicloGenerado>(),
        reason: 'sigue rechazando los 60 minutos que él pidió desbloquear',
      );
    });

    test('y el aviso dice cuánto cabe, no solo que no cabe', () {
      final generador = Generador(biblioteca: cargarBibliotecaReal());
      final resultado =
          generador.generar(peticionDe(minutos: 20)) as MicrocicloGenerado;

      // **Se comprueba que hay avisos antes de mirar su contenido.** Una lista
      // vacía pasaría cualquier aserción sobre lo que no contiene.
      expect(resultado.avisos, isNotEmpty);
      expect(
        resultado.avisos.join(' '),
        contains('caben'),
        reason: 'su hallazgo pedía saber cuánto cabe, no solo que no cabe',
      );
    });

    test('y con minutos de sobra no avisa de nada', () {
      // **La otra mitad.** Un aviso puesto siempre pasaría la de arriba.
      final generador = Generador(biblioteca: cargarBibliotecaReal());
      final resultado =
          generador.generar(peticionDe(minutos: 120)) as MicrocicloGenerado;

      expect(
        resultado.avisos.where((a) => a.contains('caben')),
        isEmpty,
      );
    });
  });

  group('T060 — la tabla de ritmos que él confirmó', () {
    test('las cinco, con sus cifras', () {
      // Fijadas a propósito: nada las medía, así que doblarlas no rompía nada
      // y la próxima vez que alguien las toque tiene que ser aposta.
      expect(ritmoMedioMetrosPorMinuto, {
        Categoria.iniciacion: 25,
        Categoria.tecnificacion: 35,
        Categoria.precompetitivo: 50,
        Categoria.competitivo: 65,
        Categoria.altoRendimiento: 75,
      });
    });

    test('y cumple las dos lecturas de su frase', () {
      // Dijo «más bien debería poner 50/min». Eso se puede leer como «50 para
      // Precompetitivo» o como «50 de media», y la tabla cumple las dos.
      expect(ritmoMedioMetrosPorMinuto[Categoria.precompetitivo], 50);

      final suma = ritmoMedioMetrosPorMinuto.values.reduce((a, b) => a + b);
      expect(suma / ritmoMedioMetrosPorMinuto.length, 50);
    });
  });

  group('T063 — la piscina entra en la cuenta, y la larga es la lenta', () {
    test('50 m pide más minutos que 25 para el mismo volumen', () {
      // **Va en contra de lo que él buscaba y por eso se fija aquí.** En
      // piscina de 25 hay el doble de virajes, y un viraje empuja más rápido
      // que la brazada. Lo que le desbloquea los 60 minutos es que el volumen
      // avise, no esto.
      const corta = EstimacionDuracion(Categoria.precompetitivo);
      const larga = EstimacionDuracion(
        Categoria.precompetitivo,
        longitudPiscina: 50,
      );

      expect(larga.minutosPara(1800), greaterThan(corta.minutosPara(1800)));
    });

    test('pero poco: es un supuesto conservador', () {
      const corta = EstimacionDuracion(Categoria.precompetitivo);
      const larga = EstimacionDuracion(
        Categoria.precompetitivo,
        longitudPiscina: 50,
      );

      // 36 minutos frente a 37: menos de uno, que es lo que se dijo al
      // proponerlo.
      expect(larga.minutosPara(1800) - corta.minutosPara(1800), lessThan(3));
    });

    test('y 25 no se penaliza, que es la piscina de él', () {
      const corta = EstimacionDuracion(Categoria.precompetitivo);
      expect(corta.ritmoAjustado, 50);
    });

    test('y la validación la usa de verdad, no la ignora', () {
      // **El control de los tres de arriba.** `EstimacionDuracion` podía
      // aceptar la longitud y la validación seguir sin pasársela, que es
      // exactamente lo que pasaba antes: el campo existía en la petición y
      // nunca llegaba hasta aquí.
      const validacion = ValidacionPeticion();
      final enCorta = validacion.avisos(peticionDe(minutos: 30, piscina: 25));
      final enLarga = validacion.avisos(peticionDe(minutos: 30, piscina: 50));

      expect(enCorta, isNotEmpty);
      expect(enLarga, isNotEmpty);
      expect(
        enLarga.single.explicacion,
        isNot(enCorta.single.explicacion),
        reason: 'la longitud de piscina no llegó a la cuenta',
      );
    });
  });
}
