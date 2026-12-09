/// La transferencia que el motor escribe solo.
///
/// Una nadadora sin entrenador teclando por ella también tiene que recibirla:
/// eso es la US3. Y la transferencia es un drill seguido de nado completo
/// dentro de la misma repetición, que es lo que le da el nombre —la corrección
/// se transfiere al nado de verdad antes de que el cuerpo la olvide—.
///
/// **El tope es un quinto, y la cifra la decidió su hoja**, no el gusto de
/// nadie: cada metro transferido convierte medio metro de técnica en nado, así
/// que con el tope en la mitad la técnica caía del ~50% que él declara en su
/// `Macrociclo - Precompetitivo Agosto` al 38,75%. Con un quinto pierde un 10%
/// y se queda dentro de su propio margen. La medición está en T056.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/calculo/calculo_sesion.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/como_se_escribe_una_serie.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

/// **Una compuesta ya no es una sola cosa.** Desde la US4 el motor escribe dos
/// clases: la transferencia, que abre corrigiendo y cierra nadando, y el final
/// fuerte, que abre nadando y cierra acelerando. `esCompuesta` las ve a las dos,
/// así que estas pruebas tienen que decir cuál miran o acaban exigiéndole a una
/// lo que es propio de la otra.
bool esTransferencia(Serie serie) =>
    serie.esCompuesta && serie.tramos.first.esTecnica;

