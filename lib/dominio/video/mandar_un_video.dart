/// Mandar un vídeo: elegirlo, medirlo y guardarlo, **en ese orden**.
///
/// Esto es lo que compone las tres piezas que la 019 dejó sueltas. Vive en el
/// dominio y no en la pantalla por la razón de siempre: una pantalla que
/// orquestara esto sería la única que sabe el orden, y el orden es justo lo que
/// hay que poder probar.
///
/// **El orden no es estético.** La duración se mide antes de subir porque una
/// negativa después de subir es una espera larga en una conexión de teléfono
/// que acaba en un no, y las tres puertas de `guardarElVideo` corren antes de
/// mandar un byte por lo mismo.
library;

import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/video/elegir_un_video.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/video/medir_un_video.dart';

/// Lo que salió de intentar mandar uno, o **nulo si canceló**.
///
/// Nulo y no un resultado más, porque cancelar no es nada que contarle: donde
/// no hay nada que decir no hay marca.
typedef ResultadoDeMandar = ResultadoDeGuardar?;

/// Elige, mide y guarda.
Future<ResultadoDeMandar> mandarUnVideo({
  required ElegirUnVideo selector,
  required MedirUnVideo medidor,
  required GuardarUnVideo donde,
  required String nadadorId,
  required String videoId,
  required String peticionId,
  required bool suFamiliaLoAutorizo,
  required DateTime ahora,
  required CuotaDelMes cuota,
  required String periodoDeCuota,
}) async {
  final elegido = await selector.elegir();

  // Canceló. Ni error, ni mensaje, ni byte.
  if (elegido == null) return null;

  final cuanto = await medidor.cuantoDura(elegido);

  // **Nulo es «no se pudo leer», no cero** (I14). Y se rechaza aquí, antes de
  // que ese valor pueda llegar a una comparación que lo dejaría pasar.
  if (cuanto == null) return const SinDuracionLegible();

  return guardarElVideo(
    donde: donde,
    nadadorId: nadadorId,
    videoId: videoId,
    peticionId: peticionId,
    bytes: elegido.bytes,
    tipo: elegido.tipo,
    duracionEnSegundos: cuanto.inSeconds,
    suFamiliaLoAutorizo: suFamiliaLoAutorizo,
    ahora: ahora,
    cuota: cuota,
    periodoDeCuota: periodoDeCuota,
  );
}
