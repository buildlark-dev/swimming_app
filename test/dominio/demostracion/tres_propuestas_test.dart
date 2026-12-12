/// Las quince propuestas, y **que el motor pueda componer las quince**.
///
/// Esta es la prueba que decide si la propuesta sirve de algo. Rellenar un
/// formulario es fácil; rellenarlo con algo que el entrenador firma y que
/// después **no se puede generar** es peor que dejarlo vacío, porque el fallo
/// no aparece cuando él confirma: aparece cuando una desconocida elige ese mes
/// y la pantalla se queda sin nada que darle.
///
/// Así que se arma el mes de verdad con cada una de las quince —cinco
/// categorías por tres— y se comprueba que sale.
///
/// **Y el control**: las tres de una categoría tienen que ser tres meses
/// distintos. Tres propuestas que produjeran el mismo plan serían un selector
/// de una sola opción con tres nombres.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/tres_propuestas.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  /// La estructura que saldría si él confirmara la propuesta tal cual.
  EstructuraDeDemostracion comoLaFirmaria(
    PropuestaDeEstructura propuesta,
    String id,
  ) => EstructuraDeDemostracion(
    id: id,
    categoria: propuesta.categoria,
    componenteAcentuado: propuesta.componenteAcentuado,
    faseAtr: propuesta.faseAtr,
    titulo: propuesta.titulo,
    paraQueSirve: propuesta.paraQueSirve,
    estiloObjetivo: propuesta.estiloObjetivo,
    pruebaObjetivo: propuesta.pruebaObjetivo,
    diasPorSemana: propuesta.diasPorSemana,
    duracionSesionMinutos: propuesta.duracionSesionMinutos,
    confirmadaPor: 'Sebastián Gallón',
    confirmadaEn: DateTime(2026, 12, 6),
    version: 1,
    vigente: true,
    versionMetodologia: '3.6.0',
  );

  group('son tres, y cumplen lo que el servidor exige', () {
    for (final categoria in Categoria.values) {
      group(categoria.nombre, () {
        final tres = tresPropuestasPara(categoria);

        test('son exactamente tres', () {
          expect(tres, hasLength(3));
        });

        test('y ninguna acentúa lo mismo que otra (FR-008a)', () {
          // Dos iguales no son una elección, y el servidor rechaza la segunda.
          final acentos = tres
              .map((p) => p.componenteAcentuado.toLowerCase())
              .toSet();
          expect(acentos, hasLength(3));
        });

        test('la fase está exactamente donde se usa (FR-008b)', () {
          for (final propuesta in tres) {
            expect(
              propuesta.faseAtr != null,
              categoria.usaAtr,
              reason: categoria.usaAtr
                  ? '${categoria.nombre} planifica por fases y falta la fase'
                  : '${categoria.nombre} no usa ATR y lleva fase',
            );
          }
        });

        test('la frecuencia es la de la categoría (FR-016)', () {
          // El servidor rechaza cualquier otra, con su número.
          for (final propuesta in tres) {
            expect(propuesta.diasPorSemana, categoria.sesionesPorSemana);
          }
        });

        test('y nada va vacío: el servidor lo rechazaría', () {
          for (final propuesta in tres) {
            expect(propuesta.titulo.trim(), isNotEmpty);
            expect(propuesta.componenteAcentuado.trim(), isNotEmpty);
            expect(propuesta.paraQueSirve.trim(), isNotEmpty);
            expect(
              propuesta.pruebaObjetivo.trim(),
              isNotEmpty,
              reason: 'el motor rechaza una petición sin prueba objetivo',
            );
            expect(propuesta.duracionSesionMinutos, greaterThan(0));
          }
        });
      });
    }
  });

  group('EL MOTOR PUEDE COMPONER LAS QUINCE', () {
    for (final categoria in Categoria.values) {
      for (final (indice, propuesta) in tresPropuestasPara(categoria).indexed) {
        test('${categoria.nombre} — ${propuesta.componenteAcentuado}', () {
          final resultado = armarElMes(
            estructura: comoLaFirmaria(propuesta, 'e-$indice'),
            nadadorId: 'n-ana',
            longitudPiscina: 25,
            empieza: empieza,
            diasQueEntrena: diasDePrueba(categoria),
            biblioteca: biblioteca,
            versionMetodologia: '3.6.0',
          );

          expect(
            resultado,
            isA<MesArmado>(),
            reason: resultado is NoSePudoArmar
                ? 'el motor no pudo: '
                      '${resultado.impedimentos.map((i) => i.explicacion).join(' | ')}'
                : 'no se pudo componer',
          );

          final mes = (resultado as MesArmado).mes;
          expect(
            mes.plan.sesiones.length,
            categoria.sesionesPorSemana * microciclosDeUnMes,
          );
        });
      }
    }
  });

  group('EL CONTROL: las tres de una categoría son tres meses distintos', () {
    for (final categoria in Categoria.values) {
      test(categoria.nombre, () {
        // Sin esto, quince propuestas que produjeran el mismo plan pasarían
        // todo lo de arriba, y elegir entre tres no sería elegir nada.
        final textos = <String>{};

        for (final (indice, propuesta) in tresPropuestasPara(
          categoria,
        ).indexed) {
          final mes =
              (armarElMes(
                        estructura: comoLaFirmaria(propuesta, 'e-$indice'),
                        nadadorId: 'n-ana',
                        longitudPiscina: 25,
                        empieza: empieza,
                        diasQueEntrena: diasDePrueba(categoria),
                        biblioteca: biblioteca,
                        versionMetodologia: '3.6.0',
                      )
                      as MesArmado)
                  .mes;

          // **Lo que de verdad se nada, no la etiqueta.** Hasta el 2026-12-09
          // esto comparaba `objetivoTecnico|objetivoFisiologico|metros`, y el
          // objetivo técnico llevaba dentro el componente acentuado, así que
          // tres meses idénticos con tres frases distintas pasaban el control.
          // Era un control de rótulos. Ahora se compara la notación de las
          // sesiones, que es el plan mismo.
          const renderizador = Renderizador();
          textos.add(
            mes.plan.sesiones
                .map(
                  (s) => s.partes
                      .map((p) => renderizador.series(p.series))
                      .join('\n'),
                )
                .join(' // '),
          );
        }

        // **Las cinco categorías, sin rama.** Hasta el 2026-12-12 aquí había
        // una excepción para Iniciación y Tecnificación, que son las dos sin
        // ATR: en ellas **dos de las tres propuestas eran el mismo mes**, y
        // no se veía porque esto comparaba rótulos —el objetivo técnico
        // llevaba dentro el componente acentuado, así que tres planes
        // idénticos con tres frases distintas pasaban como tres—.
        //
        // La causa: sin fase ATR, `calcularPresupuesto` usaba un 50 % técnico
        // fijo, y el componente solo llegaba al generador como nombre del
        // microciclo. No movía nada de lo que se nada.
        //
        // La excepción llevaba escrito «el día que las tres se diferencien
        // esta prueba avisa de que hay que subirla a `hasLength(3)`». Avisó:
        // al enchufar `porcentajeTecnicoDe` en `presupuesto.dart` las dos
        // categorías fallaron con esa misma frase. Así que la rama se borró,
        // que es lo que la nota pedía.
        //
        // Elegir entre tres y que dos sean la misma es escasez de mentira, y
        // eso lo prohíbe el principio VI.
        expect(
          textos,
          hasLength(3),
          reason: 'dos de las tres de ${categoria.nombre} salen iguales',
        );

        // **Lo que este control midió el 2026-12-12 (T050), en dos partes.**
        //
        // 1. Con `porcentajeTecnicoDe` devuelto a un valor fijo —el
        //    componente inerte otra vez— esto falla en **Iniciación y
        //    Tecnificación y en ninguna otra**. Las tres con ATR siguen
        //    pasando, porque ahí el reparto de zonas ya las diferenciaba.
        //
        // 2. Con el componente todavía inerte, cambiando este comparador por
        //    el rótulo —`mes.plan.nombre`, que lleva el componente dentro—
        //    **pasan las cinco**. Tres meses idénticos, un control contento.
        //    Eso es exactamente cómo se escondió este hallazgo, y prueba que
        //    lo de arriba no es el control viejo disfrazado.
        //
        // Una precisión, porque medir contradijo la nota de más arriba: el
        // comparador `objetivoTecnico|objetivoFisiologico|metros` **no** tapa
        // el defecto hoy —con él puesto y el componente inerte, las dos
        // categorías siguen fallando—. En un mes de demostración no hay
        // diagnóstico, así que el objetivo técnico sale igual en las tres. El
        // rótulo que lo tapa es el nombre del plan.
      });
    }
  });

  group('los acentos salen de la metodología, no de una lista inventada', () {
    test('donde hay ATR, uno por fase y lo primero que la fase nombra', () {
      final tres = tresPropuestasPara(Categoria.competitivo);

      expect(tres.map((p) => p.faseAtr).toList(), FaseAtr.values);
      for (final propuesta in tres) {
        expect(
          propuesta.faseAtr!.objetivos.toLowerCase(),
          startsWith(propuesta.componenteAcentuado.toLowerCase()),
        );
      }
    });

    test('y la velocidad solo donde la fase le asigna volumen', () {
      // La invariante de la estructura lo prohíbe en Acumulación, y esto es lo
      // que hace que no se pueda violar desde aquí.
      for (final categoria in Categoria.values) {
        for (final propuesta in tresPropuestasPara(categoria)) {
          if (propuesta.componenteAcentuado.toLowerCase().contains(
            'velocidad',
          )) {
            expect(
              propuesta.faseAtr,
              FaseAtr.realizacion,
              reason:
                  'la velocidad acentuada fuera de Realización no se puede '
                  'componer (sección 12)',
            );
          }
        }
      }
    });

    test('donde no hay ATR, los tres objetivos de Acumulación', () {
      // Que es lo que esas dos categorías trabajan de verdad.
      for (final categoria in [Categoria.iniciacion, Categoria.tecnificacion]) {
        final acentos = tresPropuestasPara(
          categoria,
        ).map((p) => p.componenteAcentuado.toLowerCase());

        for (final acento in acentos) {
          expect(
            FaseAtr.acumulacion.objetivos.toLowerCase(),
            contains(acento),
            reason: '«$acento» no es uno de los objetivos de Acumulación',
          );
        }
      }
    });
  });

  group('el texto para la nadadora se puede leer sin saber de natación', () {
    test('cada acento tiene el suyo, y son distintos', () {
      for (final categoria in Categoria.values) {
        final textos = tresPropuestasPara(
          categoria,
        ).map((p) => p.paraQueSirve).toSet();

        expect(
          textos,
          hasLength(3),
          reason:
              'tres textos iguales no le dicen en qué se diferencian '
              '(FR-007, FR-019)',
        );
      }
    });

    test('y no le sueltan la palabra cruda y ya', () {
      // «Umbral» a secas no le dice nada a quien acaba de instalar la app.
      for (final categoria in Categoria.values) {
        for (final propuesta in tresPropuestasPara(categoria)) {
          expect(
            propuesta.paraQueSirve.length,
            greaterThan(60),
            reason:
                'el texto de «${propuesta.componenteAcentuado}» es un '
                'titular, no una explicación',
          );
        }
      }
    });
  });
}
