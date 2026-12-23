/// Cancelar, avisar y vencer (feature 020, US4).
///
/// Los controles se buscan **por clave** y el texto se compara **carácter a
/// carácter**: Flutter recorta en silencio, y es justo por eso que el control
/// 10 de la 027 no disparó. Aquí hay dos afirmaciones que dependen de eso —lo
/// que se lee al vencer y lo que NO se lee— y con `findsOneWidget` las dos
/// pasarían por encima de un recorte.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_suscripcion.dart';

final empezo = DateTime(2026, 12, 1, 9);
final dentro = DateTime(2026, 12, 15, 9);
final despues = DateTime(2027, 3, 15, 9);

Suscripcion laSuya({
  ClaveDeNivel nivel = ClaveDeNivel.premium,
  CicloDeCobro ciclo = CicloDeCobro.mensual,
  DateTime? termina,
  DateTime? canceladaEn,
}) => Suscripcion(
  nadadorId: 'u-ana',
  nivel: nivel,
  comienza: empezo,
  termina: termina ?? DateTime(2027, 1, 1, 9),
  ciclo: ciclo,
  canceladaEn: canceladaEn,
);

Future<void> montar(
  WidgetTester tester, {
  Suscripcion? suscripcion,
  required DateTime ahora,
  int? renuevaPor,
  int gastados = 0,
  bool conAcciones = true,
}) async {
  tester.view.physicalSize = const Size(1200, 5000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: PantallaSuscripcion(
        suscripcion: suscripcion,
        cuota: cuotaDelMes(
          suscripcion: suscripcion,
          gastadosEnElPeriodo: gastados,
          ahora: ahora,
        ),
        ahora: ahora,
        plazasOcupadas: 9,
        renuevaPor: renuevaPor,
        alSuscribirse: conAcciones ? (_, _) {} : null,
        alCancelar: conAcciones ? () {} : null,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String textoDe(WidgetTester tester, String clave) {
  final encontrado = find.byKey(Key(clave));
  expect(encontrado, findsOneWidget, reason: 'no existe «$clave»');
  return tester.widget<Text>(encontrado).data!;
}

void main() {
  testWidgets('cancelar está al mismo nivel que suscribirse, CONTADO', (
    tester,
  ) async {
    // FR-023, y se cuenta en vez de afirmarse. Los pasos hasta un control son
    // los toques que hacen falta para llegar a él; los dos viven en esta
    // pantalla, así que los dos son cero. Esconder el cancelar tras un menú
    // subiría su cuenta y esta prueba se caería.
    await montar(tester, suscripcion: laSuya(), ahora: dentro);

    var pasosHastaSuscribirse = 0;
    var pasosHastaCancelar = 0;
    if (find.byKey(const Key('suscribirse-basico')).evaluate().isEmpty) {
      pasosHastaSuscribirse = 1;
    }
    if (find.byKey(const Key('cancelar-suscripcion')).evaluate().isEmpty) {
      pasosHastaCancelar = 1;
    }

    expect(
      find.byKey(const Key('suscribirse-basico')),
      findsOneWidget,
      reason: 'sin el control de suscribirse, la cuenta no compara nada',
    );
    expect(find.byKey(const Key('cancelar-suscripcion')), findsOneWidget);
    expect(pasosHastaCancelar, pasosHastaSuscribirse);
  });

  testWidgets('y el botón de cancelar está vivo, no decorativo', (tester) async {
    await montar(tester, suscripcion: laSuya(), ahora: dentro);
    final boton = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('cancelar-suscripcion')),
    );
    expect(boton.onPressed, isNotNull);
  });

  testWidgets('el aviso de renovación lleva el importe', (tester) async {
    final premium = niveles[ClaveDeNivel.premium]!;
    await montar(
      tester,
      suscripcion: laSuya(),
      ahora: dentro,
      renuevaPor: premium.precioAlMes,
    );

    expect(
      textoDe(tester, 'aviso-de-renovacion'),
      'El 1/1/2027 se renueva por ${pesos(premium.precioAlMes)}.',
      reason: 'un aviso sin importe obliga a ir a buscarlo, y quien no lo '
          'busque se entera por el banco',
    );
  });

  testWidgets('cancelada: sigue siendo suyo hasta el final del periodo', (
    tester,
  ) async {
    // I4. En un plan anual cancelado en enero son once meses más, cada uno con
    // su vídeo. No se devuelve ni se acredita, y tampoco se le quita antes.
    final anual = laSuya(
      ciclo: CicloDeCobro.anual,
      termina: DateTime(2027, 12, 1, 9),
      canceladaEn: DateTime(2027, 1, 5),
    );
    await montar(tester, suscripcion: anual, ahora: DateTime(2027, 10, 15));

    expect(
      textoDe(tester, 'cancelada-corre-hasta'),
      'Cancelada. Sigues teniendo Premium hasta el 1/12/2027.',
    );
    // Y no se le vuelve a ofrecer cancelar lo ya cancelado.
    expect(find.byKey(const Key('cancelar-suscripcion')), findsNothing);
    // Ni se le avisa de un cobro que no va a llegar.
    expect(find.byKey(const Key('aviso-de-renovacion')), findsNothing);
  });

  testWidgets('vencida: solo lectura, y se dice qué sigue siendo suyo', (
    tester,
  ) async {
    await montar(tester, suscripcion: laSuya(), ahora: despues);

    expect(
      textoDe(tester, 'solo-lectura-por-vencimiento'),
      'Tu periodo terminó el 1/1/2027. No se generan planes nuevos. Todo lo '
      'que anotaste, tu historial y tus vídeos siguen aquí, y puedes '
      'exportarlo cuando quieras.',
      reason: 'comparado carácter a carácter: Flutter recorta en silencio y un '
          '«todo lo que anotaste…» cortado dice algo distinto',
    );
  });

  testWidgets('NADA dice que haya salido de una comunidad', (tester) async {
    // FR-026, y es la afirmación que más fácil pasaría en vacío. Se recorre
    // todo el texto de la pantalla y se compara en minúsculas, no se busca un
    // control: lo que se vigila es que la frase no exista en ninguna parte.
    await montar(tester, suscripcion: laSuya(), ahora: despues);

    expect(
      find.byKey(const Key('solo-lectura-por-vencimiento')),
      findsOneWidget,
      reason: 'si la pantalla no montó, no hay texto que revisar y esto '
          'pasaría en vacío',
    );

    final leido = [
      for (final t in tester.widgetList<Text>(find.byType(Text)))
        (t.data ?? '').toLowerCase(),
    ];
    expect(leido.length, greaterThan(5), reason: 'no se leyó casi nada');

    for (final prohibido in [
      'comunidad',
      'ya no estás',
      'te dieron de baja',
      'saliste',
      'expulsad',
    ]) {
      for (final frase in leido) {
        expect(
          frase,
          isNot(contains(prohibido)),
          reason: 'al vencer se lee «$prohibido»: «$frase»',
        );
      }
    }
  });

  testWidgets('y vencida no se le ofrece cancelar lo que ya acabó', (
    tester,
  ) async {
    await montar(tester, suscripcion: laSuya(), ahora: despues);
    expect(find.byKey(const Key('cancelar-suscripcion')), findsNothing);
  });

  testWidgets('en el nivel gratuito no hay nada que cancelar', (tester) async {
    await montar(tester, suscripcion: null, ahora: dentro);
    expect(find.byKey(const Key('niveles')), findsOneWidget);
    expect(find.byKey(const Key('cancelar-suscripcion')), findsNothing);
    expect(find.byKey(const Key('solo-lectura-por-vencimiento')), findsNothing);
    expect(find.byKey(const Key('cuota-del-mes')), findsNothing);
    expect(find.byKey(const Key('cuota-del-mes-agotada')), findsNothing);
  });

  testWidgets('bajar de nivel con la cuota del mes ya gastada', (tester) async {
    // Un caso de borde de la spec: tenía Premium, gastó dos vídeos, y baja a
    // Básico, que incluye uno. No se le devuelve nada y tampoco se le debe
    // nada: lo que se mide es el periodo que corre.
    await montar(
      tester,
      suscripcion: laSuya(nivel: ClaveDeNivel.basico),
      ahora: dentro,
      gastados: 2,
    );

    expect(find.byKey(const Key('cuota-del-mes')), findsNothing);
    expect(
      textoDe(tester, 'cuota-del-mes-agotada'),
      'Ya usaste tus ${niveles[ClaveDeNivel.basico]!.videosAlMes} vídeos de '
      'este mes. El siguiente empieza el 1/1/2027.',
    );
  });

  test('el muro de pago NO toca la exportación ni el historial', () {
    // FR-025 y SC-005, leído del código. La exportación es el principio V —su
    // registro es suyo— y un muro que la bloqueara convertiría su propio
    // trabajo en rehén de una cuota.
    final exportacion = File('lib/datos/exportacion.dart').readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .where((l) => !l.trimLeft().startsWith('///'))
        .join('\n');

    expect(
      exportacion.length,
      greaterThan(500),
      reason: 'no se leyó la exportación: no mide nada',
    );
    for (final prohibido in [
      'suscripcion',
      'Suscripcion',
      'nivel',
      'Nivel',
      'cuota',
    ]) {
      expect(
        exportacion,
        isNot(contains(prohibido)),
        reason: 'la exportación consulta «$prohibido»: el muro de pago la '
            'estaría tocando',
      );
    }
  });

  test('UNA sola tarea programada en todo el proyecto', () {
    // El proyecto no tenía ninguna antes de esta feature y tiene que tener
    // exactamente una después. Una segunda sería otra cosa que puede no correr,
    // y la razón por la que esta existe —que nadie está presente cuando el
    // dinero se mueve— no vale para nada más.
    final fuentes = Directory('firebase/functions/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.ts'))
        .toList();
    expect(fuentes.length, greaterThan(5), reason: 'no se leyó el servidor');

    final programadas = <String>[];
    for (final archivo in fuentes) {
      final codigo = archivo.readAsLinesSync()
          .where((l) => !l.trimLeft().startsWith('//'))
          .where((l) => !l.trimLeft().startsWith('*'))
          .join('\n');
      for (final disparador in RegExp(
        r'onSchedule\(',
      ).allMatches(codigo)) {
        programadas.add(
          '${archivo.path.replaceAll(r'\', '/')}:${disparador.start}',
        );
      }
    }

    expect(
      programadas,
      hasLength(1),
      reason: 'hay ${programadas.length} tareas programadas: '
          '${programadas.join(', ')}',
    );
  });
}
