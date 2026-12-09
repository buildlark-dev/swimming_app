/// La sesión abre nadando, no con un drill en frío.
///
/// **T063.** Sus hojas empiezan la parte inicial con `300 Nado Libre (A1)` y
/// solo después ponen la técnica. El motor metía la técnica en la primera
/// línea, así que la sesión arrancaba con un ejercicio técnico en frío.
///
/// Lo que se vigila es el **orden**, que es lo que la prueba de volumen no
/// podía ver: el volumen cuadraba igual con la técnica delante.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  PeticionGeneracion peticion(Categoria categoria, FaseAtr? fase) =>
      PeticionGeneracion(
        categoria: categoria,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '800 Libre',
        faseAtr: fase,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          DateTime(2026, 12, 8),
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 12),
        ],
        longitudPiscina: 25,
        duracionSesionMinutos: 240,
        semanaDelMesociclo: 1,
        semanasDelMesociclo: 4,
      );

  /// Las sesiones, o vacío si esa combinación no se puede generar.
  ///
  /// Iniciación con prueba de 800 no se sostiene, y eso es correcto: el
  /// envolvente de la categoría manda. La prueba mide el orden de lo que sí
  /// sale, y al final comprueba que salió algo.
  List<Sesion> sesionesDe(Categoria categoria, FaseAtr? fase) {
    final resultado = Generador(
      biblioteca: biblioteca,
    ).generar(peticion(categoria, fase));

    return resultado is MicrocicloGenerado ? resultado.plan.sesiones : const [];
  }

  test('la primera serie de la inicial es nado, y es A1', () {
    var medidas = 0;

    for (final (categoria, fase) in [
      (Categoria.iniciacion, null),
      (Categoria.tecnificacion, null),
      (Categoria.precompetitivo, FaseAtr.acumulacion),
      (Categoria.competitivo, FaseAtr.transformacion),
      (Categoria.altoRendimiento, FaseAtr.realizacion),
    ]) {
      for (final sesion in sesionesDe(categoria, fase)) {
        final inicial = sesion.parteDe(TipoParte.inicial);
        if (inicial.series.isEmpty) continue;

        final primera = inicial.series.first;
        final donde = '${categoria.nombre} · ${fase?.nombre ?? "sin ATR"}';
        medidas++;

        expect(
          primera.esTecnica,
          isFalse,
          reason: '$donde abre con un drill en frío',
        );
        expect(primera.zona, Zona.a1, reason: '$donde no abre en A1');
      }
    }

    expect(medidas, greaterThan(3), reason: 'no se midió casi nada');
  });

  test('y la técnica sigue estando, detrás', () {
    // EL CONTROL: si la apertura se hubiera comido la técnica, lo de arriba
    // pasaría con una sesión que ya no tiene trabajo técnico ninguno.
    final sesiones = sesionesDe(Categoria.precompetitivo, FaseAtr.acumulacion);

    final conTecnica = sesiones.where(
      (s) => s.parteDe(TipoParte.inicial).series.any((x) => x.esTecnica),
    );

    expect(conTecnica, isNotEmpty);
  });
}
