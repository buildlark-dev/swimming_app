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

  test('la mayoría de las líneas son series, no largos sueltos', () {
    final series = [
      for (final sesion in todasLasSesiones())
        for (final parte in sesion.partes) ...parte.series,
    ];

    expect(series, isNotEmpty);

    final sueltas = series.where((s) => s.repeticiones == 1).length;
    final proporcion = sueltas * 100 / series.length;

    // Antes del arreglo pasaban de la mitad. Alguna queda —el resto de la
    // reserva que cada zona le deja al estilo objetivo— y eso está medido en
    // `_reparteEnZonas`.
    expect(
      proporcion,
      lessThan(35),
      reason: '$sueltas de ${series.length} líneas son un largo suelto',
    );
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
