// Las invariantes de `Video` (feature 019: I1, I2, I3, I4).
//
// El principio V exige que **todo** vídeo tenga plazo de retención declarado.
// Eso no se cumple recordándolo al escribir cada pantalla: se cumple si no
// existe ninguna forma de construir uno sin plazo. Estas pruebas vigilan que
// esa forma siga sin existir.

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/video/video.dart';

Video unVideo({DateTime? subidoEn, DateTime? vistoEn, String nadadorId = 'u-ana'}) =>
    Video(
      id: 'v-uno',
      nadadorId: nadadorId,
      peticionId: 'u-ana|p-uno|s-tres',
      subidoEn: subidoEn ?? DateTime(2026, 12, 22, 18, 30),
      vistoEn: vistoEn,
    );

void main() {
  group('I1: siempre tiene final, y sale del plazo único', () {
    test('el final se calcula, no se da', () {
      final video = unVideo(subidoEn: DateTime(2026, 12, 22));

      expect(
        video.terminaEn,
        DateTime(2026, 12, 22).add(const Duration(days: diasQueSeGuardaUnVideo)),
      );
    });

    test('dos vídeos de distintas nadadoras duran lo mismo', () {
      // El plazo es uno para todas (decisión del entrenador, 2026-12-22). Si
      // alguien introdujera un plazo por nadadora, esto se cae — y con ello se
      // caería también la posibilidad de que el bucket destruya por edad, que
      // es lo que evita el primer trabajo programado del proyecto.
      final subido = DateTime(2026, 12, 22);
      final deAna = unVideo(subidoEn: subido, nadadorId: 'u-ana');
      final deCamila = unVideo(subidoEn: subido, nadadorId: 'u-camila');

      expect(deAna.terminaEn, deCamila.terminaEn);
    });

    test('el plazo declarado es el que dice la constante', () {
      // Una prueba que comparara el final consigo mismo pasaría con cualquier
      // plazo, incluido ninguno. Esta mira el número declarado.
      expect(diasQueSeGuardaUnVideo, greaterThan(0));

      final video = unVideo(subidoEn: DateTime(2026, 1, 1));
      expect(
        video.terminaEn.difference(video.subidoEn).inDays,
        diasQueSeGuardaUnVideo,
      );
    });
  });

  group('I2: el final no se mueve hacia adelante', () {
    test('verlo no alarga el plazo', () {
      final video = unVideo(subidoEn: DateTime(2026, 12, 22));
      final visto = video.vistoPor(DateTime(2027, 1, 10));

      expect(visto.terminaEn, video.terminaEn);
    });

    test('un lector no puede extenderlo teniendo la sesión abierta', () {
      // La forma que tendría ese defecto: mirar el vídeo cerca del final y que
      // eso lo renovara. Se afirma sobre el vídeo ya vencido para que el caso
      // sea el peligroso y no el cómodo.
      final video = unVideo(subidoEn: DateTime(2026, 1, 1));
      final muchoDespues = DateTime(2027, 6, 1);

      expect(video.siguePudiendoVerse(muchoDespues), isFalse);
      expect(video.vistoPor(muchoDespues).terminaEn, video.terminaEn);
      expect(
        video.vistoPor(muchoDespues).siguePudiendoVerse(muchoDespues),
        isFalse,
      );
    });
  });

  group('I3: nunca sin nadadora ni sin identificador', () {
    test('sin nadadora no se construye', () {
      expect(
        () => unVideo(nadadorId: '   '),
        throwsA(isA<VideoSinNadadora>()),
      );
    });

    test('sin identificador no se construye', () {
      expect(
        () => Video(
          id: '  ',
          nadadorId: 'u-ana',
          peticionId: 'p',
          subidoEn: DateTime(2026, 12, 22),
        ),
        throwsA(isA<VideoSinIdentificador>()),
      );
    });

    test('con las dos cosas sí se construye', () {
      // El caso que impide que las dos de arriba pasen en vacío: si el
      // constructor rechazara siempre, esto se cae.
      expect(unVideo().nadadorId, 'u-ana');
    });
  });

  group('I4: visto una vez, y una sola', () {
    test('la primera vez queda', () {
      final visto = unVideo().vistoPor(DateTime(2026, 12, 23, 9));
      expect(visto.vistoEn, DateTime(2026, 12, 23, 9));
    });

    test('la segunda no lo mueve', () {
      // Si se moviera, la feature 020 contaría el mismo vídeo dos veces contra
      // la cuota del mes, y una nadadora perdería un vídeo por que su
      // entrenador abriera el suyo dos veces.
      final primera = DateTime(2026, 12, 23, 9);
      final visto = unVideo().vistoPor(primera);

      expect(visto.vistoPor(DateTime(2026, 12, 28, 11)).vistoEn, primera);
    });
  });

  group('el vencimiento lo decide el reloj y no un proceso', () {
    test('dentro del plazo se ve', () {
      final video = unVideo(subidoEn: DateTime(2026, 12, 22));
      expect(video.siguePudiendoVerse(DateTime(2026, 12, 23)), isTrue);
    });

    test('pasado el plazo no se ve, sin que corra nada', () {
      final video = unVideo(subidoEn: DateTime(2026, 12, 22));
      expect(
        video.siguePudiendoVerse(
          DateTime(2026, 12, 22).add(
            const Duration(days: diasQueSeGuardaUnVideo + 1),
          ),
        ),
        isFalse,
      );
    });

    test('justo en el instante del final, ya no', () {
      // La frontera, porque es donde se equivocan los plazos: «antes de» y «no
      // después de» no son lo mismo, y el que se guarda de más es el que deja
      // un vídeo un día extra.
      final video = unVideo(subidoEn: DateTime(2026, 12, 22));
      expect(video.siguePudiendoVerse(video.terminaEn), isFalse);
    });
  });
}
