/// La línea que ella lee encima de su sesión es verdad de esa sesión.
///
/// **T017 y T018 — la otra mitad del hallazgo 4.**
///
/// La descripción salía de `_zonaDominante`: la banda con más metros. Esa es
/// casi siempre A1, porque A1 es la mayor parte de cualquier fase. Así que una
/// sesión con 1 500 m de A1 y 100 m de Máx se presentaba como «Técnica y
/// drills a muy baja intensidad; recuperación», con `25 Nado Libre (Máx)` tres
/// líneas más abajo. La cuenta era correcta y la frase era falsa.
///
/// **Lo que cambia lo que ella tiene que hacer es la banda más dura, no la más
/// larga.** Cien metros a Máx convierten la sesión en otra cosa; mil metros de
/// A1 no cambian nada de lo que ya sabía.
///
/// El cerrojo de abajo —T018— lee la fuente del generador. Una descripción
/// correcta que vuelva a calcularse desde la zona dominante es el defecto más
/// caro de este proyecto con otra cara: la función correcta sigue ahí y nadie
/// la llama.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/como_se_lee_la_sesion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/papeles_de_la_semana.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../notacion/ayuda_pruebas.dart';

Set<Zona> _bandasDe(Sesion sesion) => {
  for (final parte in sesion.partes)
    for (final serie in parte.series)
      if (serie.zona != null) serie.zona!,
};

