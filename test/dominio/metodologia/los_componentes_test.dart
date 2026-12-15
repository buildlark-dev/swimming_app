/// El componente acentuado mueve el porcentaje técnico (hallazgo 7, T048).
///
/// Lo que esta prueba cuida no es la aritmética: es que **los tres nombres que
/// Acumulación publica estén los tres reconocidos**. Si él renombra un
/// objetivo en `fases_atr.dart` y `componentes.dart` no se entera, el nombre
/// nuevo cae en el porcentaje por defecto, los tres meses vuelven a salir
/// iguales, y nada avisa. Así se escondió este hallazgo la primera vez: por
/// una comparación que miraba rótulos.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/metodologia/componentes.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

void main() {
  group('las tres cifras que él decidió el 2026-12-12', () {
    test('Técnica sube a 60', () {
      expect(porcentajeTecnicoDe('Técnica'), 60);
    });

    test('Economía de nado se queda en el 50 de Acumulación', () {
      expect(porcentajeTecnicoDe('Economía de nado'), 50);
      expect(porcentajeTecnicoDe('Economía de nado'), porcentajeTecnicoPorDefecto);
    });

    test('Base aeróbica baja a 40', () {
      expect(porcentajeTecnicoDe('Base aeróbica'), 40);
    });

    test('y las tres son distintas, que es el punto', () {
      final cifras = {
        porcentajeTecnicoDe('Técnica'),
        porcentajeTecnicoDe('Economía de nado'),
        porcentajeTecnicoDe('Base aeróbica'),
      };
      expect(cifras, hasLength(3));
    });
  });

  group('el texto es suyo y viene a mano', () {
    test('reconoce por prefijo: «Técnica de eficiencia» es técnica', () {
      expect(porcentajeTecnicoDe('Técnica de eficiencia'), 60);
    });

    test('sin tildes también, que es como se escribe deprisa', () {
      expect(porcentajeTecnicoDe('tecnica'), 60);
      expect(porcentajeTecnicoDe('base aerobica'), 40);
    });

    test('con espacios de sobra, igual', () {
      expect(porcentajeTecnicoDe('  Base aeróbica  '), 40);
    });

    test('«Técnicamente» NO es técnica: el prefijo exige palabra entera', () {
      // Sin esta guarda, cualquier palabra que empiece por «tecnica» movería
      // el plan. Reconocer de más es peor que no reconocer: cambia lo que se
      // nada sin que él lo haya pedido.
      expect(porcentajeTecnicoDe('Tecnicamente otra cosa'), 50);
    });

    test('lo que la metodología no nombra no mueve nada', () {
      expect(porcentajeTecnicoDe('ritmo competitivo'), porcentajeTecnicoPorDefecto);
      expect(porcentajeTecnicoDe('velocidad'), porcentajeTecnicoPorDefecto);
      expect(porcentajeTecnicoDe(''), porcentajeTecnicoPorDefecto);
    });
  });

  group('EL CONTROL: los tres objetivos de Acumulación están reconocidos', () {
    test('los tres dan tres cifras distintas', () {
      // **Esto es el candado.** `tresPropuestasPara` construye los acentos de
      // las categorías sin ATR partiendo `FaseAtr.acumulacion.objetivos` por
      // comas. Si uno de esos tres no cae aquí, se queda en el porcentaje por
      // defecto y su mes vuelve a ser idéntico al de Economía de nado.
      //
      // No se comprueba «ninguno es el de por defecto» —Economía de nado SÍ
      // lo es, a propósito— sino que **los tres sean distintos entre sí**,
      // que es la propiedad de la que depende que elegir entre tres sea
      // elegir.
      final objetivos = FaseAtr.acumulacion.objetivos
          .split(',')
          .map((o) => o.trim())
          .toList();

      expect(objetivos, hasLength(3));

      final cifras = objetivos.map(porcentajeTecnicoDe).toSet();
      expect(
        cifras,
        hasLength(3),
        reason:
            'alguno de $objetivos no está en componentes.dart y le tocó el '
            'porcentaje por defecto: dos de los tres meses saldrán iguales',
      );
    });

    test('y ninguno sobra: lo reconocido es lo que la fase nombra', () {
      final objetivos = FaseAtr.acumulacion.objetivos
          .split(',')
          .map((o) => o.trim().toLowerCase())
          .map(_sinTildes)
          .toSet();

      expect(componentesReconocidos.toSet(), objetivos);
    });
  });
}

String _sinTildes(String texto) {
  const tildes = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ñ': 'n'};
  return texto.split('').map((l) => tildes[l] ?? l).join();
}
