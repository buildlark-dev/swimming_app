/// **La tabla de cuatro celdas que impide que todo lo demás pase en vacío.**
///
/// Consentimiento concedido/no × cuota disponible/gastada. Los DOS ejes varían
/// en cada celda: una prueba que solo moviera uno pasaría sin medir nada, que es
/// la trampa que dejó hueca la T038 de la 025, la compuerta de la 026 en su
/// primer intento y el control 10 de la 027.
///
/// **La celda de abajo a la derecha es la que importa**: quien no tiene ninguno
/// de los dos tiene que oír hablar del CONSENTIMIENTO. Las puertas corren en
/// orden, y decirle que el mes está gastado implicaría que su familia ya
/// autorizó. No lo ha hecho.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/video/elegir_un_video.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/video/mandar_un_video.dart';
import 'package:natacion_app/dominio/video/medir_un_video.dart';
import 'package:natacion_app/dominio/video/video.dart';

/// Apunta lo que le pidieron, para poder afirmar que **no se mandó un byte**.
class _Apuntador implements GuardarUnVideo {
  final subidas = <String>[];
  final anotados = <String>[];

  @override
  Future<String> subirLosBytes({
    required String nadadorId,
    required String videoId,
    required List<int> bytes,
    required String tipo,
  }) async {
    subidas.add(videoId);
    return 'videos/$nadadorId/$videoId';
  }

  @override
  Future<void> anotarQueExiste(
    Video video, {
    required String periodoDeCuota,
  }) async => anotados.add(video.id);

  @override
  Future<void> destruirLosBytes(String ruta) async {}

  @override
  Future<void> olvidarQueExistia(String videoId) async {}
}

class _SelectorQueDa implements ElegirUnVideo {
  @override
  Future<VideoElegido?> elegir() async => const VideoElegido(
    bytes: <int>[1, 2, 3],
    tipo: 'video/mp4',
    donde: '/un/video.mp4',
  );
}

class _MedidorDe implements MedirUnVideo {
  const _MedidorDe(this.cuanto);
  final Duration cuanto;

  @override
  Future<Duration?> cuantoDura(VideoElegido cual) async => cuanto;
}

/// Una cuota con plazas o sin ellas, de un nivel que incluye vídeo.
CuotaDelMes _cuota({required bool quedan}) => CuotaDelMes(
  incluidos: 3,
  gastados: quedan ? 1 : 3,
  proximoMes: DateTime(2027, 1, 23),
);

Future<({ResultadoDeGuardar? como, _Apuntador apuntador})> _intentar({
  required bool autorizado,
  required bool quedanVideos,
}) async {
  final apuntador = _Apuntador();
  final como = await mandarUnVideo(
    selector: _SelectorQueDa(),
    medidor: const _MedidorDe(Duration(seconds: 45)),
    donde: apuntador,
    nadadorId: 'u-ana',
    videoId: 'v1',
    peticionId: 'p1',
    suFamiliaLoAutorizo: autorizado,
    ahora: DateTime(2026, 12, 24),
    cuota: _cuota(quedan: quedanVideos),
    periodoDeCuota: '2026-12',
  );
  return (como: como, apuntador: apuntador);
}

void main() {
  group('consentimiento × cuota, las cuatro celdas', () {
    test('autorizado y con cuota: se guarda', () async {
      final r = await _intentar(autorizado: true, quedanVideos: true);

      expect(r.como, isA<SeGuardoElVideo>());
      expect(r.apuntador.subidas, <String>['v1']);
      expect(r.apuntador.anotados, <String>['v1']);
    });

    test('autorizado y SIN cuota: se niega por la cuota, sin mandar un byte',
        () async {
      final r = await _intentar(autorizado: true, quedanVideos: false);

      expect(r.como, isA<SinCuotaEsteMes>());
      expect(
        r.apuntador.subidas,
        isEmpty,
        reason: 'la negativa tiene que llegar ANTES de subir: una después es '
            'una espera larga en una conexión de teléfono que acaba en un no',
      );
      expect(r.apuntador.anotados, isEmpty);
    });

    test('SIN autorizar y con cuota: se niega por el consentimiento', () async {
      final r = await _intentar(autorizado: false, quedanVideos: true);

      expect(r.como, isA<SinElAlcanceDeVideo>());
      expect(r.apuntador.subidas, isEmpty);
      expect(r.apuntador.anotados, isEmpty);
    });

    test('SIN autorizar y SIN cuota: se le habla del CONSENTIMIENTO', () async {
      // **La celda que de verdad mide algo.** Las puertas corren en orden, así
      // que la primera manda. Contestarle «se le acabó el mes» a quien nunca
      // tuvo autorización le diría que su familia autorizó, que es falso, y
      // además la mandaría a esperar al mes que viene en vez de a hablar con
      // su entrenador.
      final r = await _intentar(autorizado: false, quedanVideos: false);

      expect(
        r.como,
        isA<SinElAlcanceDeVideo>(),
        reason: 'con las dos puertas cerradas gana la del consentimiento',
      );
      expect(r.como, isNot(isA<SinCuotaEsteMes>()));
      expect(r.apuntador.subidas, isEmpty);
    });
  });

  group('la tercera puerta, que es la que esta feature trajo', () {
    test('una duración ilegible se niega, y sin mandar un byte', () async {
      final apuntador = _Apuntador();
      final como = await mandarUnVideo(
        selector: _SelectorQueDa(),
        // Nulo es «no se pudo leer», y el adaptador de verdad lo devuelve
        // cuando el reproductor da el centinela negativo o NaN.
        medidor: const _MedidorQueNoSabe(),
        donde: apuntador,
        nadadorId: 'u-ana',
        videoId: 'v1',
        peticionId: 'p1',
        suFamiliaLoAutorizo: true,
        ahora: DateTime(2026, 12, 24),
        cuota: _cuota(quedan: true),
        periodoDeCuota: '2026-12',
      );

      expect(como, isA<SinDuracionLegible>());
      expect(como, isNot(isA<DemasiadoLargo>()));
      expect(apuntador.subidas, isEmpty);
    });

    test('cancelar no es un resultado: es nulo, y no se sube nada', () async {
      final apuntador = _Apuntador();
      final como = await mandarUnVideo(
        selector: const _SelectorQueCancela(),
        medidor: const _MedidorDe(Duration(seconds: 45)),
        donde: apuntador,
        nadadorId: 'u-ana',
        videoId: 'v1',
        peticionId: 'p1',
        suFamiliaLoAutorizo: true,
        ahora: DateTime(2026, 12, 24),
        cuota: _cuota(quedan: true),
        periodoDeCuota: '2026-12',
      );

      expect(como, isNull);
      expect(apuntador.subidas, isEmpty);
    });
  });
}

class _MedidorQueNoSabe implements MedirUnVideo {
  const _MedidorQueNoSabe();

  @override
  Future<Duration?> cuantoDura(VideoElegido cual) async => null;
}

class _SelectorQueCancela implements ElegirUnVideo {
  const _SelectorQueCancela();

  @override
  Future<VideoElegido?> elegir() async => null;
}