void main() {
  Sesion sesionCon(Map<Zona, int> metros) => Sesion(
    microcicloId: 'mc-1',
    partes: [
      Parte(
        tipo: TipoParte.central,
        series: [
          for (final entrada in metros.entries)
            Serie(
              repeticiones: 1,
              distancia: entrada.value,
              zona: entrada.key,
              estilo: Estilo.libre,
            ),
        ],
      ),
    ],
  );

  group('la banda más dura manda, aunque tenga los menos metros', () {
    test('el caso exacto del hallazgo: 1500 de A1 y 100 de Máx', () {
      final lectura = comoSeLeeLaSesion(
        sesionCon({Zona.a1: 1500, Zona.resistenciaIntensiva: 100}),
        fase: FaseAtr.acumulacion,
      );

      expect(lectura.masDura, Zona.resistenciaIntensiva);
      expect(
        lectura.descripcion,
        contains(Zona.resistenciaIntensiva.abreviatura),
        reason: 'la sesión lleva Máx y la frase no lo nombra',
      );
      expect(
        lectura.descripcion,
        isNot(contains('muy baja intensidad')),
        reason: 'es la frase que el entrenador leyó, con Máx debajo',
      );
    });

    test(
      'y el esfuerzo previsto sale de ella, no de la que más metros tiene',
      () {
        final lectura = comoSeLeeLaSesion(
          sesionCon({Zona.a1: 1500, Zona.resistenciaIntensiva: 100}),
        );

        expect(
          lectura.rpePrevisto,
          greaterThanOrEqualTo(Zona.resistenciaIntensiva.rpeMinimo),
          reason: 'prometía el RPE de A1 para una sesión que pide el de Máx',
        );
      },
    );

    test('EL CONTROL: una sesión de A1 y A2 sí se describe como suave', () {
      // Sin esto, lo de arriba pasaría con una función que llamara dura a
      // cualquier sesión.
      final lectura = comoSeLeeLaSesion(
        sesionCon({Zona.a1: 1200, Zona.a2: 400}),
      );

      expect(lectura.masDura, Zona.a2);
      expect(
        lectura.descripcion,
        isNot(contains(Zona.resistenciaIntensiva.abreviatura)),
      );
      expect(lectura.descripcion, isNot(contains('AT')));
    });
  });

  group('no afirma lo que la sesión no sostiene', () {
    test('una sola banda se nombra sola', () {
      final lectura = comoSeLeeLaSesion(sesionCon({Zona.a1: 2000}));

      expect(lectura.esDeUnaSolaBanda, isTrue);
      expect(lectura.descripcion, Zona.a1.descripcion);
    });

    test('varias bandas dicen desde dónde y hasta dónde', () {
      final lectura = comoSeLeeLaSesion(
        sesionCon({Zona.a1: 800, Zona.a2: 600, Zona.a3: 200}),
      );

      expect(lectura.descripcion, contains('de A1 a A3'));
    });

    test('y una sesión sin zonas lo dice, en lugar de inventarse una', () {
      final lectura = comoSeLeeLaSesion(
        Sesion(
          microcicloId: 'mc-1',
          partes: const [Parte(tipo: TipoParte.central)],
        ),
      );

      expect(lectura.descripcion, contains('Sin zonas asignadas'));
    });

    test('la fase se añade, y nunca decide la intensidad', () {
      final conFase = comoSeLeeLaSesion(
        sesionCon({Zona.a1: 2000}),
        fase: FaseAtr.realizacion,
      );
      final sinFase = comoSeLeeLaSesion(sesionCon({Zona.a1: 2000}));

      expect(conFase.masDura, sinFase.masDura);
      expect(conFase.descripcion, startsWith(sinFase.descripcion));
      expect(conFase.descripcion, contains('Realización'));
    });
  });

  group('y el motor describe así lo que compone', () {
    // **Las de arriba miden la función; esta mide el motor.** Sin ella, el
    // único control de que el generador la usa sería el cerrojo sobre la
    // fuente, y un camino que esquivara la función sin nombrar la zona
    // dominante pasaría sin que nadie se enterara. Se midió: con la
    // descripción devuelta a la zona dominante, solo fallaba el cerrojo.
    final biblioteca = cargarBibliotecaReal();

    test('una sesión con trabajo duro lo dice en su propia línea', () {
      final plan =
          (Generador(biblioteca: biblioteca).generar(
                    PeticionGeneracion(
                      categoria: Categoria.precompetitivo,
                      estiloObjetivo: Estilo.libre,
                      pruebaObjetivo: '200 Libre',
                      faseAtr: FaseAtr.transformacion,
                      componenteAcentuado: 'Umbral',
                      diasDisponibles: [
                        DateTime(2026, 12, 7),
                        DateTime(2026, 12, 9),
                        DateTime(2026, 12, 11),
                      ],
                      longitudPiscina: 25,
                      duracionSesionMinutos: 240,
                    ),
                  )
                  as MicrocicloGenerado)
              .plan;

      final duras = [
        for (final sesion in plan.sesiones)
          if (_bandasDe(sesion).intersection(bandasQueNoVanEnBase).isNotEmpty)
            sesion,
      ];

      expect(
        duras,
        isNotEmpty,
        reason: 'Transformación prescribe AT: alguna sesión lo lleva',
      );

      for (final sesion in duras) {
        final masDura = _bandasDe(sesion).reduce(
          (a, b) => ordenDeZonas.indexOf(a) > ordenDeZonas.indexOf(b) ? a : b,
        );

        expect(
          sesion.objetivoFisiologico,
          contains(masDura.abreviatura),
          reason:
              'lleva ${masDura.abreviatura} y su línea dice '
              '«${sesion.objetivoFisiologico}»',
        );
        expect(
          sesion.objetivoFisiologico.toLowerCase(),
          isNot(contains('muy baja intensidad')),
        );
      }
    });
  });

  group('EL CERROJO: la descripción no vuelve a la zona dominante', () {
    test('`_zonaDominante` no existe en el generador', () {
      // Una función correcta que nadie llama es el defecto más caro de este
      // proyecto, cinco veces ya. Este es el que vigila a `comoSeLeeLaSesion`.
      final fuente = File(
        'lib/dominio/generacion/generador.dart',
      ).readAsStringSync();

      expect(
        fuente,
        isNot(contains('_zonaDominante')),
        reason:
            'la zona dominante volvió al generador: describir por ella es el '
            'hallazgo 4',
      );
      expect(
        fuente,
        contains('comoSeLeeLaSesion'),
        reason: 'y el control de que lo de arriba no pasa por estar vacío',
      );
    });
  });
}
