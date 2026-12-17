/// Los cinco invariantes de una línea de parte, sin montar una pantalla.
///
/// **Son reglas sobre metros y nombres**, y el principio III quiere que se
/// prueben como se prueban las del dominio: con la función, no con un widget.
/// Montar una pantalla para comprobar una suma mide el widget y la suma a la
/// vez, y cuando falla no dice cuál de las dos.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/ui/nadador/lineas_de_parte.dart';

/// Un ejercicio con el nombre exacto que se le pide.
///
/// No se busca en la Biblioteca aquí a propósito: estas pruebas son sobre
/// **colapsar y conservar**, y meter la Biblioteca de verdad las haría fallar
/// también cuando cambie un nombre del documento.
Ejercicio _ejercicio(String nombre) => Ejercicio(
  nombre: nombre,
  nombreBase: nombre,
  estilo: Estilo.libre,
  descripcion: 'da igual para esta prueba',
  errorQueCorrige: 'da igual para esta prueba',
  requiereDesambiguacion: false,
);

Serie _tecnica(
  String nombre, {
  int repeticiones = 8,
  int distancia = 50,
  Zona zona = Zona.a1,
}) => Serie(
  repeticiones: repeticiones,
  distancia: distancia,
  zona: zona,
  estilo: Estilo.libre,
  ejercicio: _ejercicio(nombre),
);

Serie _nadoCompleto({int repeticiones = 4, int distancia = 100}) => Serie(
  repeticiones: repeticiones,
  distancia: distancia,
  zona: Zona.a1,
  estilo: Estilo.libre,
);

