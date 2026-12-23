// El vídeo en la fila del entrenador, y lo que pasa cuando ya no está.
// Feature 019, tareas T036, T048 y T049.
//
// ## Las tres cosas que estas pruebas existen para impedir
//
// 1. **Que las dos claves salgan a la vez.** `video-de-$peticionId` y
//    `video-ya-no-se-guarda-$peticionId` son mutuamente excluyentes por
//    contrato. Afirmarlas por separado —una prueba que busca la primera y otra
//    que busca la segunda— dejaría pasar justo el caso que importa: que
//    aparezcan juntas. Así que cada caso afirma **la presencia de una y la
//    ausencia de la otra**.
//
// 2. **Que se marque una ausencia.** Donde no hay nada que marcar no hay
//    marca: una petición sin vídeo no dice «sin vídeo», porque eso contaría
//    que existe algo que ella nunca pidió.
//
// 3. **Que la petición se vaya con su vídeo.** La pregunta, su fecha y su
//    estado siguen ahí cuando el vídeo se destruye. Lo que se va es el vídeo.
//
// ## Por qué esto se afirma sobre el texto exacto y no sobre `findsOneWidget`
//
// El control 10 de la feature 027 no disparó, y la razón fue que **Flutter
// recorta el texto en silencio**: la prueba buscaba el control, lo encontraba,
// y pasaba sobre una marca recortada que decía otra cosa. Así que aquí la
// pregunta se compara **carácter a carácter** con lo que se pidió, en vez de
// comprobar que hay un texto donde debería haberlo.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/analisis/respuesta_a_sesion.dart';
import 'package:natacion_app/ui/analisis/sesion_y_respuesta.dart';

import '../../dominio/analisis/dobles_de_analisis.dart';

const _laPregunta = '¿El viraje del tercer 50 lo hice bien?';

PeticionDeFeedback _peticion({ReferenciaDeVideo? video}) => PeticionDeFeedback(
  nadadorId: 'u-ana',
  planId: 'plan-1',
  sesionId: 's1',
  pregunta: _laPregunta,
  pedidaEn: DateTime(2026, 12, 20),
  video: video,
);

final _unVideo = ReferenciaDeVideo(
  ruta: 'videos/u-ana/v-uno',
  subidoEn: DateTime(2026, 12, 20),
);

Future<void> _montar(
  WidgetTester tester, {
  required PeticionDeFeedback peticion,
  bool huboVideoYYaNoEsta = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SesionYRespuesta(
            respuesta: RespuestaASesion(
              sesion: sesionDe(id: 's1', fecha: DateTime(2026, 12, 20)),
              peticion: peticion,
            ),
            alVerVideo: () {},
            huboVideoYYaNoEsta: huboVideoYYaNoEsta,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// La lección de la 017: antes de mirar nada, que exista lo que se va a mirar.
void _laFilaEsta() {
  expect(
    find.byKey(const Key('sesion-y-respuesta-s1')),
    findsOneWidget,
    reason: 'la fila no se montó: lo de abajo no mediría nada',
  );
}

/// La pregunta, **comparada carácter a carácter**.
///
/// Flutter recorta en silencio, así que `findsOneWidget` sobre el control no
/// dice que diga lo que tiene que decir.
void _laPreguntaSigueEntera() {
  final pregunta = find.byKey(const Key('pregunto-en-s1'));
  expect(pregunta, findsOneWidget, reason: 'la pregunta desapareció');

  final texto = pregunta.evaluate().single.widget as Text;
  expect(
    texto.data,
    _laPregunta,
    reason:
        'la pregunta cambió o se recortó. El control 10 de la 027 no disparó '
        'por esto: Flutter recorta en silencio y la prueba estaba ciega',
  );
}

void main() {
  final conVideo = find.byKey(const Key('video-de-u-ana|plan-1|s1'));
  final yaNoSeGuarda = find.byKey(
    const Key('video-ya-no-se-guarda-u-ana|plan-1|s1'),
  );

  testWidgets('con vídeo se ofrece verlo, y nada más', (tester) async {
    await _montar(tester, peticion: _peticion(video: _unVideo));

    _laFilaEsta();
    expect(conVideo, findsOneWidget);
    // La otra NO: mutuamente excluyentes.
    expect(yaNoSeGuarda, findsNothing);
    _laPreguntaSigueEntera();
  });

  testWidgets('sin vídeo no hay marca de ninguna clase', (tester) async {
    // Donde no hay nada que marcar no hay marca. Las DOS ausentes.
    await _montar(tester, peticion: _peticion());

    _laFilaEsta();
    expect(conVideo, findsNothing);
    expect(yaNoSeGuarda, findsNothing);
    _laPreguntaSigueEntera();
  });

  testWidgets('cuando el vídeo ya no está se dice, y solo eso', (tester) async {
    await _montar(
      tester,
      peticion: _peticion(),
      huboVideoYYaNoEsta: true,
    );

    _laFilaEsta();
    expect(yaNoSeGuarda, findsOneWidget);
    expect(conVideo, findsNothing);
  });

  testWidgets('la petición sobrevive a su vídeo', (tester) async {
    // FR-017. Lo que se va es el vídeo: la pregunta, su fecha y su estado
    // siguen aquí, y se comprueba con el texto exacto por lo de arriba.
    await _montar(
      tester,
      peticion: _peticion(),
      huboVideoYYaNoEsta: true,
    );

    _laFilaEsta();
    _laPreguntaSigueEntera();
    expect(
      find.byKey(const Key('lo-programado-s1')),
      findsOneWidget,
      reason: 'lo programado también sigue: destruir un vídeo no borra la sesión',
    );
  });

  testWidgets('un vídeo presente gana al aviso, nunca los dos', (tester) async {
    // El caso contradictorio: alguien dice que ya no está Y hay referencia.
    // Lo que no puede pasar es que salgan las dos claves, porque entonces la
    // pantalla diría a la vez «míralo» y «ya no se guarda».
    await _montar(
      tester,
      peticion: _peticion(video: _unVideo),
      huboVideoYYaNoEsta: true,
    );

    _laFilaEsta();
    expect(conVideo, findsOneWidget);
    expect(yaNoSeGuarda, findsNothing);
  });
}
