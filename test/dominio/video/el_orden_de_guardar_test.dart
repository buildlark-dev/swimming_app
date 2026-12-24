// Guardar un vídeo: el orden, las dos puertas, y las cuatro celdas.
// Feature 019, tareas T026, T037, T038 y T052.
//
// ## La T052 es la que impide que todo lo demás pase en vacío
//
// El data-model tiene una tabla de cuatro celdas —consentimiento
// ausente/presente × es-su-entrenador/no-lo-es— y las CUATRO se demuestran
// aquí con **los dos ejes variando**. Una prueba que solo mueva un eje pasa
// sin medir nada, y ese es exactamente el fallo que dejó hueca la T038 de la
// 025, la compuerta de la 026 en su primer intento y el control 10 de la 027.
//
// El eje del consentimiento se mueve en Dart, porque decide si el archivo
// puede existir y eso lo comprueba la app antes de mandar nada. El eje de la
// pertenencia se mueve en `firebase/test/reglas_video_storage.test.js`, porque
// decide quién puede mirar y eso lo comprueba la regla. Las cuatro celdas
// están cubiertas entre los dos ficheros, y esta cabecera dice cuál lleva
// cuál para que nadie crea que falta media tabla.

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/video/video.dart';

/// Un doble que **apunta el orden en que le llamaron**.
///
/// Es lo único que hace, y es justo lo que hay que medir: que los bytes vayan
/// antes que el documento.
class _Apuntador implements GuardarUnVideo {
  final pasos = <String>[];
  Video? anotado;
  bool fallanLosBytes = false;
  bool fallaElDocumento = false;

  @override
  Future<String> subirLosBytes({
    required String nadadorId,
    required String videoId,
    required List<int> bytes,
    required String tipo,
  }) async {
    pasos.add('bytes');
    if (fallanLosBytes) throw Exception('se cortó');
    return 'videos/$nadadorId/$videoId';
  }

  /// El periodo con el que se anotó, para que las pruebas de la 020 puedan
  /// comprobar que el documento y el mes gastado van juntos.
  String? periodoAnotado;

  @override
  Future<void> anotarQueExiste(
    Video video, {
    required String periodoDeCuota,
  }) async {
    pasos.add('documento');
    if (fallaElDocumento) throw Exception('no se anotó');
    anotado = video;
    periodoAnotado = periodoDeCuota;
  }

  @override
  Future<void> destruirLosBytes(String ruta) async => pasos.add('destruir');

  @override
  Future<void> olvidarQueExistia(String videoId) async => pasos.add('olvidar');
}

/// Una cuota con sitio de sobra, para que estas pruebas sigan midiendo **el
/// orden** y no la cuota. La 020 añadió una tercera puerta a `guardarElVideo`
/// y sin esto todas las pruebas de orden pasarían a medir la puerta nueva.
final cuotaConSitio = CuotaDelMes(
  incluidos: 3,
  gastados: 0,
  proximoMes: DateTime(2027),
);

Future<ResultadoDeGuardar> _guardar(
  _Apuntador donde, {
  bool autorizado = true,
  int duracion = 30,
  CuotaDelMes? cuota,
}) => guardarElVideo(
  donde: donde,
  nadadorId: 'u-ana',
  videoId: 'v-uno',
  peticionId: 'u-ana|plan-1|s1',
  bytes: const [0, 1, 2],
  tipo: 'video/mp4',
  duracionEnSegundos: duracion,
  suFamiliaLoAutorizo: autorizado,
  ahora: DateTime(2026, 12, 22, 18),
  cuota: cuota ?? cuotaConSitio,
  periodoDeCuota: '2026-12-01+0',
);

