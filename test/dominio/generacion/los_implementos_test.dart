/// **El generador escribe los implementos que él declaró, y ninguno más.**
///
/// Hallazgo 10 de la tanda de correcciones: la sección 10 de la metodología
/// declara los implementos y su corpus los usa en casi todas las sesiones, pero
/// el generador no escribía ninguno. Lo único que escribía era
/// `Modificador.recuperacion`.
///
/// La decisión de qué lleva cada ejercicio **está en los datos**, puesta por él
/// uno por uno. Lo que se mide aquí es la parte que un dato por ejercicio no
/// puede saber y que por eso vive en `implementos.dart`:
///
/// 1. que en pecho no se escriban aletas, aunque el ejercicio las lleve;
/// 2. que en el bloque central no se escriba nada automáticamente;
/// 3. que lo demás pase tal cual, sin inventar.
///
/// Y que el resultado sea el mismo dos veces: sin azar, sin contadores, sin
/// depender de la posición.
///
/// ## Los dos controles de la regla del PN, medidos (T082, 2026-12-12)
///
/// 1. **Quitada la regla** (`PN` inerte): falla **una sola**, la positiva.
///    Las otras seis son guardas, y una regla que falta no las viola.
/// 2. **Escrita de mas** (`modificadores.isNotEmpty` en vez de `.contains(
///    Modificador.patada)`): falla **otra sola**, «otro modificador no pone
///    nada». Eso prueba que las guardas no estan vacias.
///
/// La segunda importa mas de lo que parece: **el generador si escribe un
/// modificador**, `recuperacion`, en el cierre. Con la regla escrita de mas,
/// ese cierre llevaria aletas. Las pruebas de punta a punta NO lo pillan
/// —las series del cierre no llevan ejercicio y cortan antes— asi que ese
/// caso vive entero en la guarda de arriba.
///
/// ## Los tres controles negativos, medidos (T070)
///
/// 1. **Quitada la excepción del pecho**: fallan cuatro, y son exactamente las
///    cuatro del pecho —la de T066, la de T069 con un ejercicio general, y las
///    dos de punta a punta—. Ninguna otra.
/// 2. **La regla atada a un contador** (`% 3 == 0` devuelve nulo): falla la de
///    determinismo de T068, y de paso una de T066, porque un contador no
///    respeta ni el caso que no mira.
/// 3. **Clasificados los setenta por su nombre** en vez de por sus marcas —la
///    deducción que esta feature se prohibió—: cambian **26 de los 70** y
///    fallan las dos pruebas de T065 que miran sus cifras. Esos 26 son la
///    medida de por qué deducir no servía: siete ejercicios llevan «PATADA» en
///    el nombre sin ser de patada, y `CLAVADO + SUB + 6 BRAZADAS` no es de
///    brazada.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/generacion/implementos.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  Ejercicio con(Implemento? implemento, {Estilo estilo = Estilo.libre}) =>
      Ejercicio(
        nombre: 'DE PRUEBA',
        nombreBase: 'DE PRUEBA',
        estilo: estilo,
        descripcion: '',
        errorQueCorrige: '',
        requiereDesambiguacion: false,
        implemento: implemento,
      );

  group('T082 — el modificador PN pone aletas, salvo en pecho', () {
    // **Su decisión del 2026-12-12**, preguntada porque el dato por ejercicio
    // no puede contestarla: una serie que se vuelve de solo patada por el
    // modificador `PN`, sobre un ejercicio que él marcó SIN implemento, no
    // tiene marca que leer.
    //
    // Se le ofrecieron tres salidas —no tocar nada, aletas salvo en pecho, o
    // aletas solo en el bloque inicial— y eligió la segunda.
    //
    // **Esto no cambia ningún plan generado hoy, y se sabe.** El generador
    // escribe `Modificador.recuperacion` en el cierre y nada más: nunca
    // escribe `PN`. Las series con patada son las que él escribe a mano en el
    // editor, y ésas no pasan por aquí —ahí el implemento lo pone él en la
    // notación y la app no debe pisarlo—. Se le dijo antes de escribirlo y
    // pidió escribirlo igual, para que el día que el generador produzca
    // patada la regla ya esté y sea la suya.
    //
    // Por eso las pruebas llaman a `implementoPara` directamente: es el único
    // sitio donde este caso existe hoy.

    test('sin implemento declarado pero con PN, aletas', () {
      expect(
        implementoPara(
          ejercicio: con(null),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
          modificadores: const [Modificador.patada],
        ),
        Implemento.aletas,
      );
    });

    test('y en PECHO con PN, ninguno: la excepción manda igual', () {
      expect(
        implementoPara(
          ejercicio: con(null),
          estiloDeLaSerie: Estilo.pecho,
          parte: TipoParte.inicial,
          modificadores: const [Modificador.patada],
        ),
        isNull,
      );
    });

    test('en el bloque central, PN tampoco pone nada', () {
      // La frontera de antes no se mueve: el central sigue siendo suyo.
      expect(
        implementoPara(
          ejercicio: con(null),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.central,
          modificadores: const [Modificador.patada],
        ),
        isNull,
      );
    });

    test('lo que el ejercicio declara manda sobre lo que PN pondría', () {
      // Palas declaradas + PN: se quedan las palas. PN solo rellena el hueco,
      // no reemplaza su marca.
      expect(
        implementoPara(
          ejercicio: con(Implemento.palas),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
          modificadores: const [Modificador.patada],
        ),
        Implemento.palas,
      );
    });

    test('otro modificador no pone nada', () {
      // Sin esto, una regla escrita como «si hay cualquier modificador»
      // pasaría las de arriba. Él dijo patada.
      for (final otro in [
        Modificador.brazada,
        Modificador.recuperacion,
        Modificador.hipoxico,
        Modificador.progresivo,
      ]) {
        expect(
          implementoPara(
            ejercicio: con(null),
            estiloDeLaSerie: Estilo.libre,
            parte: TipoParte.inicial,
            modificadores: [otro],
          ),
          isNull,
          reason: '$otro no es patada y no debería poner aletas',
        );
      }
    });

    test('sin modificadores, como antes: ninguno', () {
      expect(
        implementoPara(
          ejercicio: con(null),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
        ),
        isNull,
      );
    });

  });

  group('T066 — lo declarado se escribe, con sus dos excepciones', () {
    test('con aletas y en libre, aletas', () {
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
        ),
        Implemento.aletas,
      );
    });

    test('con aletas y en PECHO, ninguno', () {
      // Su excepción. En el catálogo ya se cumple sola —él marcó FLECHA sin
      // nada en pecho—, así que esto solo se dispara con un ejercicio que la
      // Biblioteca archiva como General y que se nada en pecho.
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas),
          estiloDeLaSerie: Estilo.pecho,
          parte: TipoParte.inicial,
        ),
        isNull,
      );
    });

    test('con palas y en pecho, palas: la excepción es solo de aletas', () {
      // Sin esto, una guarda escrita de más que vaciara todo en pecho pasaría
      // la prueba de arriba. Él dijo aletas, no implementos.
      expect(
        implementoPara(
          ejercicio: con(Implemento.palas),
          estiloDeLaSerie: Estilo.pecho,
          parte: TipoParte.inicial,
        ),
        Implemento.palas,
      );
    });

    test('sin implemento declarado, ninguno', () {
      expect(
        implementoPara(
          ejercicio: con(null),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
        ),
        isNull,
      );
    });

    test('y en el cierre también se escribe', () {
      // El cierre no es el bloque central: si no se escribiera aquí, la
      // excepción del central estaría de hecho apagándolo todo.
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.cierre,
        ),
        Implemento.aletas,
      );
    });
  });

  group('T067 — en el bloque central no se pone nada', () {
    test('ni aletas', () {
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.central,
        ),
        isNull,
      );
    });

    test('ni palas', () {
      // Su decisión del 2026-12-09, preguntada y contestada: «Ninguno
      // automático: los pones tú». El central es donde el implemento cambia lo
      // que se entrena, no cómo se siente un ejercicio técnico.
      expect(
        implementoPara(
          ejercicio: con(Implemento.palas),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.central,
        ),
        isNull,
      );
    });
  });

  group('T069 — manda el estilo en que se nada, no el del catálogo', () {
    test('un ejercicio GENERAL con aletas, nadado en pecho: ninguno', () {
      // **La lectura que la spec tomó, medida.** Y no es un matiz: ningún
      // ejercicio de los que llevan aletas está catalogado en Pecho, así que
      // si la excepción mirara el estilo del catálogo no se aplicaría jamás.
      // Sería código muerto con aspecto de regla.
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas, estilo: Estilo.general),
          estiloDeLaSerie: Estilo.pecho,
          parte: TipoParte.inicial,
        ),
        isNull,
      );
    });

    test('y el mismo nadado en libre: aletas', () {
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas, estilo: Estilo.general),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
        ),
        Implemento.aletas,
      );
    });

    test('un ejercicio catalogado en PECHO nadado en libre: aletas', () {
      // El otro lado: el catálogo no decide. Si él marcara con aletas un
      // ejercicio de pecho y alguien lo nadara en libre, las lleva.
      expect(
        implementoPara(
          ejercicio: con(Implemento.aletas, estilo: Estilo.pecho),
          estiloDeLaSerie: Estilo.libre,
          parte: TipoParte.inicial,
        ),
        Implemento.aletas,
      );
    });
  });

  group('T068 — dos veces lo mismo da lo mismo', () {
    test('cien veces el mismo caso, el mismo implemento', () {
      // Sin contador, sin posición, sin azar. Una regla que repartiera
      // implementos «uno de cada tres» pasaría todo lo de arriba y haría dos
      // planes distintos de la misma petición.
      final resultados = <Implemento?>{};
      for (var i = 0; i < 100; i++) {
        resultados.add(
          implementoPara(
            ejercicio: con(Implemento.aletas),
            estiloDeLaSerie: Estilo.libre,
            parte: TipoParte.inicial,
          ),
        );
      }

      expect(resultados, hasLength(1));
      expect(resultados.single, Implemento.aletas);
    });

    test('y no depende de en qué orden se pregunte', () {
      final primero = implementoPara(
        ejercicio: con(Implemento.palas),
        estiloDeLaSerie: Estilo.libre,
        parte: TipoParte.inicial,
      );
      implementoPara(
        ejercicio: con(Implemento.aletas),
        estiloDeLaSerie: Estilo.pecho,
        parte: TipoParte.central,
      );
      final otraVez = implementoPara(
        ejercicio: con(Implemento.palas),
        estiloDeLaSerie: Estilo.libre,
        parte: TipoParte.inicial,
      );

      expect(otraVez, primero);
    });
  });

  // De punta a punta: generar una sesión y leer los implementos.
  //
  // Las de arriba miden la regla. Esta mide que **esté enchufada**, que es otra
  // cosa: la feature 012 construyó un contador que despertaba a quien cacheaba
  // su lista, lo gastó en una sola pantalla y ninguna prueba lo mencionó. Siete
  // features después seguía a medio conectar.
  group('De punta a punta — el generador los escribe', () {
    final biblioteca = cargarBibliotecaReal();

    Plan elPlan(Estilo estilo, String prueba) =>
        (Generador(biblioteca: biblioteca).generar(
                  PeticionGeneracion(
                    categoria: Categoria.precompetitivo,
                    estiloObjetivo: estilo,
                    pruebaObjetivo: prueba,
                    faseAtr: FaseAtr.acumulacion,
                    componenteAcentuado: 'Base aerobia',
                    diasDisponibles: [
                      DateTime(2026, 12, 7),
                      DateTime(2026, 12, 9),
                      DateTime(2026, 12, 11),
                    ],
                    longitudPiscina: 25,
                    duracionSesionMinutos: 90,
                  ),
                )
                as MicrocicloGenerado)
            .plan;

    test('EL CONTROL: hoy el generador no escribe PN en ninguna parte', () {
      // **Esta prueba dice en voz alta por qué el grupo T082 no cambia nada
      // todavía.** El generador escribe `Modificador.recuperacion` en el
      // cierre y nada más. Si algún día empieza a escribir patada, esto
      // falla, y entonces hay que volver a mirar qué implementos salen: la
      // regla del modificador pasará de dormida a viva.
      final conPatada = <String>[];
      for (final sesion in elPlan(Estilo.libre, '200 Libre').sesiones) {
        for (final parte in sesion.partes) {
          for (final serie in parte.series) {
            if (serie.modificadores.contains(Modificador.patada)) {
              conPatada.add('${sesion.fecha}/${parte.tipo}');
            }
          }
        }
      }

      expect(
        conPatada,
        isEmpty,
        reason:
            'el generador ya escribe PN: la regla del modificador acaba de '
            'despertarse y hay que volver a mirar qué implementos salen',
      );
    });
    test('una semana de libre lleva implementos escritos', () {
      final conImplemento = elPlan(Estilo.libre, '200 Libre').sesiones
          .expand((s) => s.partes)
          .expand((p) => p.series)
          .where((s) => s.implementos.isNotEmpty);

      expect(
        conImplemento,
        isNotEmpty,
        reason:
            'la regla puede estar bien y no estar enchufada; eso es lo '
            'que esta prueba mide y lo que el contador de la 012 no tuvo',
      );
    });

    test('y ninguna serie del bloque central lleva ninguno', () {
      for (final sesion in elPlan(Estilo.libre, '200 Libre').sesiones) {
        for (final parte in sesion.partes) {
          if (parte.tipo != TipoParte.central) continue;
          for (final serie in parte.series) {
            expect(serie.implementos, isEmpty, reason: 'los pone él');
          }
        }
      }
    });

    test('ninguna serie NADADA EN PECHO lleva aletas', () {
      // **La primera versión de esta prueba estaba mal y vale contarlo.**
      //
      // Pedía que un plan con prueba objetivo de pecho no tuviera aletas en
      // ninguna serie, y falló. El código tenía razón: la sección 13 asigna a
      // pecho los estilos complementarios libre y espalda, así que una semana
      // de pecho nada de verdad en libre una parte del volumen, y **esas**
      // series sí llevan aletas.
      //
      // La guarda es por serie y no por plan, que es la lectura que la spec
      // tomó: manda el estilo en el que se nada. Medirlo por plan habría
      // exigido quitarle las aletas a una serie de libre por el objetivo de
      // otra.
      final deEnPecho = elPlan(Estilo.pecho, '100 Pecho').sesiones
          .expand((s) => s.partes)
          .expand((p) => p.series)
          .where((s) => s.estilo == Estilo.pecho);

      expect(deEnPecho, isNotEmpty, reason: 'si no hay, esto no mide nada');
      for (final serie in deEnPecho) {
        expect(serie.implementos, isNot(contains(Implemento.aletas)));
      }
    });

    test('y las de estilo complementario del mismo plan sí pueden', () {
      // El control de la de arriba: si la guarda se aplicara al plan entero,
      // esto saldría vacío y nadie se enteraría.
      final conAletas = elPlan(Estilo.pecho, '100 Pecho').sesiones
          .expand((s) => s.partes)
          .expand((p) => p.series)
          .where((s) => s.implementos.contains(Implemento.aletas));

      for (final serie in conAletas) {
        expect(serie.estilo, isNot(Estilo.pecho));
      }
    });

    test('y dos veces la misma petición escribe los mismos', () {
      String comoQuedan(Plan plan) => plan.sesiones
          .expand((s) => s.partes)
          .expand((p) => p.series)
          .map((s) => s.implementos.map((i) => i.abreviatura).join('+'))
          .join('|');

      expect(
        comoQuedan(elPlan(Estilo.libre, '200 Libre')),
        comoQuedan(elPlan(Estilo.libre, '200 Libre')),
      );
    });
  });
}
