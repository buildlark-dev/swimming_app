/// Las dos marcas de cuota, y la tercera que es no enseñar ninguna.
///
/// Los controles se buscan **por clave**, nunca por su texto (lección de la
/// fase 10 de la 023), y toda prueba afirma primero que existe lo que va a
/// mirar (lección de la 017). El texto se compara **carácter a carácter**:
/// Flutter recorta en silencio, que es por lo que el control 10 de la 027 no
/// disparó.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/suscripcion/cuota_de_video.dart';

Future<void> montarCuota(WidgetTester tester, CuotaDelMes cuota) async {
  await tester.pumpWidget(
    MaterialApp(home: Scaffold(body: CuotaDeVideo(cuota: cuota))),
  );
  await tester.pumpAndSettle();
}

/// Afirma que una marca está y la otra no, **en la misma afirmación**.
///
/// Afirmarlas por separado pasa justo por encima del caso que importa: las dos
/// a la vez.
void soloEsta(WidgetTester tester, String clave) {
  const ambas = ['cuota-del-mes', 'cuota-del-mes-agotada'];
  expect(ambas, contains(clave));
  for (final otra in ambas) {
    expect(
      find.byKey(Key(otra)),
      otra == clave ? findsOneWidget : findsNothing,
      reason: otra == clave
          ? 'falta «$otra»'
          : '«$otra» se enseña a la vez que «$clave»',
    );
  }
}

void main() {
  final premium = niveles[ClaveDeNivel.premium]!;
  final proximo = DateTime(2027, 1, 1, 9);

  testWidgets('le quedan vídeos: se dice cuántos de cuántos', (tester) async {
    await montarCuota(
      tester,
      CuotaDelMes(
        incluidos: premium.videosAlMes,
        gastados: 1,
        proximoMes: proximo,
      ),
    );

    soloEsta(tester, 'cuota-del-mes');
    expect(
      tester.widget<Text>(find.byKey(const Key('cuota-del-mes'))).data,
      'Te quedan ${premium.videosAlMes - 1} de ${premium.videosAlMes} '
      'vídeos este mes.',
    );
  });

  testWidgets('se le acabó: se dice, y cuándo empieza el siguiente', (
    tester,
  ) async {
    await montarCuota(
      tester,
      CuotaDelMes(
        incluidos: premium.videosAlMes,
        gastados: premium.videosAlMes,
        proximoMes: proximo,
      ),
    );

    soloEsta(tester, 'cuota-del-mes-agotada');
    expect(
      tester
          .widget<Text>(find.byKey(const Key('cuota-del-mes-agotada')))
          .data,
      'Ya usaste tus ${premium.videosAlMes} vídeos de este mes. El siguiente '
      'empieza el 1/1/2027.',
      reason: 'si falta la fecha, se queda sin saber si son dos días o treinta',
    );
  });

  testWidgets('en el nivel gratuito NO se enseña ninguna de las dos', (
    tester,
  ) async {
    // FR-021. Donde no hay nada que decir no hay marca: ella no tiene cuota que
    // gastar, así que decirle que se le acabó sería inventarse una para
    // quitársela.
    await montarCuota(
      tester,
      CuotaDelMes(incluidos: 0, gastados: 0, proximoMes: proximo),
    );

    expect(find.byKey(const Key('cuota-del-mes')), findsNothing);
    expect(find.byKey(const Key('cuota-del-mes-agotada')), findsNothing);
    // Y ni un hueco ni un «0 de 0».
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('ni con apuntes de un nivel que ya no tiene', (tester) async {
    // Vencida y con vídeos contados: lo que se entrega es lo del nivel
    // gratuito (I5), así que tampoco hay marca.
    await montarCuota(
      tester,
      CuotaDelMes(incluidos: 0, gastados: 5, proximoMes: proximo),
    );

    expect(find.byKey(const Key('cuota-del-mes')), findsNothing);
    expect(find.byKey(const Key('cuota-del-mes-agotada')), findsNothing);
  });

  test('ninguna cuota está escrita a mano en la pantalla', () {
    // SC-008 por el lado del código. Lo que esto no alcanza, dicho: una cuota
    // de un solo dígito escrita a pelo pasaría, porque los dígitos sueltos se
    // usan para concordar el plural. Lo cubren las afirmaciones de arriba, que
    // comparan el texto contra la fuente única.
    final codigo = File('lib/ui/suscripcion/cuota_de_video.dart')
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .where((l) => !l.trimLeft().startsWith('///'))
        .join('\n');
    expect(
      codigo,
      isNot(matches(RegExp(r'[0-9]{2,}'))),
      reason: 'hay una cifra de dos o más dígitos escrita en la pantalla',
    );
  });

  test('un vídeo cuenta UNA vez, lo abra él las que lo abra', () {
    // FR-017, y se cumple por construcción y no por una comprobación:
    //
    // 1. el apunte se escribe **al subir**, no al ver, así que abrirlo no
    //    escribe nada;
    // 2. su identificador es `{nadadorId}|{videoId}`, uno por vídeo, así que
    //    un segundo apunte del mismo vídeo sería el mismo documento;
    // 3. y la regla de Firestore niega actualizarlo y borrarlo.
    //
    // Leído de la fuente, porque `cloud_firestore` no corre bajo
    // `flutter test`.
    final datos = File('lib/datos/video/video_en_storage.dart')
        .readAsStringSync();

    expect(
      datos,
      contains(r"'${video.nadadorId}|${video.id}'"),
      reason: 'el apunte no está atado a su vídeo por el identificador',
    );

    // **Y que `mesesGastados` se toque desde DOS sitios en todo `lib/`, cada
    // uno con su nombre.**
    //
    // Esto contaba las dos veces que aparecía dentro de `video_en_storage.dart`
    // —anotar y contar—. Cuando la pantalla de suscripción necesitó el mismo
    // conteo, se mudó a `meses_gastados.dart` para no darle dos casas, y este
    // cerrojo se cayó. Se reescribió mirando **todo `lib/`** en vez de un
    // archivo, que es más estricto: ahora una tercera casa en cualquier sitio
    // lo tira, y antes no.
    final tocan = <String>[];
    for (final archivo in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((a) => a.path.endsWith('.dart'))) {
      if (archivo.readAsStringSync().contains("collection('mesesGastados')")) {
        tocan.add(archivo.path.replaceAll(r'\', '/'));
      }
    }

    expect(
      tocan.length,
      greaterThan(0),
      reason: 'no se leyó nada: el cerrojo no mide',
    );
    expect(
      tocan..sort(),
      [
        'lib/datos/suscripcion/meses_gastados.dart',
        'lib/datos/video/video_en_storage.dart',
      ],
      reason: 'mesesGastados se toca desde sitios que no son anotar y contar',
    );

    final reglas = File('firebase/firestore.rules').readAsStringSync();
    final desde = reglas.indexOf('match /mesesGastados/{mesGastadoId}');
    expect(desde, greaterThan(0));
    final bloque = reglas.substring(desde, reglas.indexOf('match /cupos'));
    expect(bloque, contains('allow update: if false;'));
    expect(bloque, contains('allow delete: if false;'));
  });
}