void main() {
  final biblioteca = cargarBibliotecaReal();

  List<Sesion> sesionesDe({
    required Categoria categoria,
    required FaseAtr fase,
    required int longitudPiscina,
  }) {
    final resultado = Generador(biblioteca: biblioteca).generar(
      PeticionGeneracion(
        categoria: categoria,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '100 Libre',
        faseAtr: fase,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          DateTime(2026, 8, 4),
          DateTime(2026, 8, 6),
          DateTime(2026, 8, 8),
        ],
        longitudPiscina: longitudPiscina,
        duracionSesionMinutos: 240,
        semanaDelMesociclo: 2,
        semanasDelMesociclo: 4,
      ),
    );
    if (resultado is! MicrocicloGenerado) return const [];
    return resultado.plan.sesiones;
  }

  List<Sesion> todas() {
    final sesiones = <Sesion>[];
    for (final categoria in Categoria.values) {
      for (final fase in FaseAtr.values) {
        for (final piscina in [25, 50]) {
          sesiones.addAll(
            sesionesDe(
              categoria: categoria,
              fase: fase,
              longitudPiscina: piscina,
            ),
          );
        }
      }
    }
    return sesiones;
  }

  group('la transferencia la escribe el motor', () {
    test('el motor escribe alguna: si no, la US3 no existe', () {
      final compuestas = todas()
          .expand((s) => s.todasLasSeries)
          .where(esTransferencia);

      expect(
        compuestas,
        isNotEmpty,
        reason: 'ninguna sesión generada lleva una repetición compuesta',
      );
    });

    test('cada una es un drill seguido de nado completo', () {
      for (final sesion in todas()) {
        for (final serie in sesion.todasLasSeries) {
          if (!esTransferencia(serie)) continue;

          expect(
            serie.tramos.length,
            2,
            reason: 'una transferencia son dos tramos: corregir y nadar',
          );
          expect(
            serie.tramos.first.esTecnica,
            isTrue,
            reason: 'el primero corrige',
          );
          expect(
            serie.tramos.last.esNormal,
            isTrue,
            reason: 'el segundo nada completo, que es la transferencia',
          );
          expect(
            serie.tramos.first.distancia,
            serie.tramos.last.distancia,
            reason: 'medio y medio',
          );
          expect(
            serie.ejercicio,
            isNull,
            reason:
                'el ejercicio vive en el tramo: en la serie diría que los 50 '
                'enteros son del drill cuando solo lo son 25',
          );
        }
      }
    });

    test('ninguna sesión pasa del tope de un quinto', () {
      for (final sesion in todas()) {
        for (final parte in sesion.partes) {
          final tecnicos = parte.series
              .where((x) => x.esTecnica)
              .fold(0, (total, x) => total + x.metros);
          final transferidos = parte.series
              .where(esTransferencia)
              .fold(0, (total, x) => total + x.metros);

          if (tecnicos == 0) {
            expect(transferidos, 0);
            continue;
          }
          expect(
            transferidos <= tecnicos ~/ 5,
            isTrue,
            reason:
                '${parte.tipo.nombre}: $transferidos m transferidos de '
                '$tecnicos m técnicos pasa del quinto',
          );
        }
      }
    });

    test('la distribución cuenta cada tramo en su propia banda (FR-026)', () {
      // Lo que la T057 pide de verdad: que los metros de una compuesta no se
      // vayan todos a una zona. El tramo técnico lleva la de la serie que era y
      // el de nado la más suave de la parte, así que la distribución del plan
      // tiene que ver las dos.
      final conCompuesta = <Sesion>[];
      for (final categoria in Categoria.values) {
        for (final piscina in [25, 50]) {
          final sesiones = sesionesDe(
            categoria: categoria,
            fase: FaseAtr.acumulacion,
            longitudPiscina: piscina,
          );
          conCompuesta.addAll(
            sesiones.where((s) => s.todasLasSeries.any(esTransferencia)),
          );
        }
      }
      expect(conCompuesta, isNotEmpty, reason: 'nada que medir');

      for (final sesion in conCompuesta) {
        final compuesta = sesion.todasLasSeries.firstWhere(esTransferencia);
        final aportes = compuesta.repartoPorZona;

        // **Dos aportes, no dos bandas.** El drill lleva la zona de la serie y
        // el nado la más suave de la parte, y en Acumulación las dos son A1
        // casi siempre: una transferencia de 100 m da entonces 50 m de A1
        // técnicos y 50 m de A1 nadados. Lo que no puede pasar es que la
        // compuesta aporte **una sola** línea y los 100 m se cuenten como
        // técnicos enteros, que es lo que hacía antes de la 015.
        expect(
          aportes.length,
          2,
          reason: 'cada tramo aporta lo suyo, aunque coincidan de zona',
        );
        expect(
          aportes.where((a) => a.metrosTecnicos > 0).length,
          1,
          reason:
              'solo la mitad del drill es técnica: contar las dos infla el '
              'porcentaje técnico de la sesión',
        );
        expect(
          aportes.fold(0, (total, a) => total + a.metros),
          compuesta.metros,
          reason: 'ni un metro se pierde ni se cuenta dos veces',
        );

        // Y la zona de nado aparece en la cuenta de la sesión, no solo en la
        // de la serie.
        final porZona = CalculoSesion(sesion).metrosPorZona;
        for (final aporte in aportes) {
          expect(
            porZona[aporte.zona] ?? 0,
            greaterThanOrEqualTo(aporte.metros),
            reason:
                'la sesión no cuenta los ${aporte.metros} m que la '
                'transferencia pone en ${aporte.zona?.nombre}',
          );
        }
      }
    });

    test('emparejar no deja cuentas impares (FR-027)', () {
      for (final sesion in todas()) {
        for (final serie in sesion.todasLasSeries) {
          if (!serie.esCompuesta) continue;
          if (bandasQueAdmitenImpares.contains(serie.zona)) continue;
          // El final fuerte no cambia la cuenta de repeticiones, así que la
          // regla de pares la cumple por donde ya la cumplía.
          if (!esTransferencia(serie)) continue;
          if (serie.repeticiones == 1) continue;

          expect(
            serie.repeticiones.isEven,
            isTrue,
            reason:
                'un ${serie.repeticiones}×${serie.distancia} compuesto deja a '
                'la nadadora en el extremo contrario al de sus cosas',
          );
        }
      }
    });
  });
}
