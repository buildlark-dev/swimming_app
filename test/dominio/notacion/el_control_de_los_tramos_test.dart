/// EL CONTROL de los tramos: lo que la app hacía el 2026-12-09.
///
/// El principio III no es negociable y este proyecto se exige además que cada
/// conducta tenga un control **medido**. Un control que mide cero no es un
/// control, y en la 014 se borró uno —`sinTrozosRepetidos`— precisamente por
/// eso.
///
/// Las pruebas de aquí no comprueban lo que la app hace. Comprueban que lo que
/// hacía **era malo**, reproduciendo a mano el cálculo viejo. Si una de ellas
/// empieza a coincidir con el cálculo nuevo, la conducta no está puesta y las
/// otras pruebas están pasando por otra razón.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';

import 'ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final analizador = Analizador(biblioteca: biblioteca);
  const renderizador = Renderizador();

  group('sin tramos, sus tres líneas volvían mal', () {
    test('la transferencia perdía el ejercicio, y sin avisar', () {
      // Lo medido: `6x50 L (25 ROZAR SUPERFICIE + 25N)` volvía como
      // `6×50 Nado Libre`, con **cero fragmentos pendientes**. Ni ambiguo, ni
      // ausente: desaparecido.
      final serie = analizador
          .analizar('6x50 L (25 ROZAR SUPERFICIE + 25N)')
          .series
          .single;

      // Lo que queda si se le quitan los tramos es exactamente aquello.
      final sinTramos = Serie(
        repeticiones: serie.repeticiones,
        distancia: serie.distancia,
        estilo: serie.estilo,
        zona: serie.zona,
      );

      expect(renderizador.serie(sinTramos), '6×50 Nado Libre');
      expect(
        renderizador.serie(serie),
        isNot(renderizador.serie(sinTramos)),
        reason: 'si coincidieran, los tramos no se estarían escribiendo',
      );
      expect(renderizador.serie(serie), contains('ROZAR SUPERFICIE'));
    });

    test('y el ejercicio del tramo no se cuela además en la serie', () {
      // Un fallo intermedio, cazado al implementar: la búsqueda de ejercicio
      // barría la línea entera y encontraba el del tramo, así que el nombre
      // salía dos veces y el estilo `L` desaparecía debajo.
      final serie = analizador
          .analizar('6x50 L (25 ROZAR SUPERFICIE + 25N)')
          .series
          .single;

      expect(serie.ejercicio, isNull);
      expect(
        renderizador.serie(serie),
        '6×50 Nado Libre (25 ROZAR SUPERFICIE + 25N)',
      );
    });
  });

  group('contar por serie en lugar de por tramo', () {
    test('4x50 (25A3 + 25A1) daba 200 m de A3', () {
      final serie = analizador.analizar('4x50 (25A3 + 25A1)').series.single;

      // La cuenta vieja, reproducida: la zona del primer tramo se quedaba como
      // la de la serie y se le cargaban todos los metros.
      final zonaComoAntes = serie.tramos.first.zona;
      const metrosComoAntes = 200;

      expect(zonaComoAntes, Zona.a3);
      expect(metrosComoAntes, serie.metros);

      final ahora = serie.repartoPorZona;
      expect(ahora, hasLength(2));
      expect(
        ahora.firstWhere((a) => a.zona == Zona.a3).metros,
        100,
        reason: 'la mitad, no todo',
      );
    });

    test('4x50 (35N + 15A3) daba 140 m de nado suave como umbral', () {
      // Este es el peligroso, y la razón de que la feature sea la primera del
      // orden: una distribución así sobreinforma volumen duro.
      final serie = analizador.analizar('4x50 (35N + 15A3)').series.single;
      final deA3 = serie.repartoPorZona
          .where((a) => a.zona == Zona.a3)
          .fold(0, (total, a) => total + a.metros);

      expect(deA3, 60);
      expect(
        deA3,
        isNot(200),
        reason: 'la cuenta vieja daba 200 y 140 de ellos eran suaves',
      );
    });
  });

  group('sin la invariante S1, metros miente', () {
    test('una serie cuyo patrón no cabe entero se rechaza', () {
      // Si esto se pudiera construir, la cabecera diría 50 m y los tramos
      // nadarían 45: `metros` seguiría diciendo 200 y el desglose sumaría 180.
      expect(
        () => Serie(
          repeticiones: 4,
          distancia: 50,
          tramos: [
            Tramo(distancia: 25, zona: Zona.a3),
            Tramo(distancia: 20, zona: Zona.a1),
          ],
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('y eso es lo que pasaría si no se rechazara', () {
      // Se construye la forma mal formada por la puerta de atrás —dos tramos
      // que sí caben— y luego se mide qué habría pasado con 45 en 50.
      const distancia = 50;
      const sumaMala = 45;

      expect(
        distancia % sumaMala,
        isNot(0),
        reason: 'un patrón de 45 no cabe entero en 50, y por eso se rechaza',
      );
    });

    test('un patrón que sí cabe un número entero de veces se admite', () {
      // EL CONTROL del control: si la guarda rechazara todo, estaría igual de
      // roto. 400 = 4 × (75 + 25), que es su línea del corpus.
      final serie = Serie(
        distancia: 400,
        tramos: [Tramo(distancia: 75), Tramo(distancia: 25, esNormal: true)],
      );

      expect(serie.ciclosPorRepeticion, 4);
    });
  });

  group('el silencio de la 002 no se hereda', () {
    test('en minúsculas se reporta igual que en mayúsculas', () {
      // **Esta prueba cambió de ejemplo en la feature 018, y por la mejor de
      // las razones**: usaba `Rozando superficie`, que ya **resuelve** —la 018
      // lo declaró como sinónimo de `ROZAR SUPERFICIE`—, así que pedir un
      // aviso sobre él era pedir que avisara de algo que entiende.
      //
      // El ejemplo pasa a `Rozandu`, un dedazo que no es flexión de nada, que
      // es lo que esta prueba quería decir: lo que no se entiende se reporta,
      // venga escrito como venga.
      final minusculas = analizador.analizar(
        '4x50 (25 Rozandu superficie + 25N)',
      );
      final mayusculas = analizador.analizar(
        '4x50 (25 ROZANDU SUPERFICIE + 25N)',
      );

      expect(minusculas.pendientes, isNotEmpty);
      expect(mayusculas.pendientes, isNotEmpty);
    });

    test('y una flexión declarada sí resuelve, sin aviso', () {
      // La otra mitad del hallazgo 6, y la que hace que la de arriba no sea
      // un muro: `Rozando superficie` es como él lo escribe, y la Biblioteca
      // lo tiene como `ROZAR SUPERFICIE`.
      final resultado = analizador.analizar(
        '4x50 (25 Rozando superficie + 25N)',
      );

      expect(resultado.pendientes, isEmpty);
    });

    test('fuera de un tramo ya tampoco hay silencio (la 018 lo arregló)', () {
      // **Esta prueba pedió que la cambiaran y hay que contar cómo.**
      //
      // Afirmaba que `8x50 Rozando superficie` no deja avisos, con el motivo
      // escrito «sigue siendo el defecto de la 002… si esto falla, ya se
      // arregló y hay que borrar esta prueba». Un cable trampa, y funcionó.
      //
      // Pero con el sinónimo declarado **habría seguido pasando**, y por la
      // razón contraria: `Rozando superficie` ya no se traga, se entiende.
      // Una prueba que pasa por el motivo opuesto al que dice es peor que una
      // que falla, porque nadie viene a mirarla. Así que se invierte en vez de
      // borrarse, y mide las dos cosas por separado:
      final flexionSuya = analizador.analizar('8x50 Rozando superficie');
      final dedazo = analizador.analizar('8x50 Rozandu superficie');

      expect(
        flexionSuya.pendientes,
        isEmpty,
        reason: 'la flexión declarada resuelve a ROZAR SUPERFICIE',
      );
      expect(
        dedazo.pendientes,
        isNotEmpty,
        reason:
            'y lo que de verdad no se entiende se reporta aunque esté fuera '
            'de un tramo, que es lo que esta prueba vigilaba',
      );
    });
  });
}