void main() {
  group('L3 — se colapsan las consecutivas con las tres cosas iguales', () {
    test('cuatro iguales y seguidas dan UNA línea', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
          _tecnica('ROZAR SUPERFICIE'),
          _tecnica('PUÑOS'),
        ],
      );

      final lineas = lineasDe(parte);

      expect(lineas, hasLength(1));
      // **Esto decía 8, y 8 era falso** (feature 025). Cuatro series de
      // 8×50 son 1600 metros, y la línea los guardaba; lo que declaraba
      // eran 400. Este fixture llevaba la cifra mala escrita a mano y
      // pasaba, que es exactamente cómo el defecto sobrevivió dos
      // features.
      expect(lineas.single.repeticiones, 32);
      expect(lineas.single.distancia, 50);
      expect(lineas.single.zona, Zona.a1);
      // Y los dos números, uno contra el otro, que es lo que había que
      // haber afirmado desde el principio.
      expect(
        lineas.single.repeticiones * lineas.single.distancia,
        lineas.single.metros,
      );
    });

    test('si cambia la distancia NO se juntan', () {
      // Juntarlas tendría que inventar un número para la línea, y la línea
      // diría una distancia que nadie nada.
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA', distancia: 100),
        ],
      );

      expect(lineasDe(parte), hasLength(2));
    });

    test('si cambia la zona NO se juntan', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA', zona: Zona.a2),
        ],
      );

      expect(lineasDe(parte), hasLength(2));
    });

    test('si cambian las repeticiones NO se juntan', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA', repeticiones: 4),
        ],
      );

      expect(lineasDe(parte), hasLength(2));
    });

    test('iguales pero NO consecutivas se quedan en dos líneas', () {
      // **Reordenar las series cambiaría el orden en que ella nada**, y ése es
      // del entrenador, no de una pantalla.
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _nadoCompleto(),
          _tecnica('TOCAR AXILA'),
        ],
      );

      final lineas = lineasDe(parte);

      expect(lineas, hasLength(3));
      expect(lineas.first.nombres, isEmpty);
      expect(lineas.last.nombres, isEmpty);
    });

    test('una técnica no se junta con un nado completo', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO', repeticiones: 4, distancia: 100),
          _nadoCompleto(),
        ],
      );

      expect(
        lineasDe(parte),
        hasLength(2),
        reason:
            'Tienen las tres cosas iguales, pero una lleva ejercicio y la otra '
            'no: juntarlas esconde que una es técnica',
      );
    });
  });

  group('L4 — una sola serie no lleva lista de nombres', () {
    test('una serie técnica sola da una línea sin nombres', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [_tecnica('PUNTO MUERTO')],
      );

      final linea = lineasDe(parte).single;

      expect(
        linea.nombres,
        isEmpty,
        reason:
            'Una serie ya era una línea. Ponerle una lista de un nombre debajo '
            'añade texto en la pantalla que se quejaba de tener demasiado',
      );
      expect(linea.seriesQueRepresenta, 1);
    });
  });

  group('L1 — los metros son la suma de verdad', () {
    test('cuatro de 8×50 suman 1600, no 400', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
          _tecnica('ROZAR SUPERFICIE'),
          _tecnica('PUÑOS'),
        ],
      );

      expect(
        lineasDe(parte).single.metros,
        1600,
        reason:
            'Una línea que diga otro número es peor que cuatro líneas, porque '
            'cuatro líneas al menos son ciertas',
      );
    });

    test('y la suma de las líneas es la de la parte', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _nadoCompleto(),
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
        ],
      );

      final suma = lineasDe(parte).fold(0, (t, l) => t + l.metros);

      expect(
        suma,
        parte.metros,
        reason:
            'Si las líneas no suman lo que suma la parte, la cabecera y el '
            'cuerpo de la tarjeta se contradicen en la misma pantalla',
      );
    });
    test('la línea nunca dice una distancia que nadie nada', () {
      // **Esta prueba la pidió el control T043.**
      //
      // El control quita la comprobación de distancia de `_seJuntan` y pide
      // que falle «la comprobación de metros». Con las pruebas que había
      // fallaba L3 y los metros pasaban, porque ningún caso mezclaba
      // distancias **y** miraba la suma a la vez.
      //
      // Si las dos se juntaran, la línea diría `8×50` y llevaría 1200 m: una
      // distancia que nadie nada, dicha con una cifra que sí se nada.
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA', distancia: 100),
        ],
      );

      for (final linea in lineasDe(parte)) {
        expect(
          linea.metros,
          linea.repeticiones * linea.distancia * linea.seriesQueRepresenta,
          reason:
              'La línea dice ${linea.repeticiones}×${linea.distancia} por '
              '${linea.seriesQueRepresenta} series y declara '
              '${linea.metros} m. Los dos números no pueden ser ciertos a '
              'la vez',
        );
      }
    });
  });

  group('L2 — no se pierde ningún nombre', () {
    test('cuatro series colapsadas enumeran los cuatro nombres, en orden', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
          _tecnica('ROZAR SUPERFICIE'),
          _tecnica('PUÑOS'),
        ],
      );

      expect(lineasDe(parte).single.nombres, [
        'PUNTO MUERTO',
        'TOCAR AXILA',
        'ROZAR SUPERFICIE',
        'PUÑOS',
      ]);
    });

    test('tantos nombres como series colapsadas', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
          _tecnica('ROZAR SUPERFICIE'),
        ],
      );

      final linea = lineasDe(parte).single;

      expect(linea.nombres, hasLength(3));
      expect(linea.seriesQueRepresenta, 3);
      // **Esta afirmación tenía la contradicción escrita como si fuera la
      // regla** (feature 025): multiplicaba por `nombres.length` porque
      // `repeticiones` valía por una sola serie. Ahora vale por la tirada
      // entera, así que el factor sobra y la relación es la honesta.
      expect(
        linea.metros,
        linea.repeticiones * linea.distancia,
        reason:
            'Una línea que se contradice a sí misma es peor que varias, '
            'porque varias al menos son ciertas',
      );
      expect(
        linea.repartos.fold(0, (suma, r) => suma + r.repeticiones),
        linea.repeticiones,
        reason: 'los repartos suman el conteo que la línea declara',
      );
    });
  });

  group('L5 — construir las líneas NO toca la parte', () {
    test('la parte conserva sus cuatro series con sus nombres exactos', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
          _tecnica('ROZAR SUPERFICIE'),
          _tecnica('PUÑOS'),
        ],
      );

      // Se lee lo de antes, se construyen las líneas, se vuelve a leer.
      final antes = parte.series.map((s) => s.ejercicio?.nombre).toList();
      final lineas = lineasDe(parte);
      final despues = parte.series.map((s) => s.ejercicio?.nombre).toList();

      expect(
        lineas,
        hasLength(1),
        reason: 'si no colapsó, la prueba no mide nada',
      );
      expect(parte.series, hasLength(4));
      expect(
        despues,
        antes,
        reason:
            'Colapsar en el dominio perdería los nombres exactos de la '
            'Biblioteca, y el FR-004 de la 002 los exige carácter por carácter',
      );
      expect(despues, [
        'PUNTO MUERTO',
        'TOCAR AXILA',
        'ROZAR SUPERFICIE',
        'PUÑOS',
      ]);
    });

    test('y los metros de la parte no cambian', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [_tecnica('PUNTO MUERTO'), _tecnica('TOCAR AXILA')],
      );

      final antes = parte.metros;
      lineasDe(parte);

      expect(parte.metros, antes);
    });
  });

  group('la prueba no pasa por vacía', () {
    test('una parte sin series da cero líneas, no una línea vacía', () {
      expect(lineasDe(const Parte(tipo: TipoParte.cierre)), isEmpty);
    });

    test('`lineasDe` colapsa de verdad: cuatro entran, una sale', () {
      // Si `lineasDe` devolviera siempre una línea por serie, media docena de
      // pruebas de arriba seguirían pasando. Ésta es la que lo descarta.
      final parte = Parte(
        tipo: TipoParte.central,
        series: [
          _tecnica('PUNTO MUERTO'),
          _tecnica('TOCAR AXILA'),
          _tecnica('ROZAR SUPERFICIE'),
          _tecnica('PUÑOS'),
        ],
      );

      expect(parte.series, hasLength(4));
      expect(lineasDe(parte), hasLength(1));
    });
  });

  comprobarLaEtiquetaTecnica();
}

