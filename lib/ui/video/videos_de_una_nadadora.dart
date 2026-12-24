/// Los vídeos de una nadadora, para que su entrenador los vea.
///
/// **Y es la primera vez que algo en la app los lee.** Las reglas que los
/// protegen llevaban desde la 020 desplegadas y probadas sin que nada las
/// ejercitara.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// Pulsar «visto». Devuelve si quedó marcado.
typedef MarcarVisto = Future<bool> Function(String videoId);

/// Abrir el vídeo. Nulo si no hay dónde.
typedef VerElVideo = void Function(String donde);

class VideosDeUnaNadadora extends StatefulWidget {
  const VideosDeUnaNadadora({
    super.key,
    required this.nadadorId,
    required this.suyos,
    required this.alMarcarVisto,
    this.alVerlo,
  });

  final String nadadorId;
  final List<VideoQueSePuedeVer> suyos;
  final MarcarVisto alMarcarVisto;
  final VerElVideo? alVerlo;

  @override
  State<VideosDeUnaNadadora> createState() => _VideosDeUnaNadadoraState();
}

class _VideosDeUnaNadadoraState extends State<VideosDeUnaNadadora> {
  /// Los que se marcaron visto en esta sesión, para no esperar a releer.
  final _vistosAhora = <String>{};

  /// El que tiene una marca en vuelo, para no mandar dos.
  String? _enVuelo;

  Future<void> _marcar(String videoId) async {
    if (_enVuelo != null) return;
    setState(() => _enVuelo = videoId);
    final quedo = await widget.alMarcarVisto(videoId);
    if (!mounted) return;
    setState(() {
      _enVuelo = null;
      if (quedo) _vistosAhora.add(videoId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final letra = Theme.of(context).textTheme;

    // Sin ninguno se dice que no hay, y no se deja el hueco en blanco.
    if (widget.suyos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Espaciado.corto),
        child: Text(
          key: const Key('sin-videos-todavia'),
          'Todavía no ha mandado ningún vídeo.',
          style: letra.bodySmall,
        ),
      );
    }

    return Column(
      key: Key('videos-de-${widget.nadadorId}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final cual in widget.suyos) ..._unVideo(cual, letra),
      ],
    );
  }

  List<Widget> _unVideo(VideoQueSePuedeVer cual, TextTheme letra) {
    final video = cual.video;
    final vencido = !video.siguePudiendoVerse(DateTime.now());
    final visto = video.vistoEn != null || _vistosAhora.contains(video.id);

    return [
      const SizedBox(height: Espaciado.corto),
      if (vencido)
        // **Vencido no es un error y se dice como lo que es.** El plazo pasó y
        // los bytes se fueron; callárselo dejaría a alguien buscando un botón
        // que nunca va a aparecer.
        Text(
          key: Key('video-vencido-${video.id}'),
          'Este vídeo ya pasó su plazo y no se guarda.',
          style: letra.bodySmall,
        )
      else ...[
        if (cual.donde != null && widget.alVerlo != null)
          TextButton.icon(
            key: Key('ver-el-video-${video.id}'),
            onPressed: () => widget.alVerlo!(cual.donde!),
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Ver el vídeo'),
          ),
        // **Visto QUITA el botón, no lo deshabilita.** Un señuelo apagado está
        // prohibido desde la 007 (H12), y aquí sería peor: invitaría a una
        // pulsación que la regla de Firestore va a negar siempre, porque
        // `vistoEn` solo transita una vez (I4).
        if (visto)
          Text(
            key: Key('video-ya-visto-${video.id}'),
            'Ya lo vio.',
            style: letra.bodySmall,
          )
        else
          TextButton(
            key: Key('marcar-como-visto-${video.id}'),
            onPressed: _enVuelo == null ? () => _marcar(video.id) : null,
            child: const Text('Marcar como visto'),
          ),
      ],
    ];
  }
}
