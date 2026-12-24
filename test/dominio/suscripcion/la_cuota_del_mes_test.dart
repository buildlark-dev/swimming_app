/// Un vídeo al mes quiere decir uno (feature 020, US3).
///
/// Las cifras salen de la fuente única y nunca están escritas aquí: cambiar
/// una cuota en `niveles.dart` cambia lo que estas pruebas esperan, y una
/// pantalla que la llevara a mano se caería.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';

final elPrimero = DateTime(2026, 12, 1, 9);

Suscripcion suscrita({
  ClaveDeNivel nivel = ClaveDeNivel.premium,
  CicloDeCobro ciclo = CicloDeCobro.mensual,
  DateTime? comienza,
  DateTime? termina,
  DateTime? canceladaEn,
}) {
  final desde = comienza ?? elPrimero;
  return Suscripcion(
    nadadorId: 'u-ana',
    nivel: nivel,
    comienza: desde,
    termina: termina ??
        (ciclo == CicloDeCobro.anual
            ? DateTime(desde.year + 1, desde.month, desde.day)
            : DateTime(desde.year, desde.month + 1, desde.day)),
    ciclo: ciclo,
    canceladaEn: canceladaEn,
  );
}

void main() {
  group('el periodo sale de la subida', () {
    test('el mes cero es el primero', () {
      expect(
        periodoDeLaCuota(suscrita(), DateTime(2026, 12, 15)),
        '2026-12-01+0',
      );
    });

    test('y pasado el día de arranque, el siguiente', () {
      expect(
        periodoDeLaCuota(suscrita(), DateTime(2027, 1, 2)),
        '2026-12-01+1',
      );
    });

    test('un día antes del arranque sigue siendo el mes anterior', () {
      // El 30 de diciembre con arranque el 1 es el mes cero; el 31 de enero
      // con arranque el 1 ya es el uno. Lo que no puede pasar es que el día 31
      // de un mes de 30 días se salte un periodo entero.
      expect(
        periodoDeLaCuota(suscrita(), DateTime(2026, 12, 31)),
        '2026-12-01+0',
      );
      expect(
        periodoDeLaCuota(
          suscrita(comienza: DateTime(2026, 12, 31, 9)),
          DateTime(2027, 1, 30),
        ),
        '2026-12-31+0',
      );
    });

    test('UN PLAN ANUAL MIDE POR MES, no entrega doce de golpe', () {
      // La decisión del entrenador del 2026-12-23, y la trampa que tendría una
      // implementación que confundiera el ciclo de cobro con el de la cuota:
      // un cobro al año, doce periodos de cuota.
      final anual = suscrita(ciclo: CicloDeCobro.anual);
      expect(periodoDeLaCuota(anual, DateTime(2026, 12, 15)), '2026-12-01+0');
      expect(periodoDeLaCuota(anual, DateTime(2027, 6, 15)), '2026-12-01+6');
      expect(periodoDeLaCuota(anual, DateTime(2027, 11, 15)), '2026-12-01+11');

      // Y la cuota de cada uno de esos meses es la del nivel, no doce veces.
      final cuota = cuotaDelMes(
        suscripcion: anual,
        gastadosEnElPeriodo: 0,
        ahora: DateTime(2027, 6, 15),
      );
      expect(cuota.incluidos, niveles[ClaveDeNivel.premium]!.videosAlMes);
    });

    test('renovar no confunde el mes uno de un periodo con el del anterior', () {
      // El identificador lleva el arranque además del índice. Sin eso, los
      // apuntes del periodo pasado contarían contra el nuevo.
      final primera = suscrita(comienza: DateTime(2026, 12, 1, 9));
      final segunda = suscrita(comienza: DateTime(2027, 1, 1, 9));
      expect(
        periodoDeLaCuota(primera, DateTime(2026, 12, 15)),
        isNot(periodoDeLaCuota(segunda, DateTime(2027, 1, 15))),
      );
    });
  });

  group('las cuatro celdas, con los dos ejes moviéndose', () {
    // Suscripción activa/vencida × dentro de cuota/pasada de cuota. Una prueba
    // que solo mueva un eje pasa sin medir nada: es la trampa que dejó hueca la
    // T038 de la 025, la compuerta de la 026 y el control 10 de la 027.
    final dentroDelPeriodo = DateTime(2026, 12, 15);
    final pasadoElPeriodo = DateTime(2027, 3, 15);

    test('activa + dentro de cuota: le quedan vídeos', () {
      final cuota = cuotaDelMes(
        suscripcion: suscrita(),
        gastadosEnElPeriodo: 1,
        ahora: dentroDelPeriodo,
      );
      expect(cuota.tieneCuota, isTrue);
      expect(cuota.seAgoto, isFalse);
      expect(cuota.quedan, niveles[ClaveDeNivel.premium]!.videosAlMes - 1);
    });

    test('activa + pasada de cuota: se agotó, y se sabe cuándo vuelve', () {
      final cuota = cuotaDelMes(
        suscripcion: suscrita(),
        gastadosEnElPeriodo: niveles[ClaveDeNivel.premium]!.videosAlMes,
        ahora: dentroDelPeriodo,
      );
      expect(cuota.seAgoto, isTrue);
      expect(cuota.quedan, 0);
      expect(cuota.proximoMes.isAfter(dentroDelPeriodo), isTrue);
    });

    test('vencida + dentro de cuota: no hay cuota que gastar', () {
      // **Vencer cambia lo que se entrega, nunca lo que se conserva** (I5). Lo
      // que se entrega pasa a ser lo del nivel gratuito, que no incluye
      // vídeos; lo que ella ya subió sigue donde estaba.
      final cuota = cuotaDelMes(
        suscripcion: suscrita(),
        gastadosEnElPeriodo: 0,
        ahora: pasadoElPeriodo,
      );
      expect(cuota.tieneCuota, isFalse);
      expect(cuota.quedan, 0);
    });

    test('vencida + pasada de cuota: lo mismo, y sin marca de agotada', () {
      // **Donde no hay nada que decir no hay marca.** Decirle «se te acabó el
      // mes» a quien no tiene mes es inventarse una cuota para quitársela.
      final cuota = cuotaDelMes(
        suscripcion: suscrita(),
        gastadosEnElPeriodo: 5,
        ahora: pasadoElPeriodo,
      );
      expect(cuota.tieneCuota, isFalse);
      expect(cuota.seAgoto, isFalse);
      expect(cuota.quedan, 0);
    });
  });

  group('lo que la cuota no es', () {
    test('el nivel gratuito no tiene cuota, y eso no es tenerla agotada', () {
      final cuota = cuotaDelMes(
        suscripcion: null,
        gastadosEnElPeriodo: 0,
        ahora: elPrimero,
      );
      expect(cuota.tieneCuota, isFalse);
      expect(cuota.seAgoto, isFalse);
    });

    test('cancelar no quita la cuota: el periodo corre hasta el final', () {
      // I4. En un plan anual cancelado en enero son once meses más, cada uno
      // con su vídeo. Quitarle la cuota al cancelar sería devolverle el dinero
      // en servicio sin devolverle el dinero.
      final cancelada = suscrita(
        ciclo: CicloDeCobro.anual,
        canceladaEn: DateTime(2027, 1, 5),
      );
      final cuota = cuotaDelMes(
        suscripcion: cancelada,
        gastadosEnElPeriodo: 0,
        ahora: DateTime(2027, 10, 15),
      );
      expect(cancelada.estaCancelada, isTrue);
      expect(cuota.tieneCuota, isTrue);
      expect(cuota.quedan, niveles[ClaveDeNivel.premium]!.videosAlMes);
    });

    test('nunca queda negativa, aunque se hayan contado de más', () {
      final cuota = cuotaDelMes(
        suscripcion: suscrita(),
        gastadosEnElPeriodo: 99,
        ahora: DateTime(2026, 12, 15),
      );
      expect(cuota.quedan, 0);
    });
  });

  // Lo que impide reiniciar la cuota cambiando el reloj del teléfono (FR-022).
  //
  // **El proyecto ya tomó esta decisión una vez** y esto la reutiliza en vez de
  // inventar un segundo mecanismo: `las_fechas_del_servidor_se_normalizan_test`
  // es el cerrojo que mantiene el conocimiento de `Timestamp` en un solo
  // archivo, y se escribió porque el recorrido de la 010 encontró ilegible en el
  // Pixel 7 todo registro que había viajado.
  group('el reloj del teléfono no mueve la cuota', () {
    test('la ventana del periodo sale de comienza, que escribió el servidor', () {
      final s = suscrita(comienza: DateTime(2026, 12, 1, 9));
      final primera = ventanaDelPeriodo(s, DateTime(2026, 12, 15));
      expect(primera.desde, DateTime(2026, 12, 1, 9));
      expect(primera.hasta, DateTime(2027, 1, 1, 9));

      final segunda = ventanaDelPeriodo(s, DateTime(2027, 1, 15));
      expect(segunda.desde, DateTime(2027, 1, 1, 9));
      expect(segunda.hasta, DateTime(2027, 2, 1, 9));

      // Las ventanas no se solapan ni dejan hueco: un apunte cae en una y solo
      // una. Un hueco sería un vídeo gratis cada mes.
      expect(primera.hasta, segunda.desde);
    });

    test('el apunte lleva el sello del servidor y el conteo filtra por él', () {
      // Leído de la fuente, porque `cloud_firestore` necesita canales de
      // plataforma y no corre bajo `flutter test`.
      // **Dos archivos desde que el conteo tiene casa propia.** El sello se
      // escribe donde se anota el vídeo; el filtro vive donde se cuenta, que se
      // mudó a `meses_gastados.dart` cuando la pantalla de suscripción necesitó
      // el mismo conteo. Lo que se vigila no ha cambiado.
      final fuente = File('lib/datos/video/video_en_storage.dart')
          .readAsStringSync();
      final conteo = File('lib/datos/suscripcion/meses_gastados.dart')
          .readAsStringSync();

      expect(
        fuente,
        contains("'apuntadoEn': FieldValue.serverTimestamp()"),
        reason: 'el mes gastado no lleva sello del servidor',
      );

      final desde = conteo.indexOf('Future<int> contarMesesGastados');
      expect(desde, greaterThan(0), reason: 'no existe el conteo');
      final cuerpo = conteo.substring(desde, conteo.indexOf('return apuntes'));
      expect(
        cuerpo,
        contains("'apuntadoEn'"),
        reason: 'el conteo no filtra por el sello del servidor',
      );
      expect(
        cuerpo,
        isNot(contains("isEqualTo: periodo")),
        reason: 'el conteo se fía del periodo que escribió el dispositivo',
      );
    });

    test('y el periodo escrito por el dispositivo no decide nada', () {
      // Se guarda porque hace legible un apunte al mirarlo, y nada más. Si el
      // conteo volviera a fiarse de él, la prueba de arriba se cae.
      final fuente = File('lib/datos/video/video_en_storage.dart')
          .readAsStringSync();
      expect(fuente, contains("'periodo': periodoDeCuota"));
    });
  });

  group('cerrojos sobre el código', () {
    test('el conteo NUNCA lee el bucket', () {
      // I9, leído de la fuente y no razonado, porque `cloud_firestore` y
      // `firebase_storage` necesitan canales de plataforma y no corren bajo
      // `flutter test`: el precedente del proyecto es leer la fuente.
      //
      // Firestore es la única autoridad sobre si un vídeo existe —regla de la
      // 019— y contar objetos del bucket contaría también las subidas que no
      // terminaron.
      // El conteo se mudó a su propia casa; este cerrojo apunta ahí.
      final fuente = File('lib/datos/suscripcion/meses_gastados.dart')
          .readAsStringSync();
      final desde = fuente.indexOf('Future<int> contarMesesGastados');
      expect(desde, greaterThan(0), reason: 'no existe el conteo');
      final cuerpo = fuente.substring(desde);

      expect(cuerpo, contains('mesesGastados'));
      expect(
        cuerpo,
        isNot(contains('bucket')),
        reason: 'el conteo toca el bucket',
      );
      expect(cuerpo, isNot(contains('.ref(')));
    });

    test('el documento del vídeo y el mes gastado se escriben juntos', () {
      // I7. Un lote, no dos escrituras: media subida sería un vídeo que existe
      // sin haber costado una cuota, o una cuota gastada sin vídeo.
      final fuente = File('lib/datos/video/video_en_storage.dart')
          .readAsStringSync();
      final desde = fuente.indexOf('Future<void> anotarQueExiste');
      final hasta = fuente.indexOf('static String idDelMesGastado');
      expect(desde, greaterThan(0));
      expect(hasta, greaterThan(desde));
      final cuerpo = fuente.substring(desde, hasta);

      expect(cuerpo, contains('firestore.batch()'));
      expect(cuerpo, contains("doc(video.id)"));
      expect(cuerpo, contains("collection('mesesGastados')"));
      expect(
        'commit()'.allMatches(cuerpo).length,
        1,
        reason: 'hay más de un commit: las dos escrituras no van juntas',
      );
      // Y que no se haya colado un `.set(` suelto fuera del lote, que es la
      // forma exacta en que esto se rompería sin que nada fallara.
      expect(
        cuerpo,
        isNot(contains('firestore.collection(\'videos\').doc(video.id).set(')),
        reason: 'el documento del vídeo se escribe fuera del lote',
      );
    });
  });
}