/// La etiqueta de bloque técnico lleva el ESTILO, no la zona.
///
/// **Esto lo corregí a mitad de la 016.** Escribí `8×50 TEC A1`, poniendo la
/// zona donde su notación pone el estilo. El glosario de la 002 lo dice sin
/// ambigüedad —`TEC L` es Libre, `TEC E` es Espalda— y el roadmap citaba
/// `8×50 TEC E`, cuya E yo leí como una zona cuando es un estilo.
///
/// `8×50 TEC A1` no es algo que él escriba, y una pantalla que inventa notación
/// es peor que una con demasiado texto: la segunda se lee mal, la primera se lee
/// bien y dice otra cosa.
void comprobarLaEtiquetaTecnica() {
  group('la etiqueta TEC sale del glosario', () {
    test('una tirada de Libre se etiqueta `TEC L`', () {
      final parte = Parte(
        tipo: TipoParte.central,
        series: [_tecnica('PUNTO MUERTO'), _tecnica('TOCAR AXILA')],
      );

      expect(
        lineasDe(parte).single.etiquetaTecnica,
        'TEC L',
        reason:
            'La etiqueta tiene que salir de `Glosario.etiquetasTecnicas`, que '
            'es la fuente única de qué etiquetas existen (sección 8)',
      );
    });

    test('y la que escriba el glosario, no un mapa paralelo', () {
      // Si alguien añade una etiqueta al glosario, esto la encuentra sin que
      // haya que acordarse de tocar `lineas_de_parte.dart`. Es la séptima
      // lección del proyecto: una regla, un sitio.
      expect(
        Glosario.etiquetasTecnicas.values,
        contains(Estilo.libre),
        reason:
            'Si el glosario deja de mapear Libre, la prueba de arriba mide una '
            'etiqueta que la app ya no usaría',
      );
    });
  });
}
