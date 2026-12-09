/// La sesión no sale en migas.
///
/// El recorrido del 2026-12-08 encontró series que nadie escribiría, y la
/// escritura por distancias arregló las gordas —`650 O. KICK`, `11×50`, el
/// `575` suelto—. Lo que quedaba era más fino y venía de otro sitio: **el
/// bloque se troceaba por zona y por estilo antes de escribirse**, así que la
/// rotación de cuatro drills arrancaba de nuevo en cada trozo:
///
/// ```
/// 50 BAND (A1)       ← el mismo ejercicio, dos líneas
/// 25 BAND (A1)       ← partidas por dónde cayó el corte de zona
/// 50 RUT L (A1)
/// 25 RUT L (A1)
/// 50 COORD PL-BP (A1)
/// 25 COORD PL-BP (A1)
/// ```
///
/// El entrenador lo pidió arreglado el 2026-12-08, y lo que esto vigila es que
/// no vuelva. Tres cosas, y las tres son medibles:
///
/// 1. **Ningún ejercicio sale dos veces seguidas** en la misma parte y la misma
///    zona. Eso es la firma exacta del corte.
/// 2. **La mayoría de las líneas son series**, no largos sueltos.
/// 3. **Los drills se reparten entre los ejercicios elegidos**, con cuentas
///    parecidas, como su `8×50 TEC E`: cuatro ejercicios, dos cada uno.
///
/// El volumen y los porcentajes de zona los vigilan otras pruebas, y siguen
/// exactos: esto es sobre cómo se lee.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  /// Todas las sesiones que las cinco categorías y sus fases saben generar.
  List<Sesion> todasLasSesiones() {
    final sesiones = <Sesion>[];

    for (final categoria in Categoria.values) {
      for (final fase in categoria.usaAtr ? FaseAtr.values : <FaseAtr?>[null]) {
        final resultado = Generador(biblioteca: biblioteca).generar(
          PeticionGeneracion(
            categoria: categoria,
            estiloObjetivo: Estilo.libre,
            pruebaObjetivo: '400 Libre',
            faseAtr: fase,
            componenteAcentuado: 'Base aerobia',
            diasDisponibles: [
              DateTime(2026, 12, 8),
              DateTime(2026, 12, 10),
              DateTime(2026, 12, 12),
            ],
            longitudPiscina: 25,
            duracionSesionMinutos: 300,
            semanaDelMesociclo: 1,
            semanasDelMesociclo: 4,
          ),
        );

        if (resultado is MicrocicloGenerado) {
          sesiones.addAll(resultado.plan.sesiones);
        }
      }
    }

    return sesiones;
  }

  test('ningún ejercicio sale dos veces seguidas en la misma zona', () {
    // Es la firma del corte por zona y estilo: el mismo drill partido en dos
    // líneas porque el trozo se acabó en medio.
    final repetidos = <String>[];

    for (final sesion in todasLasSesiones()) {
      for (final parte in sesion.partes) {
        Serie? anterior;

        for (final serie in parte.series) {
          final mismo =
              anterior != null &&
              anterior.ejercicio != null &&
              anterior.ejercicio == serie.ejercicio &&
              anterior.zona == serie.zona &&
              anterior.estilo == serie.estilo;

          if (mismo) {
            repetidos.add(
              '${parte.tipo.nombre}: ${serie.ejercicio!.nombreParaPlan} '
              'partido en ${anterior.repeticiones}×${anterior.distancia} + '
              '${serie.repeticiones}×${serie.distancia}',
            );
          }

          anterior = serie;
        }
      }
    }

    expect(repetidos, isEmpty);
  });

  test('dos líneas seguidas no son el mismo nado partido', () {
    // **Esta prueba midió lo contrario durante un rato, y estaba mal.**
    // Contaba las líneas de una sola repetición y pedía que fueran pocas, como
    // si un largo suelto fuera el defecto. El entrenador lo corrigió el
    // 2026-12-09: un nado seguido se escribe cerrado, y `325` es una línea
    // buena. Lo que sí es un defecto es la misma cosa escrita dos veces porque
    // el corte cayó en medio: `5×50 Nado Libre (A1)` y debajo
    // `3×25 Nado Libre (A1)` son un solo rato de nado partido en dos.
    final partidos = <String>[];

    for (final sesion in todasLasSesiones()) {
      for (final parte in sesion.partes) {
        Serie? anterior;

        for (final serie in parte.series) {
          // Dos líneas del mismo nado **que cabrían en una**. La compuesta de
          // distancias distintas sí se lee —`400 + 4×100 + 8×50` es su propio
          // ejemplo— y un `12×50 + 50` tampoco se puede juntar, porque trece
          // repeticiones no las escribe nadie. Lo que no tiene excusa es la
          // misma distancia dos veces cuando la suma cabe en una serie.
          final mismoNado =
              anterior != null &&
              anterior.ejercicio == null &&
              serie.ejercicio == null &&
              anterior.zona == serie.zona &&
              anterior.estilo == serie.estilo &&
              anterior.distancia == serie.distancia &&
              anterior.repeticiones + serie.repeticiones <= 12;

          if (mismoNado) {
            partidos.add(
              '${parte.tipo.nombre}: ${anterior.repeticiones}×'
              '${anterior.distancia} + ${serie.repeticiones}×'
              '${serie.distancia} del mismo nado',
            );
          }

          anterior = serie;
        }
      }
    }

    expect(partidos, isEmpty);
  });

  test('el cierre también se escribe cerrado', () {
    // El cierre es nado continuo de recuperación: `175 REC Nado Libre` y no
    // `7×25`.
    for (final sesion in todasLasSesiones()) {
      final cierre = sesion.parteDe(TipoParte.cierre);
      if (cierre.series.isEmpty) continue;

      expect(
        cierre.series.first.repeticiones,
        1,
        reason: 'el cierre salió por repeticiones',
      );
    }
  });

  test('la apertura es una línea cerrada, no dos de repeticiones', () {
    // Su ejemplo, literal: «si al inicio es 300 de Crol suave se escriben los
    // 300 cerrados y no 6x50 o 5x50 y en otra línea 3x25».
    for (final sesion in todasLasSesiones()) {
      final inicial = sesion.parteDe(TipoParte.inicial);
      if (inicial.series.isEmpty) continue;

      final primera = inicial.series.first;
      expect(
        primera.repeticiones,
        1,
        reason:
            'la apertura salió como ${primera.repeticiones}×'
            '${primera.distancia} en lugar de cerrada',
      );
    }
  });

  test('los drills se reparten, con cuentas parecidas', () {
    // Su `8×50 TEC E` son cuatro ejercicios con dos repeticiones cada uno. Lo
    // que esto descarta es que uno se lleve doce y los otros tres un resto.
    for (final sesion in todasLasSesiones()) {
      for (final parte in sesion.partes) {
        final tecnicas = parte.series.where((s) => s.ejercicio != null);
        if (tecnicas.length < 2) continue;

        final cuentas = tecnicas.map((s) => s.repeticiones).toList()..sort();
        final menor = cuentas.first;
        final mayor = cuentas.last;

        expect(
          mayor - menor,
          lessThanOrEqualTo(6),
          reason:
              '${parte.tipo.nombre}: un ejercicio hace $mayor repeticiones y '
              'otro $menor',
        );
      }
    }
  });

  test('EL CONTROL: una parte de una sola serie no cuenta como repartida', () {
    // Si lo de arriba pasara con partes de una línea, no estaría midiendo nada.
    final conVariasTecnicas = [
      for (final sesion in todasLasSesiones())
        for (final parte in sesion.partes)
          if (parte.series.where((s) => s.ejercicio != null).length >= 3) parte,
    ];

    expect(conVariasTecnicas, isNotEmpty);
  });
}