void main() {
  group('el orden: bytes primero, documento después (D3)', () {
    test('se guarda en ese orden y no en el otro', () async {
      final donde = _Apuntador();
      final resultado = await _guardar(donde);

      expect(resultado, isA<SeGuardoElVideo>());
      // **El orden exacto**, no que ocurrieran los dos. Al revés, el documento
      // apuntaría a unos bytes que puede que no lleguen, y la pantalla
      // ofrecería reproducir algo que no está.
      expect(donde.pasos, ['bytes', 'documento']);
    });

    test('si los bytes se cortan, no se anota nada', () async {
      final donde = _Apuntador()..fallanLosBytes = true;
      final resultado = await _guardar(donde);

      expect(resultado, isA<NoSePudoGuardar>());
      expect(donde.pasos, ['bytes']);
      expect(
        donde.anotado,
        isNull,
        reason: 'un documento sin bytes es un vídeo que la app cree que existe',
      );
    });

    test('si el documento falla, NO se dice que se guardó', () async {
      // FR-013. Los bytes quedaron en el bucket, pero sin documento no son un
      // vídeo: nadie los puede leer —la regla lo niega— y el bucket los borra
      // por edad. Lo que no puede pasar es decir «listo».
      final donde = _Apuntador()..fallaElDocumento = true;

      expect(await _guardar(donde), isA<NoSePudoGuardar>());
      expect(donde.pasos, ['bytes', 'documento']);
    });

    test('el vídeo anotado lleva su plazo ya calculado', () async {
      final donde = _Apuntador();
      await _guardar(donde);

      expect(donde.anotado, isNotNull);
      expect(
        donde.anotado!.terminaEn,
        DateTime(2026, 12, 22, 18).add(
          const Duration(days: diasQueSeGuardaUnVideo),
        ),
      );
    });
  });

  group('celda 1 y 2: el eje del consentimiento', () {
    test('sin el alcance no se manda un solo byte (FR-002, FR-003)', () async {
      final donde = _Apuntador();
      final resultado = await _guardar(donde, autorizado: false);

      expect(resultado, isA<SinElAlcanceDeVideo>());
      // **Nada viajó.** No es que se rechazara al llegar: es que no salió.
      expect(donde.pasos, isEmpty);
    });

    test('con el alcance sí se manda', () async {
      // La celda que impide que la de arriba pase en vacío: si guardar
      // fallara siempre, esta se cae.
      final donde = _Apuntador();
      expect(await _guardar(donde), isA<SeGuardoElVideo>());
      expect(donde.pasos, ['bytes', 'documento']);
    });

    test('la negativa del alcance no es un fallo técnico', () async {
      // Se distingue en el tipo, no en un mensaje: `SinElAlcanceDeVideo` y
      // `NoSePudoGuardar` son cosas distintas, y confundirlas le diría a una
      // familia que la app se rompió cuando lo que pasa es que no autorizó.
      final donde = _Apuntador();
      final resultado = await _guardar(donde, autorizado: false);

      expect(resultado, isNot(isA<NoSePudoGuardar>()));
    });
  });

  group('la duración se mira antes de mandar nada', () {
    test('más largo del tope: nada viaja, y se dice el tope', () async {
      final donde = _Apuntador();
      final resultado = await _guardar(
        donde,
        duracion: segundosQuePuedeDurarUnVideo + 1,
      );

      expect(resultado, isA<DemasiadoLargo>());
      expect(
        (resultado as DemasiadoLargo).segundosPermitidos,
        segundosQuePuedeDurarUnVideo,
        reason: 'decirle que es largo sin decirle cuánto cabe no la ayuda',
      );
      // Lo que esta feature compra: la regla también lo rechazaría, pero
      // después de que los bytes hayan viajado. En un teléfono eso es una
      // espera larga que termina en una negativa.
      expect(donde.pasos, isEmpty);
    });

    test('justo en el tope sí cabe', () async {
      // La frontera, porque es donde se equivocan los topes.
      final donde = _Apuntador();
      expect(
        await _guardar(donde, duracion: segundosQuePuedeDurarUnVideo),
        isA<SeGuardoElVideo>(),
      );
    });

    test('el consentimiento se comprueba antes que la duración', () async {
      // Las dos puertas fallan a la vez: lo que se le dice es que su familia
      // no lo autorizó, no que el vídeo es largo. Recortarlo no la acercaría a
      // poder subirlo.
      final donde = _Apuntador();
      final resultado = await _guardar(
        donde,
        autorizado: false,
        duracion: segundosQuePuedeDurarUnVideo + 100,
      );

      expect(resultado, isA<SinElAlcanceDeVideo>());
    });
  });
}
