/// Carga los vídeos de una nadadora y los pinta.
///
/// **Separado de [VideosDeUnaNadadora] a propósito**: aquella recibe una lista y
/// no sabe de dónde sale, que es lo que la hace probable sin tocar Firestore.
/// Esta sabe pedirla, y es lo único de la app que lo hace.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/ui/video/videos_de_una_nadadora.dart';

class SusVideos extends StatefulWidget {
  const SusVideos({
    super.key,
    required this.quien,
    required this.cargar,
    required this.alMarcarVisto,
  });

  final Nadador quien;
  final Future<List<VideoQueSePuedeVer>> Function(Nadador) cargar;
  final Future<bool> Function(String) alMarcarVisto;

  @override
  State<SusVideos> createState() => _SusVideosState();
}

class _SusVideosState extends State<SusVideos> {
  late Future<List<VideoQueSePuedeVer>> _suyos = widget.cargar(widget.quien);

  @override
  void didUpdateWidget(SusVideos anterior) {
    super.didUpdateWidget(anterior);
    // Otra nadadora, otros vídeos. Sin esto la ficha enseñaría los de la
    // anterior, que con la imagen de una menor no es un detalle.
    if (anterior.quien.id != widget.quien.id) {
      _suyos = widget.cargar(widget.quien);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _suyos,
    builder: (context, hallazgo) {
      // Mientras carga no se dice nada: un «cargando» en una ficha que ya
      // tiene diez cosas es ruido, y la espera es corta.
      if (!hallazgo.hasData) return const SizedBox.shrink();
      return VideosDeUnaNadadora(
        nadadorId: widget.quien.id ?? '',
        suyos: hallazgo.data!,
        alMarcarVisto: widget.alMarcarVisto,
      );
    },
  );
}
