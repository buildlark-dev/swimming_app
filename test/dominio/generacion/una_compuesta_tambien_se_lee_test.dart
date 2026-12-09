/// Los dos últimos lectores que solo conocían `serie.zona`.
///
/// **Esta es la sexta vez en el proyecto que pasa lo mismo**: una feature añade
/// una segunda fuente de un dato y un lector que solo conocía la primera se
/// queda atrás en silencio. La forma del defecto es siempre esta, y la cazó
/// terminar la T027 de verdad —escribir en cada lector por qué se queda es lo
/// que obliga a mirarlo— en vez de darla por hecha.
///
/// Los dos tenían consecuencia concreta y ninguna prueba los cubría:
///
/// - La frase que describe la sesión acumulaba metros por `serie.zona`, así que
///   una sesión cuyo único A3 viviera dentro de una compuesta se describía como
///   si no tuviera A3 ninguno.
/// - La explicación de la parte le preguntaba el ejercicio y la zona a la
///   serie, y en una transferencia los dos viven en los tramos: la nadadora
///   veía `2×50 (25 DELFINEO A1 + 25N)` sin una palabra de para qué sirve el
///   delfineo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/generacion/como_se_lee_la_sesion.dart';
import 'package:natacion_app/dominio/generacion/explicacion_de_parte.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

void main() {
  const delfineo = Ejercicio(
    nombre: 'DELFINEO',
    nombreBase: 'DELFINEO',
    estilo: Estilo.mariposa,
    descripcion: 'Ondulación de cadera sin brazos.',
    errorQueCorrige: 'cadera hundida',
    requiereDesambiguacion: false,
  );

  /// Una sesión cuyo **único** A3 vive dentro de una compuesta.
  Sesion laDelA3Escondido() => Sesion(
    microcicloId: 'm1',
    partes: [
      Parte(
        tipo: TipoParte.inicial,
        series: [Serie(repeticiones: 1, distancia: 400, zona: Zona.a1)],
      ),
      Parte(
        tipo: TipoParte.central,
        series: [
          Serie(
            repeticiones: 4,
            distancia: 50,
            tramos: [
              Tramo(distancia: 25, zona: Zona.a3),
              Tramo(distancia: 25, esNormal: true, zona: Zona.a1),
            ],
          ),
        ],
      ),
      const Parte(tipo: TipoParte.cierre),
    ],
  );

  group('la frase que describe la sesión', () {
    test('ve el A3 que vive dentro de una compuesta', () {
      final lectura = comoSeLeeLaSesion(laDelA3Escondido());

      expect(
        lectura.masDura,
        Zona.a3,
        reason:
            'los 100 m de A3 están en los tramos: contarlos solo por '
            'serie.zona describía la sesión como si fuera toda A1',
      );
      expect(lectura.masSuave, Zona.a1);
      expect(
        lectura.esDeUnaSolaBanda,
        isFalse,
        reason: 'de A1 a A3, y la frase tiene que decirlo',
      );
    });

    test('y una sesión que de verdad es toda A1 sigue siendo de una banda', () {
      final sesion = Sesion(
        microcicloId: 'm1',
        partes: [
          Parte(
            tipo: TipoParte.inicial,
            series: [
              Serie(
                repeticiones: 4,
                distancia: 50,
                tramos: [
                  Tramo(distancia: 25, ejercicio: delfineo, zona: Zona.a1),
                  Tramo(distancia: 25, esNormal: true, zona: Zona.a1),
                ],
              ),
            ],
          ),
          const Parte(tipo: TipoParte.central),
          const Parte(tipo: TipoParte.cierre),
        ],
      );

      expect(comoSeLeeLaSesion(sesion).esDeUnaSolaBanda, isTrue);
    });
  });

  group('la explicación de una parte', () {
    test('explica el ejercicio que vive dentro de la compuesta', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(
            repeticiones: 2,
            distancia: 50,
            estilo: Estilo.libre,
            tramos: [
              Tramo(distancia: 25, ejercicio: delfineo, zona: Zona.a1),
              Tramo(distancia: 25, esNormal: true, zona: Zona.a1),
            ],
          ),
        ],
      );

      final explicacion = explicarLaParte(parte: parte);
      final todo = explicacion.porQueEstaEsaSerie.join(' ');

      expect(
        todo,
        contains('DELFINEO'),
        reason:
            'la nadadora veía la línea sin una palabra de para qué sirve el '
            'ejercicio que está haciendo',
      );
      expect(
        todo,
        contains('cadera hundida'),
        reason: 'y sin saber qué error corrige',
      );
    });

    test('no repite la misma línea por los dos tramos', () {
      final parte = Parte(
        tipo: TipoParte.inicial,
        series: [
          Serie(
            repeticiones: 2,
            distancia: 50,
            tramos: [
              Tramo(distancia: 25, zona: Zona.a1),
              Tramo(distancia: 25, esNormal: true, zona: Zona.a1),
            ],
          ),
        ],
      );

      final lineas = explicarLaParte(parte: parte).porQueEstaEsaSerie;
      expect(
        lineas.length,
        lineas.toSet().length,
        reason: 'los dos tramos son A1: la explicación de A1 se dice una vez',
      );
    });
  });
}
